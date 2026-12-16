import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:signature/signature.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import 'app_background.dart';
import 'mode_selection.dart';

class UserReportData {
  final String name;
  final String phone;
  final XFile capturedImage;
  final Uint8List signatureBytes;

  UserReportData({
    required this.name,
    required this.phone,
    required this.capturedImage,
    required this.signatureBytes,
  });
}

class ReportCompletionScreen extends StatefulWidget {
  const ReportCompletionScreen({super.key});

  @override
  State<ReportCompletionScreen> createState() => _ReportCompletionScreenState();
}

class _ReportCompletionScreenState extends State<ReportCompletionScreen> {
  XFile? _capturedImage;
  final ImagePicker _picker = ImagePicker();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _hasName = false;
  bool _hasPhone = false;

  late SignatureController _signatureController;
  bool _hasSignature = false;
  bool _isProcessing = false;

  FaceDetector? _faceDetector;
  bool _isAnalyzingImage = false;
  String _faceStatus = "No photo captured yet.";

  @override
  void initState() {
    super.initState();

    if (!kIsWeb) {
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true,
          performanceMode: FaceDetectorMode.fast,
        ),
      );
    }

    _signatureController = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.transparent,
    );

    _signatureController.addListener(() {
      final isNotEmpty = _signatureController.isNotEmpty;
      if (_hasSignature != isNotEmpty) {
        setState(() => _hasSignature = isNotEmpty);
      }
    });

    _nameController.addListener(() => setState(() => _hasName = _nameController.text.trim().isNotEmpty));
    _phoneController.addListener(() => setState(() => _hasPhone = _phoneController.text.trim().length == 10));
  }

  Future<void> _takeAndAnalyzePicture() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        imageQuality: 80,
      );

      if (photo == null) return;

      setState(() {
        _isAnalyzingImage = true;
        _faceStatus = "Analyzing face...";
        _capturedImage = null;
      });

      if (kIsWeb) {
        setState(() {
          _capturedImage = photo;
          _faceStatus = "Web Mode: Photo accepted.";
          _isAnalyzingImage = false;
        });
        return;
      }

      final inputImage = InputImage.fromFilePath(photo.path);
      final List<Face> faces = await _faceDetector!.processImage(inputImage);

      bool validFaceFound = false;
      String status = "No face detected. Please retake.";

      if (faces.isNotEmpty) {
        Face firstFace = faces.first;
        if (firstFace.leftEyeOpenProbability != null && firstFace.rightEyeOpenProbability != null) {
          if (firstFace.leftEyeOpenProbability! > 0.4 && firstFace.rightEyeOpenProbability! > 0.4) {
            validFaceFound = true;
            status = "Valid face detected!";
          } else {
            status = "Eyes appear closed. Please retake.";
          }
        } else {
          status = "Could not verify eyes. Ensure good lighting.";
        }
      }

      setState(() {
        _isAnalyzingImage = false;
        _faceStatus = status;
        if (validFaceFound) {
          _capturedImage = photo;
        }
      });
    } catch (e) {
      setState(() {
        _isAnalyzingImage = false;
        _faceStatus = "Error analyzing image: $e";
      });
    }
  }

  @override
  void dispose() {
    _faceDetector?.close();
    _signatureController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isReadyToSubmit = _capturedImage != null && _hasSignature && _hasName && _hasPhone && !_isProcessing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Details', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      body: AppBackground(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '1. User Information',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1)),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        prefixIcon: const Icon(Icons.person, color: Color(0xFF0D47A1)),
                        filled: true,
                        fillColor: Colors.white.withAlpha(242),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Mobile Number',
                        prefixIcon: const Icon(Icons.phone, color: Color(0xFF0D47A1)),
                        counterText: "",
                        filled: true,
                        fillColor: Colors.white.withAlpha(242),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                    ),
                    const SizedBox(height: 30),
                    const Text(
                      '2. Liveness Check (Face & Eyes)',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1)),
                    ),
                    const SizedBox(height: 15),
                    Center(
                      child: Column(
                        children: [
                          Container(
                            height: 250,
                            width: 250,
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(242),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.grey.shade400, width: 2),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(13),
                              child: _isAnalyzingImage
                                  ? const Center(child: CircularProgressIndicator())
                                  : (_capturedImage != null
                                  ? (kIsWeb
                                  ? Image.network(_capturedImage!.path, fit: BoxFit.cover)
                                  : Image.file(File(_capturedImage!.path), fit: BoxFit.cover))
                                  : const Icon(Icons.face, size: 100, color: Colors.grey)),
                            ),
                          ),
                          const SizedBox(height: 15),
                          Text(
                            _faceStatus,
                            style: TextStyle(
                              color: _capturedImage != null ? Colors.green.shade700 : Colors.red.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 15),
                          ElevatedButton.icon(
                            onPressed: _isAnalyzingImage ? null : _takeAndAnalyzePicture,
                            icon: const Icon(Icons.camera_alt),
                            label: Text(
                              _capturedImage == null ? 'Open Camera & Verify' : 'Retake Photo',
                              style: const TextStyle(fontSize: 16),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0D47A1),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 25),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '3. Digital Signature',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1)),
                        ),
                        TextButton(
                          onPressed: () => _signatureController.clear(),
                          child: const Text('Clear', style: TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withAlpha(242),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.grey.shade400, width: 2),
                      ),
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
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(235),
                border: Border(top: BorderSide(color: Colors.blue.shade100, width: 1)),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: isReadyToSubmit
                        ? () async {
                      setState(() => _isProcessing = true);
                      final signatureBytes = await _signatureController.toPngBytes();

                      final userData = UserReportData(
                        name: _nameController.text.trim(),
                        phone: _phoneController.text.trim(),
                        capturedImage: _capturedImage!,
                        signatureBytes: signatureBytes!,
                      );
                      setState(() => _isProcessing = false);

                      if (!context.mounted) return;

                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ModeSelectionScreen(userData: userData)),
                      );
                    }
                        : null,
                    icon: _isProcessing
                        ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : const Icon(Icons.arrow_forward),
                    label: Text(
                      _isProcessing ? 'Processing...' : 'Proceed to Sensor Data',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}