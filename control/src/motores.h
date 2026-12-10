#pragma once

#include <Arduino.h>

void motoresIniciar();
void motoresActualizar();
void motoresCortar();
void motoresPedirCorte();

void motorDcFijar(bool derecho, bool habilitado, int velocidad, int aceleracion);
void motorPasoFijar(bool habilitado, int velocidad, int aceleracion);

bool motorDcHabilitado(bool derecho);
int motorDcVelocidad(bool derecho);
int motorDcAceleracion(bool derecho);
bool motorPasoHabilitado();
int motorPasoVelocidad();
int motorPasoAceleracion();
