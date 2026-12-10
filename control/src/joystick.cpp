#include "joystick.h"

#include <NimBLEDevice.h>

#include <cstring>

#include "config.h"
#include "motores.h"

namespace {
const NimBLEUUID SERVICIO_HID("1812");
const NimBLEUUID REPORTE_HID("2A4D");

constexpr int MAX_DISPOSITIVOS = 8;
constexpr int MAX_REPORTE = 24;

JoyDispositivo lista[MAX_DISPOSITIVOS];
int cantidad = 0;
bool buscando = false;
bool conectado = false;
char nombreConectado[32] = "";
MapaJoystick mapa = {};

uint8_t reporte[MAX_REPORTE] = {};
uint8_t largoReporte = 0;
uint32_t ultimoReporte = 0;
portMUX_TYPE mux = portMUX_INITIALIZER_UNLOCKED;

NimBLEClient* cliente = nullptr;
NimBLEAddress direccionActiva;

enum class Fase { Nada, Escuchar };
Fase fase = Fase::Nada;
char funcionAprender[12] = "";
uint32_t finAprender = 0;
bool tieneBase = false;

struct Rango {
    bool visto;
    int32_t minimo;
    int32_t maximo;
    uint8_t cambios[8];
    uint8_t anterior;
};

Rango bytes[MAX_REPORTE];
Rango palabras[MAX_REPORTE];
char aviso[96] = "";
bool avisoPendiente = false;

void publicar(const char* texto) {
    strncpy(aviso, texto, sizeof(aviso) - 1);
    aviso[sizeof(aviso) - 1] = 0;
    avisoPendiente = true;
}

int32_t leerCrudo(const uint8_t* datos, uint8_t largo, int offset, uint8_t tamano) {
    if (offset < 0 || offset + tamano > largo) {
        return 0;
    }
    if (tamano == 2) {
        return static_cast<int16_t>(datos[offset] | (datos[offset + 1] << 8));
    }
    return datos[offset];
}

void anotar(Rango& rango, int32_t valor, uint8_t crudo) {
    if (!rango.visto) {
        rango.visto = true;
        rango.minimo = valor;
        rango.maximo = valor;
        rango.anterior = crudo;
        return;
    }
    if (valor < rango.minimo) rango.minimo = valor;
    if (valor > rango.maximo) rango.maximo = valor;
    uint8_t cambio = crudo ^ rango.anterior;
    rango.anterior = crudo;
    for (int bit = 0; bit < 8; ++bit) {
        if (cambio & (1 << bit)) {
            rango.cambios[bit]++;
        }
    }
}

void reiniciarRangos() {
    memset(bytes, 0, sizeof(bytes));
    memset(palabras, 0, sizeof(palabras));
    tieneBase = false;
}

void observar(const uint8_t* datos, uint8_t largo) {
    for (uint8_t i = 0; i < largo && i < MAX_REPORTE; ++i) {
        anotar(bytes[i], datos[i], datos[i]);
        if (i + 1 < largo) {
            int16_t palabra = static_cast<int16_t>(datos[i] | (datos[i + 1] << 8));
            anotar(palabras[i], palabra, datos[i]);
        }
    }
}

CanalJoystick* canalDe(const char* funcion) {
    if (strcmp(funcion, "avance") == 0) return &mapa.avance;
    if (strcmp(funcion, "giro") == 0) return &mapa.giro;
    if (strcmp(funcion, "cuchilla") == 0) return &mapa.cuchilla;
    return nullptr;
}

void cerrarAprendizaje() {
    CanalJoystick* canal = canalDe(funcionAprender);
    fase = Fase::Nada;
    if (canal == nullptr) {
        publicar("No reconocí esa función.");
        return;
    }
    bool quiereBoton = strcmp(funcionAprender, "cuchilla") == 0;
    int mejorBit = -1;
    int mejorOffset = -1;
    int mejorCambios = 0;
    int32_t mejorRango = 0;
    bool mejorPalabra = false;

    for (int i = 0; i < MAX_REPORTE; ++i) {
        if (!bytes[i].visto) continue;
        for (int bit = 0; bit < 8; ++bit) {
            if (bytes[i].cambios[bit] > mejorCambios) {
                mejorCambios = bytes[i].cambios[bit];
                mejorBit = bit;
                mejorOffset = i;
            }
        }
        int32_t rango = bytes[i].maximo - bytes[i].minimo;
        if (!quiereBoton && rango > mejorRango) {
            mejorRango = rango;
            mejorOffset = i;
            mejorPalabra = false;
        }
        if (palabras[i].visto) {
            int32_t ancho = palabras[i].maximo - palabras[i].minimo;
            if (!quiereBoton && ancho > mejorRango && ancho > 200) {
                mejorRango = ancho;
                mejorOffset = i;
                mejorPalabra = true;
            }
        }
    }

    CanalJoystick nuevo = {};
    nuevo.asignado = true;
    nuevo.invertido = canal->invertido;
    if (quiereBoton && mejorCambios > 0 && mejorOffset >= 0) {
        nuevo.esBoton = true;
        nuevo.offset = mejorOffset;
        nuevo.bit = mejorBit;
        nuevo.tamano = 1;
        nuevo.escala = 1;
    } else if (!quiereBoton && mejorRango > 12 && mejorOffset >= 0) {
        nuevo.esBoton = false;
        nuevo.offset = mejorOffset;
        nuevo.tamano = mejorPalabra ? 2 : 1;
        const Rango& rango = mejorPalabra ? palabras[mejorOffset] : bytes[mejorOffset];
        nuevo.centro = (rango.minimo + rango.maximo) / 2;
        nuevo.escala = (rango.maximo - rango.minimo) / 2;
        if (nuevo.escala < 1) nuevo.escala = 1;
    } else {
        publicar("No sentí el control. Movelo de punta a punta y probá de nuevo.");
        return;
    }
    *canal = nuevo;
    almacenGuardarMapa(mapa);
    publicar(quiereBoton ? "Botón de la cuchilla guardado." : "Eje guardado.");
}

void alNotificar(NimBLERemoteCharacteristic*, uint8_t* datos, size_t largo, bool) {
    if (largo == 0 || largo > MAX_REPORTE) {
        return;
    }
    portENTER_CRITICAL(&mux);
    memcpy(reporte, datos, largo);
    largoReporte = static_cast<uint8_t>(largo);
    ultimoReporte = millis();
    portEXIT_CRITICAL(&mux);
}

class AvisosCliente : public NimBLEClientCallbacks {
    void onDisconnect(NimBLEClient*, int) override {
        conectado = false;
        nombreConectado[0] = 0;
        motoresPedirCorte();
        publicar("El joystick se desconectó. Los motores quedaron detenidos.");
    }
};

AvisosCliente avisosCliente;

class AvisosBusqueda : public NimBLEScanCallbacks {
    void onResult(const NimBLEAdvertisedDevice* device) override {
        if (cantidad >= MAX_DISPOSITIVOS || device == nullptr) {
            return;
        }
        std::string direccion = device->getAddress().toString();
        for (int i = 0; i < cantidad; ++i) {
            if (strcmp(lista[i].direccion, direccion.c_str()) == 0) {
                lista[i].rssi = device->getRSSI();
                return;
            }
        }
        JoyDispositivo& item = lista[cantidad++];
        memset(&item, 0, sizeof(item));
        std::string nombre = device->getName();
        if (nombre.empty()) {
            strncpy(item.nombre, "Sin nombre", sizeof(item.nombre) - 1);
        } else {
            strncpy(item.nombre, nombre.c_str(), sizeof(item.nombre) - 1);
        }
        strncpy(item.direccion, direccion.c_str(), sizeof(item.direccion) - 1);
        item.tipo = device->getAddress().getType();
        item.rssi = device->getRSSI();
        item.hid = device->isAdvertisingService(SERVICIO_HID) || device->getAppearance() == 0x03C4 ||
                   device->getAppearance() == 0x03C3;
    }

    void onScanEnd(const NimBLEScanResults&, int) override {
        buscando = false;
        publicar(cantidad == 0 ? "No apareció ningún dispositivo BLE." : "Búsqueda terminada.");
    }
};

AvisosBusqueda avisosBusqueda;

void tareaBuscar(void*) {
    NimBLEScan* busqueda = NimBLEDevice::getScan();
    busqueda->setScanCallbacks(&avisosBusqueda, false);
    busqueda->setActiveScan(true);
    busqueda->start(4, false, true);
    vTaskDelete(nullptr);
}

void suscribir(NimBLEClient* activo) {
    NimBLERemoteService* servicio = activo->getService(SERVICIO_HID);
    if (servicio == nullptr) {
        publicar("Se conectó, pero no ofrece el servicio de joystick.");
        activo->disconnect();
        conectado = false;
        return;
    }
    const std::vector<NimBLERemoteCharacteristic*>& caracteres = servicio->getCharacteristics(true);
    bool alguno = false;
    for (auto* caracter : caracteres) {
        if (caracter->getUUID() == REPORTE_HID && (caracter->canNotify() || caracter->canIndicate())) {
            caracter->subscribe(true, alNotificar);
            alguno = true;
        }
    }
    if (!alguno) {
        publicar("El dispositivo no envía reportes de controles.");
        activo->disconnect();
        conectado = false;
    }
}
}  // namespace

void joystickIniciar() {
    mapa = almacenMapa();
    NimBLEDevice::init("Cortadora");
    NimBLEDevice::setPower(9);
}

void joystickActualizar() {
    if (fase != Fase::Escuchar) {
        return;
    }
    uint8_t copia[MAX_REPORTE];
    uint8_t largo = 0;
    portENTER_CRITICAL(&mux);
    if (largoReporte > 0) {
        memcpy(copia, reporte, largoReporte);
        largo = largoReporte;
    }
    portEXIT_CRITICAL(&mux);
    if (largo > 0) {
        observar(copia, largo);
    }
    if (millis() >= finAprender) {
        cerrarAprendizaje();
    }
}

void joystickBuscar() {
    if (buscando) {
        return;
    }
    if (NimBLEDevice::getScan()->isScanning()) {
        NimBLEDevice::getScan()->stop();
    }
    cantidad = 0;
    buscando = true;
    xTaskCreate(tareaBuscar, "buscar", 4096, nullptr, 1, nullptr);
}

void joystickConectar(const char* direccion) {
    const JoyDispositivo* elegido = nullptr;
    for (int i = 0; i < cantidad; ++i) {
        if (strcmp(lista[i].direccion, direccion) == 0) {
            elegido = &lista[i];
            break;
        }
    }
    if (elegido == nullptr) {
        publicar("Ese dispositivo ya no está en la lista. Buscá de nuevo.");
        return;
    }
    if (NimBLEDevice::getScan()->isScanning()) {
        NimBLEDevice::getScan()->stop();
        buscando = false;
    }
    if (cliente != nullptr && cliente->isConnected()) {
        cliente->disconnect();
    }
    if (cliente == nullptr) {
        cliente = NimBLEDevice::createClient();
        auto configuracion = cliente->getConfig();
        configuracion.deleteCallbacks = false;
        configuracion.deleteOnDisconnect = false;
        configuracion.deleteOnConnectFail = false;
        cliente->setConfig(configuracion);
        cliente->setClientCallbacks(&avisosCliente, false);
        cliente->setConnectTimeout(6);
    }
    direccionActiva = NimBLEAddress(std::string(elegido->direccion), elegido->tipo);
    conectado = cliente->connect(direccionActiva);
    if (!conectado) {
        publicar("No pude conectar el joystick.");
        return;
    }
    strncpy(nombreConectado, elegido->nombre, sizeof(nombreConectado) - 1);
    suscribir(cliente);
    if (conectado) {
        publicar("Joystick conectado.");
    }
}

void joystickDesconectar() {
    if (cliente != nullptr && cliente->isConnected()) {
        cliente->disconnect();
    }
    conectado = false;
    nombreConectado[0] = 0;
}

void joystickAprender(const char* funcion) {
    if (!conectado) {
        publicar("Primero conectá un joystick.");
        return;
    }
    if (strcmp(funcion, "avance") != 0 && strcmp(funcion, "giro") != 0 && strcmp(funcion, "cuchilla") != 0) {
        return;
    }
    strncpy(funcionAprender, funcion, sizeof(funcionAprender) - 1);
    reiniciarRangos();
    fase = Fase::Escuchar;
    finAprender = millis() + TIEMPO_APRENDER_MS;
    publicar(strcmp(funcion, "cuchilla") == 0 ? "Apretá y soltá el botón de la cuchilla."
                                              : "Mové ese eje de punta a punta.");
}

void joystickGuardar(const MapaJoystick& nuevo) {
    mapa.zonaMuerta = nuevo.zonaMuerta > 40 ? 40 : nuevo.zonaMuerta;
    mapa.usarEnProduccion = nuevo.usarEnProduccion;
    mapa.avance.invertido = nuevo.avance.invertido;
    mapa.giro.invertido = nuevo.giro.invertido;
    mapa.cuchilla.invertido = nuevo.cuchilla.invertido;
    almacenGuardarMapa(mapa);
    publicar("Mapa guardado.");
}

bool joystickBuscando() { return buscando; }
bool joystickConectado() { return conectado && cliente != nullptr && cliente->isConnected(); }
const char* joystickNombre() { return nombreConectado; }
int joystickCantidad() { return cantidad; }
const JoyDispositivo* joystickDispositivo(int indice) { return &lista[indice]; }
MapaJoystick joystickMapa() { return mapa; }
bool joystickControlando() { return joystickConectado() && mapa.usarEnProduccion; }
uint32_t joystickUltimoReporte() { return ultimoReporte; }

float joystickEje(const CanalJoystick& canal) {
    if (!canal.asignado || canal.esBoton || !joystickConectado()) {
        return 0;
    }
    uint8_t copia[MAX_REPORTE];
    uint8_t largo;
    portENTER_CRITICAL(&mux);
    memcpy(copia, reporte, MAX_REPORTE);
    largo = largoReporte;
    portEXIT_CRITICAL(&mux);
    float valor = (leerCrudo(copia, largo, canal.offset, canal.tamano) - canal.centro) /
                  static_cast<float>(canal.escala);
    if (canal.invertido) {
        valor = -valor;
    }
    if (valor > 1) valor = 1;
    if (valor < -1) valor = -1;
    if (fabs(valor) * 100 < mapa.zonaMuerta) {
        return 0;
    }
    return valor;
}

bool joystickBoton(const CanalJoystick& canal) {
    if (!canal.asignado || !canal.esBoton || !joystickConectado()) {
        return false;
    }
    uint8_t copia[MAX_REPORTE];
    uint8_t largo;
    portENTER_CRITICAL(&mux);
    memcpy(copia, reporte, MAX_REPORTE);
    largo = largoReporte;
    portEXIT_CRITICAL(&mux);
    if (canal.offset < 0 || canal.offset >= largo) {
        return false;
    }
    bool apretado = (copia[canal.offset] >> canal.bit) & 1;
    return canal.invertido ? !apretado : apretado;
}

bool joystickEnReposo() {
    return fabs(joystickEje(mapa.avance)) < 0.05f && fabs(joystickEje(mapa.giro)) < 0.05f &&
           !joystickBoton(mapa.cuchilla);
}

bool joystickTomarAviso(char* destino, size_t capacidad) {
    if (!avisoPendiente) {
        return false;
    }
    strncpy(destino, aviso, capacidad - 1);
    destino[capacidad - 1] = 0;
    avisoPendiente = false;
    return true;
}
