#pragma once

#include <Arduino.h>

void actualizacionIniciar();
bool actualizacionLoop();
bool actualizacionOcupada();
const char* actualizacionVersion();
const char* actualizacionOferta();
void actualizacionPosponer();
void actualizacionPedirInstalacion();
bool actualizacionTomarAviso(char* destino, size_t capacidad);
