import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'report_completion.dart';

enum AppState { disconnected, connected, analyzing }

class DashboardScreen extends StatefulWidget {
  final bool isMockMode;
  const DashboardScreen({super.key, required this.isMockMode});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  AppState _currentState = AppState.disconnected;
  bool _isConnecting = false;

  Timer? _telemetryTimeout;
  String? _lastPayload;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentPayload = Provider.of<String?>(context);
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
        setState(() => _currentState = AppState.disconnected);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Connection lost."), backgroundColor: Colors.red));
      }
    });
  }

  @override
  void dispose() {
    _telemetryTimeout?.cancel();
    super.dispose();
  }

  Future<void> _fetchLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return;
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }
    if (permission == LocationPermission.deniedForever) return;
    // Just request permissions here, no need to store data in this backup file
    await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
  }

  Future<void> _onConnectPressed() async {
    setState(() => _isConnecting = true);
    try {
      final request = http.Request('GET', Uri.parse('http://172.77.1.56:8000/telemetry'));
      final response = await http.Client().send(request).timeout(const Duration(seconds: 4));
      if (!mounted) return;
      if (response.statusCode == 200) {
        setState(() {
          _currentState = AppState.connected;
          _isConnecting = false;
        });
        _resetTelemetryTimeout();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isConnecting = false);
    }
  }

  void _onAnalyzePressed() {
    setState(() => _currentState = AppState.analyzing);
    _fetchLocation();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Colors.white, body: _buildCurrentScreen());
  }

  Widget _buildCurrentScreen() {
    switch (_currentState) {
      case AppState.disconnected: return _buildDisconnectedScreen();
      case AppState.connected: return _buildConnectedScreen();
      case AppState.analyzing: return _buildResultsScreen();
    }
  }

  BoxDecoration _buildLightGradientBackground() {
    return BoxDecoration(gradient: LinearGradient(colors: [Colors.white, Colors.blue.shade50, Colors.blue.shade100], begin: Alignment.topCenter, end: Alignment.bottomCenter));
  }

  Widget _buildDisconnectedScreen() {
    return Container(
      width: double.infinity,
      decoration: _buildLightGradientBackground(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.water_drop, size: 80, color: Colors.blue),
          const SizedBox(height: 60),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 30),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.grey.withAlpha(50), spreadRadius: 2, blurRadius: 10, offset: const Offset(0, 5))]),
            child: const Column(children: [Text('Not Connected', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.red))]),
          ),
          const SizedBox(height: 40),
          ElevatedButton(onPressed: _isConnecting ? null : _onConnectPressed, child: const Text('Connect'))
        ],
      ),
    );
  }

  Widget _buildConnectedScreen() {
    return Container(
      width: double.infinity,
      decoration: _buildLightGradientBackground(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.water_drop, size: 80, color: Colors.blue),
          const SizedBox(height: 50),
          ElevatedButton(onPressed: _onAnalyzePressed, child: const Text('Analyze'))
        ],
      ),
    );
  }

  Widget _buildResultsScreen() {
    return Container(
      decoration: _buildLightGradientBackground(),
      child: Column(
        children: [
          SafeArea(child: Container()),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.grey.withAlpha(25), spreadRadius: 1, blurRadius: 5)])),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(child: OutlinedButton(onPressed: () => setState(() => _currentState = AppState.disconnected), child: const Text('Disconnect'))),
                const SizedBox(width: 15),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportCompletionScreen())),
                    child: const Text('Generate PDF'),
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}