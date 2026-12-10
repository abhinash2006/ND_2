import 'dart:typed_data';
import 'package:flutter/material.dart';

enum AnalysisOption {
  ectds,
  fluorescence,
  turbidity,
}

extension AnalysisOptionMeta on AnalysisOption {
  String get apiKey {
    switch (this) {
      case AnalysisOption.ectds:
        return 'ectds';
      case AnalysisOption.fluorescence:
        return 'fluorescence';
      case AnalysisOption.turbidity:
        return 'turbidity';
    }
  }

  String get title {
    switch (this) {
      case AnalysisOption.ectds:
        return 'EC / TDS / Salinity / Temp';
      case AnalysisOption.fluorescence:
        return 'Fluorescence Screening';
      case AnalysisOption.turbidity:
        return 'Turbidity';
    }
  }

  String get subtitle {
    switch (this) {
      case AnalysisOption.ectds:
        return 'ECTDS10 Probe • Electrical Conductivity, TDS, Salinity, Temperature';
      case AnalysisOption.fluorescence:
        return 'Microplastic Detection • Optical Camera Screening';
      case AnalysisOption.turbidity:
        return 'Water Clarity • Optical Turbidity (NTU)';
    }
  }

  String get sensorPlacementInstruction {
    switch (this) {
      case AnalysisOption.ectds:
        return 'Submerge the ECTDS10 probe into the water sample (keep clear of container walls), then tap Start Analysis.';
      case AnalysisOption.fluorescence:
        return 'Place the water sample under the fluorescence camera chamber and turn on the UV excitation light, then tap Start Analysis.';
      case AnalysisOption.turbidity:
        return 'Place the turbidity sensor probe into the water sample, avoid direct glare or bubbles, then tap Start Analysis.';
    }
  }

  IconData get icon {
    switch (this) {
      case AnalysisOption.ectds:
        return Icons.bolt;
      case AnalysisOption.fluorescence:
        return Icons.biotech;
      case AnalysisOption.turbidity:
        return Icons.water;
    }
  }

  Color get accentColor {
    switch (this) {
      case AnalysisOption.ectds:
        return const Color(0xFF1565C0);
      case AnalysisOption.fluorescence:
        return const Color(0xFF6A1B9A);
      case AnalysisOption.turbidity:
        return const Color(0xFF00796B);
    }
  }
}

class UserDetails {
  final String name;
  final String phone;
  final String dob;
  final Uint8List photoBytes;
  final Uint8List signatureBytes;
  final double? mobileLatitude;
  final double? mobileLongitude;

  const UserDetails({
    required this.name,
    required this.phone,
    required this.dob,
    required this.photoBytes,
    required this.signatureBytes,
    this.mobileLatitude,
    this.mobileLongitude,
  });
}

class AnalysisStatus {
  final String? option;
  final String state; // idle | waiting_for_data | sampling | completed | error
  final String? mode;
  final String? error;
  final bool dataReady;
  final double durationSec;
  final double elapsedSec;
  final double remainingSec;
  final int sampleCount;
  final Map<String, dynamic> latestReading;
  final Map<String, dynamic> movingAverage;
  final Map<String, Map<String, dynamic>> sessionResults;
  final Map<String, dynamic> gps;
  final bool mockMode;

  const AnalysisStatus({
    required this.option,
    required this.state,
    required this.mode,
    required this.error,
    required this.dataReady,
    required this.durationSec,
    required this.elapsedSec,
    required this.remainingSec,
    required this.sampleCount,
    required this.latestReading,
    required this.movingAverage,
    required this.sessionResults,
    required this.gps,
    required this.mockMode,
  });

  factory AnalysisStatus.fromJson(Map<String, dynamic> json) {
    final rawSession = (json['session_results'] as Map<String, dynamic>?) ?? {};
    final parsedSession = <String, Map<String, dynamic>>{};
    rawSession.forEach((key, value) {
      if (value is Map<String, dynamic>) {
        parsedSession[key] = value;
      }
    });

    return AnalysisStatus(
      option: json['option'] as String?,
      state: (json['state'] as String?) ?? 'idle',
      mode: json['mode'] as String?,
      error: json['error'] as String?,
      dataReady: (json['data_ready'] as bool?) ?? false,
      durationSec: ((json['duration_sec'] as num?) ?? 20.0).toDouble(),
      elapsedSec: ((json['elapsed_sec'] as num?) ?? 0.0).toDouble(),
      remainingSec: ((json['remaining_sec'] as num?) ?? 20.0).toDouble(),
      sampleCount: ((json['sample_count'] as num?) ?? 0).toInt(),
      latestReading: (json['latest_reading'] as Map<String, dynamic>?) ?? {},
      movingAverage: (json['moving_average'] as Map<String, dynamic>?) ?? {},
      sessionResults: parsedSession,
      gps: (json['gps'] as Map<String, dynamic>?) ?? {},
      mockMode: (json['mock_mode'] as bool?) ?? false,
    );
  }
}

class GeneratedQcReport {
  final Uint8List pdfBytes;
  final String sampleId;
  final String jetsonReportPath;

  const GeneratedQcReport({
    required this.pdfBytes,
    required this.sampleId,
    required this.jetsonReportPath,
  });
}
