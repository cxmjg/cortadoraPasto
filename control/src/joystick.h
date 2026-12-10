#pragma once

#include "almacen.h"

struct JoyDispositivo {
    char nombre[32];
    char direccion[18];
    uint8_t tipo;
    bool hid;
    int rssi;
};

void joystickIniciar();
void joystickActualizar();
void joystickBuscar();
void joystickConectar(const char* direccion);
void joystickDesconectar();
void joystickAprender(const char* funcion);
void joystickGuardar(const MapaJoystick& mapa);

bool joystickBuscando();
bool joystickConectado();
const char* joystickNombre();
int joystickCantidad();
const JoyDispositivo* joystickDispositivo(int indice);
MapaJoystick joystickMapa();
bool joystickControlando();
float joystickEje(const CanalJoystick& canal);
bool joystickBoton(const CanalJoystick& canal);
bool joystickEnReposo();
uint32_t joystickUltimoReporte();
bool joystickTomarAviso(char* destino, size_t capacidad);
