#include "motores.h"

#include <AccelStepper.h>

#include "config.h"

namespace {
struct CanalDc {
    int pinPwm;
    int canalPwm;
    int pinA;
    int pinB;
    bool habilitado;
    int objetivo;
    int aceleracion;
    float actual;
    uint32_t ultimo;
};

CanalDc izquierdo = {PIN_ENA, 0, PIN_IN1, PIN_IN2, false, 0, 80, 0, 0};
CanalDc derecho = {PIN_ENB, 1, PIN_IN3, PIN_IN4, false, 0, 80, 0, 0};

AccelStepper paso(AccelStepper::DRIVER, PIN_STEP, PIN_DIR);
bool pasoHabilitado = false;
int pasoObjetivo = 0;
int pasoAceleracion = 1500;

volatile bool pedidoCorte = false;

int limitar(int valor, int minimo, int maximo) {
    if (valor < minimo) return minimo;
    if (valor > maximo) return maximo;
    return valor;
}

void aplicarDc(CanalDc& canal) {
    int magnitud = static_cast<int>(fabs(canal.actual));
    if (magnitud < 1) {
        digitalWrite(canal.pinA, LOW);
        digitalWrite(canal.pinB, LOW);
        ledcWrite(canal.canalPwm, 0);
        return;
    }
    digitalWrite(canal.pinA, canal.actual > 0 ? HIGH : LOW);
    digitalWrite(canal.pinB, canal.actual > 0 ? LOW : HIGH);
    ledcWrite(canal.canalPwm, limitar(magnitud * 255 / 100, 0, 255));
}

void actualizarDc(CanalDc& canal, uint32_t ahora) {
    float dt = (ahora - canal.ultimo) / 1000.0f;
    canal.ultimo = ahora;
    if (dt < 0 || dt > 0.2f) {
        dt = 0.02f;
    }
    float meta = canal.habilitado ? canal.objetivo : 0;
    float paso = canal.aceleracion * dt;
    if (paso < 0.2f) {
        paso = 0.2f;
    }
    if (canal.actual < meta) {
        canal.actual = min(meta, canal.actual + paso);
    } else if (canal.actual > meta) {
        canal.actual = max(meta, canal.actual - paso);
    }
    aplicarDc(canal);
}

void extenderRecorrido() {
    if (labs(paso.currentPosition()) > 2000000) {
        long distancia = paso.distanceToGo();
        paso.setCurrentPosition(0);
        paso.moveTo(distancia);
    }
    if (pasoObjetivo > 0 && paso.distanceToGo() < 20000) {
        paso.moveTo(paso.currentPosition() + 1000000);
    } else if (pasoObjetivo < 0 && paso.distanceToGo() > -20000) {
        paso.moveTo(paso.currentPosition() - 1000000);
    }
}

void cortarAhora() {
    izquierdo.habilitado = false;
    derecho.habilitado = false;
    izquierdo.objetivo = 0;
    derecho.objetivo = 0;
    izquierdo.actual = 0;
    derecho.actual = 0;
    aplicarDc(izquierdo);
    aplicarDc(derecho);
    pasoHabilitado = false;
    pasoObjetivo = 0;
    paso.setSpeed(0);
    paso.disableOutputs();
}
}  // namespace

void motoresIniciar() {
    pinMode(izquierdo.pinA, OUTPUT);
    pinMode(izquierdo.pinB, OUTPUT);
    pinMode(derecho.pinA, OUTPUT);
    pinMode(derecho.pinB, OUTPUT);
    ledcSetup(izquierdo.canalPwm, PWM_FRECUENCIA, PWM_RESOLUCION);
    ledcAttachPin(izquierdo.pinPwm, izquierdo.canalPwm);
    ledcSetup(derecho.canalPwm, PWM_FRECUENCIA, PWM_RESOLUCION);
    ledcAttachPin(derecho.pinPwm, derecho.canalPwm);
    uint32_t ahora = millis();
    izquierdo.ultimo = ahora;
    derecho.ultimo = ahora;
    aplicarDc(izquierdo);
    aplicarDc(derecho);

    paso.setEnablePin(PIN_ENABLE_PASO);
    paso.setPinsInverted(false, false, true);
    paso.setMinPulseWidth(20);
    paso.setMaxSpeed(PASOS_MAX);
    paso.setAcceleration(pasoAceleracion);
    paso.disableOutputs();
}

void motoresActualizar() {
    if (pedidoCorte) {
        pedidoCorte = false;
        cortarAhora();
    }
    uint32_t ahora = millis();
    actualizarDc(izquierdo, ahora);
    actualizarDc(derecho, ahora);

    if (!pasoHabilitado || pasoObjetivo == 0) {
        paso.setSpeed(0);
        paso.disableOutputs();
        return;
    }
    paso.enableOutputs();
    paso.setMaxSpeed(abs(pasoObjetivo));
    paso.setAcceleration(pasoAceleracion);
    extenderRecorrido();
    paso.run();
}

void motoresCortar() {
    cortarAhora();
}

void motoresPedirCorte() {
    pedidoCorte = true;
}

void motorDcFijar(bool esDerecho, bool habilitado, int velocidad, int aceleracion) {
    CanalDc& canal = esDerecho ? derecho : izquierdo;
    canal.habilitado = habilitado;
    canal.objetivo = limitar(velocidad, -100, 100);
    canal.aceleracion = limitar(aceleracion, 1, ACEL_DC_MAX);
}

void motorPasoFijar(bool habilitado, int velocidad, int aceleracion) {
    bool giraba = pasoHabilitado && pasoObjetivo != 0;
    pasoHabilitado = habilitado;
    pasoObjetivo = limitar(velocidad, -PASOS_MAX, PASOS_MAX);
    pasoAceleracion = limitar(aceleracion, 50, ACEL_PASO_MAX);
    if (giraba && (!pasoHabilitado || pasoObjetivo == 0)) {
        paso.stop();
    }
}

bool motorDcHabilitado(bool esDerecho) {
    return (esDerecho ? derecho : izquierdo).habilitado;
}

int motorDcVelocidad(bool esDerecho) {
    return (esDerecho ? derecho : izquierdo).objetivo;
}

int motorDcAceleracion(bool esDerecho) {
    return (esDerecho ? derecho : izquierdo).aceleracion;
}

bool motorPasoHabilitado() {
    return pasoHabilitado;
}

int motorPasoVelocidad() {
    return pasoObjetivo;
}

int motorPasoAceleracion() {
    return pasoAceleracion;
}
