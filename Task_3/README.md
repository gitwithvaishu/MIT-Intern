# Task 3: Two-Motor Wi-Fi Robot

Control a two-wheel robot from a mobile-friendly web interface. A Flask server receives movement and speed commands from the browser, and a NodeMCU ESP8266 polls the server and drives the motors through an L298N dual H-bridge driver.

## Project overview

The project has three parts:

1. **Web interface** (`frontend/index.html`) provides forward, backward, left, right, and stop controls, plus speed sliders and presets.
2. **Flask backend** (`backend/app.py`) serves the interface, stores the latest command, and reports whether the NodeMCU has recently polled the server.
3. **NodeMCU firmware** (`nodemcu/twomotor.ino`) polls Flask for commands and controls the L298N inputs and enable pins.

The phone, computer running Flask, and NodeMCU must be on the same local Wi-Fi network. The ESP8266 uses 2.4 GHz Wi-Fi.

> **Speed behavior:** The interface has separate Motor A and Motor B speed controls, but the current firmware averages the two requested speeds and applies that average to both motors. The motors therefore run at the same PWM speed in this version.

## Components

- NodeMCU ESP8266-12E development board
- L298N dual H-bridge motor driver
- Two DC gear motors and wheels
- Robot chassis
- Motor power supply appropriate for the motors and L298N module
- Jumper wires
- Breadboard (optional for prototyping)
- Computer to run the Flask server
- Phone or other device with a web browser

## Connections

The pin mapping below matches `nodemcu/twomotor.ino`.

| NodeMCU pin | L298N pin | Purpose |
| --- | --- | --- |
| D1 | IN1 | Motor A direction input 1 |
| D2 | IN2 | Motor A direction input 2 |
| D7 | ENA | Motor A speed PWM |
| D5 | IN3 | Motor B direction input 1 |
| D6 | IN4 | Motor B direction input 2 |
| D0 | ENB | Motor B speed PWM |
| GND | GND | Shared ground |

```text
NodeMCU ESP8266                         L298N driver

D1  ----------------------------------> IN1
D2  ----------------------------------> IN2
D7  ----------------------------------> ENA  (PWM; remove ENA jumper)

D5  ----------------------------------> IN3
D6  ----------------------------------> IN4
D0  ----------------------------------> ENB  (PWM; remove ENB jumper)

GND ----------------------------------> GND

Motor A ------------------------------> OUT1 and OUT2
Motor B ------------------------------> OUT3 and OUT4

Motor power supply + -----------------> 12V / Vs motor-power input
Motor power supply - -----------------> GND
```

The motor supply's negative terminal, L298N GND, and NodeMCU GND must share a common ground. Remove the L298N `ENA` and `ENB` jumpers so the NodeMCU can control motor speed with PWM. Connect the motors to the output terminals shown on the module; if a motor spins opposite to the expected direction, power down and swap that motor's two output wires.

Use a motor supply within the ratings of the motors and driver. **Do not power the motors from the NodeMCU's 3.3 V pin or a GPIO pin.** Power the NodeMCU separately over USB or its supported input. Check your L298N module's documentation before connecting its 5 V terminal; do not connect it to the NodeMCU when it could conflict with the NodeMCU's USB/regulator supply.

## Project images

### Robot hardware

![Two-motor robot with NodeMCU, L298N driver, motors, and wiring](assets/robot-setup.jpeg)

### Movement controls

![Robot movement controls in the web interface](assets/control-directions.png)

### Motor speed controls

![Motor speed controls in the web interface](assets/control-speeds.png)

## Setup and start

### 1. Configure and upload the NodeMCU firmware

1. Install the Arduino IDE and add the ESP8266 board package.
2. Install the **ArduinoJson** library from the Arduino IDE Library Manager.
3. Select **NodeMCU 1.0 (ESP-12E Module)** and the correct serial port.
4. Open `nodemcu/twomotor.ino`.
5. Set `WIFI_SSID` and `WIFI_PASSWORD` to your 2.4 GHz Wi-Fi credentials.
6. Set `SERVER_IP` to the computer's local-network IP address (the computer running Flask). `SERVER_PORT` is `5000`.
7. Upload the sketch. Open the Serial Monitor at **9600 baud** and confirm that it prints `WiFi Connected!` and the NodeMCU's IP address.

Keep Wi-Fi credentials private and do not commit real passwords to the repository. If the computer's local IP changes, update `SERVER_IP` in the sketch and upload it again. A DHCP reservation on the router can help keep that address stable.

### 2. Install and run the Flask backend

Run these commands from the repository root.

**Windows PowerShell:**

```powershell
cd Task_3\backend
py -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python app.py
```

**macOS / Linux:**

```bash
cd Task_3/backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python app.py
```

The Flask server listens on port `5000`. It serves the web page at `/` and provides the APIs used by the browser and NodeMCU.

### 3. Access the controller

On the computer, open `http://127.0.0.1:5000`. To use a phone, find the computer's local-network IP address (`ipconfig` on Windows or `ip addr` on Linux) and open:

```text
http://<COMPUTER_LAN_IP>:5000
```

For example, use `http://192.168.1.20:5000` with the computer's actual address. Do not use `localhost` or `127.0.0.1` on the phone; those addresses point to the phone itself. Allow connections to port `5000` through the computer's firewall if needed. Keep both devices on the same Wi-Fi network and ensure Wi-Fi client isolation is disabled.

This Flask development server is intended for use on a trusted local network, not direct exposure to the internet.

## Using the controls

- **Forward / Backward:** Drive both motors in the same direction.
- **Left / Right:** Drive the motors in opposite directions to pivot.
- **Stop / Stop Both:** Stop both motors.
- **Speed sliders and presets:** Set the requested speed values from 0% to 100%. The firmware currently averages Motor A and Motor B values and applies the average to both motors.
- **Keyboard:** `W` forward, `S` backward, `A` left, `D` right, and `Space` stop. Keyboard controls are for a physical keyboard; use the on-screen buttons on a phone.

The NodeMCU polls the backend every 300 ms. If it loses Wi-Fi or stops receiving commands for more than 3 seconds, the firmware stops the motors.

## Troubleshooting

- **The interface says “Flask Server Unavailable”:** Confirm `python app.py` is running and open the correct computer IP and port `5000`.
- **Flask is running but NodeMCU shows disconnected:** Check `WIFI_SSID`, `WIFI_PASSWORD`, and `SERVER_IP`; confirm the computer and NodeMCU share the same 2.4 GHz network.
- **The robot does not move:** Check the motor supply, common ground, L298N enable jumpers, motor output wiring, and serial output. The motors need a suitable external motor supply.
- **A motor spins the wrong way:** Power down and swap that motor's two L298N output wires.
- **Motor speeds seem identical:** This is expected with the current firmware; it averages `speedA` and `speedB` and applies one PWM value to both motors.

## Command flow

```text
Mobile browser
    |  POST /api/motor (direction, speedA, speedB)
    v
Flask on computer (port 5000)
    ^  GET /api/command (polled by NodeMCU)
    |
NodeMCU ESP8266
    |  IN1/IN2/ENA and IN3/IN4/ENB
    v
L298N driver --> Motor A and Motor B
```