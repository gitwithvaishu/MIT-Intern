# Task 4: Smartphone Robot Controller

Control a two-wheel robot from a Flutter mobile app. The app sends movement commands over Wi-Fi to a Flask server. A NodeMCU ESP8266 polls the server and drives the robot’s two DC motors through an L298N dual H-bridge driver.

## Project overview

This project has three components:

1. **Flutter mobile app** (`frontend/robot_controller/`) displays a touch joystick, speed slider, Quick Stop button, and connection status.
2. **Flask backend** (`backend/app.py`) receives commands from the app, stores the latest motor state, and provides command, status, and health-check endpoints.
3. **NodeMCU firmware** (`nodemcu/twomotor.ino`) polls Flask for the latest command and controls the L298N motor driver.

The phone, computer running Flask, and NodeMCU must be connected to the same local Wi-Fi network. The ESP8266 uses 2.4 GHz Wi-Fi.

> **Speed behavior:** The app sends the same speed value for Motor A and Motor B. The current firmware averages the two values and applies that speed to both motors, so independent motor speeds are not supported in this version.

## Components

- NodeMCU ESP8266-12E development board
- L298N dual H-bridge motor driver
- Two DC gear motors and wheels
- Robot chassis
- Battery pack suitable for the motors and driver
- Jumper wires
- Computer to run Flask
- Android phone or another device supported by Flutter

## Connection diagram

The pin mapping matches the definitions in `nodemcu/twomotor.ino`.

| NodeMCU pin | L298N pin | Purpose |
| --- | --- | --- |
| D1 | IN1 | Motor A direction input 1 |
| D2 | IN2 | Motor A direction input 2 |
| D7 | ENA | Motor A PWM speed control |
| D5 | IN3 | Motor B direction input 1 |
| D6 | IN4 | Motor B direction input 2 |
| D0 | ENB | Motor B PWM speed control |
| GND | GND | Shared ground |

```text
NodeMCU ESP8266                         L298N motor driver

D1  ----------------------------------> IN1
D2  ----------------------------------> IN2
D7  ----------------------------------> ENA  (PWM; remove ENA jumper)

D5  ----------------------------------> IN3
D6  ----------------------------------> IN4
D0  ----------------------------------> ENB  (PWM; remove ENB jumper)

GND ----------------------------------> GND

Motor A ------------------------------> OUT1 and OUT2
Motor B ------------------------------> OUT3 and OUT4

Battery positive ---------------------> L298N motor supply input (12V / Vs)
Battery negative ---------------------> L298N GND
NodeMCU GND --------------------------> L298N GND
```

Remove the L298N `ENA` and `ENB` jumpers so the NodeMCU can control motor speed using PWM. Connect the battery pack only to the L298N motor power input, and use a pack voltage suitable for both the motors and driver. Connect the battery negative, L298N GND, and NodeMCU GND together as a common ground.

Power the NodeMCU through USB or its supported input. **Do not power the motors from the NodeMCU 3.3 V pin or a GPIO pin.** Check your L298N module documentation before connecting its 5 V terminal; avoid connecting it to the NodeMCU if that could conflict with USB or the board’s regulator. If a motor rotates in the wrong direction, switch off power and swap that motor’s two output wires.

## Project photos

Upload the images into the `Task_4` folder using these filenames:

### Robot hardware — view 1

![Robot chassis, battery pack, NodeMCU, and motor driver](./robot-hardware-1.jpeg)

### Robot hardware — view 2

![Robot wiring and motor driver from another angle](./robot-hardware-2.jpeg)

### Flutter mobile controller

![Flutter robot controller with joystick, speed slider, and Quick Stop](./mobile-controller.jpeg)

## System architecture

```text
Flutter app on phone
    |  POST /api/motor (movement and speed as JSON)
    |  GET  /api/status (connection status)
    v
Flask backend on computer (port 5000)
    ^  GET /api/command (polled every 300 ms)
    |  JSON: direction, speedA, speedB
NodeMCU ESP8266
    |  D1/D2/D7 and D5/D6/D0 control signals
    v
L298N motor driver
    |
Two DC motors
```

The Flutter app and NodeMCU both communicate with Flask over the local network. The app sends movement commands to the backend; the NodeMCU repeatedly requests the latest command and drives the motors accordingly.

## How the controller works

1. Drag the on-screen joystick to choose a direction.
2. The app calculates the movement direction and speed from the joystick position and speed slider.
3. The app sends the command to Flask as JSON.
4. The NodeMCU polls Flask every 300 milliseconds and applies the command to the L298N.
5. Releasing the joystick sends a stop command. **Quick Stop** cancels pending movement, sets the slider to zero, and sends a stop command.
6. The app checks connection status about every two seconds. Flask considers the NodeMCU connected if it has polled within the last five seconds.
7. The firmware stops the motors if it does not receive a valid command for three seconds.

Forward and backward drive both motors in the same direction. Left and right drive the motors in opposite directions to pivot.

## Setup and start

### 1. Configure and upload the NodeMCU firmware

1. Install the Arduino IDE and add the ESP8266 board package.
2. Install **ArduinoJson** from the Arduino IDE Library Manager.
3. Select **NodeMCU 1.0 (ESP-12E Module)** and the correct serial port.
4. Open `nodemcu/twomotor.ino`.
5. Replace `WIFI_SSID` and `WIFI_PASSWORD` with your 2.4 GHz Wi-Fi credentials.
6. Set `SERVER_IP` to the computer’s local-network IP address (the computer running Flask). Leave `SERVER_PORT` as `5000`.
7. Upload the sketch. Open the Serial Monitor at **9600 baud** and confirm that it prints `WiFi Connected!` and the NodeMCU’s IP address.

Keep Wi-Fi credentials private and do not commit real passwords to the repository. If the computer’s local IP changes, update `SERVER_IP` and upload the sketch again. A DHCP reservation on the router can help keep the computer’s address stable.

### 2. Configure and run Flask

Find the computer’s local-network IP address:

- Windows: run `ipconfig` and look for the IPv4 address.
- Linux: run `ip addr`.
- macOS: run `ipconfig getifaddr en0` (Wi-Fi).

In `frontend/robot_controller/lib/main.dart`, replace the placeholder `_baseUrl` with the computer’s address:

```dart
static const String _baseUrl = 'http://<COMPUTER_LAN_IP>:5000';
```

For example:

```dart
static const String _baseUrl = 'http://192.168.1.20:5000';
```

Use this same computer IP for `SERVER_IP` in the NodeMCU sketch.

Start the backend from the repository root.

**Windows PowerShell:**

```powershell
cd Task_4\backend
py -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python app.py
```

**macOS / Linux:**

```bash
cd Task_4/backend
python3 -m venv .venv
source .venv/bin/activate
python3 -m pip install -r requirements.txt
python3 app.py
```

Flask listens on port `5000`. Check that it is running by opening this URL on the computer or another device on the same network:

```text
http://<COMPUTER_LAN_IP>:5000/health
```

The backend provides the API; run the Flutter app separately. The backend’s `/` route is not the Flutter app.

### 3. Run the Flutter app

Install Flutter and the Android development tools. Then, from a second terminal:

```bash
cd Task_4/frontend/robot_controller
flutter pub get
flutter devices
flutter run
```

Choose your connected Android phone if Flutter asks which device to use. For USB debugging, enable **Developer options** and **USB debugging** on the phone and authorize the computer when prompted. Keep Flask running while using the app.

To build an Android APK:

```bash
flutter build apk --release
```

The APK is created at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Transfer and install the APK on your phone. The app must be able to reach the computer’s local IP address on port `5000`.

### Optional: run as a web app

From `Task_4/frontend/robot_controller`, run:

```bash
flutter pub get
flutter run -d chrome
```

To open the Flutter web app from a phone on the same Wi-Fi network:

```bash
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080
```

Then visit this address on the phone:

```text
http://<COMPUTER_LAN_IP>:8080
```

The Flutter web app calls Flask on port `5000`, so keep the backend running. The backend includes CORS headers for browser-based Flutter Web requests.

## Backend API endpoints

| Method | Path | Purpose |
| --- | --- | --- |
| `POST` | `/api/motor` | Receive movement and speed commands from the app |
| `GET` | `/api/command` | Return the latest command to the NodeMCU |
| `GET` | `/api/status` | Report server and NodeMCU connection status |
| `GET` | `/health` | Check whether Flask is running |

## Troubleshooting

- **App shows “WiFi Disconnected” or cannot connect:** Confirm Flask is running, `_baseUrl` contains the computer’s current LAN IP, and the phone and computer are on the same network. Do not use `localhost` or `127.0.0.1` in the app on a physical phone.
- **App connects to Flask but NodeMCU is disconnected:** Check the NodeMCU Wi-Fi credentials and `SERVER_IP`; confirm the computer and NodeMCU are on the same 2.4 GHz network.
- **NodeMCU does not connect to Wi-Fi:** Verify the SSID and password, select a 2.4 GHz network, and inspect the Serial Monitor at 9600 baud.
- **Robot does not move:** Check the battery pack, common ground, L298N motor outputs, direction pins, and `ENA`/`ENB` jumpers. The motors need a suitable external motor supply.
- **A motor rotates the wrong way:** Power down and swap that motor’s two L298N output wires.
- **Quick Stop does not stop the robot:** Confirm the app can reach Flask and check the NodeMCU Serial Monitor. The firmware’s three-second command timeout should stop the motors if commands are lost.
- **Flutter cannot find the phone:** Enable USB debugging, reconnect the cable, accept the authorization prompt, and run `flutter devices` again.