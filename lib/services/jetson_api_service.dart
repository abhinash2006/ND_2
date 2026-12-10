import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/qc_models.dart';

class JetsonApiService {
  static const String defaultJetsonUrl = 'http://172.77.0.195:8000';
  static const String emulatorHostUrl = 'http://10.0.2.2:8000';

  String baseUrl;

  JetsonApiService([String rawUrl = defaultJetsonUrl])
      : baseUrl = _normalizeBaseUrl(rawUrl);

  void updateBaseUrl(String rawUrl) {
    baseUrl = _normalizeBaseUrl(rawUrl);
  }

  static String _normalizeBaseUrl(String rawUrl) {
    var cleaned = rawUrl.trim().replaceAll(RegExp(r'/+$'), '');
    if (cleaned.isNotEmpty &&
        !cleaned.startsWith('http://') &&
        !cleaned.startsWith('https://')) {
      cleaned = 'http://$cleaned';
    }
    return cleaned.isEmpty ? defaultJetsonUrl : cleaned;
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  /// Best-effort auto-connect & session reset on the configured endpoint
  /// (falling back to Android emulator host 10.0.2.2 if default LAN IP times out).
  Future<bool> autoConnectAndReset() async {
    if (await _tryHealthAndReset(baseUrl)) {
      return true;
    }
    if (baseUrl == defaultJetsonUrl && await _tryHealthAndReset(emulatorHostUrl)) {
      baseUrl = emulatorHostUrl;
      return true;
    }
    return false;
  }

  Future<bool> _tryHealthAndReset(String candidateBase) async {
    try {
      final health = await http
          .get(Uri.parse('$candidateBase/health'))
          .timeout(const Duration(seconds: 2));
      if (health.statusCode == 200) {
        await http
            .post(Uri.parse('$candidateBase/session/reset'))
            .timeout(const Duration(seconds: 2));
        return true;
      }
    } catch (_) {
      // Ignore unreachable candidate during background auto-connect
    }
    return false;
  }

  Future<Map<String, dynamic>> checkHealth() async {
    final response = await http
        .get(_uri('/health'))
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Jetson returned status ${response.statusCode}');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<AnalysisStatus> startAnalysis(AnalysisOption option) async {
    final response = await http
        .post(
          _uri('/analysis/start'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'option': option.apiKey}),
        )
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Failed to start analysis (${response.statusCode})');
    }
    return AnalysisStatus.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<AnalysisStatus> getAnalysisStatus() async {
    final response = await http
        .get(_uri('/analysis/status'))
        .timeout(const Duration(seconds: 4));
    if (response.statusCode != 200) {
      throw Exception('Status fetch failed (${response.statusCode})');
    }
    return AnalysisStatus.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> stopAnalysis() async {
    try {
      await http
          .post(_uri('/analysis/stop'))
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      // Best-effort cleanup when user leaves sampling screen
    }
  }

  Future<AnalysisStatus> resetSession() async {
    final response = await http
        .post(_uri('/session/reset'))
        .timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) {
      throw Exception('Failed to reset session (${response.statusCode})');
    }
    return AnalysisStatus.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<GeneratedQcReport> generateQcPdf(UserDetails user) async {
    final payload = {
      'name': user.name,
      'phone': user.phone,
      'dob': user.dob,
      'photo_base64': base64Encode(user.photoBytes),
      'signature_base64': base64Encode(user.signatureBytes),
      'mobile_latitude': user.mobileLatitude,
      'mobile_longitude': user.mobileLongitude,
    };

    final response = await http
        .post(
          _uri('/qc/generate'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception(
        'PDF QC failed (${response.statusCode}): ${response.body}',
      );
    }

    return GeneratedQcReport(
      pdfBytes: response.bodyBytes,
      sampleId: response.headers['x-sample-id'] ?? 'QC-REPORT',
      jetsonReportPath:
          response.headers['x-report-path'] ?? 'Saved on Jetson',
    );
  }
}
