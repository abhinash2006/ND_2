import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:dartssh2/dartssh2.dart'; // <--- NEW IMPORT
import 'package:http_parser/http_parser.dart';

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
// Dynamic Jetson IP Configuration
// ==========================================
class JetsonConfig {
  static String ipAddress = '172.77.1.56';
  static String get baseUrl => 'http://$ipAddress:8000';
}

// ==========================================
// 1. Connection Screen (Home)
// ==========================================
class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key});

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  late final TextEditingController _ipController;
  bool _isConnecting = false;

  // HARDCODED CREDENTIALS (Private to codebase)
  final String _jetsonUsername = 'vyoka';
  final String _jetsonPassword = 'vyoka'; // <--- ENTER YOUR JETSON PASSWORD HERE

  @override
  void initState() {
    super.initState();
    _ipController = TextEditingController(text: JetsonConfig.ipAddress);
  }

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }

  String _sanitizeIp(String rawInput) {
    return rawInput.trim().replaceAll(RegExp(r'^https?://'), '').replaceAll(RegExp(r':\d+.*$'), '').replaceAll('/', '');
  }

  Future<void> _startJetsonBackend() async {
    final cleanIp = _sanitizeIp(_ipController.text);

    if (cleanIp.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid Jetson IP address'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isConnecting = true);

    // Inside _startJetsonBackend()
    try {
      final socket = await SSHSocket.connect(cleanIp, 22, timeout: const Duration(seconds: 5));
      final client = SSHClient(
        socket,
        username: _jetsonUsername,
        onPasswordRequest: () => _jetsonPassword,
      );

      const command =
          "cd /home/vyoka/neer_drishti/integrated_system && (pkill -f '[a]pi_server.py' || true) && setsid -f /home/vyoka/zenoh_env/bin/python3 -u api_server.py > /home/vyoka/api_server.log 2>&1 < /dev/null && sleep 2";

      final output = await client.run(command);
      debugPrint('SSH command output: ${utf8.decode(output)}');
      client.close();

      JetsonConfig.ipAddress = cleanIp;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Jetson AI Engine Started at $cleanIp!'), backgroundColor: Colors.green.shade700),
      );

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ReportCompletionScreen()),
      );
    } catch (e, st) {
      debugPrint('SSH startup failed: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('SSH Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => _isConnecting = false);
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 30),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.water_drop, size: 100, color: Colors.blue),
                const SizedBox(height: 20),
                const Text('NeerDrishtiy', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
                const Text('IoT Edge Water Quality System', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF1565C0))),
                const SizedBox(height: 40),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.blue.withAlpha(30), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // IP Address Field (Password field is completely removed)
                      const Text('Jetson Edge IP Address', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _ipController,
                        keyboardType: TextInputType.url,
                        decoration: InputDecoration(
                          hintText: 'e.g., 172.77.1.56',
                          prefixIcon: const Icon(Icons.router, color: Color(0xFF1565C0)),
                          filled: true, fillColor: Colors.grey.shade50,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),
                ElevatedButton.icon(
                  onPressed: _isConnecting ? null : _startJetsonBackend,
                  icon: _isConnecting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.power_settings_new),
                  label: Text(_isConnecting ? 'Booting AI Engine...' : 'Start Jetson Backend', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
// ==========================================
// 2. On-Demand Analysis Screen (With PDF Logic & Timer)
// ==========================================
class AnalysisScreen extends StatefulWidget {
  final UserReportData userData;
  final String selectedMode;

  const AnalysisScreen({
    super.key,
    required this.userData,
    required this.selectedMode
  });
  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  String get jetsonTelemetryUrl => '${JetsonConfig.baseUrl}/telemetry';
  String get jetsonMicroplasticUrl => '${JetsonConfig.baseUrl}/analyze_fluorescence';

  Map<String, dynamic>? _sensorData;
  int? _microplasticCount;

  List<String> _greenOriginalUrls = [];
  List<String> _greenProcessedUrls = [];
  List<String> _blueOriginalUrls = [];
  List<String> _blueProcessedUrls = [];

  bool _isAnalyzing = false;
  bool _isGeneratingPdf = false;
  String _statusMessage = 'System Ready.\nPlace sensor in water and press Analyze.';

  Future<void> sendPdfToJetson(Uint8List pdfBytes, String filename) async {
    final url = Uri.parse('${JetsonConfig.baseUrl}/upload_pdf');

    try {
      var request = http.MultipartRequest('POST', url);

      request.files.add(http.MultipartFile.fromBytes(
        'file',
        pdfBytes,
        filename: filename,
        contentType: MediaType('application', 'pdf'),
      ));

      var response = await request.send().timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        debugPrint("SUCCESS: PDF successfully saved to Jetson memory!");
      } else {
        debugPrint("FAILED: Could not upload PDF. Status: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("ERROR: Network issue sending PDF: $e");
    }
  }

  // --- TIMER VARIABLES ---
  Timer? _sensorTimer;
  int _remainingSeconds = 20;
  bool _isTimerActive = false;

  @override
  void dispose() {
    _sensorTimer?.cancel();
    super.dispose();
  }

  Future<void> _runAnalysis() async {
    setState(() {
      _isAnalyzing = true;
      _statusMessage = widget.selectedMode == 'MICROPLASTIC'
          ? 'Running YOLO inference... This may take up to 20 seconds.'
          : 'Fetching data from Jetson...';
    });

    try {
      if (widget.selectedMode == 'MICROPLASTIC') {
        // MICROPLASTIC MODE: Calls the heavy YOLO endpoint with a 20s timeout
        final response = await http.get(Uri.parse(jetsonMicroplasticUrl)).timeout(const Duration(seconds: 20));

        if (!mounted) return; // FIXED: Stop if user pressed 'Back' while waiting

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          setState(() {
            _microplasticCount = data['microplastic_count'] ?? data['count'] ?? 0;
            _greenOriginalUrls = List<String>.from(data['green_original'] ?? []);
            _greenProcessedUrls = List<String>.from(data['green_processed'] ?? []);
            _blueOriginalUrls = List<String>.from(data['blue_original'] ?? []);
            _blueProcessedUrls = List<String>.from(data['blue_processed'] ?? []);

            _statusMessage = 'Microplastic Analysis Complete!';
            _isAnalyzing = false;
          });
          // FIXED: Removed _startSensorTimer() so the probe warning doesn't pop up for camera tests
        } else {
          setState(() {
            _statusMessage = 'Error: Jetson returned status ${response.statusCode}';
            _isAnalyzing = false;
          });
        }
      } else {
        // ECTDS or TURBIDITY MODE: Standard fast telemetry endpoint
        final response = await http.get(Uri.parse(jetsonTelemetryUrl)).timeout(const Duration(seconds: 5));

        if (!mounted) return; // FIXED: Stop if user pressed 'Back' while waiting

        if (response.statusCode == 200) {
          setState(() {
            _sensorData = jsonDecode(response.body);
            _statusMessage = 'Analysis Complete!';
            _isAnalyzing = false;
          });
          _startSensorTimer();
        } else {
          setState(() {
            _statusMessage = 'Error: Jetson returned status ${response.statusCode}';
            _isAnalyzing = false;
          });
        }
      }
    } catch (e, st) {
      debugPrint('Analysis request failed: $e\n$st');
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Connection Failed: $e';
        _isAnalyzing = false;
      });
    }
  }

  // --- TIMER LOGIC ---
  void _startSensorTimer() {
    _sensorTimer?.cancel();
    setState(() {
      _remainingSeconds = 20;
      _isTimerActive = true;
    });

    _sensorTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds > 0) {
        setState(() {
          _remainingSeconds--;
        });
      } else {
        timer.cancel();
        setState(() {
          _isTimerActive = false;
        });
        _showRemoveSensorDialog();
      }
    });
  }

  void _showRemoveSensorDialog() {
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 30),
              SizedBox(width: 10),
              Text("Testing Complete", style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            "Maximum sampling time (20s) reached.\n\nPlease remove the sensor from the water now to prevent degradation and wipe it dry.",
            style: TextStyle(fontSize: 16),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1565C0),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text("Understood", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  // --- PDF GENERATION LOGIC ---

  Future<Position?> _getMobileLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }
    if (permission == LocationPermission.deniedForever) return null;

    try {
      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 5));
    } catch (e) {
      return null;
    }
  }

  String _generateSampleId(String name, DateTime now, Position? position) {
    String cleanName = name.replaceAll(RegExp(r'\s+'), '');
    String datePart = DateFormat('ddMMyyyy').format(now);
    String timePart = DateFormat('HHmm').format(now);
    String latStr = position != null ? position.latitude.toStringAsFixed(2) : "0.00";
    String lonStr = position != null ? position.longitude.toStringAsFixed(2) : "0.00";
    return '$cleanName-$datePart-$timePart-$latStr-$lonStr';
  }

  String _getRemark(String parameter, dynamic rawValue) {
    if (rawValue == null) return '-';
    double value = double.tryParse(rawValue.toString()) ?? 0.0;
    if (parameter == 'TDS') return value > 1000 ? 'High' : (value >= 600 ? 'Mid' : 'Low');
    if (parameter == 'EC') return value > 2500 ? 'High' : (value >= 500 ? 'Mid' : 'Low');
    if (parameter == 'Salinity') return value > 1.0 ? 'High' : (value >= 0.5 ? 'Mid' : 'Low');
    if (parameter == 'Temperature') return value > 35 ? 'High' : (value >= 30 ? 'Mid' : 'Low');
    return '-';
  }

  Future<pw.MemoryImage?> _fetchPdfImage(String url) async {
    try {
      final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        return pw.MemoryImage(response.bodyBytes);
      }
    } catch (e) {
      debugPrint('Error fetching PDF image: $url - $e');
    }
    return null;
  }

  // FIXED: Using fixed-width containers to prevent PDF crashing
  pw.Widget _buildPdfImagePairRow(String title, pw.MemoryImage? img1, pw.MemoryImage? img2) {
    return pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          pw.SizedBox(height: 5),
          pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
              children: [
                if (img1 != null)
                  pw.Container(
                      width: 220,
                      child: pw.Column(
                          children: [
                            pw.Text("Original", style: const pw.TextStyle(fontSize: 10)),
                            pw.SizedBox(height: 4),
                            pw.Container(height: 150, child: pw.Image(img1, fit: pw.BoxFit.contain))
                          ]
                      )
                  ),
                pw.SizedBox(width: 10),
                if (img2 != null)
                  pw.Container(
                      width: 220,
                      child: pw.Column(
                          children: [
                            pw.Text("Detected", style: const pw.TextStyle(fontSize: 10)),
                            pw.SizedBox(height: 4),
                            pw.Container(height: 150, child: pw.Image(img2, fit: pw.BoxFit.contain))
                          ]
                      )
                  ),
              ]
          ),
          pw.SizedBox(height: 15),
        ]
    );
  }

  Future<void> _generatePdf() async {
    if (_sensorData == null && _microplasticCount == null) return;
    setState(() => _isGeneratingPdf = true);

    try {
      Position? position = await _getMobileLocation();
      String mobileGpsString = position != null ? '${position.latitude.toStringAsFixed(4)}°, ${position.longitude.toStringAsFixed(4)}°' : 'Location Unavailable';
      DateTime currentTime = DateTime.now();

      final ByteData logoData = await rootBundle.load('assets/images/vyoka_logo.png');
      final Uint8List logoBytes = logoData.buffer.asUint8List();
      final pw.MemoryImage logoProvider = pw.MemoryImage(logoBytes);

      final pdf = pw.Document();

      final Uint8List imageBytes = await widget.userData.capturedImage.readAsBytes();
      final imageProvider = pw.MemoryImage(imageBytes);
      final pw.MemoryImage signatureProvider = pw.MemoryImage(widget.userData.signatureBytes);

      final String userName = widget.userData.name;
      final String userPhone = widget.userData.phone;

      final String sampleId = _generateSampleId(userName, currentTime, position);

      final String safeTds = _sensorData?["tds"]?.toString() ?? "N/A";
      final String safeEc = _sensorData?["ec"]?.toString() ?? "N/A";
      final String safeSalinity = _sensorData?["salinity"]?.toString() ?? "N/A";
      final String safeTemp = _sensorData?["temperature"]?.toString() ?? "N/A";

      // PAGE 1: USER DETAILS & TABLE
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text('Vyoka Labs Private Limited', style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                        pw.Text('Water Quality Testing Laboratory', style: pw.TextStyle(fontSize: 12, color: PdfColors.grey700)),
                      ],
                    ),
                    pw.Container(width: 120, height: 45, child: pw.Image(logoProvider, fit: pw.BoxFit.contain)),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 2, color: PdfColors.blue900),
                pw.SizedBox(height: 10),
                pw.Center(child: pw.Text('WATER QUALITY TEST REPORT', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, decoration: pw.TextDecoration.underline))),
                pw.SizedBox(height: 20),
                pw.Container(
                  padding: const pw.EdgeInsets.all(15),
                  decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey400, width: 1), color: PdfColors.grey50),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(height: 100, width: 80, decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey600, width: 1)), child: pw.Image(imageProvider, fit: pw.BoxFit.cover)),
                      pw.SizedBox(width: 20),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('User Information', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                            pw.SizedBox(height: 10),
                            _buildPdfDetailRow('Sample ID:', sampleId, isBoldValue: true),
                            pw.SizedBox(height: 5),
                            _buildPdfDetailRow('Name:', userName),
                            pw.SizedBox(height: 5),
                            _buildPdfDetailRow('Mobile No:', '+91 $userPhone'),
                            pw.SizedBox(height: 5),
                            _buildPdfDetailRow('GPS Location:', mobileGpsString),
                            pw.SizedBox(height: 5),
                            _buildPdfDetailRow('Test Mode:', widget.selectedMode),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),
                pw.Text('Test Results & WHO/UNICEF Standards', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                pw.SizedBox(height: 10),

                if (widget.selectedMode == 'MICROPLASTIC')
                  pw.TableHelper.fromTextArray(
                    headers: ['Sl.', 'Parameter', 'Observed Value', 'Remarks'],
                    data: [
                      ['1', 'Microplastic Count', '$_microplasticCount Particles', 'YOLOv8 Fluorescence'],
                    ],
                    border: pw.TableBorder.all(color: PdfColors.grey400),
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 11),
                    cellStyle: const pw.TextStyle(fontSize: 11),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
                    cellHeight: 32,
                    cellAlignments: {0: pw.Alignment.center, 1: pw.Alignment.centerLeft, 2: pw.Alignment.center, 3: pw.Alignment.center},
                  )
                else
                  pw.TableHelper.fromTextArray(
                    headers: ['Sl.', 'Parameter', 'Observed Value', 'Range (WHO/UNICEF)', 'Remarks'],
                    data: [
                      ['1', 'TDS (mg/L)', safeTds, '0 - 600', _getRemark('TDS', safeTds)],
                      ['2', 'EC (µS/cm)', safeEc, '< 500', _getRemark('EC', safeEc)],
                      ['3', 'Salinity (ppt)', safeSalinity, '< 0.5', _getRemark('Salinity', safeSalinity)],
                      ['4', 'Temperature (°C)', safeTemp, '20 - 30', _getRemark('Temperature', safeTemp)],
                      if (widget.selectedMode == 'TURBIDITY')
                        ['5', 'Turbidity (NTU)', 'Pending Sensor', '< 5', 'Needs Calibration']
                    ],
                    border: pw.TableBorder.all(color: PdfColors.grey400),
                    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 11),
                    cellStyle: const pw.TextStyle(fontSize: 11),
                    headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
                    cellHeight: 32,
                    cellAlignments: {0: pw.Alignment.center, 1: pw.Alignment.centerLeft, 2: pw.Alignment.center, 3: pw.Alignment.center, 4: pw.Alignment.center},
                  ),

                pw.Spacer(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Container(height: 60, width: 120, child: pw.Image(signatureProvider, fit: pw.BoxFit.contain)),
                        pw.Container(width: 150, height: 1, color: PdfColors.black),
                        pw.SizedBox(height: 5),
                        pw.Text('Authorized Signature', style: const pw.TextStyle(fontSize: 12)),
                        pw.Text('Vyoka Labs Pvt. Ltd.', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      ],
                    )
                  ],
                )
              ],
            );
          },
        ),
      );

      // MULTI-PAGE: FETCH IMAGES AND ADD MICROPLASTIC GALLERY
      if (widget.selectedMode == 'MICROPLASTIC') {
        List<pw.MemoryImage?> greenOrigImgs = [];
        List<pw.MemoryImage?> greenProcImgs = [];
        List<pw.MemoryImage?> blueOrigImgs = [];
        List<pw.MemoryImage?> blueProcImgs = [];

        // Sequentially fetch all images.
        for (var url in _greenOriginalUrls) greenOrigImgs.add(await _fetchPdfImage(url));
        for (var url in _greenProcessedUrls) greenProcImgs.add(await _fetchPdfImage(url));
        for (var url in _blueOriginalUrls) blueOrigImgs.add(await _fetchPdfImage(url));
        for (var url in _blueProcessedUrls) blueProcImgs.add(await _fetchPdfImage(url));

        pdf.addPage(
            pw.MultiPage(
                pageFormat: PdfPageFormat.a4,
                margin: const pw.EdgeInsets.all(32),
                build: (pw.Context context) {
                  return [
                    pw.Header(level: 1, child: pw.Text("Microplastic Image Gallery", style: pw.TextStyle(color: PdfColors.blue900))),
                    pw.SizedBox(height: 10),
                    pw.Text("Green LED (Burst 1-3)", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 10),
                    for (int i = 0; i < greenOrigImgs.length; i++)
                      _buildPdfImagePairRow('Burst ${i+1}', greenOrigImgs[i], i < greenProcImgs.length ? greenProcImgs[i] : null),

                    pw.SizedBox(height: 20),
                    pw.Text("Blue LED (Burst 1-3)", style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 10),
                    for (int i = 0; i < blueOrigImgs.length; i++)
                      _buildPdfImagePairRow('Burst ${i+1}', blueOrigImgs[i], i < blueProcImgs.length ? blueProcImgs[i] : null),
                  ];
                }
            )
        );
      }

      final Uint8List pdfBytes = await pdf.save();

      // Start the upload in the background
      sendPdfToJetson(pdfBytes, '$sampleId.pdf');

      // Immediately show the print preview to the user
      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdfBytes);

    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  pw.Widget _buildPdfDetailRow(String label, String value, {bool isBoldValue = false}) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(width: 90, child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11))),
        pw.Expanded(
          child: pw.Text(value, style: pw.TextStyle(fontSize: 11, fontWeight: isBoldValue ? pw.FontWeight.bold : pw.FontWeight.normal, color: isBoldValue ? PdfColors.blue900 : PdfColors.black)),
        ),
      ],
    );
  }

  // --- UI BUILDING ---

  Widget _buildImagePairRow(String title, String originalUrl, String processedUrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
                child: Column(
                    children: [
                      const Text("Original", style: TextStyle(fontSize: 12)),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          originalUrl,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
                          },
                          errorBuilder: (_, __, ___) => const SizedBox(height: 100, child: Center(child: Icon(Icons.broken_image, color: Colors.grey))),
                        ),
                      ),
                    ]
                )
            ),
            const SizedBox(width: 8),
            Expanded(
                child: Column(
                    children: [
                      const Text("Detected", style: TextStyle(fontSize: 12)),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          processedUrl,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
                          },
                          errorBuilder: (_, __, ___) => const SizedBox(height: 100, child: Center(child: Icon(Icons.broken_image, color: Colors.grey))),
                        ),
                      ),
                    ]
                )
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasData = _sensorData != null || _microplasticCount != null;

    return Scaffold(
      appBar: AppBar(title: Text('Analysis: ${widget.selectedMode}'), backgroundColor: const Color(0xFF0D47A1), foregroundColor: Colors.white),
      body: Container(
        color: Colors.grey.shade100,
        width: double.infinity,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: !hasData ? Colors.orange.shade700 : Colors.green,
              padding: const EdgeInsets.all(12),
              child: Text(_statusMessage, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ),

            if (_isTimerActive)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.blue.shade200, width: 2),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.timer, color: Color(0xFF0D47A1)),
                            SizedBox(width: 8),
                            Text("Sampling...", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D47A1), fontSize: 16)),
                          ],
                        ),
                        Text("$_remainingSeconds Seconds Remaining", style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0D47A1), fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _remainingSeconds / 20.0,
                        backgroundColor: Colors.blue.shade100,
                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0D47A1)),
                        minHeight: 10,
                      ),
                    ),
                  ],
                ),
              ),

            Expanded(
              child: !hasData
                  ? Center(
                  child: _isAnalyzing
                      ? const CircularProgressIndicator()
                      : const Icon(Icons.biotech, size: 100, color: Colors.grey))
                  : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSectionHeader('GPS Status'),
                  _buildMetricCard(Icons.gps_fixed, 'Location', _sensorData != null ? '${_sensorData!["latitude"]}° N, ${_sensorData!["longitude"]}° E' : 'GPS coordinates not found in mode payload'),

                  const SizedBox(height: 20),

                  if (widget.selectedMode == 'MICROPLASTIC') ...[
                    _buildSectionHeader('Microplastic Analysis (YOLOv8)'),
                    _buildMetricCard(Icons.bubble_chart, 'Particles Detected', '$_microplasticCount'),
                    const SizedBox(height: 20),

                    if (_greenOriginalUrls.isNotEmpty) ...[
                      _buildSectionHeader('Green LED (Burst 1-3)'),
                      for (int i = 0; i < _greenOriginalUrls.length; i++)
                        if (i < _greenProcessedUrls.length)
                          _buildImagePairRow('Pair ${i + 1}', _greenOriginalUrls[i], _greenProcessedUrls[i]),

                      const SizedBox(height: 10),
                      _buildSectionHeader('Blue LED (Burst 1-3)'),
                      for (int i = 0; i < _blueOriginalUrls.length; i++)
                        if (i < _blueProcessedUrls.length)
                          _buildImagePairRow('Pair ${i + 1}', _blueOriginalUrls[i], _blueProcessedUrls[i]),
                    ]
                  ] else ...[
                    _buildSectionHeader('Water Quality (ECTDS10)'),
                    _buildMetricCard(Icons.grain, 'TDS', '${_sensorData!["tds"]} ppm'),
                    _buildMetricCard(Icons.bolt, 'Electrical Conductivity (EC)', '${_sensorData!["ec"]} µS/cm'),
                    _buildMetricCard(Icons.water, 'Salinity', '${_sensorData!["salinity"]} mg/L'),
                    _buildMetricCard(Icons.thermostat, 'Temperature', '${_sensorData!["temperature"]} °C'),

                    if (widget.selectedMode == 'TURBIDITY') ...[
                      const SizedBox(height: 20),
                      _buildSectionHeader('Turbidity Sensor'),
                      _buildMetricCard(Icons.waves, 'Turbidity', 'Sensor Calibrating...'),
                    ]
                  ]
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              color: Colors.white,
              child: !hasData
                  ? ElevatedButton.icon(
                onPressed: _isAnalyzing ? null : _runAnalysis,
                icon: const Icon(Icons.analytics),
                label: Text(_isAnalyzing ? 'Analyzing...' : 'Analyze Water Sample', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1565C0), foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 60)),
              )
                  : ElevatedButton.icon(
                onPressed: _isGeneratingPdf ? null : _generatePdf,
                icon: _isGeneratingPdf
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.picture_as_pdf),
                label: Text(_isGeneratingPdf ? 'Generating PDF...' : '1-Click Generate PDF', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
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