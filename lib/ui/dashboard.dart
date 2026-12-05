import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import 'report_completion.dart'; // Import the new screen

enum AppState { disconnected, connected, analyzing }

class DashboardScreen extends StatefulWidget {
  final bool isMockMode;

  const DashboardScreen({Key? key, required this.isMockMode}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  AppState _currentState = AppState.disconnected;
  String _locationData = "Fetching GPS...";
  bool _isConnecting = false;

  Timer? _telemetryTimeout;
  String? _lastPayload;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentPayload = Provider.of<String?>(context);

    // If connected/analyzing and we receive a new payload, reset the timeout timer.
    if ((_currentState == AppState.connected || _currentState == AppState.analyzing) &&
        currentPayload != _lastPayload && currentPayload != null) {
      _lastPayload = currentPayload;
      _resetTelemetryTimeout();
    }
  }

  void _resetTelemetryTimeout() {
    _telemetryTimeout?.cancel();
    _telemetryTimeout = Timer(const Duration(seconds: 5), () {
      if (mounted && (_currentState == AppState.analyzing || _currentState == AppState.connected)) {
        setState(() {
          _currentState = AppState.disconnected;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Jetson connection lost. Telemetry stream stopped."),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 4),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _telemetryTimeout?.cancel();
    super.dispose();
  }

  Future<void> _fetchLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(() => _locationData = "Location services disabled.");
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        setState(() => _locationData = "Location permissions denied");
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      setState(() => _locationData = "Location permissions permanently denied");
      return;
    }

    Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
    setState(() {
      _locationData = "${position.latitude.toStringAsFixed(4)}° N,\n${position.longitude.toStringAsFixed(4)}° E";
    });
  }

  Future<void> _onConnectPressed() async {
    setState(() {
      _isConnecting = true;
    });

    try {
      // Direct GET request to verify Jetson backend is reachable with a 4s timeout
      final request = http.Request('GET', Uri.parse('http://10.11.9.101:8000/telemetry'));
      final response = await http.Client().send(request).timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        setState(() {
          _currentState = AppState.connected;
          _isConnecting = false;
        });
        _resetTelemetryTimeout();
      } else {
        throw Exception('Bad status code: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isConnecting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Jetson unreachable. Check Wi-Fi and api_server.py."),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  void _onAnalyzePressed() {
    setState(() {
      _currentState = AppState.analyzing;
    });
    _fetchLocation();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _buildCurrentScreen(),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_currentState) {
      case AppState.disconnected:
        return _buildDisconnectedScreen();
      case AppState.connected:
        return _buildConnectedScreen();
      case AppState.analyzing:
        return _buildResultsScreen();
    }
  }

  BoxDecoration _buildLightGradientBackground() {
    return BoxDecoration(
      gradient: LinearGradient(
        colors: [Colors.white, Colors.blue.shade50, Colors.blue.shade100],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
    );
  }

  // ==========================================
  // SCREEN 1: DISCONNECTED
  // ==========================================
  Widget _buildDisconnectedScreen() {
    return Container(
      width: double.infinity,
      decoration: _buildLightGradientBackground(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.water_drop, size: 80, color: Colors.blue),
          const SizedBox(height: 10),
          Text(
            'NeerDrishtiy',
            style: GoogleFonts.montserrat(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0D47A1),
            ),
          ),
          Text(
            'Water Diagnostic System',
            style: GoogleFonts.montserrat(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1565C0),
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            '— by Vyoka Labs Pvt. Ltd. —',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 15),
          const Text(
            'Pure Water... Healthy Tomorrow',
            style: TextStyle(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.blue),
          ),
          const SizedBox(height: 60),

          Container(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  spreadRadius: 2,
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text('Status:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Not Connected',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.red),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Connect to Jetson and sensors\nto begin analysis.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: ElevatedButton.icon(
              onPressed: _isConnecting ? null : _onConnectPressed,
              icon: _isConnecting
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
                  : const Icon(Icons.link),
              label: Text(
                _isConnecting ? 'Connecting...' : 'Connect',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.blue.shade300,
                minimumSize: const Size(double.infinity, 60),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                elevation: 5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SCREEN 2: CONNECTED
  // ==========================================
  Widget _buildConnectedScreen() {
    return Container(
      width: double.infinity,
      decoration: _buildLightGradientBackground(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.water_drop, size: 80, color: Colors.blue),
          const SizedBox(height: 10),
          Text(
            'NeerDrishtiy',
            style: GoogleFonts.montserrat(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF0D47A1),
            ),
          ),
          Text(
            'Water Diagnostic System',
            style: GoogleFonts.montserrat(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1565C0),
            ),
          ),
          const SizedBox(height: 50),

          Container(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.green.shade100,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.green.shade300),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, color: Colors.green.shade700),
                const SizedBox(width: 10),
                Column(
                  children: [
                    Text('Connected Successfully!', style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 16)),
                    Text('Sensors are ready', style: TextStyle(color: Colors.green.shade700, fontSize: 12))
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: ElevatedButton.icon(
              onPressed: _onAnalyzePressed,
              icon: const Icon(Icons.science),
              label: const Column(
                children: [
                  Text('Analyze', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  Text('Process live sensor stream', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
                ],
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 90),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // SCREEN 3: WATER ANALYSIS RESULTS
  // ==========================================
  Widget _buildResultsScreen() {
    final rawPayload = context.watch<String?>();
    
    String liveTds = "Waiting for sensor...";
    String? liveTemp;
    String? liveEc;
    String? liveSalinity;

    if (rawPayload != null) {
      try {
        final Map<String, dynamic> data = jsonDecode(rawPayload);
        if (data.containsKey('tds')) liveTds = data['tds'].toString();
        if (data.containsKey('temperature')) liveTemp = data['temperature'].toString();
        if (data.containsKey('ec')) liveEc = data['ec'].toString();
        if (data.containsKey('salinity')) liveSalinity = data['salinity'].toString();
      } catch (e) {
        // Wait gracefully for valid JSON payload
      }
    }

    // Build dynamic list of real sensors only
    List<Widget> sensorCards = [
      _buildListTile(Icons.grain, 'TDS (Live)', liveTds, liveTds == "Waiting for sensor..." ? "" : 'ppm', Colors.blue),
      _buildDivider(),
      _buildListTile(Icons.location_on, 'Location (GPS)', _locationData, '', Colors.red, isMultiLineValue: true),
    ];

    if (liveTemp != null) {
      sensorCards.add(_buildDivider());
      sensorCards.add(_buildListTile(Icons.thermostat, 'Temperature', liveTemp, '°C', Colors.orange));
    }
    if (liveEc != null) {
      sensorCards.add(_buildDivider());
      sensorCards.add(_buildListTile(Icons.bolt, 'Electrical Cond.', liveEc, 'µS/cm', Colors.amber));
    }
    if (liveSalinity != null) {
      sensorCards.add(_buildDivider());
      sensorCards.add(_buildListTile(Icons.water, 'Salinity', liveSalinity, 'mg/L', Colors.teal));
    }

    return Container(
      decoration: _buildLightGradientBackground(),
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    onPressed: () {
                      setState(() {
                         _currentState = AppState.connected;
                      });
                    },
                  ),
                  Expanded(
                    child: Text(
                      'Water Analysis Results',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.montserrat(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
          ),
          
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    decoration: BoxDecoration(
                      color: Colors.green.shade100,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.check_circle, color: Colors.green.shade700),
                            const SizedBox(width: 8),
                            Text(
                              'Analysis Active',
                              style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Streaming live sensor readings:',
                          style: TextStyle(color: Colors.green.shade700, fontSize: 12),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.grey.withOpacity(0.1), spreadRadius: 1, blurRadius: 5),
                      ],
                    ),
                    child: Column(
                      children: sensorCards,
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _currentState = AppState.disconnected;
                      });
                    },
                    icon: const Icon(Icons.link_off),
                    label: const Text('Disconnect', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.black87,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      side: const BorderSide(color: Colors.grey),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                       Navigator.push(
                         context,
                         MaterialPageRoute(
                           builder: (context) => ReportCompletionScreen(
                             tds: liveTds,
                             location: _locationData,
                             ph: null,             // Removed dummy payload
                             turbidity: null,      // Removed dummy payload
                             dissolvedOxygen: null,// Removed dummy payload
                             temperature: liveTemp,
                             ec: liveEc,
                             salinity: liveSalinity,
                           ),
                         ),
                       );
                    },
                    icon: const Icon(Icons.description),
                    label: const Text('Generate PDF', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1565C0),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 1, color: Color(0xFFEEEEEE));
  }

  Widget _buildListTile(IconData icon, String title, String value, String unit, Color iconColor, {bool isMultiLineValue = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 16, color: Colors.black87, fontWeight: FontWeight.w500),
            ),
          ),
          Text(
            unit.isEmpty ? value : '$value $unit',
            textAlign: isMultiLineValue ? TextAlign.right : TextAlign.left,
            style: const TextStyle(fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}