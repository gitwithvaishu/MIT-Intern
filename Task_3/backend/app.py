
from flask import Flask, request, jsonify, send_from_directory
from pathlib import Path
from datetime import datetime
import threading
import time

# ==================================
# APPLICATION CONFIGURATION
# ==================================

BASE_DIR = Path(__file__).resolve().parent
FRONTEND_DIR = BASE_DIR.parent / "frontend"

app = Flask(__name__)

# ==================================
# MOTOR STATE
# ==================================

motor = {
    "left_speed": 0,
    "right_speed": 0,
    "last_seen": None
}

motor_lock = threading.Lock()

NODEMCU_TIMEOUT = 5


# ==================================
# FRONTEND
# ==================================

@app.route("/")
def home():

    return send_from_directory(
        FRONTEND_DIR,
        "index.html"
    )


# ==================================
# RECEIVE MOTOR COMMAND
# ==================================

@app.route("/api/motor", methods=["POST"])
def receive_motor_command():

    data = request.get_json(silent=True)

    if not isinstance(data, dict):

        return jsonify({
            "success": False,
            "message": "Invalid JSON request"
        }), 400

    left = data.get("left_speed")
    right = data.get("right_speed")

    for name, value in (
        ("left_speed", left),
        ("right_speed", right)
    ):

        if isinstance(value, bool) or not isinstance(
            value, (int, float)
        ):

            return jsonify({
                "success": False,
                "message": f"{name} must be a number"
            }), 400

        if not float(value).is_integer():

            return jsonify({
                "success": False,
                "message": f"{name} must be a whole number"
            }), 400

        if not -100 <= value <= 100:

            return jsonify({
                "success": False,
                "message": f"{name} must be between -100 and 100"
            }), 400

    left = int(left)
    right = int(right)

    with motor_lock:

        motor["left_speed"] = left
        motor["right_speed"] = right

    print("\n========== MOTOR COMMAND ==========")

    print(f"Left Motor : {left}%")
    print(f"Right Motor: {right}%")
    print(f"Time       : {datetime.now()}")

    print("===================================")

    return jsonify({
        "success": True,
        "message": "Motor command updated",
        "left_speed": left,
        "right_speed": right
    })


# ==================================
# SEND COMMAND TO NODEMCU
# ==================================

@app.route("/api/command", methods=["GET"])
def send_motor_command():

    with motor_lock:

        left = motor["left_speed"]
        right = motor["right_speed"]

        motor["last_seen"] = time.time()

    command = f"{left},{right}"

    print(f"[NODEMCU] Command: {command}")

    return command, 200, {
        "Content-Type": "text/plain",
        "Cache-Control": "no-store"
    }


# ==================================
# FRONTEND STATUS
# ==================================

@app.route("/api/status", methods=["GET"])
def status():

    with motor_lock:

        left = motor["left_speed"]
        right = motor["right_speed"]

        last_seen = motor["last_seen"]

    connected = (
        last_seen is not None
        and time.time() - last_seen < NODEMCU_TIMEOUT
    )

    return jsonify({
        "wifi_connected": connected,
        "left_speed": left,
        "right_speed": right
    })


# ==================================
# HEALTH CHECK
# ==================================

@app.route("/health", methods=["GET"])
def health():

    return jsonify({
        "server": "running",
        "message": "Two motor Flask backend is working"
    })


# ==================================
# START SERVER
# ==================================

if __name__ == "__main__":

    print("\n====================================")
    print("       TWO MOTOR CONTROL SERVER")
    print("====================================")

    print("Website : http://127.0.0.1:5000")
    print("Motor   : /api/motor")
    print("Command : /api/command")
    print("Status  : /api/status")
    print("====================================\n")

    app.run(
        host="0.0.0.0",
        port=5000,
        debug=False,
        threaded=True
    )
