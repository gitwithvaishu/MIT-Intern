
from flask import Flask, request, jsonify, send_from_directory
from pathlib import Path
from datetime import datetime
import threading
import time

# ==========================================
# APPLICATION CONFIGURATION
# ==========================================

BASE_DIR = Path(__file__).resolve().parent
FRONTEND_DIR = BASE_DIR.parent / "frontend"

app = Flask(__name__)

# ==========================================
# MOTOR STATE
# ==========================================

motor = {
    "direction": "stop",
    "speedA": 70,
    "speedB": 70,
    "last_seen": None
}

motor_lock = threading.Lock()

NODEMCU_TIMEOUT = 5

VALID_DIRECTIONS = {
    "forward",
    "backward",
    "left",
    "right",
    "stop"
}


# ==========================================
# FRONTEND
# ==========================================

@app.route("/")
def home():
    return send_from_directory(FRONTEND_DIR, "index.html")


# ==========================================
# RECEIVE COMMAND FROM FRONTEND
# ==========================================

@app.route("/api/motor", methods=["POST"])
def receive_motor_command():

    data = request.get_json(silent=True)

    if not isinstance(data, dict):
        return jsonify({
            "success": False,
            "message": "Invalid JSON request"
        }), 400

    direction = data.get("direction")
    speedA = data.get("speedA")
    speedB = data.get("speedB")

    # Validate direction
    if not isinstance(direction, str):
        return jsonify({
            "success": False,
            "message": "Direction must be a string"
        }), 400

    direction = direction.lower()

    if direction not in VALID_DIRECTIONS:
        return jsonify({
            "success": False,
            "message": "Invalid direction"
        }), 400

    # Validate motor speeds
    for name, value in (
        ("speedA", speedA),
        ("speedB", speedB)
    ):

        if isinstance(value, bool) or not isinstance(value, (int, float)):
            return jsonify({
                "success": False,
                "message": f"{name} must be a number"
            }), 400

        if not float(value).is_integer():
            return jsonify({
                "success": False,
                "message": f"{name} must be a whole number"
            }), 400

        if not 0 <= value <= 100:
            return jsonify({
                "success": False,
                "message": f"{name} must be between 0 and 100"
            }), 400

    speedA = int(speedA)
    speedB = int(speedB)

    # Stop means both motors stop
    if direction == "stop":
        speedA = 0
        speedB = 0

    # Update motor state
    with motor_lock:

        motor["direction"] = direction
        motor["speedA"] = speedA
        motor["speedB"] = speedB

    print("\n========== MOTOR COMMAND ==========")
    print(f"Direction : {direction}")
    print(f"Motor A   : {speedA}%")
    print(f"Motor B   : {speedB}%")
    print(f"Time      : {datetime.now()}")
    print("===================================")

    return jsonify({
        "success": True,
        "message": "Motor command updated",
        "direction": direction,
        "speedA": speedA,
        "speedB": speedB
    })


# ==========================================
# SEND JSON COMMAND TO NODEMCU
# ==========================================

@app.route("/command", methods=["GET"])
@app.route("/api/command", methods=["GET"])
def send_motor_command():

    with motor_lock:

        direction = motor["direction"]
        speedA = motor["speedA"]
        speedB = motor["speedB"]

        # Record successful NodeMCU polling
        motor["last_seen"] = time.time()

    response = {
        "direction": direction,
        "speedA": speedA,
        "speedB": speedB
    }

    print(
        f"[NODEMCU] {direction} | "
        f"A: {speedA}% | B: {speedB}%"
    )

    return jsonify(response), 200, {
        "Cache-Control": "no-store",
        "Pragma": "no-cache"
    }


# ==========================================
# FRONTEND STATUS
# ==========================================

@app.route("/api/status", methods=["GET"])
def status():

    with motor_lock:

        direction = motor["direction"]
        speedA = motor["speedA"]
        speedB = motor["speedB"]
        last_seen = motor["last_seen"]

    connected = (
        last_seen is not None
        and time.time() - last_seen < NODEMCU_TIMEOUT
    )

    return jsonify({
        "server_connected": True,
        "nodemcu_connected": connected,
        "direction": direction,
        "speedA": speedA,
        "speedB": speedB
    })


# ==========================================
# HEALTH CHECK
# ==========================================

@app.route("/health", methods=["GET"])
def health():

    return jsonify({
        "server": "running",
        "message": "Two Motor Robot Backend Working"
    })


# ==========================================
# START SERVER
# ==========================================

if __name__ == "__main__":

    print("\n======================================")
    print("       TWO MOTOR ROBOT SERVER")
    print("======================================")

    print("Frontend : http://127.0.0.1:5000")
    print("Motor API: /api/motor")
    print("Command  : /command")
    print("Status   : /api/status")
    print("Health   : /health")

    print("======================================\n")

    app.run(
        host="0.0.0.0",
        port=5000,
        debug=False,
        threaded=True
    )
