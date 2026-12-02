import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neer Drishtiy',
      theme: ThemeData(primarySwatch: Colors.teal),
      home: const SensorDashboard(),
    );
  }
}

class SensorDashboard extends StatefulWidget {
  const SensorDashboard({super.key});

  @override
  State<SensorDashboard> createState() => _SensorDashboardState();
}

class _SensorDashboardState extends State<SensorDashboard> {
  // REPLACE THIS WITH YOUR JETSON'S IP ADDRESS
  final String jetsonUrl = 'http://10.11.9.101:8000/telemetry';

  Map<String, dynamic> sensorData = {};
  Timer? fetchTimer;
  bool isConnected = false;

  @override
  void initState() {
    super.initState();
    // Fetch data every 2 seconds
    fetchTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      fetchData();
    });
  }

  @override
  void dispose() {
    fetchTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchData() async {
    try {
      final response = await http.get(Uri.parse(jetsonUrl));
      if (response.statusCode == 200) {
        setState(() {
          sensorData = json.decode(response.body);
          isConnected = true;
        });
      }
    } catch (e) {
      setState(() {
        isConnected = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Sensor Dashboard'),
        backgroundColor: isConnected ? Colors.teal : Colors.red,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isConnected ? 'Status: Connected to Jetson' : 'Status: Disconnected',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isConnected ? Colors.green : Colors.red
              ),
              textAlign: TextAlign.center,
            ),
            const Divider(height: 40, thickness: 2),

            const Text('GPS Data', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('Latitude: ${sensorData["latitude"] ?? 0.0}', style: const TextStyle(fontSize: 18)),
            Text('Longitude: ${sensorData["longitude"] ?? 0.0}', style: const TextStyle(fontSize: 18)),
            Text('Satellites: ${sensorData["satellites"] ?? 0}', style: const TextStyle(fontSize: 18)),

            const SizedBox(height: 30),

            const Text('Water Quality (ECTDS10)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('TDS: ${sensorData["tds"] ?? 0} mg/L', style: const TextStyle(fontSize: 18)),
            Text('EC: ${sensorData["ec"] ?? 0} µS/cm', style: const TextStyle(fontSize: 18)),
            Text('Salinity: ${sensorData["salinity"] ?? 0} mg/L', style: const TextStyle(fontSize: 18)),
            Text('Temperature: ${sensorData["temperature"] ?? 0.0} °C', style: const TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }
}