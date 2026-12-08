# MIT Internship – Internet of Things (IoT)

Welcome to the project repository for the **MIT Internship in the Internet of Things (IoT) domain**. This repository contains the hardware, firmware, backend, and frontend implementations developed during the internship.

## Internship Overview

The internship focuses on practical IoT development using microcontrollers, sensors, motor drivers, wireless communication, web interfaces, and mobile applications.

Team members collaborate to design, implement, test, and document real-world IoT systems.

## Project Tasks

| Task | Project | Technologies |
|---|---|---|
| [Task 2](./Task_2/) | Wi-Fi Controlled Red and Green LEDs | NodeMCU, Flask, HTML, CSS, JavaScript |
| [Task 3](./Task_3/) | Two-Motor Robot Web Controller | NodeMCU, L298N, Flask, HTML, JavaScript |
| [Task 4](./Task_4/) | Smartphone-Controlled Two-Motor Robot | NodeMCU, L298N, Flask, Flutter |

Each task directory contains its respective source code, setup instructions, firmware, and project documentation.

## Technologies and Tools

| Category | Technologies |
|---|---|
| Programming Languages | C++, Python, JavaScript, Dart |
| Microcontrollers | ESP8266 NodeMCU |
| Embedded Programming | Arduino IDE |
| Motor Control | L298N Dual H-Bridge |
| Backend | Python Flask |
| Web Frontend | HTML, CSS, JavaScript |
| Mobile Frontend | Flutter |
| Communication | HTTP, JSON, Wi-Fi |
| Development Tools | VS Code, Git, GitHub |

## Repository Structure

```text
MIT-Intern/
│
├── Task_2/
│   ├── backend/
│   │   ├── app.py
│   │   └── requirements.txt
│   ├── frontend/
│   │   └── index.html
│   ├── nodemcu/
│   │   └── led.ino
│   └── README.md
│
├── Task_3/
│   ├── backend/
│   │   ├── app.py
│   │   └── requirements.txt
│   ├── frontend/
│   │   └── index.html
│   ├── nodemcu/
│   │   └── twomotor.ino
│   └── README.md
│
├── Task_4/
│   ├── backend/
│   │   ├── app.py
│   │   └── requirements.txt
│   ├── frontend/
│   │   └── robot_controller/
│   ├── nodemcu/
│   │   └── twomotor.ino
│   └── README.md
│
└── README.md
```

## Task 2 – LED Control System

Task 2 demonstrates remote LED control through a mobile-friendly web interface.

### Features

- Controls red and green LEDs.
- Uses separate toggles for LED color and power.
- Serves the interface using a Flask backend.
- Sends commands from the browser to a NodeMCU through HTTP.
- Demonstrates Wi-Fi communication and embedded GPIO control.

### Hardware Requirements

- NodeMCU ESP8266-12E
- Red LED
- Green LED
- Breadboard
- Resistors
- Jumper wires

For wiring, setup, and access instructions, refer to the [Task 2 Documentation](./Task_2/README.md).

## Task 3 – Two-Motor Web Robot Controller

Task 3 demonstrates Wi-Fi-based robot movement using a web interface.

### Features

- Forward, backward, left, and right movement controls.
- Independent speed sliders for each motor.
- Quick Stop control.
- Flask command and status APIs.
- Automatic motor stop when commands are lost or Wi-Fi disconnects.
- Motor braking when the robot stops or changes direction.

### Hardware Requirements

- NodeMCU ESP8266-12E
- L298N Dual H-Bridge Motor Driver
- Two DC Motors
- Robot Chassis
- Wheels
- External Motor Battery Supply

For the complete connection diagram and setup instructions, refer to the [Task 3 Documentation](./Task_3/README.md).

## Task 4 – Flutter Smartphone Robot Controller

Task 4 introduces a Flutter-based mobile application for controlling a two-motor robot.

### Features

- Touch joystick for movement control.
- Adjustable motor speed.
- Quick Stop button.
- Server and NodeMCU connection indicators.
- Connection monitoring through Flask status APIs.
- Android APK support and optional Flutter Web support.

### Hardware Requirements

- NodeMCU ESP8266-12E
- L298N Dual H-Bridge Motor Driver
- Two DC Gear Motors
- Robot Chassis
- External Motor Battery Supply
- Android Phone or Supported Flutter Device

For architecture, firmware, Flutter setup, wiring, and troubleshooting, refer to the [Task 4 Documentation](./Task_4/README.md).

## System Workflow

The following architecture illustrates the communication flow between the controller, backend, microcontroller, and motor driver.

```text
Phone or Browser
       |
       | HTTP / JSON Commands
       v
Flask Backend
       |
       | NodeMCU Polling
       v
NodeMCU ESP8266
       |
       | GPIO / PWM Signals
       v
L298N Motor Driver
       |
       v
DC Motors
```

The browser or Flutter application sends commands to the Flask backend. The Flask server stores and validates the latest command. The NodeMCU retrieves the command through HTTP and controls the connected hardware accordingly.

## General Setup Instructions

### 1. Clone the Repository

```bash
git clone https://github.com/gitwithvaishu/MIT-Intern.git
cd MIT-Intern
```

### 2. Configure Wi-Fi and Flask

Update the Wi-Fi credentials and Flask computer IP address in the relevant NodeMCU firmware before uploading it.

Example:

```cpp
const char* WIFI_SSID = "YOUR_WIFI_NAME";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";
const char* SERVER_IP = "YOUR_COMPUTER_LAN_IP";
```

**Security Note:** Keep actual Wi-Fi passwords and sensitive credentials private. Never commit personal credentials to GitHub.

### 3. Install Arduino Support

1. Install Arduino IDE.
2. Add the ESP8266 board package.
3. Select the NodeMCU 1.0 (ESP-12E Module) board.
4. Install the required Arduino libraries.
5. Select the correct serial port.
6. Upload the firmware to the NodeMCU.

### 4. Start the Flask Backend

Navigate to the required task's backend directory.

Example for Task 2:

```bash
cd Task_2/backend
```

Create a Python virtual environment:

```bash
python -m venv .venv
```

Activate the environment.

**Windows PowerShell:**

```powershell
.venv\Scripts\Activate.ps1
```

**Linux / macOS:**

```bash
source .venv/bin/activate
```

Install dependencies and start the server:

```bash
python -m pip install -r requirements.txt
python app.py
```

Repeat the process in the respective backend directory for Task 3 or Task 4.

Make sure the NodeMCU, Flask computer, and controller device are connected to the same Wi-Fi network.

### 5. Access the Web or Mobile Interface

**Web Interface**

```text
http://<COMPUTER_LAN_IP>:5000
```

**Flutter Web Interface**

```text
http://<COMPUTER_LAN_IP>:8080
```

Replace `<COMPUTER_LAN_IP>` with the actual IP address of the computer running the server.

**Note:** Avoid using `localhost` or `127.0.0.1` when accessing the application from another device, as these addresses refer to the device itself.

## Contributors

This repository is collaboratively maintained by the internship team.

| Contributor | GitHub Profile |
|---|---|
| Ash | [@Ash-Misty](https://github.com/Ash-Misty) |
| Vaishnavi P | [@gitwithvaishu](https://github.com/gitwithvaishu) |
| Nishasri A | [@Nishasri10](https://github.com/Nishasri10) |
| Santhiya S | [@Santhi-ya]((https://github.com/Santhi-ya) |
| Snow Selva Rafika | [@Rafika05](https://github.com/Rafika05) |

Contributions are made through collaborative development, task implementation, code improvements, documentation, commits, and pull requests.

Additional team members can be included as they contribute to the repository.

## Contributing

We welcome contributions from all team members.

1. Fork or clone the repository.
2. Create a new feature branch:

```bash
git checkout -b feature/task-name
```

3. Implement and test the changes.
4. Stage and commit the changes:

```bash
git add .
git commit -m "docs: describe the change"
```

5. Push the branch:

```bash
git push origin feature/task-name
```

6. Open a Pull Request for review and integration.

## Repository

**GitHub Repository:** [MIT-Intern](https://github.com/gitwithvaishu/MIT-Intern)

## Acknowledgement

We sincerely thank **MIT and our internship trainers** for providing us with the opportunity to explore, develop, and implement practical solutions in the Internet of Things domain.

This repository represents our collective learning, experimentation, teamwork, and technical progress throughout the internship.

---

**MIT Internship | Internet of Things (IoT)**

*Learn • Build • Experiment • Collaborate*
