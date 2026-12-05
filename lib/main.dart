import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'ui/report_completion.dart';

void main() {
  runApp(const NeerDrishtiyApp());
}

class NeerDrishtiyApp extends StatelessWidget {
  const NeerDrishtiyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NeerDrishtiy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const ConnectionScreen(),
    );
  }
}

// ==========================================
// 1. Connection Screen (Home)
// ==========================================
class ConnectionScreen extends StatelessWidget {
  const ConnectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white, Colors.blue.shade50, Colors.blue.shade100],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.water_drop, size: 100, color: Colors.blue),
            const SizedBox(height: 20),
            const Text('NeerDrishtiy', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
            const Text('IoT Edge Water Quality System', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1565C0))),
            const SizedBox(height: 60),
            ElevatedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnalysisScreen())),
              icon: const Icon(Icons.cast_connected),
              label: const Text('Connect to Jetson', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 2. On-Demand Analysis Screen
// ==========================================
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});
  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  final String jetsonUrl = 'http://172.77.0.195:8000/telemetry';
  Map<String, dynamic>? _sensorData;
  bool _isAnalyzing = false;
  String _statusMessage = 'System Ready.\nPlace sensor in water and press Analyze.';

  Future<void> _runAnalysis() async {
    setState(() {
      _isAnalyzing = true;
      _statusMessage = 'Fetching data from Jetson...';
    });

    try {
      // Fetches data ONLY when button is clicked
      final response = await http.get(Uri.parse(jetsonUrl)).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        setState(() {
          _sensorData = jsonDecode(response.body);
          _statusMessage = 'Analysis Complete!';
          _isAnalyzing = false;
        });
      } else {
        setState(() {
          _statusMessage = 'Error: Jetson returned status ${response.statusCode}';
          _isAnalyzing = false;
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Connection Failed. Ensure Jetson is running.';
        _isAnalyzing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Water Quality Analysis'), backgroundColor: const Color(0xFF0D47A1), foregroundColor: Colors.white),
      body: Container(
        color: Colors.grey.shade100,
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: _sensorData == null ? Colors.orange.shade700 : Colors.green,
              padding: const EdgeInsets.all(12),
              child: Text(_statusMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            Expanded(
              child: _sensorData == null
                  ? Center(
                  child: _isAnalyzing
                      ? const CircularProgressIndicator()
                      : const Icon(Icons.biotech, size: 100, color: Colors.grey))
                  : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSectionHeader('GPS Status'),
                  _buildMetricCard(Icons.gps_fixed, 'Location', '${_sensorData!["latitude"]}° N, ${_sensorData!["longitude"]}° E'),
                  _buildMetricCard(Icons.satellite, 'Satellites', '${_sensorData!["satellites"]}'),
                  const SizedBox(height: 20),
                  _buildSectionHeader('Water Quality (ECTDS10)'),
                  _buildMetricCard(Icons.grain, 'TDS', '${_sensorData!["tds"]} ppm'),
                  _buildMetricCard(Icons.bolt, 'Electrical Conductivity (EC)', '${_sensorData!["ec"]} µS/cm'),
                  _buildMetricCard(Icons.water, 'Salinity', '${_sensorData!["salinity"]} mg/L'),
                  _buildMetricCard(Icons.thermostat, 'Temperature', '${_sensorData!["temperature"]} °C'),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              color: Colors.white,
              child: _sensorData == null
                  ? ElevatedButton.icon(
                onPressed: _isAnalyzing ? null : _runAnalysis,
                icon: const Icon(Icons.analytics),
                label: Text(_isAnalyzing ? 'Analyzing...' : 'Analyze Water Sample', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 60)),
              )
                  : ElevatedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportCompletionScreen(lockedData: _sensorData!))),
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('Continue to PDF Report', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 60)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))));
  }

  Widget _buildMetricCard(IconData icon, String title, String value) {
    return Card(
      elevation: 2, margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(leading: Icon(icon, color: Colors.blue.shade700, size: 30), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)), trailing: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
    );
  }
}