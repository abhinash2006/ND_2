import 'package:flutter/material.dart';
import '../services/jetson_api_service.dart';
import 'user_details_screen.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  final JetsonApiService _api = JetsonApiService();

  void _onConnectPressed() {
    // Auto-connect & reset session in background using default Jetson endpoint,
    // navigating immediately just like the original workflow.
    _api.autoConnectAndReset();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => UserDetailsScreen(api: _api)),
    );
  }

  Future<void> _editEndpointDialog() async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EndpointDialog(initialUrl: _api.baseUrl),
    );
    if (updated != null && mounted) {
      setState(() {
        _api.updateBaseUrl(updated);
      });
    }
  }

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
        child: SafeArea(
          child: Stack(
            children: [
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  tooltip: 'Configure Jetson IP',
                  icon: Icon(Icons.settings, color: Colors.blue.shade800),
                  onPressed: _editEndpointDialog,
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.water_drop, size: 100, color: Colors.blue),
                    const SizedBox(height: 20),
                    const Text(
                      'NeerDrishtiy',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0D47A1),
                      ),
                    ),
                    const Text(
                      'IoT Edge Water Quality System',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1565C0),
                      ),
                    ),
                    const SizedBox(height: 60),
                    ElevatedButton.icon(
                      onPressed: _onConnectPressed,
                      icon: const Icon(Icons.cast_connected),
                      label: const Text(
                        'Connect to Jetson',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1565C0),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 40,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EndpointDialog extends StatefulWidget {
  final String initialUrl;
  const _EndpointDialog({required this.initialUrl});

  @override
  State<_EndpointDialog> createState() => _EndpointDialogState();
}

class _EndpointDialogState extends State<_EndpointDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Jetson Endpoint'),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration(
          labelText: 'Server URL',
          hintText: JetsonApiService.defaultJetsonUrl,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(context, JetsonApiService.defaultJetsonUrl),
          child: const Text('Default'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
