#include "robot.h"

#include "motores.h"

namespace {
int velocidad = 0;
int giro = 0;
int aceleracion = 80;
bool cuchilla = false;
int velocidadCuchilla = 600;

int limitar(int valor, int minimo, int maximo) {
    if (valor < minimo) return minimo;
    if (valor > maximo) return maximo;
    return valor;
}
}  // namespace

void robotFijar(int vel, int gir, int acel, bool hoja, int velHoja) {
    velocidad = limitar(vel, -100, 100);
    giro = limitar(gir, -100, 100);
    aceleracion = limitar(acel, 1, 500);
    cuchilla = hoja;
    velocidadCuchilla = limitar(velHoja, 0, 2500);

    int izquierdo = limitar(velocidad + giro, -100, 100);
    int derecho = limitar(velocidad - giro, -100, 100);
    bool mover = izquierdo != 0 || derecho != 0;
    motorDcFijar(false, mover, izquierdo, aceleracion);
    motorDcFijar(true, mover, derecho, aceleracion);
    motorPasoFijar(cuchilla, cuchilla ? velocidadCuchilla : 0, 2000);
}

int robotVelocidad() { return velocidad; }
int robotGiro() { return giro; }
int robotAceleracion() { return aceleracion; }
bool robotCuchilla() { return cuchilla; }
int robotVelocidadCuchilla() { return velocidadCuchilla; }
