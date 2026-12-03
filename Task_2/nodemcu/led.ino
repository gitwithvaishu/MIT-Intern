
#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>

// Wi-Fi credentials
const char* ssid = "Ashini";
const char* password = "ASHINI@XXXX";

// LED GPIO pins
#define RED_LED 5
#define GREEN_LED 4

// Create HTTP server on port 80
ESP8266WebServer server(80);


// Handle LED control requests
void controlLED() {

  // Receive color and state from Python
  String color = server.arg("color");
  String state = server.arg("state");

  Serial.println("Received Command:");
  Serial.println("Color: " + color);
  Serial.println("State: " + state);

  // Validate color and state
  if ((color != "red" && color != "green") ||
      (state != "ON" && state != "OFF")) {

    server.send(400, "text/plain", "Invalid LED command");
    return;
  }

  // Turn both LEDs OFF first
  digitalWrite(RED_LED, LOW);
  digitalWrite(GREEN_LED, LOW);

  // Control selected LED
  if (state == "ON") {

    if (color == "red") {

      digitalWrite(RED_LED, HIGH);
      Serial.println("RED LED ON");

    }

    else if (color == "green") {

      digitalWrite(GREEN_LED, HIGH);
      Serial.println("GREEN LED ON");

    }

  }

  else {

    Serial.println("LED OFF");

  }

  // Send response to Python
  String message = "LED " + color + " " + state;

  server.send(200, "text/plain", message);
}


// Setup
void setup() {

  Serial.begin(9600);

  // Configure LED pins
  pinMode(RED_LED, OUTPUT);
  pinMode(GREEN_LED, OUTPUT);

  // Initially turn OFF both LEDs
  digitalWrite(RED_LED, LOW);
  digitalWrite(GREEN_LED, LOW);

  // Connect to Wi-Fi
  WiFi.begin(ssid, password);

  Serial.print("Connecting to WiFi");

  while (WiFi.status() != WL_CONNECTED) {

    delay(500);
    Serial.print(".");

  }

  Serial.println();

  Serial.println("WIFI CONNECTED");

  // Display ESP8266 IP address
  Serial.print("ESP8266 IP: ");
  Serial.println(WiFi.localIP());

  // Register HTTP POST endpoint
  server.on("/led", HTTP_POST, controlLED);

  // Start HTTP server
  server.begin();

  Serial.println("HTTP SERVER STARTED");

}


// Main loop
void loop() {

  // Handle incoming HTTP requests
  server.handleClient();

}
