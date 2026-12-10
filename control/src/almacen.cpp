#include "almacen.h"

#include <Preferences.h>

#include "config.h"

namespace {
Preferences prefs;
const char* ESPACIO = "cortadora";

void copiar(char* destino, size_t capacidad, const char* origen) {
    if (origen == nullptr) {
        destino[0] = 0;
        return;
    }
    strncpy(destino, origen, capacidad - 1);
    destino[capacidad - 1] = 0;
}

CanalJoystick canalVacio() {
    CanalJoystick canal = {};
    canal.offset = -1;
    canal.tamano = 1;
    canal.escala = 1;
    return canal;
}

void guardarCanal(const char* clave, const CanalJoystick& canal) {
    uint8_t crudo[16] = {};
    crudo[0] = canal.asignado;
    crudo[1] = canal.esBoton;
    crudo[2] = canal.invertido;
    crudo[3] = static_cast<uint8_t>(canal.offset);
    crudo[4] = canal.tamano;
    crudo[5] = canal.bit;
    memcpy(crudo + 6, &canal.centro, 4);
    memcpy(crudo + 10, &canal.escala, 4);
    prefs.putBytes(clave, crudo, sizeof(crudo));
}

CanalJoystick leerCanal(const char* clave) {
    CanalJoystick canal = canalVacio();
    uint8_t crudo[16] = {};
    if (prefs.getBytes(clave, crudo, sizeof(crudo)) != sizeof(crudo)) {
        return canal;
    }
    canal.asignado = crudo[0];
    canal.esBoton = crudo[1];
    canal.invertido = crudo[2];
    canal.offset = static_cast<int8_t>(crudo[3]);
    canal.tamano = crudo[4] == 2 ? 2 : 1;
    canal.bit = crudo[5];
    memcpy(&canal.centro, crudo + 6, 4);
    memcpy(&canal.escala, crudo + 10, 4);
    if (canal.escala == 0) {
        canal.escala = 1;
    }
    return canal;
}
}  // namespace

void almacenIniciar() {
    prefs.begin(ESPACIO, false);
}

DatosWifi almacenWifi() {
    DatosWifi datos = {};
    datos.modo = prefs.getUChar("wifiModo", 0) == 1 ? ModoWifi::Cliente : ModoWifi::Ap;
    copiar(datos.ssidAp, sizeof(datos.ssidAp), prefs.getString("ssidAp", WIFI_SSID_AP).c_str());
    copiar(datos.claveAp, sizeof(datos.claveAp), prefs.getString("claveAp", WIFI_CLAVE_AP).c_str());
    copiar(datos.ssidCliente, sizeof(datos.ssidCliente), prefs.getString("ssidSta", "").c_str());
    copiar(datos.claveCliente, sizeof(datos.claveCliente), prefs.getString("claveSta", "").c_str());
    return datos;
}

void almacenGuardarWifi(const DatosWifi& datos) {
    prefs.putUChar("wifiModo", datos.modo == ModoWifi::Cliente ? 1 : 0);
    prefs.putString("ssidAp", datos.ssidAp);
    prefs.putString("claveAp", datos.claveAp);
    prefs.putString("ssidSta", datos.ssidCliente);
    prefs.putString("claveSta", datos.claveCliente);
}

MapaJoystick almacenMapa() {
    MapaJoystick mapa = {};
    mapa.zonaMuerta = prefs.getUChar("zona", 12);
    mapa.usarEnProduccion = prefs.getBool("usarJoy", false);
    mapa.avance = leerCanal("av");
    mapa.giro = leerCanal("gi");
    mapa.cuchilla = leerCanal("cu");
    return mapa;
}

void almacenGuardarMapa(const MapaJoystick& mapa) {
    prefs.putUChar("zona", mapa.zonaMuerta);
    prefs.putBool("usarJoy", mapa.usarEnProduccion);
    guardarCanal("av", mapa.avance);
    guardarCanal("gi", mapa.giro);
    guardarCanal("cu", mapa.cuchilla);
}
