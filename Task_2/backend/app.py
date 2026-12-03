
from flask import Flask, request, jsonify, send_from_directory
import requests
import os

app = Flask(__name__)

# ESP32 IP address from Arduino Serial Monitor
ESP32_URL = "http://10.xxx.xx.xx/led"

# Frontend folder path
FRONTEND_DIR = os.path.join(
    os.path.dirname(__file__),
    "..",
    "frontend"
)


# Serve HTML frontend
@app.route("/")
def home():
    return send_from_directory(FRONTEND_DIR, "index.html")

@app.route("/api/led", methods=["POST"])
def control_led():

    print("LED API CALLED!")

    data = request.get_json(silent=True)

    print("Received data:", data)

    if not isinstance(data, dict):
        return jsonify({"success": False, "message": "Invalid JSON"}), 400

    color = data.get("color")
    power = data.get("power")

    print("Color:", color)
    print("Power:", power)

    # Keep the remaining code unchanged

    # Validate LED color
    if color not in ["red", "green"]:
        return jsonify({
            "success": False,
            "message": "Invalid LED color"
        }), 400

    # Validate LED power
    if not isinstance(power, bool):
        return jsonify({
            "success": False,
            "message": "Invalid LED power status"
        }), 400

    # Convert Boolean into ON / OFF
    state = "ON" if power else "OFF"

    try:

        # Forward commands to ESP32
        response = requests.post(
            ESP32_URL,
            data={
                "color": color,
                "state": state
            },
            timeout=3
        )

        # Check ESP32 response
        response.raise_for_status()

        return jsonify({
            "success": True,
            "color": color,
            "power": state,
            "message": response.text
        })

    except requests.RequestException as error:

        return jsonify({
            "success": False,
            "message": "ESP32 connection failed",
            "error": str(error)
        }), 502


# Start Flask server
if __name__ == "__main__":

    app.run(
        host="0.0.0.0",
        port=5000,
        debug=True
    )
