#include <Arduino.h>

#include "config.h"
#include "actualizacion.h"
#include "almacen.h"
#include "joystick.h"
#include "motores.h"
#include "robot.h"
#include "web.h"
#include "wifi_cfg.h"

void setup() {
    Serial.begin(115200);
    delay(200);
    almacenIniciar();
    motoresIniciar();
    wifiIniciar();
    joystickIniciar();
    webIniciar();
    actualizacionIniciar();
    Serial.print("Web en http://");
    Serial.println(wifiIp());
}

void loop() {
    webLoop();
    if (actualizacionOcupada()) {
        motoresCortar();
    } else {
        joystickActualizar();
        if (webEnPausa()) {
            motoresCortar();
            if (!joystickControlando() || joystickEnReposo()) {
                webSoltarPausa();
            }
        } else if (webModo() == ModoControl::Produccion && joystickControlando()) {
            MapaJoystick mapa = joystickMapa();
            robotFijar(static_cast<int>(joystickEje(mapa.avance) * 100),
                       static_cast<int>(joystickEje(mapa.giro) * 100), robotAceleracion(),
                       joystickBoton(mapa.cuchilla), robotVelocidadCuchilla());
            webTocar();
        } else if (millis() - webUltimaOrden() > TIEMPO_SIN_ORDEN_MS) {
            motoresCortar();
        }
    }

    motoresActualizar();
}
