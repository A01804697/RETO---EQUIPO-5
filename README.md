# Wearable IoT para monitoreo de salud · Equipo 5

**TC1004B Gpo 503 · Implementación de Internet de las Cosas · Tec de Monterrey, Campus Estado de México**

**Integrantes:**
- Rafael Cano Pérez — A01804697
- Jordan Adrián Bustamante Luna — A01805057

**Profesores:** David Higuera Rosales, Roberto Martínez Román y Armando Rafael San Vicente Cisneros

---

## 1. Definición del proyecto

Queremos un dispositivo de monitoreo médico portátil y de bajo costo. Está pensado para adultos mayores y personas vulnerables que viven solas o pasan mucho tiempo sin supervisión.

La idea es que nadie tenga que intervenir: el paciente solo se pone el wearable. El dispositivo toma lecturas todo el tiempo, las guarda en una base de datos y avisa a sus familiares por Telegram si detecta algo raro.

## 2. Ubicación del dispositivo en el cuerpo

Lo pusimos en la muñeca, como un reloj, por tres razones:
1. **Costumbre:** los adultos mayores ya usan relojes, así que es menos probable que se lo quiten.
2. **Contacto con la piel:** el sensor óptico necesita estar pegado a la piel.
3. **Caídas:** desde la muñeca se notan bien los movimientos bruscos.

## 3. Variables que medimos

| Variable | Sensor | Para qué sirve |
|---|---|---|
| Frecuencia cardíaca (BPM) | MAX30102 | Detectar pulso muy alto o muy bajo |
| Temperatura de la piel (°C) | MAX30102 (sensor interno) | Detectar fiebre o enfriamiento |
| Movimiento / caídas (g) | MPU6050 | Saber si la persona está quieta, activa o tuvo un golpe fuerte |
| Oxigenación (SpO₂) | MAX30102 | La tabla está lista en la base de datos, pero el cálculo de SpO₂ todavía no se envía desde el ESP32 |

> **Cambio respecto a la Etapa 1:** al principio íbamos a usar un DS18B20 para la temperatura. Al final usamos el sensor de temperatura interno del MAX30102, así ahorramos espacio dentro de la carcasa.

## 4. Arquitectura del sistema

```
[MAX30102 + MPU6050] --I2C--> [ESP32] --WiFi / HTTP--> [Apache + PHP (XAMPP)] --> [MySQL: WearableIoT]
                                                               |                        |
                                                               v                        v
                                                      [Bot de Telegram]        [Dashboard web]
```

- **Capa 1, percepción:** ESP32 DevKit V1, MAX30102 y MPU6050 conectados por I2C. La energía viene de una batería LiPo de 400 mAh con un TP4056 que la carga y sube el voltaje.
- **Capa 2, red:** el ESP32 se conecta por WiFi y cada 15 segundos manda sus lecturas por HTTP a los archivos PHP.
- **Capa 3, procesamiento y almacenamiento:** XAMPP corre en la MacBook (Apache + PHP + MySQL). Los PHP guardan las lecturas en la base de datos `WearableIoT` y revisan si alguna se sale de rango.
- **Capa 4, visualización y alertas:** el dashboard web muestra los datos, y las alertas de gravedad media o alta llegan por Telegram.
- **Capa 5, impacto:** tranquilidad para las familias con un dispositivo barato. Va alineado con el ODS 3 (Salud y bienestar) y el ODS 10 (Reducción de las desigualdades).

> **Cambio respecto a la Etapa 1:** al principio íbamos a usar MQTT. Al final usamos HTTP con PHP porque así lo vimos en clase y funcionaba directo con MySQL en XAMPP.

## 5. Archivos del repositorio

| Archivos | Contenido |
|---|---|
| `wearable_esp32.ino` | Código del ESP32 |
| `*.php` y `dashboard.html` | Archivos PHP que reciben los datos, las alertas, el bot de Telegram y el dashboard |
| `*.sql` y `Diagrama_ER_WearableIoT.drawio` | Script de la base de datos, consultas de ejemplo, registros históricos y diagrama E-R editable |
| `vista_protoboard.png`, `vista_esquematico.png`, `vista_pcb.png` | Vistas del circuito |
| `Carcasa_v8_STL.zip` | Carcasa final (versión 8) para impresión 3D: base y tapa en STL, comprimidas |
| `.pdf` | Reporte final, reporte de cierre de la Etapa 4 y presentación final |

## 6. Base de datos

La base de datos `WearableIoT` tiene 11 tablas en cuatro grupos:
- **Personas:** Paciente, Acompañante y Monitorea. La relación es N:M: un paciente puede tener varios acompañantes y un acompañante puede cuidar a varios pacientes.
- **Equipo:** Dispositivo y Sensor. Cada paciente porta un dispositivo y cada dispositivo tiene varios sensores.
- **Lecturas:** FrecuenciaCardiaca, Temperatura, Movimiento y Oxigenacion. Son entidades débiles y su llave es idSensor + fecha + hora.
- **Alertas:** Alerta guarda qué pasó y qué tan grave fue. Recibe registra a qué acompañante le llegó cada alerta.

![Diagrama E-R](diagrama_er.png)

## 7. Rangos de alerta

Están en `limites.php`:

| Variable | Rango normal |
|---|---|
| Pulso | 50 – 120 BPM |
| Temperatura de piel | 30 – 37.5 °C |
| SpO₂ | ≥ 92 % |
| Posible caída | movimiento ≥ 2.0 g |

Para no saturar el chat, Telegram solo manda alertas de gravedad media o alta, y como máximo un aviso del mismo tipo cada 5 minutos.

## 8. Dashboard

![Dashboard](dashboard.png)

El dashboard tiene cinco indicadores: pulso actual, temperatura de la piel, estado de movimiento (quieto, activo o posible caída), tendencia del día y alertas de hoy. Arriba muestra un aviso general en verde, amarillo o rojo.

## 9. Hardware y carcasa

| Protoboard | Esquemático | PCB |
|---|---|---|
| ![](vista_protoboard.png) | ![](vista_esquematico.png) | ![](vista_pcb.png) |

La carcasa final es la **versión 8**, impresa en 3D, con una correa de 20 mm.

![Carcasa v8](carcasa_v8_vistas.png)

## 10. Cómo correrlo

1. Instalar **XAMPP** y encender Apache y MySQL.
2. En phpMyAdmin, importar `BD_WearableIoT.sql`. Si quieren datos de prueba, después importar `Registros_historicos_WearableIoT.sql`.
3. Copiar los archivos `.php` y `dashboard.html` a `htdocs/wearable/`.
4. En `telegram.php`, poner el token del bot y el chat id. Abrir `probarTelegram.php` en el navegador para probarlo.
5. En `wearable_esp32.ino`, poner el nombre y la contraseña de la red WiFi y la IP de la computadora que corre XAMPP. Luego subir el código al ESP32 desde Arduino IDE (necesita la librería *SparkFun MAX3010x*).
6. Abrir `http://localhost/wearable/dashboard.html`.

> Por seguridad, en este repositorio público no subimos contraseñas de WiFi ni el token del bot.

## 11. Costos

| Concepto | Costo (MXN) |
|---|---|
| Costo total del prototipo, incluyendo pruebas y dos impresiones de la carcasa | $1,279.00 |
| Costo estimado por unidad producida | $787.01 |

El desglose completo está en el reporte final, (`Reporte_Final_Reto_IoT_Equipo5.pdf`).

## 12. Estado actual y mejoras pendientes

**Lo que funciona:**
- Lectura de pulso, temperatura y movimiento.
- Envío de las lecturas a MySQL.
- Dashboard en tiempo real.
- Alertas por Telegram.
- Carcasa v8 impresa.

**Lo que falta mejorar:**
- Fijar bien la electrónica dentro de la carcasa (por ahora solo el MAX30102 está pegado con cinta).
- Enviar la oxigenación (SpO₂).
- Hacer una PCB propia y una carcasa más delgada.

## 13. Video de demostración

[Ver video en Google Drive](https://drive.google.com/file/d/1fjXZEPx3LxU1XwXfpgg7nGRRL-WSS672/view?usp=sharing)
