#pragma once

// Conexiones de la ESP32-C3 Super Mini.
// La masa del ESP, del A4988 y del L298N tiene que ser la misma.
//
// A4988 (cuchilla, motor paso a paso de 4 cables):
//   3V3 del ESP -> VDD del A4988. No uses 5 V: el STEP a 3,3 V puede no alcanzarle.
//   GPIO6  -> STEP
//   GPIO7  -> DIR
//   GPIO10 -> ENABLE (el módulo lo toma en bajo)
//   VMOT   -> batería de la cuchilla, con un capacitor de 100 uF junto al módulo
//   1A 1B  -> una bobina. 2A 2B -> la otra.
//   MS1 MS2 MS3 a GND dejan el paso completo. Para micropaso, unilos a 5 V o a 3V3.
//
// L298N (dos motores amarillos):
//   GPIO0 -> ENA    GPIO1 -> IN1    GPIO2 -> IN2     motor izquierdo
//   GPIO3 -> ENB    GPIO4 -> IN3    GPIO5 -> IN4     motor derecho
//   El jumper de 5 V del módulo puede quedar puesto si lo alimentás con 12 V.
//   Los pines del ESP a 3,3 V le alcanzan a las entradas del L298N.

static const int PIN_ENA = 0;
static const int PIN_IN1 = 1;
static const int PIN_IN2 = 2;
static const int PIN_ENB = 3;
static const int PIN_IN3 = 4;
static const int PIN_IN4 = 5;
static const int PIN_STEP = 6;
static const int PIN_DIR = 7;
static const int PIN_ENABLE_PASO = 10;

static const int PWM_FRECUENCIA = 1000;
static const int PWM_RESOLUCION = 8;

static const char* const WIFI_SSID_AP = "Cortadora";
static const char* const WIFI_CLAVE_AP = "cortadora123";

static const uint32_t TIEMPO_SIN_ORDEN_MS = 900;
static const uint32_t TIEMPO_APRENDER_MS = 2500;

static const int PASOS_MAX = 2500;
static const int ACEL_PASO_MAX = 12000;
static const int ACEL_DC_MAX = 500;

// La versión la inyecta version.py. En GitHub Actions es el SHA del commit.
#ifndef FW_VERSION
#define FW_VERSION "dev"
#endif

// Releases públicos: tag build-<sha> con el archivo firmware.bin.
static const char* const REPO_GITHUB = "cxmjg/cortadoraPasto";
static const uint32_t REVISION_CADA_S = 24UL * 60UL * 60UL;
static const uint32_t REVISION_REINTENTO_S = 60UL * 60UL;
