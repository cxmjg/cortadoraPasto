#pragma once

#include <Arduino.h>

enum class ModoWifi { Ap, Cliente };

struct DatosWifi {
    ModoWifi modo;
    char ssidAp[33];
    char claveAp[65];
    char ssidCliente[33];
    char claveCliente[65];
};

struct CanalJoystick {
    bool asignado;
    bool esBoton;
    bool invertido;
    int8_t offset;
    uint8_t tamano;
    uint8_t bit;
    int32_t centro;
    int32_t escala;
};

struct MapaJoystick {
    uint8_t zonaMuerta;
    bool usarEnProduccion;
    CanalJoystick avance;
    CanalJoystick giro;
    CanalJoystick cuchilla;
};

void almacenIniciar();
DatosWifi almacenWifi();
void almacenGuardarWifi(const DatosWifi& datos);
MapaJoystick almacenMapa();
void almacenGuardarMapa(const MapaJoystick& mapa);
