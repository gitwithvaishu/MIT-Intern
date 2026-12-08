from flask import Flask, request, jsonify, send_from_directory, make_response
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

# Maximum time (seconds) without a NodeMCU request before it is
# considered disconnected.
NODEMCU_TIMEOUT = 5

# ==========================================
# MOTOR STATE
# ==========================================

motor = {
    "direction": "stop",
    "speedA": 0,
    "speedB": 0,
    "last_seen": None
}

motor_lock = threading.Lock()

VALID_DIRECTIONS = {
    "forward",
    "backward",
    "left",
    "right",
    "stop"
}

# ==========================================
# CORS SUPPORT
# ==========================================
# Required when the Flutter app runs as Flutter Web in a browser.
# Native Android/iOS Flutter apps do not enforce browser CORS rules.

@app.after_request
def add_cors_headers(response):
    response.headers["Access-Control-Allow-Origin"] = "*"
    response.headers["Access-Control-Allow-Headers"] = (
        "Content-Type, Authorization"
    )
    response.headers["Access-Control-Allow-Methods"] = (
        "GET, POST, OPTIONS"
    )
    response.headers["Access-Control-Max-Age"] = "86400"
    return response


# ==========================================
# COMMON HELPERS
# ==========================================

def api_error(message, status_code=400):
    return jsonify({
        "success": False,
        "message": message
    }), status_code


def get_motor_snapshot():
    """Return a thread-safe copy of the current motor state."""
    with motor_lock:
        return {
            "direction": motor["direction"],
            "speedA": motor["speedA"],
            "speedB": motor["speedB"],
            "last_seen": motor["last_seen"]
        }


# ==========================================
# FRONTEND
# ==========================================

@app.route("/", methods=["GET"])
def home():
    index_file = FRONTEND_DIR / "index.html"

    if not index_file.exists():
        return (
            "Frontend index.html was not found. "
            "Check the FRONTEND_DIR path in app.py.",
            404
        )

    return send_from_directory(FRONTEND_DIR, "index.html")


# ==========================================
# RECEIVE COMMAND FROM FLUTTER FRONTEND
# ==========================================

@app.route("/api/motor", methods=["POST", "OPTIONS"])
def receive_motor_command():

    # Browser preflight request (Flutter Web).
    if request.method == "OPTIONS":
        return make_response("", 204)

    data = request.get_json(silent=True)

    if not isinstance(data, dict):
        return api_error("Invalid JSON request. Send a JSON object.")

    direction = data.get("direction")
    speedA = data.get("speedA")
    speedB = data.get("speedB")

    # Validate direction.
    if not isinstance(direction, str):
        return api_error("Direction must be a string.")

    direction = direction.strip().lower()

    if direction not in VALID_DIRECTIONS:
        return api_error(
            "Invalid direction. Use forward, backward, left, right or stop."
        )

    # Validate both motor speeds.
    for name, value in (("speedA", speedA), ("speedB", speedB)):

        # bool is a subclass of int in Python, so reject it explicitly.
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            return api_error(f"{name} must be a number.")

        if not float(value).is_integer():
            return api_error(f"{name} must be a whole number.")

        if not 0 <= value <= 100:
            return api_error(f"{name} must be between 0 and 100.")

    speedA = int(speedA)
    speedB = int(speedB)

    # A stop command always forces both motors to zero.
    if direction == "stop":
        speedA = 0
        speedB = 0

    # Update shared state safely.
    with motor_lock:
        motor["direction"] = direction
        motor["speedA"] = speedA
        motor["speedB"] = speedB

    print("\n========== FLUTTER MOTOR COMMAND ==========")
    print(f"Direction : {direction}")
    print(f"Motor A   : {speedA}%")
    print(f"Motor B   : {speedB}%")
    print(f"Time      : {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print("===========================================\n")

    return jsonify({
        "success": True,
        "message": "Motor command updated",
        "direction": direction,
        "speedA": speedA,
        "speedB": speedB
    }), 200


# ==========================================
# SEND JSON COMMAND TO NODEMCU
# ==========================================

@app.route("/command", methods=["GET"])
@app.route("/api/command", methods=["GET"])
def send_motor_command():

    # Arduino sketch polls this endpoint. Keep its JSON keys unchanged.
    with motor_lock:
        direction = motor["direction"]
        speedA = motor["speedA"]
        speedB = motor["speedB"]

        # A request from the NodeMCU confirms that it is communicating
        # with the Flask server.
        motor["last_seen"] = time.time()

    response = {
        "direction": direction,
        "speedA": speedA,
        "speedB": speedB
    }

    print(
        f"[NODEMCU] {direction} | "
        f"Motor A: {speedA}% | Motor B: {speedB}%"
    )

    return jsonify(response), 200, {
        "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
        "Pragma": "no-cache",
        "Expires": "0"
    }


# ==========================================
# FRONTEND CONNECTION STATUS
# ==========================================

@app.route("/api/status", methods=["GET"])
def status():

    with motor_lock:
        direction = motor["direction"]
        speedA = motor["speedA"]
        speedB = motor["speedB"]
        last_seen = motor["last_seen"]

    now = time.time()

    nodemcu_connected = (
        last_seen is not None
        and (now - last_seen) < NODEMCU_TIMEOUT
    )

    # The server is connected if this endpoint can return a response.
    # The NodeMCU status is based on its recent /api/command polling.
    return jsonify({
        "server_connected": True,
        "nodemcu_connected": nodemcu_connected,
        "direction": direction,
        "speedA": speedA,
        "speedB": speedB,
        "last_seen": (
            datetime.fromtimestamp(last_seen).isoformat()
            if last_seen is not None else None
        )
    }), 200


# ==========================================
# HEALTH CHECK
# ==========================================

@app.route("/health", methods=["GET"])
@app.route("/api/health", methods=["GET"])
def health():

    return jsonify({
        "success": True,
        "server": "running",
        "message": "Two Motor Robot Backend Working",
        "time": datetime.now().isoformat()
    }), 200


# ==========================================
# API NOT FOUND
# ==========================================

@app.errorhandler(404)
def not_found(error):
    if request.path.startswith("/api/") or request.path == "/command":
        return api_error("API endpoint not found.", 404)
    return "Page not found.", 404


# ==========================================
# START SERVER
# ==========================================

if __name__ == "__main__":

    print("\n======================================")
    print("       TWO MOTOR ROBOT SERVER")
    print("======================================")
    print("Frontend : http://127.0.0.1:5000")
    print("Motor API: POST /api/motor")
    print("Command  : GET  /api/command")
    print("Status   : GET  /api/status")
    print("Health   : GET  /health")
    print("======================================\n")

    app.run(
        host="0.0.0.0",
        port=5000,
        debug=False,
        threaded=True
    )
