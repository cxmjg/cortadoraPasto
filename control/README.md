# Control

La ESP32-C3 Super Mini maneja la cuchilla con un A4988 y los dos motores amarillos con un L298N. La masa del ESP, del A4988 y del L298N es la misma.

## Conexión

```mermaid
flowchart LR
  BAT["Batería de la cuchilla"]
  ESP["ESP32-C3 Super Mini"]
  A4["A4988"]
  L2["L298N"]
  MP["Motor paso a paso"]
  MI["Motor izquierdo"]
  MD["Motor derecho"]
  GND["GND común"]

  BAT -->|"VMOT, con 100 µF junto al módulo"| A4
  ESP -->|"3V3 → VDD"| A4
  ESP -->|"GPIO6 → STEP"| A4
  ESP -->|"GPIO7 → DIR"| A4
  ESP -->|"GPIO10 → ENABLE"| A4
  ESP -->|"GPIO0 → ENA"| L2
  ESP -->|"GPIO1 → IN1"| L2
  ESP -->|"GPIO2 → IN2"| L2
  ESP -->|"GPIO3 → ENB"| L2
  ESP -->|"GPIO4 → IN3"| L2
  ESP -->|"GPIO5 → IN4"| L2
  A4 -->|"1A y 1B, una bobina"| MP
  A4 -->|"2A y 2B, la otra bobina"| MP
  L2 -->|"OUT1 y OUT2"| MI
  L2 -->|"OUT3 y OUT4"| MD
  ESP --- GND
  A4 --- GND
  L2 --- GND
  BAT --- GND
```

MS1, MS2 y MS3 del A4988 van a GND: así el motor queda en paso completo. ENABLE del A4988 se activa en bajo.

VDD del A4988 sale de los 3,3 V del ESP. Con 5 V en VDD, el pulso de STEP a 3,3 V puede no alcanzarle.

En el L298N, el puente de 5 V puede quedar puesto si el módulo se alimenta con 12 V. Las entradas del L298N aceptan los 3,3 V del ESP.

| Señal | ESP32-C3 | Destino |
| --- | --- | --- |
| ENA | GPIO0 | L298N, motor izquierdo |
| IN1 | GPIO1 | L298N, motor izquierdo |
| IN2 | GPIO2 | L298N, motor izquierdo |
| ENB | GPIO3 | L298N, motor derecho |
| IN3 | GPIO4 | L298N, motor derecho |
| IN4 | GPIO5 | L298N, motor derecho |
| STEP | GPIO6 | A4988 |
| DIR | GPIO7 | A4988 |
| ENABLE | GPIO10 | A4988, activo en bajo |
| 3V3 | 3V3 | VDD del A4988 |
| GND | GND | GND del A4988, del L298N y de la batería |

## Actualización

Con la placa en modo cliente y con Internet, una vez por día consulta el release más nuevo de [cxmjg/cortadoraPasto](https://github.com/cxmjg/cortadoraPasto). Si ese build no es el que está corriendo, la web muestra **Actualizar** y **Ahora no**. Actualizar baja `firmware.bin` y reinicia. Ahora no deja de ofrecer ese build hasta que haya otro.

Ese archivo se publica en un release `build-<sha>`. La primera carga de esta versión entra por USB. Las siguientes pueden entrar por la web.
