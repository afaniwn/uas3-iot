#include <WiFi.h>
#include <PubSubClient.h>
#include <DHT.h>

// ===== Konfigurasi WiFi =====
const char* ssidWifi     = "Af";
const char* passwordWifi = "11111111";

// ===== Konfigurasi MQTT =====
const char* mqttServer = "10.242.121.200";
const int   mqttPort   = 1883;
const char* mqttUser   = "uas25_afanin";
const char* mqttPass   = "uas25_afanin";

// ===== Topik =====
#define NIM "33425002"   
const char* topikSuhu       = "UAS25-IOT/" NIM "/SUHU";
const char* topikKelembapan = "UAS25-IOT/" NIM "/KELEMBAPAN";
const char* topikLumen      = "UAS25-IOT/" NIM "/LUMEN";
const char* topikStatus     = "UAS25-IOT/Status";

// ===== Pin =====
#define PIN_DHT  4
#define TIPE_DHT DHT11
#define PIN_LDR  34    
#define PIN_LED  5

// LED pada rangkaian ini aktif LOW:
// pin LOW = LED menyala, pin HIGH = LED mati.
const int LED_NYALA = LOW;
const int LED_MATI  = HIGH;

DHT dht(PIN_DHT, TIPE_DHT);
WiFiClient espClient;
PubSubClient client(espClient);

bool kirimAktif = false;
unsigned long waktuTerakhir = 0;
const unsigned long intervalKirim = 2000;

void koneksiWifi() {
  WiFi.mode(WIFI_STA);
  WiFi.begin(ssidWifi, passwordWifi);
  Serial.print("Menghubungkan WiFi");
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.print("\nWiFi terhubung, IP: ");
  Serial.println(WiFi.localIP());
}

void callbackMqtt(char* topic, byte* payload, unsigned int length) {
  String pesan;
  for (unsigned int i = 0; i < length; i++) pesan += (char)payload[i];
  pesan.trim();
  pesan.toUpperCase();
  Serial.printf("Pesan masuk [%s]: %s\n", topic, pesan.c_str());

  if (String(topic) == topikStatus) {
    if (pesan == "START") {
      kirimAktif = true;
      digitalWrite(PIN_LED, LED_NYALA);
      Serial.println(">> Pengiriman data DIMULAI, LED menyala");
    } else if (pesan == "STOP") {
      kirimAktif = false;
      digitalWrite(PIN_LED, LED_MATI);
      Serial.println(">> Pengiriman data DIHENTIKAN, LED mati");
    }
  }
}

void koneksiMqtt() {
  while (!client.connected()) {
    Serial.print("Menghubungkan MQTT...");
    String clientId = "ESP32-UAS-" + String((uint32_t)ESP.getEfuseMac(), HEX);
    if (client.connect(clientId.c_str(), mqttUser, mqttPass)) {
      Serial.println("terhubung");
      client.subscribe(topikStatus);
      Serial.printf("Subscribe: %s\n", topikStatus);
    } else {
      Serial.printf("gagal, rc=%d. Coba lagi 3 detik\n", client.state());
      delay(3000);
    }
  }
}

void setup() {
  Serial.begin(115200);
  pinMode(PIN_LED, OUTPUT);
  digitalWrite(PIN_LED, LED_MATI);   // pastikan LED mati saat boot
  analogReadResolution(12);   // 0 - 4095

  dht.begin();
  koneksiWifi();

  client.setServer(mqttServer, mqttPort);
  client.setCallback(callbackMqtt);
}

void loop() {
  if (WiFi.status() != WL_CONNECTED) koneksiWifi();
  if (!client.connected()) koneksiMqtt();
  client.loop();

  if (kirimAktif && millis() - waktuTerakhir >= intervalKirim) {
    waktuTerakhir = millis();

    float suhu       = dht.readTemperature();
    float kelembapan = dht.readHumidity();
    int   lumen      = analogRead(PIN_LDR);

    if (isnan(suhu) || isnan(kelembapan)) {
      Serial.println("Gagal membaca DHT11");
      return;
    }

    client.publish(topikSuhu, String(suhu, 1).c_str());
    client.publish(topikKelembapan, String(kelembapan, 1).c_str());
    client.publish(topikLumen, String(lumen).c_str());

    Serial.printf("Suhu: %.1f C | Kelembapan: %.1f %% | Lumen: %d\n",
                  suhu, kelembapan, lumen);
  }
}