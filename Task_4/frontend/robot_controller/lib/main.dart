import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
        fontFamily: 'Roboto',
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
  // Laptop IPv4 address running Flask.
  static const String _baseUrl = 'http://10.121.XXX.XX:5000';

  // Joystick state
  double _joystickX = 0.0;
  double _joystickY = 0.0;
  final double _maxRadius = 60.0;

  // Speed slider
  double _speed = 70.0;

  // Connection state
  bool _serverConnected = false;
  bool _nodeConnected = false;

  // Communication
  Timer? _commandTimer;
  Timer? _statusTimer;

  String _currentDirection = 'stop';
  int _currentSpeed = 0;

  bool _screenActive = true;
  bool _checkingStatus = false;

  // Serializes motor commands so Quick Stop cannot be overtaken
  // by an older movement request.
  Future<void> _commandQueue = Future<void>.value();

  // ----------------------------------------------------------------
  // SEND COMMAND TO FLASK
  // ----------------------------------------------------------------

  Future<void> _sendMotorCommand({
    required String direction,
    required int speed,
  }) {
    final int safeSpeed = direction == 'stop' ? 0 : speed.clamp(0, 100);

    final int speedA = safeSpeed;
    final int speedB = safeSpeed;

    // Add each request to the queue in order.
    _commandQueue = _commandQueue
        .then((_) => _postMotorCommand(
              direction: direction,
              speedA: speedA,
              speedB: speedB,
            ))
        .catchError((error) {
      debugPrint('Command queue error: $error');
    });

    return _commandQueue;
  }

  Future<void> _postMotorCommand({
    required String direction,
    required int speedA,
    required int speedB,
  }) async {
    if (!_screenActive) return;

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/motor'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'direction': direction,
              'speedA': speedA,
              'speedB': speedB,
            }),
          )
          .timeout(const Duration(seconds: 3));

      final success = response.statusCode == 200;

      debugPrint('========== FLUTTER COMMAND ==========');
      debugPrint('Direction: $direction');
      debugPrint('Motor A: $speedA');
      debugPrint('Motor B: $speedB');
      debugPrint('Response: ${response.statusCode}');
      debugPrint('=====================================');

      if (mounted) {
        setState(() {
          _serverConnected = success;
          if (!success) {
            _nodeConnected = false;
          }
        });
      }

      if (!success) {
        debugPrint('Motor API error: ${response.body}');
      }
    } catch (e) {
      debugPrint('Motor API connection error: $e');

      if (mounted) {
        setState(() {
          _serverConnected = false;
          _nodeConnected = false;
        });
      }
    }
  }

  // ----------------------------------------------------------------
  // CONNECTION STATUS
  // ----------------------------------------------------------------

  Future<void> _checkConnectionStatus() async {
    if (_checkingStatus) return;

    _checkingStatus = true;

    try {
      final response = await http
          .get(Uri.parse('$_baseUrl/api/status'))
          .timeout(const Duration(seconds: 3));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final Map<String, dynamic> status =
            jsonDecode(response.body) as Map<String, dynamic>;

        setState(() {
          _serverConnected = status['server_connected'] == true;

          _nodeConnected = status['nodemcu_connected'] == true;
        });
      } else {
        setState(() {
          _serverConnected = false;
          _nodeConnected = false;
        });
      }
    } catch (e) {
      debugPrint('Status API error: $e');

      if (mounted) {
        setState(() {
          _serverConnected = false;
          _nodeConnected = false;
        });
      }
    } finally {
      _checkingStatus = false;
    }
  }

  // ----------------------------------------------------------------
  // JOYSTICK POSITION TO FOUR-DIRECTION CONVERSION
  // ----------------------------------------------------------------

  void _processJoystick(double x, double y) {
    final double absX = x.abs();
    final double absY = y.abs();

    final double magnitude = math.sqrt(x * x + y * y).clamp(0.0, 1.0);

    String direction;

    // Dead zone: joystick near centre means STOP.
    if (magnitude < 0.10) {
      direction = 'stop';
    }

    // Vertical movement.
    else if (absY >= absX) {
      if (y < 0) {
        direction = 'forward';
      } else {
        direction = 'backward';
      }
    }

    // Horizontal movement.
    else {
      if (x < 0) {
        direction = 'left';
      } else {
        direction = 'right';
      }
    }

    // Speed is proportional to joystick displacement
    // and the selected speed-slider value.
    final int calculatedSpeed =
        direction == 'stop' ? 0 : (magnitude * _speed).round().clamp(0, 100);

    _currentDirection = direction;
    _currentSpeed = calculatedSpeed;

    debugPrint(
      'JOYSTICK: x=${x.toStringAsFixed(2)}, '
      'y=${y.toStringAsFixed(2)}',
    );

    debugPrint(
      'CONVERTED: $direction | '
      'Speed A: $calculatedSpeed | '
      'Speed B: $calculatedSpeed',
    );

    // Debounce quick joystick movements.
    _commandTimer?.cancel();

    _commandTimer = Timer(
      const Duration(milliseconds: 80),
      () {
        if (!_screenActive) return;

        _sendMotorCommand(
          direction: _currentDirection,
          speed: _currentSpeed,
        );
      },
    );
  }

  // ----------------------------------------------------------------
  // UPDATE JOYSTICK POSITION
  // ----------------------------------------------------------------

  void _updateJoystick(Offset localPosition, Size size) {
    final center = Offset(
      size.width / 2,
      size.height / 2,
    );

    double dx = localPosition.dx - center.dx;
    double dy = localPosition.dy - center.dy;

    final double distance = math.sqrt(dx * dx + dy * dy);

    if (distance > _maxRadius) {
      dx = (dx / distance) * _maxRadius;
      dy = (dy / distance) * _maxRadius;
    }

    setState(() {
      _joystickX = dx;
      _joystickY = dy;
    });

    final double normalizedX = dx / _maxRadius;
    final double normalizedY = dy / _maxRadius;

    _processJoystick(normalizedX, normalizedY);
  }

  // ----------------------------------------------------------------
  // NORMAL JOYSTICK RELEASE
  // ----------------------------------------------------------------

  void _resetJoystick() {
    _commandTimer?.cancel();

    setState(() {
      _joystickX = 0.0;
      _joystickY = 0.0;
    });

    _currentDirection = 'stop';
    _currentSpeed = 0;

    // Stop motors, but preserve the speed slider value.
    _sendMotorCommand(
      direction: 'stop',
      speed: 0,
    );

    debugPrint('JOYSTICK RELEASED: STOP');
  }

  // ----------------------------------------------------------------
  // QUICK STOP
  // ----------------------------------------------------------------

  void _quickStop() {
    // Cancel any pending joystick movement request.
    _commandTimer?.cancel();

    // Reset joystick and slider.
    setState(() {
      _joystickX = 0.0;
      _joystickY = 0.0;
      _speed = 0.0;
    });

    _currentDirection = 'stop';
    _currentSpeed = 0;

    // Send explicit STOP with both motor speeds equal to zero.
    _sendMotorCommand(
      direction: 'stop',
      speed: 0,
    );

    debugPrint('========== QUICK STOP ==========');
    debugPrint('Direction: stop');
    debugPrint('Speed A: 0');
    debugPrint('Speed B: 0');
    debugPrint('================================');
  }

  // ----------------------------------------------------------------
  // SCREEN LIFECYCLE
  // ----------------------------------------------------------------

  @override
  void initState() {
    super.initState();

    _checkConnectionStatus();

    _statusTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _checkConnectionStatus(),
    );
  }

  @override
  void dispose() {
    _screenActive = false;
    _commandTimer?.cancel();
    _statusTimer?.cancel();

    super.dispose();
  }

  // ----------------------------------------------------------------
  // MAIN UI
  // ----------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 10.0,
            ),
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

  // ----------------------------------------------------------------
  // WIFI STATUS BAR
  // ----------------------------------------------------------------

  Widget _buildWifiStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.blueAccent.withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _serverConnected ? Icons.wifi : Icons.wifi_off,
            color: _serverConnected ? Colors.greenAccent : Colors.redAccent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            _serverConnected ? 'WiFi Connected' : 'WiFi Disconnected',
            style: TextStyle(
              color: _serverConnected ? Colors.greenAccent : Colors.redAccent,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------
  // TOP BAR
  // ----------------------------------------------------------------

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.blueAccent.withOpacity(0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.2),
            blurRadius: 15,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.smart_toy,
            color: Colors.cyanAccent,
            size: 40,
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  children: [
                    TextSpan(
                      text: 'Robot ',
                      style: TextStyle(color: Colors.white),
                    ),
                    TextSpan(
                      text: 'Control',
                      style: TextStyle(
                        color: Colors.cyanAccent,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Drive • Control • Explore',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.6),
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const Spacer(),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------
  // JOYSTICK UI
  // ----------------------------------------------------------------

  Widget _buildJoystickArea() {
    return Center(
      child: SizedBox(
        width: 250,
        height: 250,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.blueAccent.withOpacity(0.3),
                  width: 2,
                ),
              ),
            ),
            Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF0A1B3A),
                border: Border.all(
                  color: Colors.cyanAccent,
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withOpacity(0.3),
                    blurRadius: 20,
                  ),
                ],
              ),
            ),
            const Positioned(
              top: 20,
              child: Icon(
                Icons.keyboard_arrow_up,
                size: 40,
                color: Colors.blueAccent,
              ),
            ),
            const Positioned(
              bottom: 20,
              child: Icon(
                Icons.keyboard_arrow_down,
                size: 40,
                color: Colors.blueAccent,
              ),
            ),
            const Positioned(
              left: 20,
              child: Icon(
                Icons.keyboard_arrow_left,
                size: 40,
                color: Colors.blueAccent,
              ),
            ),
            const Positioned(
              right: 20,
              child: Icon(
                Icons.keyboard_arrow_right,
                size: 40,
                color: Colors.blueAccent,
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                return GestureDetector(
                  onPanStart: (details) => _updateJoystick(
                    details.localPosition,
                    constraints.biggest,
                  ),
                  onPanUpdate: (details) => _updateJoystick(
                    details.localPosition,
                    constraints.biggest,
                  ),
                  onPanEnd: (details) => _resetJoystick(),
                  onPanCancel: _resetJoystick,
                  child: Container(
                    width: 180,
                    height: 180,
                    color: Colors.transparent,
                    child: Center(
                      child: Transform.translate(
                        offset: Offset(
                          _joystickX,
                          _joystickY,
                        ),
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
                              ),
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

  // ----------------------------------------------------------------
  // SPEED CONTROL
  // ----------------------------------------------------------------

  Widget _buildSpeedControl() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.blueAccent.withOpacity(0.5),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blueAccent.withOpacity(0.1),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.speed,
                color: Colors.cyanAccent,
              ),
              const SizedBox(width: 10),
              const Text(
                'Speed Control',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Text(
                '${_speed.toInt()}%',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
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

                // Recalculate command if joystick is moving.
                final x = _joystickX / _maxRadius;
                final y = _joystickY / _maxRadius;

                if (x.abs() > 0.01 || y.abs() > 0.01) {
                  _processJoystick(x, y);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------
  // QUICK STOP BUTTON
  // ----------------------------------------------------------------

  Widget _buildQuickStopButton() {
    return GestureDetector(
      onTap: _quickStop,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: 20,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFFD32F2F),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: Colors.redAccent,
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withOpacity(0.5),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(
              Icons.warning_rounded,
              color: Colors.white,
              size: 30,
            ),
            SizedBox(width: 10),
            Text(
              'Quick Stop',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ----------------------------------------------------------------
  // NODEMCU STATUS BAR
  // ----------------------------------------------------------------

  Widget _buildBottomStatusBar() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF081126),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: Colors.blueAccent.withOpacity(0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.memory,
            color: _nodeConnected ? Colors.greenAccent : Colors.redAccent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            _nodeConnected ? 'NodeMCU Connected' : 'NodeMCU Disconnected',
            style: TextStyle(
              color: _nodeConnected ? Colors.greenAccent : Colors.redAccent,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
