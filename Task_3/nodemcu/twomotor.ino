#include <ESP8266WiFi.h>
#include <ESP8266HTTPClient.h>
#include <WiFiClient.h>
#include <ArduinoJson.h>

// ==================================
// WIFI CONFIGURATION
// ==================================

const char* WIFI_SSID = "XXXXX";
const char* WIFI_PASSWORD = "YYY";

const char* SERVER_IP = "10.1ee.XXX.YYY";
const int SERVER_PORT = 5000;

// ==================================
// MOTOR PINS
// ==================================

// Motor A
#define IN1 D1
#define IN2 D2
#define ENA D7

// Motor B
#define IN3 D5
#define IN4 D6
#define ENB D0

// ==================================
// SYNCHRONIZED MOTOR SPEED
// ==================================

int motorSpeed = 70;

const int PWM_MAX = 1023;

// ==================================
// BRAKING CONFIGURATION
// ==================================

const unsigned long BRAKE_TIME_MS = 200;

// ==================================
// TIMING VARIABLES
// ==================================

String direction = "stop";

unsigned long lastCommandTime = 0;

const unsigned long COMMAND_TIMEOUT = 3000;
const unsigned long POLL_INTERVAL = 300;

// ==================================
// SETUP
// ==================================

void setup() {

  Serial.begin(9600);

  pinMode(IN1, OUTPUT);
  pinMode(IN2, OUTPUT);

  pinMode(IN3, OUTPUT);
  pinMode(IN4, OUTPUT);

  pinMode(ENA, OUTPUT);
  pinMode(ENB, OUTPUT);

  analogWriteRange(PWM_MAX);
  analogWriteFreq(1000);

  stopMotors();

  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  Serial.println("Connecting to WiFi...");

  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }

  Serial.println("\nWiFi Connected!");
  Serial.println(WiFi.localIP());

  lastCommandTime = millis();
}

// ==================================
// NORMAL MOTOR STOP
// ==================================

void stopMotors() {

  analogWrite(ENA, 0);
  analogWrite(ENB, 0);

  digitalWrite(IN1, LOW);
  digitalWrite(IN2, LOW);

  digitalWrite(IN3, LOW);
  digitalWrite(IN4, LOW);

}

// ==================================
// SUDDEN BRAKING
// ==================================

void suddenBrake() {

  Serial.println("!!! SUDDEN BRAKING !!!");

  // Both terminals of Motor A HIGH
  digitalWrite(IN1, HIGH);
  digitalWrite(IN2, HIGH);

  // Both terminals of Motor B HIGH
  digitalWrite(IN3, HIGH);
  digitalWrite(IN4, HIGH);

  // Maximum enable signal for dynamic braking
  analogWrite(ENA, PWM_MAX);
  analogWrite(ENB, PWM_MAX);

  // Hold brake
  delay(BRAKE_TIME_MS);

  // Disable motors after braking
  stopMotors();

  Serial.println("BRAKE COMPLETED");
}

// ==================================
// SYNCHRONIZED SPEED CONTROL
// ==================================

void setMotorSpeed() {

  int pwmValue = map(motorSpeed, 0, 100, 0, PWM_MAX);

  analogWrite(ENA, pwmValue);
  analogWrite(ENB, pwmValue);

}

// ==================================
// MOTOR MOVEMENT
// ==================================

void moveRobot(String dir) {

  if (dir == "forward") {

    digitalWrite(IN1, HIGH);
    digitalWrite(IN2, LOW);

    digitalWrite(IN3, HIGH);
    digitalWrite(IN4, LOW);

  }

  else if (dir == "backward") {

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, HIGH);

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, HIGH);

  }

  else if (dir == "left") {

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, HIGH);

    digitalWrite(IN3, HIGH);
    digitalWrite(IN4, LOW);

  }

  else if (dir == "right") {

    digitalWrite(IN1, HIGH);
    digitalWrite(IN2, LOW);

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, HIGH);

  }

  else {

    stopMotors();
    return;

  }

  setMotorSpeed();

}

// ==================================
// GET COMMAND FROM FLASK
// ==================================

void getCommand() {

  if (WiFi.status() != WL_CONNECTED) {

    if (direction != "stop") {
      suddenBrake();
      direction = "stop";
    }

    return;
  }

  WiFiClient client;
  HTTPClient http;

  String url = "http://" + String(SERVER_IP) +
               ":" + String(SERVER_PORT) +
               "/api/command";

  http.begin(client, url);

  int httpCode = http.GET();

  if (httpCode == HTTP_CODE_OK) {

    String payload = http.getString();

    StaticJsonDocument<200> doc;

    DeserializationError error =
        deserializeJson(doc, payload);

    if (!error) {

      String newDirection = doc["direction"] | "stop";

      int newSpeedA = doc["speedA"] | 0;
      int newSpeedB = doc["speedB"] | 0;

      if (
        (newDirection == "forward" ||
         newDirection == "backward" ||
         newDirection == "left" ||
         newDirection == "right" ||
         newDirection == "stop") &&

        newSpeedA >= 0 && newSpeedA <= 100 &&
        newSpeedB >= 0 && newSpeedB <= 100
      ) {

        // Synchronize both motor speeds
        motorSpeed = (newSpeedA + newSpeedB) / 2;

        // ==================================
        // STOP COMMAND
        // ==================================

        if (newDirection == "stop") {

          if (direction != "stop") {
            suddenBrake();
          }
          else {
            stopMotors();
          }

          direction = "stop";

        }

        // ==================================
        // DIRECTION CHANGE
        // ==================================

        else {

          // Brake before changing direction
          if (direction != "stop" &&
              direction != newDirection) {

            suddenBrake();
          }

          direction = newDirection;

          moveRobot(direction);

        }

        lastCommandTime = millis();

        Serial.println("\n========== MOTOR STATUS ==========");

        Serial.print("Direction : ");
        Serial.println(direction);

        Serial.print("Motor A   : ");
        Serial.print(motorSpeed);
        Serial.println("%");

        Serial.print("Motor B   : ");
        Serial.print(motorSpeed);
        Serial.println("%");

        Serial.println("==================================");

      }

    }

  }

  http.end();

}

// ==================================
// MAIN LOOP
// ==================================

void loop() {

  static unsigned long previousPoll = 0;

  // Poll Flask every 300 ms
  if (millis() - previousPoll >= POLL_INTERVAL) {

    previousPoll = millis();

    getCommand();

  }

  // ==================================
  // SAFETY TIMEOUT
  // ==================================

  if (millis() - lastCommandTime > COMMAND_TIMEOUT) {

    if (direction != "stop") {

      suddenBrake();

      direction = "stop";

    }

  }

}


