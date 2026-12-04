
#include <ESP8266WiFi.h>
#include <ESP8266HTTPClient.h>
#include <WiFiClient.h>

// ==================================
// WIFI CONFIGURATION
// ==================================

const char* WIFI_SSID = "Ashini";
const char* WIFI_PASSWORD = "ASHINI@2006";

// Computer running Flask
const char* SERVER_IP = "10.121.246.82";
const int SERVER_PORT = 5000;

String serverURL =
    "http://" + String(SERVER_IP) +
    ":" + String(SERVER_PORT) +
    "/api/command";


// ==================================
// L298N PIN CONFIGURATION
// NODEMCU ESP-12E
// ==================================

// LEFT MOTOR
#define ENA D5
#define IN1 D1
#define IN2 D2

// RIGHT MOTOR
#define ENB D6
#define IN3 D7
#define IN4 D0


// ==================================
// MOTOR VARIABLES
// ==================================

int leftSpeed = 0;
int rightSpeed = 0;

unsigned long lastPollTime = 0;
unsigned long lastValidCommandTime = 0;
unsigned long lastWiFiRetryTime = 0;

const unsigned long POLL_INTERVAL = 300;
const unsigned long COMMAND_TIMEOUT = 3000;
const unsigned long WIFI_RETRY_INTERVAL = 5000;


// ==================================
// STOP BOTH MOTORS
// ==================================

void stopMotors() {

    analogWrite(ENA, 0);
    analogWrite(ENB, 0);

    digitalWrite(IN1, LOW);
    digitalWrite(IN2, LOW);

    digitalWrite(IN3, LOW);
    digitalWrite(IN4, LOW);

    leftSpeed = 0;
    rightSpeed = 0;

    Serial.println("BOTH MOTORS STOPPED");
}


// ==================================
// CONTROL ONE MOTOR
// ==================================

void setOneMotor(
    int enablePin,
    int input1,
    int input2,
    int speedValue
) {

    speedValue = constrain(speedValue, -100, 100);

    // STOP
    if (speedValue == 0) {

        analogWrite(enablePin, 0);

        digitalWrite(input1, LOW);
        digitalWrite(input2, LOW);

        return;
    }

    // Convert percentage to PWM
    int pwmValue = map(
        abs(speedValue),
        0,
        100,
        0,
        1023
    );

    // Disable before direction change
    analogWrite(enablePin, 0);

    // FORWARD
    if (speedValue > 0) {

        digitalWrite(input1, HIGH);
        digitalWrite(input2, LOW);
    }

    // BACKWARD
    else {

        digitalWrite(input1, LOW);
        digitalWrite(input2, HIGH);
    }

    // Apply PWM speed
    analogWrite(enablePin, pwmValue);
}


// ==================================
// CONTROL BOTH MOTORS
// ==================================

void setMotors(int left, int right) {

    left = constrain(left, -100, 100);
    right = constrain(right, -100, 100);

    setOneMotor(ENA, IN1, IN2, left);

    setOneMotor(ENB, IN3, IN4, right);

    leftSpeed = left;
    rightSpeed = right;

    Serial.println();
    Serial.println("======= MOTOR STATUS =======");

    Serial.print("Left Motor: ");
    Serial.print(leftSpeed);
    Serial.println("%");

    Serial.print("Right Motor: ");
    Serial.print(rightSpeed);
    Serial.println("%");

    Serial.println("============================");
}


// ==================================
// VALIDATE SPEED
// ==================================

bool parseSpeed(String value, int &result) {

    value.trim();

    if (value.length() == 0) {
        return false;
    }

    int startIndex = 0;

    if (value[0] == '-' || value[0] == '+') {
        startIndex = 1;
    }

    if (startIndex == value.length()) {
        return false;
    }

    for (int i = startIndex; i < value.length(); i++) {

        if (!isDigit(value[i])) {
            return false;
        }
    }

    result = value.toInt();

    return result >= -100 && result <= 100;
}


// ==================================
// WIFI CONNECTION
// ==================================

void connectWiFi() {

    WiFi.mode(WIFI_STA);
    WiFi.setAutoReconnect(true);

    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

    Serial.print("Connecting to WiFi");

    unsigned long startTime = millis();

    while (
        WiFi.status() != WL_CONNECTED &&
        millis() - startTime < 15000
    ) {

        delay(500);
        Serial.print(".");
    }

    Serial.println();

    if (WiFi.status() == WL_CONNECTED) {

        Serial.println("WiFi Connected!");

        Serial.print("NodeMCU IP: ");
        Serial.println(WiFi.localIP());

        Serial.print("Flask Server: ");
        Serial.println(serverURL);

    } else {

        Serial.println("WiFi Connection Failed!");
    }
}


// ==================================
// FETCH COMMAND FROM FLASK
// ==================================

void fetchMotorCommand() {

    if (WiFi.status() != WL_CONNECTED) {
        return;
    }

    WiFiClient client;
    HTTPClient http;

    http.setTimeout(1500);

    if (!http.begin(client, serverURL)) {

        Serial.println("HTTP begin failed");
        return;
    }

    int httpCode = http.GET();

    if (httpCode == HTTP_CODE_OK) {

        String response = http.getString();

        response.trim();

        Serial.print("Server response: ");
        Serial.println(response);

        // Expected format: leftSpeed,rightSpeed
        // Examples: 40,40
        //           -40,-40
        //           -40,40
        //           40,-40
        //           0,0

        int separator = response.indexOf(',');

        if (separator > 0) {

            String leftText =
                response.substring(0, separator);

            String rightText =
                response.substring(separator + 1);

            int receivedLeft;
            int receivedRight;

            bool validLeft = parseSpeed(
                leftText,
                receivedLeft
            );

            bool validRight = parseSpeed(
                rightText,
                receivedRight
            );

            if (validLeft && validRight) {

                setMotors(
                    receivedLeft,
                    receivedRight
                );

                lastValidCommandTime = millis();

            } else {

                Serial.println("Invalid motor speed!");
            }

        } else {

            Serial.println("Invalid response format!");
        }

    } else {

        Serial.print("HTTP Error Code: ");
        Serial.println(httpCode);

        Serial.println(http.errorToString(httpCode));
    }

    http.end();
}


// ==================================
// SETUP
// ==================================

void setup() {

    Serial.begin(9600);

    // Configure motor pins
    pinMode(ENA, OUTPUT);
    pinMode(IN1, OUTPUT);
    pinMode(IN2, OUTPUT);

    pinMode(ENB, OUTPUT);
    pinMode(IN3, OUTPUT);
    pinMode(IN4, OUTPUT);

    // ESP8266 PWM configuration
    analogWriteRange(1023);
    analogWriteFreq(1000);

    // Start with motors stopped
    stopMotors();

    // Connect WiFi
    connectWiFi();

    lastValidCommandTime = millis();
    lastWiFiRetryTime = millis();

    Serial.println();
    Serial.println("==============================");
    Serial.println("TWO MOTOR ROBOT READY");
    Serial.println("==============================");
}


// ==================================
// MAIN LOOP
// ==================================

void loop() {

    unsigned long now = millis();

    // ==================================
    // WIFI RECONNECTION
    // ==================================

    if (WiFi.status() != WL_CONNECTED) {

        stopMotors();

        if (
            now - lastWiFiRetryTime >=
            WIFI_RETRY_INTERVAL
        ) {

            lastWiFiRetryTime = now;

            Serial.println("WiFi disconnected!");
            Serial.println("Reconnecting...");

            connectWiFi();

            lastValidCommandTime = millis();
        }

        return;
    }


    // ==================================
    // POLL FLASK SERVER
    // ==================================

    if (now - lastPollTime >= POLL_INTERVAL) {

        lastPollTime = now;

        fetchMotorCommand();
    }


    // ==================================
    // SAFETY TIMEOUT
    // ==================================

    if (
        millis() - lastValidCommandTime >
        COMMAND_TIMEOUT
    ) {

        if (leftSpeed != 0 || rightSpeed != 0) {

            Serial.println("SERVER TIMEOUT!");

            Serial.println("Stopping motors.");

            stopMotors();
        }
    }
}
