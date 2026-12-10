#include "actualizacion.h"

#include <HTTPClient.h>
#include <HTTPUpdate.h>
#include <Preferences.h>
#include <WiFiClientSecure.h>
#include <freertos/FreeRTOS.h>
#include <freertos/task.h>
#include <time.h>

#include <ArduinoJson.h>

#include "config.h"
#include "motores.h"
#include "wifi_cfg.h"

namespace {
enum class Trabajo : uint8_t { Ninguno, Consultar, Instalar };

Preferences prefs;
char oferta[48] = "";
char ofertaVisible[48] = "";
char descartada[48] = "";
bool instalarPendiente = false;
bool consulteSinReloj = false;
bool avisoPendiente = false;
char avisoTexto[96] = "";
uint32_t proximoIntento = 0;
TaskHandle_t tarea = nullptr;
volatile bool ocupado = false;
volatile bool termino = false;
volatile bool cambio = false;
Trabajo trabajo = Trabajo::Ninguno;
portMUX_TYPE mux = portMUX_INITIALIZER_UNLOCKED;

void copiar(char* destino, size_t capacidad, const char* origen) {
    if (origen == nullptr) {
        destino[0] = 0;
        return;
    }
    strncpy(destino, origen, capacidad - 1);
    destino[capacidad - 1] = 0;
}

bool shaValido(const char* sha) {
    size_t largo = strlen(sha);
    if (largo < 7 || largo > 40) {
        return false;
    }
    for (size_t i = 0; i < largo; ++i) {
        char c = sha[i];
        bool hex = (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F');
        if (!hex) {
            return false;
        }
    }
    return true;
}

bool motoresEnMarcha() {
    return motorPasoHabilitado() || motorDcHabilitado(false) || motorDcHabilitado(true);
}

void guardarOferta(const char* sha) {
    portENTER_CRITICAL(&mux);
    copiar(oferta, sizeof(oferta), sha);
    portEXIT_CRITICAL(&mux);
    prefs.putString("pendTag", sha);
}

void limpiarOferta() {
    portENTER_CRITICAL(&mux);
    oferta[0] = 0;
    portEXIT_CRITICAL(&mux);
    prefs.putString("pendTag", "");
}

void avisar(const char* texto) {
    copiar(avisoTexto, sizeof(avisoTexto), texto);
    avisoPendiente = true;
}

bool hayAsset(JsonDocument& doc) {
    JsonArray assets = doc["assets"].as<JsonArray>();
    for (JsonObject asset : assets) {
        if (strcmp(asset["name"] | "", "firmware.bin") == 0) {
            return true;
        }
    }
    return false;
}

bool consultar() {
    WiFiClientSecure cliente;
    cliente.setInsecure();
    HTTPClient http;
    String url = String("https://api.github.com/repos/") + REPO_GITHUB + "/releases/latest";
    if (!http.begin(cliente, url)) {
        return false;
    }
    http.setTimeout(12000);
    http.setFollowRedirects(HTTPC_STRICT_FOLLOW_REDIRECTS);
    http.addHeader("User-Agent", "cortadora");
    http.addHeader("Accept", "application/vnd.github+json");
    int codigo = http.GET();
    if (codigo == 404) {
        http.end();
        limpiarOferta();
        return true;
    }
    if (codigo != 200) {
        http.end();
        return false;
    }
    String cuerpo = http.getString();
    http.end();

    JsonDocument filtro;
    filtro["tag_name"] = true;
    filtro["assets"][0]["name"] = true;
    JsonDocument doc;
    if (deserializeJson(doc, cuerpo, DeserializationOption::Filter(filtro))) {
        return false;
    }
    const char* tag = doc["tag_name"] | "";
    if (strncmp(tag, "build-", 6) != 0 || !shaValido(tag + 6) || !hayAsset(doc)) {
        limpiarOferta();
        return true;
    }
    const char* sha = tag + 6;
    if (strcmp(sha, FW_VERSION) == 0 || strcmp(sha, descartada) == 0) {
        limpiarOferta();
        return true;
    }
    guardarOferta(sha);
    return true;
}

void instalar() {
    char sha[48];
    portENTER_CRITICAL(&mux);
    copiar(sha, sizeof(sha), oferta);
    portEXIT_CRITICAL(&mux);
    if (!shaValido(sha) || !wifiClienteConectado()) {
        avisar("No hay red para bajar la actualización.");
        return;
    }
    motoresCortar();
    WiFiClientSecure cliente;
    cliente.setInsecure();
    String url = String("https://github.com/") + REPO_GITHUB + "/releases/download/build-" + sha + "/firmware.bin";
    httpUpdate.rebootOnUpdate(false);
    httpUpdate.setFollowRedirects(HTTPC_FORCE_FOLLOW_REDIRECTS);
    t_httpUpdate_return resultado = httpUpdate.update(cliente, url);
    if (resultado == HTTP_UPDATE_OK) {
        ESP.restart();
        return;
    }
    avisar("No se pudo instalar la actualización.");
}

void trabajador(void*) {
    for (;;) {
        ulTaskNotifyTake(pdTRUE, portMAX_DELAY);
        char previa[48];
        portENTER_CRITICAL(&mux);
        copiar(previa, sizeof(previa), oferta);
        portEXIT_CRITICAL(&mux);
        if (trabajo == Trabajo::Instalar) {
            instalar();
        } else if (consultar()) {
            time_t ahora = time(nullptr);
            if (ahora > 1700000000) {
                prefs.putUInt("revAt", static_cast<uint32_t>(ahora));
            } else {
                consulteSinReloj = true;
            }
        }
        portENTER_CRITICAL(&mux);
        cambio = strcmp(previa, oferta) != 0;
        portEXIT_CRITICAL(&mux);
        trabajo = Trabajo::Ninguno;
        termino = true;
        ocupado = false;
    }
}

void encargar(Trabajo pedido) {
    if (tarea == nullptr || ocupado) {
        return;
    }
    trabajo = pedido;
    ocupado = true;
    xTaskNotifyGive(tarea);
}
}  // namespace

void actualizacionIniciar() {
    prefs.begin("cortadora", false);
    copiar(oferta, sizeof(oferta), prefs.getString("pendTag", "").c_str());
    copiar(descartada, sizeof(descartada), prefs.getString("descTag", "").c_str());
    if (!shaValido(oferta) || strcmp(oferta, FW_VERSION) == 0 || strcmp(oferta, descartada) == 0) {
        oferta[0] = 0;
    }
    configTime(0, 0, "pool.ntp.org", "time.nist.gov");
    if (xTaskCreate(trabajador, "actualizacion", 20480, nullptr, 1, &tarea) != pdPASS) {
        tarea = nullptr;
        Serial.println("Sin memoria para revisar actualizaciones.");
    }
}

bool actualizacionLoop() {
    if (termino) {
        termino = false;
        return cambio;
    }
    if (ocupado || tarea == nullptr) {
        return false;
    }
    if (instalarPendiente) {
        instalarPendiente = false;
        encargar(Trabajo::Instalar);
        return false;
    }
    if (millis() < proximoIntento) {
        return false;
    }
    if (!wifiClienteConectado() || motoresEnMarcha()) {
        proximoIntento = millis() + 5000;
        return false;
    }

    time_t ahora = time(nullptr);
    bool reloj = ahora > 1700000000;
    if (!reloj && millis() < 45000) {
        proximoIntento = millis() + 15000;
        return false;
    }
    if (reloj) {
        uint32_t ultima = prefs.getUInt("revAt", 0);
        if (ultima != 0 && static_cast<uint32_t>(ahora) - ultima < REVISION_CADA_S) {
            proximoIntento = millis() + 60000;
            return false;
        }
    } else if (consulteSinReloj) {
        proximoIntento = millis() + 60000;
        return false;
    }

    proximoIntento = millis() + REVISION_REINTENTO_S * 1000UL;
    encargar(Trabajo::Consultar);
    return false;
}

bool actualizacionOcupada() { return ocupado || instalarPendiente; }

const char* actualizacionVersion() { return FW_VERSION; }

const char* actualizacionOferta() {
    portENTER_CRITICAL(&mux);
    copiar(ofertaVisible, sizeof(ofertaVisible), oferta);
    portEXIT_CRITICAL(&mux);
    return ofertaVisible;
}

void actualizacionPosponer() {
    if (oferta[0] == 0) {
        return;
    }
    copiar(descartada, sizeof(descartada), oferta);
    prefs.putString("descTag", descartada);
    limpiarOferta();
}

void actualizacionPedirInstalacion() { instalarPendiente = true; }

bool actualizacionTomarAviso(char* destino, size_t capacidad) {
    if (!avisoPendiente) {
        return false;
    }
    avisoPendiente = false;
    copiar(destino, capacidad, avisoTexto);
    return true;
}
