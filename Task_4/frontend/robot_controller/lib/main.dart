import 'package:flutter/material.dart';
import 'dart:math' as math;

void main() {
  runApp(const RobotControlApp());
}

class RobotControlApp extends StatelessWidget {
  const RobotControlApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Robot Control',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF040B1A),
        fontFamily: 'Roboto', // Built-in font, no package needed
        useMaterial3: true,
      ),
      home: const ControlScreen(),
    );
  }
}

class ControlScreen extends StatefulWidget {
  const ControlScreen({Key? key}) : super(key: key);

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  // --- Joystick State ---
  double _joystickX = 0.0;
  double _joystickY = 0.0;
  final double _maxRadius = 60.0;

  // --- Speed State ---
  double _speed = 70.0;

  void _updateJoystick(Offset localPosition, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    double dx = localPosition.dx - center.dx;
    double dy = localPosition.dy - center.dy;
    double distance = math.sqrt(dx * dx + dy * dy);

    if (distance > _maxRadius) {
      dx = (dx / distance) * _maxRadius;
      dy = (dy / distance) * _maxRadius;
    }

    setState(() {
      _joystickX = dx;
      _joystickY = dy;
    });

    // Normalized values (-1.0 to 1.0) — send these to NodeMCU
    double normalizedX = _joystickX / _maxRadius;
    double normalizedY = _joystickY / _maxRadius;
    debugPrint(
        "X: ${normalizedX.toStringAsFixed(2)}, Y: ${normalizedY.toStringAsFixed(2)}, Speed: ${_speed.toInt()}%");
  }

  void _resetJoystick() {
    setState(() {
      _joystickX = 0.0;
      _joystickY = 0.0;
    });
    debugPrint("Joystick Released - STOP");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
            child: Column(
              children: [
                _buildTopBar(),
                const SizedBox(height: 30),
                _buildJoystickArea(),
                const SizedBox(height: 30),
                _buildSpeedControl(),
                const SizedBox(height: 25),
                _buildQuickStopButton(),
                const SizedBox(height: 25),
                // WiFi status bar now placed right above NodeMCU status bar
                _buildWifiStatusBar(),
                const SizedBox(height: 10),
                _buildBottomStatusBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- WiFi Status Bar ---
  Widget _buildWifiStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.5), width: 1.5),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi, color: Colors.greenAccent, size: 20),
          SizedBox(width: 8),
          Text('WiFi Connected',
              style: TextStyle(color: Colors.greenAccent, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 2,
          )
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.smart_toy, color: Colors.cyanAccent, size: 40),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  children: [
                    TextSpan(text: 'Robot ', style: TextStyle(color: Colors.white)),
                    TextSpan(
                        text: 'Control',
                        style: TextStyle(color: Colors.cyanAccent)),
                  ],
                ),
              ),
              Text(
                'Drive • Control • Explore',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.6), fontSize: 12),
              ),
            ],
          ),
          const Spacer(),
          const Icon(Icons.settings, color: Colors.blueAccent, size: 30),
        ],
      ),
    );
  }

  Widget _buildJoystickArea() {
    return Center(
      child: SizedBox(
        width: 250,
        height: 250,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer glow ring
            Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: Colors.blueAccent.withOpacity(0.3), width: 2),
              ),
            ),
            // Inner base circle
            Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0A1B3A),
                border: Border.all(color: Colors.cyanAccent, width: 2),
                boxShadow: [
                  BoxShadow(
                      color: Colors.cyanAccent.withOpacity(0.3),
                      blurRadius: 20)
                ],
              ),
            ),
            // Directional arrows
            const Positioned(
                top: 20,
                child: Icon(Icons.keyboard_arrow_up,
                    size: 40, color: Colors.blueAccent)),
            const Positioned(
                bottom: 20,
                child: Icon(Icons.keyboard_arrow_down,
                    size: 40, color: Colors.blueAccent)),
            const Positioned(
                left: 20,
                child: Icon(Icons.keyboard_arrow_left,
                    size: 40, color: Colors.blueAccent)),
            const Positioned(
                right: 20,
                child: Icon(Icons.keyboard_arrow_right,
                    size: 40, color: Colors.blueAccent)),

            // Movable joystick
            LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onPanStart: (details) =>
                      _updateJoystick(details.localPosition, constraints.biggest),
                  onPanUpdate: (details) =>
                      _updateJoystick(details.localPosition, constraints.biggest),
                  onPanEnd: (details) => _resetJoystick(),
                  child: Container(
                    width: 180,
                    height: 180,
                    color: Colors.transparent,
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(_joystickX, _joystickY),
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                Colors.lightBlueAccent,
                                Colors.blue.shade900,
                              ],
                              center: Alignment.topLeft,
                              radius: 0.9,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.cyanAccent.withOpacity(0.5),
                                blurRadius: 15,
                                spreadRadius: 2,
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedControl() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.5), width: 1.5),
        boxShadow: [
          BoxShadow(color: Colors.blueAccent.withOpacity(0.1), blurRadius: 10)
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.speed, color: Colors.cyanAccent),
              const SizedBox(width: 10),
              const Text('Speed Control',
                  style: TextStyle(color: Colors.white, fontSize: 16)),
              const Spacer(),
              Text('${_speed.toInt()}%',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.cyanAccent,
              inactiveTrackColor: Colors.blueAccent.withOpacity(0.2),
              thumbColor: Colors.lightBlueAccent,
              overlayColor: Colors.cyanAccent.withOpacity(0.2),
              trackHeight: 8,
            ),
            child: Slider(
              value: _speed,
              min: 0,
              max: 100,
              onChanged: (value) {
                setState(() {
                  _speed = value;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStopButton() {
    return GestureDetector(
      onTap: () {
        _resetJoystick();
        setState(() => _speed = 0);
        debugPrint("QUICK STOP TRIGGERED");
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFD32F2F),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: Colors.redAccent, width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.5),
              blurRadius: 20,
              spreadRadius: 2,
            )
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.warning_rounded, color: Colors.white, size: 30),
            SizedBox(width: 10),
            Text(
              'Quick Stop',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  // --- NodeMCU Status Bar (Bottom) ---
  Widget _buildBottomStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.blueAccent.withOpacity(0.5), width: 1.5),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.memory, color: Colors.greenAccent, size: 20),
          SizedBox(width: 8),
          Text('NodeMCU Connected',
              style: TextStyle(color: Colors.greenAccent, fontSize: 14)),
        ],
      ),
    );
  }
}