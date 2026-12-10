#pragma once

#include <Arduino.h>

enum class ModoControl { Debug, Produccion };

void webIniciar();
void webLoop();
ModoControl webModo();
uint32_t webUltimaOrden();
void webTocar();
bool webEnPausa();
void webSoltarPausa();
