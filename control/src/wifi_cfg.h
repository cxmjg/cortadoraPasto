#pragma once

#include "almacen.h"

void wifiIniciar();
bool wifiAplicar(const DatosWifi& datos, char* error, size_t capacidad);
DatosWifi wifiDatos();
bool wifiClienteConectado();
String wifiIp();
int wifiRssi();
