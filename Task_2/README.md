# Task 2: Mobile LED Controller

Control a red or green LED from a mobile web browser using a NodeMCU ESP8266-12E, a Flask backend, and a web interface.

## Project overview

This project has three parts:

1. **NodeMCU firmware** (`nodemcu/led.ino`) connects the ESP8266 to Wi-Fi and runs an HTTP server.
2. **Flask backend** (`backend/app.py`) serves the web page and forwards commands to the NodeMCU.
3. **Web interface** (`frontend/index.html`) provides two toggles:
   - **LED Color:** off selects red; on selects green.
   - **LED Power:** off turns both LEDs off; on turns on the LED selected by the color toggle.

The phone, computer running Flask, and NodeMCU must be on the same Wi-Fi network. The ESP8266 supports 2.4 GHz Wi-Fi.

## Components

- NodeMCU ESP8266-12E development board
- One red LED and one green LED
- Breadboard and jumper wires
- Two current-limiting resistors (220–330 ohms, one per LED)
- Computer to run the Flask backend
- Phone or other device with a web browser

> Use a separate resistor in series with each LED. NodeMCU GPIO pins use 3.3 V and are not 5 V tolerant.

## Wiring diagram

Connect each LED's anode (long leg) to its GPIO pin through a resistor. Connect each cathode (short leg, usually the flat side) to NodeMCU GND.

```text
NodeMCU ESP8266                         Breadboard

D1 / GPIO5  ----[220-330 ohm]---->|---- GND
                                  RED LED

D2 / GPIO4  ----[220-330 ohm]---->|---- GND
                                  GREEN LED

NodeMCU GND ---------------------------- common ground rail
```

`>|` represents an LED. Its anode is on the resistor/GPIO side and its cathode is on the GND side. The two LED cathodes may share a breadboard ground rail connected to NodeMCU GND. Do not connect an LED directly to a GPIO pin without a resistor.

| LED | NodeMCU pin | Firmware definition |
| --- | --- | --- |
| Red | D1 (GPIO5) | `RED_LED` |
| Green | D2 (GPIO4) | `GREEN_LED` |
| Both LED cathodes | GND | Common ground |

## Project photos

After uploading the images to this `Task_2` folder with the filenames below, they will appear here:

| Red LED selected | Green LED selected |
| --- | --- |
| ![Hardware with the red LED selected](./project-red.jpeg) | ![Hardware with the green LED selected](./project-green.jpeg) |

**Web interface**

![LED Control System web interface](./led-control-ui.png)

## Setup and start

### 1. Configure and upload the NodeMCU firmware

1. Install the Arduino IDE and add the ESP8266 board package.
2. Select **NodeMCU 1.0 (ESP-12E Module)** and the correct serial port.
3. Open `nodemcu/led.ino`.
4. Replace the sample `ssid` and `password` values with your Wi-Fi credentials. Keep your credentials private; do not commit real passwords to the repository.
5. Upload the sketch to the NodeMCU.
6. Open the Arduino Serial Monitor at **9600 baud**. Wait for `WIFI CONNECTED` and note the `ESP8266 IP` shown there.

### 2. Configure the Flask backend

In `backend/app.py`, replace the placeholder `ESP32_URL` with the IP address printed by the NodeMCU, keeping the `/led` path:

```python
ESP32_URL = "http://<NODEMCU_IP>/led"
```

Despite the variable name, this must be the **ESP8266 NodeMCU's** IP address. If the NodeMCU gets a different IP after reconnecting, update this value.

### 3. Install and run the backend

Run these commands from the repository root.

**Windows PowerShell:**

```powershell
cd Task_2\backend
py -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python app.py
```

**macOS / Linux:**

```bash
cd Task_2/backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python app.py
```

The Flask server listens on port `5000` and serves the web interface at `/`.

### 4. Open the interface on your phone

Find your computer's local-network IP address (`ipconfig` on Windows or `ip addr` on Linux), then open this address in your phone's browser:

```text
http://<COMPUTER_LAN_IP>:5000
```

Use the computer's LAN IP, not `localhost` or `127.0.0.1`; those refer to the phone itself when entered on the phone. Keep the computer, phone, and NodeMCU on the same Wi-Fi network. If needed, allow local connections to port `5000` through the computer's firewall.

This Flask development server is intended for a trusted local network, not direct exposure to the internet.

## How it works

```text
Mobile browser
    |  POST /api/led (JSON: color and power)
    v
Flask backend on computer
    |  POST /led (form: color and ON/OFF state)
    v
NodeMCU ESP8266
    |  D1/GPIO5 or D2/GPIO4
    v
Selected LED
```

The page sends the selected color and power state to Flask. Flask forwards the command to the NodeMCU, which switches both GPIO outputs off before enabling the selected LED. When power is off, both LEDs remain off regardless of the selected color.

## Troubleshooting

- **NodeMCU does not connect:** Check the Wi-Fi name and password. Use a 2.4 GHz network and check the Serial Monitor at 9600 baud.
- **The page opens but the physical LED does not change:** Check that `ESP32_URL` contains the current NodeMCU IP and `/led`, and that the NodeMCU and computer are on the same network.
- **The phone cannot open the page:** Use the computer's LAN IP and port `5000`, not `localhost`. Check the firewall and Wi-Fi client isolation settings.
- **The wrong LED lights or neither lights:** Check the D1/red and D2/green wiring, LED polarity, resistor connections, and shared GND.

The Wi-Fi status text currently shown on the page is static. Use the NodeMCU Serial Monitor to confirm the actual Wi-Fi connection.
