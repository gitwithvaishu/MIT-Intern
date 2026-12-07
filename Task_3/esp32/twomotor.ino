
#include <ESP8266WiFi.h>
#include <ESP8266HTTPClient.h>
#include <WiFiClient.h>
#include <ArduinoJson.h>


const char* WIFI_SSID = "";
const char* WIFI_PASSWORD = "";

const char* SERVER_IP = "";
const int SERVER_PORT = 5000;

String serverURL = "http://" + String(SERVER_IP) + ":" + String(SERVER_PORT) + "/command";


// Motor A
#define IN1 D1
#define IN2 D2
#define ENA D7

// Motor B
#define IN3 D5
#define IN4 D6
#define ENB D0



int motorSpeedA = 70;
int motorSpeedB = 70;

String currentDirection = "stop";


const unsigned long COMMAND_TIMEOUT = 1500;

unsigned long lastCommandTime = 0;



void setMotorSpeed(int speedA, int speedB) {

    speedA = constrain(speedA, 0, 100);
    speedB = constrain(speedB, 0, 100);

    int pwmA = map(speedA, 0, 100, 0, 1023);
    int pwmB = map(speedB, 0, 100, 0, 1023);

    analogWrite(ENA, pwmA);
    analogWrite(ENB, pwmB);

    Serial.print("Motor A: ");
    Serial.print(speedA);

    Serial.print("% | Motor B: ");
    Serial.print(speedB);

    Serial.println("%");
}



void moveForward() {

    digitalWrite(IN1, HIGH);
    digitalWrite(IN2, LOW);

    digitalWrite(IN3, HIGH);
    digitalWrite(IN4, LOW);

}

void moveBackward() {

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, HIGH);

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, HIGH);

}

void turnLeft() {

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, HIGH);

    digitalWrite(IN3, HIGH);
    digitalWrite(IN4, LOW);

}

void turnRight() {

    digitalWrite(IN1, HIGH);
    digitalWrite(IN2, LOW);

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, HIGH);

}

void stopMotors() {

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, LOW);

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, LOW);

    analogWrite(ENA, 0);
    analogWrite(ENB, 0);

}



void processMotorCommand(
    String direction,
    int speedA,
    int speedB
) {

    motorSpeedA = constrain(speedA, 0, 100);
    motorSpeedB = constrain(speedB, 0, 100);

    currentDirection = direction;

    if (direction == "forward") {

        moveForward();

    }

    else if (direction == "backward") {

        moveBackward();

    }

    else if (direction == "left") {

        turnLeft();

    }

    else if (direction == "right") {

        turnRight();

    }

    else {

        stopMotors();

        Serial.println("STOP");

        return;

    }

    
    setMotorSpeed(motorSpeedA, motorSpeedB);

    Serial.print("Direction: ");
    Serial.println(direction);

}



void getMotorCommand() {

    if (WiFi.status() != WL_CONNECTED) {

        stopMotors();

        return;

    }

    WiFiClient client;
    HTTPClient http;

    http.setTimeout(1000);

    if (http.begin(client, serverURL)) {

        int httpCode = http.GET();

        if (httpCode == HTTP_CODE_OK) {

            String response = http.getString();

            Serial.println(response);

            JsonDocument doc;

            DeserializationError error =
                deserializeJson(doc, response);

            if (!error) {

                String direction =
                    doc["direction"] | "stop";

                int speedA =
                    doc["speedA"] | 70;

                int speedB =
                    doc["speedB"] | 70;

                lastCommandTime = millis();

                processMotorCommand(
                    direction,
                    speedA,
                    speedB
                );

            }

            else {

                Serial.println("JSON Parsing Failed");

                stopMotors();

            }

        }

        else {

            Serial.println("HTTP Error");

            stopMotors();

        }

        http.end();

    }

    else {

        Serial.println("Connection Failed");

        stopMotors();

    }

}


void connectWiFi() {

    WiFi.mode(WIFI_STA);

    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

    Serial.print("Connecting to WiFi");

    while (WiFi.status() != WL_CONNECTED) {

        stopMotors();

        delay(500);

        Serial.print(".");

    }

    Serial.println();

    Serial.println("WiFi Connected!");

    Serial.print("ESP8266 IP: ");

    Serial.println(WiFi.localIP());

}



void setup() {

    Serial.begin(115200);

    pinMode(IN1, OUTPUT);
    pinMode(IN2, OUTPUT);

    pinMode(IN3, OUTPUT);
    pinMode(IN4, OUTPUT);

    pinMode(ENA, OUTPUT);
    pinMode(ENB, OUTPUT);

    analogWriteRange(1023);
    analogWriteFreq(1000);

    stopMotors();

    connectWiFi();

    lastCommandTime = millis();

    Serial.println("Robot Ready!");

}



void loop() {

    getMotorCommand();

    if (millis() - lastCommandTime > COMMAND_TIMEOUT) {

        stopMotors();

    }

    delay(150);

}
