#include "wifi_cfg.h"

#include <WiFi.h>

#include "config.h"

namespace {
DatosWifi datos;

void copiar(char* destino, size_t capacidad, const char* origen) {
    strncpy(destino, origen, capacidad - 1);
    destino[capacidad - 1] = 0;
}
}  // namespace

void wifiIniciar() {
    datos = almacenWifi();
    WiFi.persistent(false);
    WiFi.setSleep(false);
    WiFi.setHostname("cortadora");
    char error[64];
    wifiAplicar(datos, error, sizeof(error));
}

bool wifiAplicar(const DatosWifi& pedido, char* error, size_t capacidad) {
    if (strlen(pedido.ssidAp) == 0 || strlen(pedido.claveAp) < 8) {
        strncpy(error, "El punto de acceso necesita nombre y clave de 8 caracteres.", capacidad - 1);
        error[capacidad - 1] = 0;
        return false;
    }
    datos = pedido;
    almacenGuardarWifi(datos);
    WiFi.disconnect(true, false);
    WiFi.softAPdisconnect(true);
    delay(50);
    if (datos.modo == ModoWifi::Ap) {
        WiFi.mode(WIFI_AP);
    } else {
        // El punto de acceso queda encendido. Si el router no responde, la web sigue ahí.
        WiFi.mode(WIFI_AP_STA);
        WiFi.begin(datos.ssidCliente, datos.claveCliente);
    }
    WiFi.softAP(datos.ssidAp, datos.claveAp);
    error[0] = 0;
    return true;
}

DatosWifi wifiDatos() { return datos; }

bool wifiClienteConectado() {
    return WiFi.status() == WL_CONNECTED;
}

String wifiIp() {
    if (wifiClienteConectado()) {
        return WiFi.localIP().toString();
    }
    return WiFi.softAPIP().toString();
}

int wifiRssi() {
    return wifiClienteConectado() ? WiFi.RSSI() : 0;
}
