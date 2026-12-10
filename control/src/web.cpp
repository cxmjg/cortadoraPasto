#include "web.h"

#include <ArduinoJson.h>
#include <WebServer.h>
#include <WebSocketsServer.h>
#include <WiFi.h>

#include "actualizacion.h"
#include "config.h"
#include "joystick.h"
#include "motores.h"
#include "robot.h"
#include "wifi_cfg.h"

extern const char index_html_start[] asm("_binary_data_index_html_start");
extern const char index_html_end[] asm("_binary_data_index_html_end");

namespace {
WebServer servidor(80);
WebSocketsServer socket(81);
ModoControl modo = ModoControl::Debug;
uint32_t ultimaOrden = 0;
bool pausa = false;
uint32_t ultimoEstado = 0;
bool conectarPendiente = false;
bool forzarEstado = false;
bool avisoPendiente = false;
char avisoTexto[96] = "";
char direccionPendiente[18] = "";

void copiarTexto(char* destino, size_t capacidad, const char* origen) {
    if (origen == nullptr) {
        destino[0] = 0;
        return;
    }
    strncpy(destino, origen, capacidad - 1);
    destino[capacidad - 1] = 0;
}

void canalJson(JsonObject objeto, const CanalJoystick& canal) {
    objeto["asignado"] = canal.asignado;
    objeto["esBoton"] = canal.esBoton;
    objeto["invertido"] = canal.invertido;
    objeto["offset"] = canal.offset;
    objeto["tamano"] = canal.tamano;
    objeto["bit"] = canal.bit;
}

String armarEstado() {
    JsonDocument doc;
    doc["tipo"] = "estado";
    doc["modo"] = modo == ModoControl::Debug ? "debug" : "produccion";
    doc["pausa"] = pausa;

    JsonObject cuchilla = doc["motores"]["cuchilla"].to<JsonObject>();
    cuchilla["habilitado"] = motorPasoHabilitado();
    cuchilla["velocidad"] = motorPasoVelocidad();
    cuchilla["aceleracion"] = motorPasoAceleracion();
    JsonObject izq = doc["motores"]["izq"].to<JsonObject>();
    izq["habilitado"] = motorDcHabilitado(false);
    izq["velocidad"] = motorDcVelocidad(false);
    izq["aceleracion"] = motorDcAceleracion(false);
    JsonObject der = doc["motores"]["der"].to<JsonObject>();
    der["habilitado"] = motorDcHabilitado(true);
    der["velocidad"] = motorDcVelocidad(true);
    der["aceleracion"] = motorDcAceleracion(true);

    JsonObject robot = doc["robot"].to<JsonObject>();
    robot["velocidad"] = robotVelocidad();
    robot["giro"] = robotGiro();
    robot["aceleracion"] = robotAceleracion();
    robot["cuchilla"] = robotCuchilla();
    robot["velCuchilla"] = robotVelocidadCuchilla();

    DatosWifi red = wifiDatos();
    JsonObject wifi = doc["wifi"].to<JsonObject>();
    wifi["modo"] = red.modo == ModoWifi::Cliente ? "cliente" : "ap";
    wifi["ssidAp"] = red.ssidAp;
    wifi["ssidCliente"] = red.ssidCliente;
    wifi["ip"] = wifiIp();
    wifi["conectado"] = wifiClienteConectado();
    wifi["rssi"] = wifiRssi();

    MapaJoystick mapa = joystickMapa();
    JsonObject joy = doc["joy"].to<JsonObject>();
    joy["conectado"] = joystickConectado();
    joy["nombre"] = joystickNombre();
    joy["buscando"] = joystickBuscando();
    joy["usar"] = mapa.usarEnProduccion;
    joy["zona"] = mapa.zonaMuerta;
    joy["avanceAhora"] = joystickEje(mapa.avance);
    joy["giroAhora"] = joystickEje(mapa.giro);
    joy["cuchillaAhora"] = joystickBoton(mapa.cuchilla);
    canalJson(joy["avance"].to<JsonObject>(), mapa.avance);
    canalJson(joy["giro"].to<JsonObject>(), mapa.giro);
    canalJson(joy["cuchilla"].to<JsonObject>(), mapa.cuchilla);
    JsonObject firmware = doc["firmware"].to<JsonObject>();
    firmware["version"] = actualizacionVersion();
    firmware["oferta"] = actualizacionOferta();

    JsonArray dispositivos = joy["dispositivos"].to<JsonArray>();
    for (int i = 0; i < joystickCantidad(); ++i) {
        const JoyDispositivo* item = joystickDispositivo(i);
        JsonObject fila = dispositivos.add<JsonObject>();
        fila["nombre"] = item->nombre;
        fila["direccion"] = item->direccion;
        fila["hid"] = item->hid;
        fila["rssi"] = item->rssi;
    }

    String salida;
    serializeJson(doc, salida);
    return salida;
}

void difundir(String mensaje) {
    socket.broadcastTXT(mensaje);
}

void difundirEstado() {
    difundir(armarEstado());
    ultimoEstado = millis();
}

void avisar(const char* texto) {
    strncpy(avisoTexto, texto, sizeof(avisoTexto) - 1);
    avisoTexto[sizeof(avisoTexto) - 1] = 0;
    avisoPendiente = true;
}

int sentidoDe(JsonVariant objeto) {
    int sentido = objeto["sentido"] | 1;
    return sentido < 0 ? -1 : 1;
}

void aplicarDebug(JsonVariant doc) {
    JsonVariant cuchilla = doc["cuchilla"];
    motorPasoFijar(cuchilla["habilitado"] | false,
                   (cuchilla["velocidad"] | 0) * sentidoDe(cuchilla),
                   cuchilla["aceleracion"] | 1500);
    JsonVariant izq = doc["izq"];
    motorDcFijar(false, izq["habilitado"] | false, (izq["velocidad"] | 0) * sentidoDe(izq),
                 izq["aceleracion"] | 80);
    JsonVariant der = doc["der"];
    motorDcFijar(true, der["habilitado"] | false, (der["velocidad"] | 0) * sentidoDe(der),
                 der["aceleracion"] | 80);
}

void aplicarProduccion(JsonVariant doc) {
    robotFijar(doc["velocidad"] | 0, doc["giro"] | 0, doc["aceleracion"] | 80, doc["cuchilla"] | false,
               doc["velCuchilla"] | 600);
}

void aplicarWifi(JsonVariant doc) {
    DatosWifi datos = wifiDatos();
    datos.modo = strcmp(doc["modo"] | "ap", "cliente") == 0 ? ModoWifi::Cliente : ModoWifi::Ap;
    copiarTexto(datos.ssidAp, sizeof(datos.ssidAp), doc["ssidAp"] | datos.ssidAp);
    if (doc["claveAp"].is<const char*>() && strlen(doc["claveAp"] | "") > 0) {
        copiarTexto(datos.claveAp, sizeof(datos.claveAp), doc["claveAp"]);
    }
        copiarTexto(datos.ssidCliente, sizeof(datos.ssidCliente), doc["ssidCliente"] | datos.ssidCliente);
    if (doc["claveCliente"].is<const char*>() && strlen(doc["claveCliente"] | "") > 0) {
        copiarTexto(datos.claveCliente, sizeof(datos.claveCliente), doc["claveCliente"]);
    }
    char error[80];
    if (!wifiAplicar(datos, error, sizeof(error))) {
        avisar(error);
        forzarEstado = true;
        return;
    }
    avisar(datos.modo == ModoWifi::Cliente ? "Buscando la red. El punto de acceso sigue activo."
                                           : "Punto de acceso actualizado.");
    forzarEstado = true;
}

void aplicarJoystick(JsonVariant doc) {
    const char* accion = doc["accion"] | "";
    if (strcmp(accion, "buscar") == 0) {
        joystickBuscar();
    } else if (strcmp(accion, "conectar") == 0) {
        copiarTexto(direccionPendiente, sizeof(direccionPendiente), doc["direccion"] | "");
        conectarPendiente = true;
    } else if (strcmp(accion, "desconectar") == 0) {
        joystickDesconectar();
    } else if (strcmp(accion, "aprender") == 0) {
        joystickAprender(doc["funcion"] | "");
    } else if (strcmp(accion, "guardar") == 0) {
        MapaJoystick mapa = joystickMapa();
        mapa.usarEnProduccion = doc["usar"] | false;
        mapa.zonaMuerta = doc["zona"] | mapa.zonaMuerta;
        mapa.avance.invertido = doc["invAvance"] | false;
        mapa.giro.invertido = doc["invGiro"] | false;
        mapa.cuchilla.invertido = doc["invCuchilla"] | false;
        joystickGuardar(mapa);
    }
}

void alMensaje(uint8_t, WStype_t tipo, uint8_t* carga, size_t largo) {
    if (tipo == WStype_CONNECTED) {
        forzarEstado = true;
        return;
    }
    if (tipo != WStype_TEXT || carga == nullptr) {
        return;
    }
    JsonDocument doc;
    if (deserializeJson(doc, carga, largo)) {
        return;
    }
    const char* clase = doc["tipo"] | "";
    if (strcmp(clase, "latido") == 0) {
        ultimaOrden = millis();
        return;
    }
    if (strcmp(clase, "modo") == 0) {
        modo = strcmp(doc["modo"] | "debug", "produccion") == 0 ? ModoControl::Produccion : ModoControl::Debug;
        motoresCortar();
        robotFijar(0, 0, robotAceleracion(), false, robotVelocidadCuchilla());
        ultimaOrden = millis();
        forzarEstado = true;
        return;
    }
    if (strcmp(clase, "parar") == 0) {
        pausa = true;
        motoresCortar();
        robotFijar(0, 0, robotAceleracion(), false, 0);
        ultimaOrden = millis();
        forzarEstado = true;
        return;
    }
    if (strcmp(clase, "debug") == 0 && modo == ModoControl::Debug) {
        pausa = false;
        aplicarDebug(doc);
        ultimaOrden = millis();
        return;
    }
    if (strcmp(clase, "produccion") == 0 && modo == ModoControl::Produccion) {
        pausa = false;
        aplicarProduccion(doc);
        ultimaOrden = millis();
        return;
    }
    if (strcmp(clase, "wifi") == 0) {
        aplicarWifi(doc);
        return;
    }
    if (strcmp(clase, "joy") == 0) {
        aplicarJoystick(doc);
        return;
    }
    if (strcmp(clase, "firmware") == 0) {
        const char* accion = doc["accion"] | "";
        if (strcmp(accion, "instalar") == 0) {
            motoresCortar();
            actualizacionPedirInstalacion();
            avisar("Bajando la actualización. La placa se reinicia sola.");
        } else if (strcmp(accion, "posponer") == 0) {
            actualizacionPosponer();
            avisar("Queda para el próximo build.");
        }
        forzarEstado = true;
    }
}

void alSocket(uint8_t numero, WStype_t tipo, uint8_t* carga, size_t largo) {
    alMensaje(numero, tipo, carga, largo);
}
}  // namespace

void webIniciar() {
    servidor.on("/", []() {
        servidor.send(200, "text/html", String(index_html_start, index_html_end - index_html_start));
    });
    servidor.on("/favicon.ico", []() { servidor.send(204); });
    servidor.begin();
    socket.begin();
    socket.onEvent(alSocket);
    ultimaOrden = millis();
}

void webLoop() {
    servidor.handleClient();
    socket.loop();
    if (conectarPendiente) {
        conectarPendiente = false;
        joystickConectar(direccionPendiente);
        difundirEstado();
    }
    char texto[96];
    if (joystickTomarAviso(texto, sizeof(texto))) {
        avisar(texto);
    }
    if (actualizacionTomarAviso(texto, sizeof(texto))) {
        avisar(texto);
        forzarEstado = true;
    }
    if (avisoPendiente) {
        JsonDocument doc;
        doc["tipo"] = "aviso";
        doc["texto"] = avisoTexto;
        String salida;
        serializeJson(doc, salida);
        difundir(salida);
        avisoPendiente = false;
    }
    if (actualizacionLoop()) {
        forzarEstado = true;
    }
    if (forzarEstado || millis() - ultimoEstado > 700) {
        forzarEstado = false;
        difundirEstado();
    }
}

ModoControl webModo() { return modo; }
uint32_t webUltimaOrden() { return ultimaOrden; }
void webTocar() { ultimaOrden = millis(); }
bool webEnPausa() { return pausa; }
void webSoltarPausa() { pausa = false; }
