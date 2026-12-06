#include <Wire.h>
#include <WiFi.h>
#include <HTTPClient.h>
#include "MAX30105.h"
#include "heartRate.h"

// ===== CONFIGURA ESTO =====
const char* ssid     = "TU_RED_WIFI";
const char* password = "TU_CONTRASENA_WIFI";   // no se sube la contraseña real
const String servidor = "http://IP_DE_LA_LAPTOP/wearable/";   // IP de la laptop con XAMPP en la red Tec-IoT
const int SENSOR_MAX = 1;                               // idSensor del MAX30102 en WearableIoT
const int SENSOR_MPU = 2;                               // idSensor del MPU6050 en WearableIoT
const unsigned long INTERVALO_ENVIO = 15000;            // enviar cada 15 s
// ==========================

#define MPU_ADDR 0x68

MAX30105 particleSensor;
bool maxOk = false, mpuOk = false;

const byte RATE_SIZE = 4;
byte rates[RATE_SIZE];
byte rateSpot = 0;
long lastBeat = 0;
float beatsPerMinute = 0;
int beatAvg = 0;
byte latidosValidos = 0;

float tempPiel = 0;
unsigned long ultimaTemp = 0;

float ax, ay, az, gx, gy, gz;
float movMax = 0;               // mayor movimiento desde el último envío (en g)
unsigned long ultimoEnvio = 0;

void conectarWiFi() {
  WiFi.mode(WIFI_STA);
  Serial.print("MAC del ESP32 (la registrada en Tec-IoT): ");
  Serial.println(WiFi.macAddress());
  WiFi.begin(ssid, password);
  WiFi.setSleep(false);
  Serial.print("Conectando a WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.print("\nConectado a: ");
  Serial.println(ssid);
  Serial.print("IP del ESP32: ");
  Serial.println(WiFi.localIP());
}

void enviar(String archivo, float valor, int decimales, int sensor) {
  if (WiFi.status() != WL_CONNECTED) {
    Serial.println("Sin WiFi, reconectando...");
    WiFi.reconnect();
    return;
  }
  HTTPClient http;
  String url = servidor + archivo + "?valor=" + String(valor, decimales) + "&sensor=" + String(sensor);
  http.setTimeout(3000);
  http.begin(url);
  int codigo = http.GET();
  Serial.print(url);
  Serial.print("  ->  ");
  Serial.print(codigo);
  if (codigo > 0) { Serial.print("  "); Serial.print(http.getString()); }
  Serial.println();
  http.end();
}

bool escribirMPU(byte reg, byte valor) {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(reg);
  Wire.write(valor);
  return Wire.endTransmission() == 0;
}

bool iniciarMPU() {
  if (!escribirMPU(0x6B, 0x00)) return false;
  escribirMPU(0x1C, 0x00);   // ±2 g
  escribirMPU(0x1B, 0x00);   // ±250 °/s
  return true;
}

bool leerMPU() {
  Wire.beginTransmission(MPU_ADDR);
  Wire.write(0x3B);
  if (Wire.endTransmission(false) != 0) return false;
  if (Wire.requestFrom((uint16_t)MPU_ADDR, (size_t)14) != 14) return false;
  int16_t axr = (Wire.read() << 8) | Wire.read();
  int16_t ayr = (Wire.read() << 8) | Wire.read();
  int16_t azr = (Wire.read() << 8) | Wire.read();
  Wire.read(); Wire.read();                      // temperatura del MPU: no se usa
  int16_t gxr = (Wire.read() << 8) | Wire.read();
  int16_t gyr = (Wire.read() << 8) | Wire.read();
  int16_t gzr = (Wire.read() << 8) | Wire.read();
  ax = axr / 16384.0;  ay = ayr / 16384.0;  az = azr / 16384.0;
  gx = gxr / 131.0;    gy = gyr / 131.0;    gz = gzr / 131.0;
  return true;
}

void setup() {
  Serial.begin(115200);
  delay(1000);
  Serial.println("\n=== Wearable: MAX30102 + MPU6050 + WiFi ===");

  Wire.begin(21, 22);
  Wire.setClock(400000);
  Wire.setTimeOut(1000);

  if (particleSensor.begin(Wire, I2C_SPEED_FAST)) {
    particleSensor.setup();
    particleSensor.setPulseAmplitudeRed(0x0A);
    particleSensor.setPulseAmplitudeGreen(0);
    particleSensor.enableDIETEMPRDY();
    tempPiel = particleSensor.readTemperature();
    maxOk = true;
    Serial.println("-> MAX30102 detectado.");
  } else {
    Serial.println("ERROR: No se encontró el MAX30102.");
  }

  if (iniciarMPU()) {
    mpuOk = true;
    Serial.println("-> MPU6050 detectado.");
  } else {
    Serial.println("ERROR: No se encontró el MPU6050.");
  }

  conectarWiFi();
  Serial.println("=== Sistema listo ===");
}

void loop() {
  long irValue = 0;

  // ----- Pulso y temperatura (MAX30102) -----
  if (maxOk) {
    irValue = particleSensor.getIR();
    if (irValue < 50000) latidosValidos = 0;

    if (checkForBeat(irValue) == true) {
      long delta = millis() - lastBeat;
      lastBeat = millis();
      beatsPerMinute = 60.0 / (delta / 1000.0);
      if (beatsPerMinute < 255 && beatsPerMinute > 20) {
        rates[rateSpot++] = (byte)beatsPerMinute;
        rateSpot %= RATE_SIZE;
        if (latidosValidos < RATE_SIZE) latidosValidos++;
        beatAvg = 0;
        for (byte x = 0; x < RATE_SIZE; x++) beatAvg += rates[x];
        beatAvg /= RATE_SIZE;
      }
    }

    if (millis() - ultimaTemp >= 5000) {
      ultimaTemp = millis();
      tempPiel = particleSensor.readTemperature();
    }
  }

  // ----- Movimiento (MPU6050) -----
  if (mpuOk && leerMPU()) {
    float magnitud = sqrt(ax * ax + ay * ay + az * az);   // en reposo vale ~1 g
    float desv = fabs(magnitud - 1.0);
    if (desv > movMax) movMax = desv;
  }

  // ----- Monitor serie cada 250 ms -----
  static unsigned long ultimo = 0;
  if (millis() - ultimo >= 250) {
    ultimo = millis();
    Serial.printf("IR: %ld | BPM: %d | Temp: %.2f C | Mov: %.2f g%s\n",
                  irValue, beatAvg, tempPiel, movMax, irValue < 50000 ? "  [sin contacto]" : "");
  }

  // ----- Envío a la base de datos cada 15 s -----
  if (millis() - ultimoEnvio >= INTERVALO_ENVIO) {
    ultimoEnvio = millis();
    bool contacto = maxOk && irValue >= 50000;
    if (contacto && latidosValidos >= RATE_SIZE) enviar("insertarFrecuencia.php", beatAvg, 0, SENSOR_MAX);
    if (contacto) enviar("insertarTemperatura.php", tempPiel, 2, SENSOR_MAX);
    if (mpuOk) enviar("insertarMovimiento.php", movMax, 2, SENSOR_MPU);
    movMax = 0;
  }

  delay(20);
}
