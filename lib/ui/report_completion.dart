import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:geolocator/geolocator.dart';

class ReportCompletionScreen extends StatefulWidget {
  final Map<String, dynamic> lockedData;

  const ReportCompletionScreen({super.key, required this.lockedData});

  @override
  State<ReportCompletionScreen> createState() => _ReportCompletionScreenState();
}

class _ReportCompletionScreenState extends State<ReportCompletionScreen> {
  final ImagePicker _picker = ImagePicker();
  XFile? _capturedImage;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();

  bool _hasName = false;
  bool _hasPhone = false;
  bool _hasDob = false;

  late SignatureController _signatureController;
  bool _hasSignature = false;
  bool _isGenerating = false;

  @override
  void initState() {
    super.initState();
    _signatureController = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.transparent,
    );

    _signatureController.addListener(() {
      final isNotEmpty = _signatureController.isNotEmpty;
      if (_hasSignature != isNotEmpty) {
        setState(() {
          _hasSignature = isNotEmpty;
        });
      }
    });

    _nameController.addListener(() {
      setState(() {
        _hasName = _nameController.text.trim().isNotEmpty;
      });
    });

    _phoneController.addListener(() {
      setState(() {
        _hasPhone = _phoneController.text.trim().length == 10;
      });
    });

    _dobController.addListener(() {
      setState(() {
        _hasDob = _dobController.text.trim().isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _signatureController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _dobController.dispose();
    super.dispose();
  }

  Future<void> _takePicture() async {
    final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
    if (photo != null) {
      setState(() {
        _capturedImage = photo;
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF0D47A1),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dobController.text = "${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}";
      });
    }
  }

  Future<Position?> _getMobileLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return null;
    }

    if (permission == LocationPermission.deniedForever) return null;

    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  String _generateSampleId(String name, String phone, String dob) {
    String cleanName = name.replaceAll(RegExp(r'\s+'), '').toUpperCase();
    String namePart = cleanName.length >= 3 ? cleanName.substring(0, 3) : cleanName.padRight(3, 'X');
    String phonePart = phone.length >= 4 ? phone.substring(phone.length - 4) : phone;
    String dobPart = dob.replaceAll('/', '');

    return 'SMP-$namePart-$phonePart-$dobPart';
  }

  // Helper logic for calculating High/Mid/Low Remarks
  String _getRemark(String parameter, dynamic rawValue) {
    if (rawValue == null) return '-';
    double value = double.tryParse(rawValue.toString()) ?? 0.0;

    if (parameter == 'TDS') {
      if (value > 1000) return 'High';
      if (value >= 600) return 'Mid';
      return 'Low';
    } else if (parameter == 'EC') {
      if (value > 2500) return 'High';
      if (value >= 500) return 'Mid';
      return 'Low';
    } else if (parameter == 'Salinity') {
      if (value > 1.0) return 'High';
      if (value >= 0.5) return 'Mid';
      return 'Low';
    } else if (parameter == 'Temperature') {
      if (value > 35) return 'High';
      if (value >= 30) return 'Mid';
      return 'Low';
    }
    return '-';
  }

  Future<void> _generatePdf() async {
    if (_capturedImage == null || !_signatureController.isNotEmpty || !_hasName || !_hasPhone || !_hasDob) return;

    setState(() {
      _isGenerating = true;
    });

    try {
      Position? position = await _getMobileLocation();
      String mobileGpsString = position != null
          ? '${position.latitude.toStringAsFixed(4)}°, ${position.longitude.toStringAsFixed(4)}°'
          : 'Location Unavailable';

      // 1. Load the Vyoka Logo from assets
      final ByteData logoData = await rootBundle.load('assets/images/vyoka_logo.jpg');
      final Uint8List logoBytes = logoData.buffer.asUint8List();
      final pw.MemoryImage logoProvider = pw.MemoryImage(logoBytes);

      final pdf = pw.Document();
      final Uint8List imageBytes = await _capturedImage!.readAsBytes();
      final imageProvider = pw.MemoryImage(imageBytes);

      final Uint8List? signatureBytes = await _signatureController.toPngBytes();
      final signatureProvider = signatureBytes != null ? pw.MemoryImage(signatureBytes) : null;

      final String userName = _nameController.text.trim();
      final String userPhone = _phoneController.text.trim();
      final String userDob = _dobController.text.trim();

      final String sampleId = _generateSampleId(userName, userPhone, userDob);

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // 1. Header with Actual Logo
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
                    pw.Container(
                      width: 120,
                      height: 45,
                      child: pw.Image(logoProvider, fit: pw.BoxFit.contain),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),
                pw.Divider(thickness: 2, color: PdfColors.blue900),
                pw.SizedBox(height: 10),

                // 2. Title
                pw.Center(
                  child: pw.Text('WATER QUALITY TEST REPORT', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, decoration: pw.TextDecoration.underline)),
                ),
                pw.SizedBox(height: 20),

                // 3. User Information Section
                pw.Container(
                  padding: const pw.EdgeInsets.all(15),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey400, width: 1),
                    color: PdfColors.grey50,
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Container(
                        height: 100,
                        width: 80,
                        decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey600, width: 1)),
                        child: pw.Image(imageProvider, fit: pw.BoxFit.cover),
                      ),
                      pw.SizedBox(width: 20),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('User Information', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                            pw.SizedBox(height: 10),
                            _buildDetailRow('Sample ID:', sampleId, isBoldValue: true),
                            pw.SizedBox(height: 5),
                            _buildDetailRow('Name:', userName),
                            pw.SizedBox(height: 5),
                            _buildDetailRow('Mobile No:', '+91 $userPhone'),
                            pw.SizedBox(height: 5),
                            _buildDetailRow('DOB:', userDob),
                            pw.SizedBox(height: 5),
                            _buildDetailRow('GPS Location:', mobileGpsString),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 20),

                // 4. Test Results Table with Dynamic Logic
                pw.Text('Test Results & WHO/UNICEF Standards', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue900)),
                pw.SizedBox(height: 10),
                pw.TableHelper.fromTextArray(
                  headers: ['Sl.', 'Parameter', 'Observed Value', 'Range (WHO/UNICEF)', 'Remarks'],
                  data: [
                    ['1', 'TDS (mg/L)', '${widget.lockedData["tds"]}', '0 - 600', _getRemark('TDS', widget.lockedData["tds"])],
                    ['2', 'EC (µS/cm)', '${widget.lockedData["ec"]}', '< 500', _getRemark('EC', widget.lockedData["ec"])],
                    ['3', 'Salinity (ppt)', '${widget.lockedData["salinity"]}', '< 0.5', _getRemark('Salinity', widget.lockedData["salinity"])],
                    ['4', 'Temperature (°C)', '${widget.lockedData["temperature"]}', '20 - 30', _getRemark('Temperature', widget.lockedData["temperature"])],
                  ],
                  border: pw.TableBorder.all(color: PdfColors.grey400),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white, fontSize: 11),
                  cellStyle: const pw.TextStyle(fontSize: 11),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
                  cellHeight: 32,
                  cellAlignments: {
                    0: pw.Alignment.center,
                    1: pw.Alignment.centerLeft,
                    2: pw.Alignment.center,
                    3: pw.Alignment.center,
                    4: pw.Alignment.center,
                  },
                ),
                pw.Spacer(),

                // 5. Signature Area
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        if (signatureProvider != null)
                          pw.Container(
                            height: 60,
                            width: 120,
                            child: pw.Image(signatureProvider, fit: pw.BoxFit.contain),
                          ),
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

      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());

    } finally {
      setState(() {
        _isGenerating = false;
      });
    }
  }

  pw.Widget _buildDetailRow(String label, String value, {bool isBoldValue = false}) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 90,
          child: pw.Text(label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
        ),
        pw.Expanded(
          child: pw.Text(
              value,
              style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: isBoldValue ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: isBoldValue ? PdfColors.blue900 : PdfColors.black
              )
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isReadyToSubmit = _capturedImage != null && _hasSignature && _hasName && _hasPhone && _hasDob && !_isGenerating;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Details', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: Colors.grey.shade100,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('1. User Information', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
                    const SizedBox(height: 10),

                    // Name Field
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        hintText: 'Enter your name (e.g., Abhinash Kumar Singh)',
                        prefixIcon: const Icon(Icons.person, color: Color(0xFF0D47A1)),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade400)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF0D47A1), width: 2)),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // Phone Number Field
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Mobile Number',
                        hintText: 'Enter 10-digit number',
                        prefixIcon: const Icon(Icons.phone, color: Color(0xFF0D47A1)),
                        counterText: "",
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade400)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF0D47A1), width: 2)),
                      ),
                    ),
                    const SizedBox(height: 15),

                    // Date of Birth Field
                    TextField(
                      controller: _dobController,
                      readOnly: true,
                      onTap: () => _selectDate(context),
                      decoration: InputDecoration(
                        labelText: 'Date of Birth',
                        hintText: 'Select your date of birth',
                        prefixIcon: const Icon(Icons.calendar_today, color: Color(0xFF0D47A1)),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.grey.shade400)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFF0D47A1), width: 2)),
                      ),
                    ),
                    const SizedBox(height: 30),

                    const Text('2. Take User / Onsite Photograph', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
                    const SizedBox(height: 15),
                    Center(
                      child: _capturedImage == null
                          ? ElevatedButton.icon(
                        onPressed: _takePicture,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Open Camera', style: TextStyle(fontSize: 16)),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black87, padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 30), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
                      )
                          : Column(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: FutureBuilder<Uint8List>(
                              future: _capturedImage!.readAsBytes(),
                              builder: (context, snapshot) {
                                if (snapshot.hasData) return Image.memory(snapshot.data!, height: 200, width: double.infinity, fit: BoxFit.cover);
                                return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
                              },
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextButton.icon(onPressed: _takePicture, icon: const Icon(Icons.refresh), label: const Text('Retake Photo'))
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('3. Digital Signature', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1))),
                        TextButton(onPressed: () => _signatureController.clear(), child: const Text('Clear', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.grey.shade400, width: 2)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: Signature(controller: _signatureController, height: 200, backgroundColor: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(20),
              color: Colors.white,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isReadyToSubmit ? _generatePdf : null,
                  icon: _isGenerating
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.picture_as_pdf),
                  label: Text(_isGenerating ? 'Fetching GPS & Generating...' : 'Export PDF', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isReadyToSubmit ? const Color(0xFF1565C0) : Colors.grey.shade400,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade600,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}