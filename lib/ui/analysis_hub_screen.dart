import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';

import '../models/qc_models.dart';
import '../services/jetson_api_service.dart';
import 'sensor_sampling_screen.dart';

class AnalysisHubScreen extends StatefulWidget {
  final JetsonApiService api;
  final UserDetails userDetails;

  const AnalysisHubScreen({
    super.key,
    required this.api,
    required this.userDetails,
  });

  @override
  State<AnalysisHubScreen> createState() => _AnalysisHubScreenState();
}

class _AnalysisHubScreenState extends State<AnalysisHubScreen> {
  Map<String, Map<String, dynamic>> _sessionResults = {};
  bool _isGeneratingPdf = false;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _syncStatus();
  }

  Future<void> _syncStatus() async {
    setState(() => _isSyncing = true);
    try {
      final status = await widget.api.getAnalysisStatus();
      if (!mounted) return;
      setState(() {
        _sessionResults = status.sessionResults;
        _isSyncing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSyncing = false);
    }
  }

  Future<void> _resetSession() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Start New Sample?'),
        content: const Text(
          'This will clear all completed sensor results on the Jetson for this session.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final status = await widget.api.resetSession();
      if (!mounted) return;
      setState(() => _sessionResults = status.sessionResults);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reset failed: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _openOption(AnalysisOption option) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => SensorSamplingScreen(
          api: widget.api,
          option: option,
        ),
      ),
    );
    await _syncStatus();
  }

  Future<void> _generateQcPdfOnJetson() async {
    if (_sessionResults.isEmpty || _isGeneratingPdf) return;
    setState(() => _isGeneratingPdf = true);

    try {
      final report = await widget.api.generateQcPdf(widget.userDetails);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'QC PDF generated on Jetson (${report.sampleId})\nSaved: ${report.jetsonReportPath}',
          ),
          backgroundColor: Colors.green.shade700,
          duration: const Duration(seconds: 5),
        ),
      );

      await Printing.layoutPdf(
        name: '${report.sampleId}.pdf',
        onLayout: (PdfPageFormat _) async => report.pdfBytes,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Jetson PDF QC failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  String _summarizeResult(AnalysisOption option, Map<String, dynamic> data) {
    switch (option) {
      case AnalysisOption.ectds:
        return 'Avg • TDS: ${data["tds"]} mg/L | EC: ${data["ec"]} µS/cm | Sal: ${data["salinity"]} mg/L | Temp: ${data["temperature"]} °C';
      case AnalysisOption.fluorescence:
        return 'Avg • Microplastics: ${data["microplastics"]} particles/L | RFU: ${data["fluorescence_rfu"]}';
      case AnalysisOption.turbidity:
        return 'Avg • Turbidity: ${data["turbidity"]} NTU';
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasAnyResult = _sessionResults.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Step 2: Select Analysis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Reset Sample Session',
            onPressed: _isSyncing ? null : _resetSession,
            icon: const Icon(Icons.restart_alt),
          ),
          IconButton(
            tooltip: 'Sync with Jetson',
            onPressed: _isSyncing ? null : _syncStatus,
            icon: const Icon(Icons.sync),
          ),
        ],
      ),
      body: Container(
        color: Colors.grey.shade100,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.blue.shade50,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.person_pin, color: Color(0xFF0D47A1)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${widget.userDetails.name} • +91 ${widget.userDetails.phone} • DOB: ${widget.userDetails.dob}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0D47A1),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const Text(
                    'Choose Analysis Option',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0D47A1),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Selecting an option activates only that sensor/camera on the Jetson for a synced 20-second moving average.',
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  ...AnalysisOption.values.map((option) {
                    final completedData = _sessionResults[option.apiKey];
                    final isDone = completedData != null;

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isDone
                              ? Colors.green.shade400
                              : Colors.grey.shade200,
                          width: isDone ? 1.5 : 1,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => _openOption(option),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: option.accentColor.withValues(
                                  alpha: 0.12,
                                ),
                                child: Icon(
                                  option.icon,
                                  color: option.accentColor,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            option.title,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDone
                                                ? Colors.green.shade100
                                                : Colors.grey.shade200,
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            isDone ? 'Completed' : 'Pending',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: isDone
                                                  ? Colors.green.shade800
                                                  : Colors.grey.shade700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      isDone
                                          ? _summarizeResult(
                                              option,
                                              completedData,
                                            )
                                          : option.subtitle,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: isDone
                                            ? Colors.green.shade900
                                            : Colors.grey.shade700,
                                        fontWeight: isDone
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(18),
              color: Colors.white,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed:
                      hasAnyResult && !_isGeneratingPdf ? _generateQcPdfOnJetson : null,
                  icon: _isGeneratingPdf
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.picture_as_pdf),
                  label: Text(
                    _isGeneratingPdf
                        ? 'Generating QC PDF on Jetson...'
                        : 'Generate PDF QC on Jetson',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade600,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
