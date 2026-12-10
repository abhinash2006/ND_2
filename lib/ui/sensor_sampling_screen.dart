import 'dart:async';
import 'package:flutter/material.dart';
import '../models/qc_models.dart';
import '../services/jetson_api_service.dart';

class SensorSamplingScreen extends StatefulWidget {
  final JetsonApiService api;
  final AnalysisOption option;

  const SensorSamplingScreen({
    super.key,
    required this.api,
    required this.option,
  });

  @override
  State<SensorSamplingScreen> createState() => _SensorSamplingScreenState();
}

class _SensorSamplingScreenState extends State<SensorSamplingScreen> {
  Timer? _pollTimer;
  AnalysisStatus? _status;
  bool _hasStarted = false;
  bool _isStarting = false;
  bool _isPolling = false;
  bool _isClosed = false;
  String? _requestError;

  @override
  void dispose() {
    _isClosed = true;
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _startSensorSampling() async {
    _pollTimer?.cancel();
    setState(() {
      _isStarting = true;
      _requestError = null;
    });

    try {
      final initial = await widget.api.startAnalysis(widget.option);
      if (!mounted || _isClosed) return;
      setState(() {
        _hasStarted = true;
        _isStarting = false;
        _status = initial;
      });
      _scheduleNextPoll();
    } catch (e) {
      if (!mounted || _isClosed) return;
      setState(() {
        _isStarting = false;
        _requestError = 'Failed to activate sensor on Jetson: $e';
      });
    }
  }

  void _scheduleNextPoll() {
    if (_isClosed || !mounted) return;
    _pollTimer?.cancel();
    _pollTimer = Timer(const Duration(milliseconds: 400), _pollOnce);
  }

  Future<void> _pollOnce() async {
    if (_isClosed || !mounted || _isPolling) return;
    _isPolling = true;
    try {
      final nextStatus = await widget.api.getAnalysisStatus();
      if (!mounted || _isClosed) return;
      if (nextStatus.option != null &&
          nextStatus.option != widget.option.apiKey) {
        return;
      }
      setState(() {
        _status = nextStatus;
        _requestError = null;
      });
      if (nextStatus.state != 'completed' && nextStatus.state != 'error') {
        _scheduleNextPoll();
      }
    } catch (e) {
      if (!mounted || _isClosed) return;
      setState(() {
        _requestError = 'Lost sync with Jetson: $e';
      });
      _scheduleNextPoll();
    } finally {
      _isPolling = false;
    }
  }

  Future<bool> _handleCancelOrBack() async {
    _pollTimer?.cancel();
    if (_status != null &&
        (_status!.state == 'waiting_for_data' || _status!.state == 'sampling')) {
      await widget.api.stopAnalysis();
    }
    return true;
  }

  String _formatMetricLabel(String key) {
    switch (key) {
      case 'temperature':
        return 'Temperature';
      case 'ec':
        return 'Electrical Conductivity (EC)';
      case 'salinity':
        return 'Salinity';
      case 'tds':
        return 'TDS';
      case 'microplastics':
        return 'Microplastics';
      case 'fluorescence_rfu':
        return 'Fluorescence Intensity';
      case 'turbidity':
        return 'Turbidity';
      default:
        return key;
    }
  }

  String _formatMetricUnit(String key) {
    switch (key) {
      case 'temperature':
        return '°C';
      case 'ec':
        return 'µS/cm';
      case 'salinity':
      case 'tds':
        return 'mg/L';
      case 'microplastics':
        return 'particles/L';
      case 'fluorescence_rfu':
        return 'RFU';
      case 'turbidity':
        return 'NTU';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _status?.state ?? 'prompt';
    final bool isCompleted = state == 'completed';
    final bool isSampling = state == 'sampling';
    final bool isWaiting = state == 'waiting_for_data';
    final bool isError = state == 'error';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleCancelOrBack();
        if (context.mounted) {
          Navigator.pop(context, isCompleted);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.option.title),
          backgroundColor: widget.option.accentColor,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              await _handleCancelOrBack();
              if (context.mounted) {
                Navigator.pop(context, isCompleted);
              }
            },
          ),
        ),
        body: Container(
          color: Colors.grey.shade100,
          child: Column(
            children: [
              _buildStatusBanner(state),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    if (!_hasStarted) _buildPlacementPromptCard(),
                    if (_hasStarted && isWaiting) _buildWaitingForDataCard(),
                    if (_hasStarted && isError) _buildErrorCard(),
                    if (_hasStarted && (isSampling || isCompleted))
                      _buildTimerAndReadingsCard(isCompleted),
                    if (_requestError != null) ...[
                      const SizedBox(height: 12),
                      Card(
                        color: Colors.red.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            _requestError!,
                            style: TextStyle(color: Colors.red.shade900),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _buildBottomBar(isWaiting, isSampling, isCompleted, isError),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner(String state) {
    Color bg = Colors.blueGrey.shade700;
    String text = 'Ready: Place sensor in water';

    if (_hasStarted) {
      if (state == 'waiting_for_data') {
        bg = Colors.orange.shade800;
        text = 'Sensor activated on Jetson • Waiting for valid data...';
      } else if (state == 'sampling') {
        bg = widget.option.accentColor;
        text = 'Receiving data • 20s Moving Average Timer Running';
      } else if (state == 'completed') {
        bg = Colors.green.shade700;
        text = 'Completed • 20s Moving Average Locked on Jetson';
      } else if (state == 'error') {
        bg = Colors.red.shade700;
        text = 'Sensor Error: ${_status?.error ?? "Unknown error"}';
      }
    }

    return Container(
      width: double.infinity,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildPlacementPromptCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: widget.option.accentColor.withValues(alpha: 0.12),
              child: Icon(
                widget.option.icon,
                size: 40,
                color: widget.option.accentColor,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Put the Sensor in the Water',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D47A1),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              widget.option.sensorPlacementInstruction,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade800,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.timer, color: Color(0xFF1565C0)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Once Jetson receives valid sensor data, a synchronized 20-second timer will start automatically to compute the moving average.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF0D47A1)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Card(
      elevation: 2,
      color: Colors.red.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.red.shade700),
            const SizedBox(height: 12),
            Text(
              'Sensor Activation / Read Failed',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade900,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _status?.error ?? 'Check sensor cable and try again.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.red.shade800),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitingForDataCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            const Text(
              'Waiting for Sensor Data...',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _status?.error ??
                  'Keep sensor submerged in water. The 20s countdown starts immediately once valid readings arrive.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimerAndReadingsCard(bool isCompleted) {
    final status = _status!;
    final progress = (status.elapsedSec / status.durationSec).clamp(0.0, 1.0);
    final remaining = status.remainingSec.ceil();
    final avgMap = status.movingAverage;
    final latestMap = status.latestReading;

    return Column(
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                SizedBox(
                  width: 86,
                  height: 86,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 8,
                        backgroundColor: Colors.grey.shade200,
                        color: isCompleted
                            ? Colors.green.shade600
                            : widget.option.accentColor,
                      ),
                      Center(
                        child: Text(
                          isCompleted ? 'DONE' : '${remaining}s',
                          style: TextStyle(
                            fontSize: isCompleted ? 15 : 22,
                            fontWeight: FontWeight.bold,
                            color: isCompleted
                                ? Colors.green.shade700
                                : widget.option.accentColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCompleted
                            ? '20s Window Complete'
                            : 'Sampling in Progress',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Samples collected: ${status.sampleCount}',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Source: ${status.mode ?? "sensor"}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCompleted
                      ? 'Locked Moving Average (Used for PDF QC)'
                      : 'Live vs. Moving Average',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0D47A1),
                  ),
                ),
                const Divider(height: 20),
                ...avgMap.entries.map((entry) {
                  final unit = _formatMetricUnit(entry.key);
                  final liveVal = latestMap[entry.key];
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _formatMetricLabel(entry.key),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              if (!isCompleted && liveVal != null)
                                Text(
                                  'Live: $liveVal $unit',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 12,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isCompleted
                                ? Colors.green.shade50
                                : Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Avg: ${entry.value} $unit'.trim(),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isCompleted
                                  ? Colors.green.shade800
                                  : const Color(0xFF0D47A1),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(
    bool isWaiting,
    bool isSampling,
    bool isCompleted,
    bool isError,
  ) {
    return Container(
      padding: const EdgeInsets.all(18),
      color: Colors.white,
      child: !_hasStarted
          ? SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isStarting ? null : _startSensorSampling,
                icon: _isStarting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.play_arrow),
                label: Text(
                  _isStarting
                      ? 'Activating Sensor...'
                      : 'Sensor is in Water — Start Analysis',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.option.accentColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            )
          : (isCompleted || isError)
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _startSensorSampling,
                        icon: const Icon(Icons.refresh),
                        label: Text(isError ? 'Retry' : 'Re-run'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context, isCompleted),
                        icon: Icon(isError ? Icons.arrow_back : Icons.check_circle),
                        label: Text(
                          isError ? 'Back to Options' : 'Save & Return',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isError
                              ? Colors.red.shade700
                              : Colors.green.shade700,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                  ],
                )
              : SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await _handleCancelOrBack();
                      if (mounted) Navigator.pop(context, false);
                    },
                    icon: const Icon(Icons.stop),
                    label: Text(
                      isWaiting || isSampling
                          ? 'Stop & Deactivate Sensor'
                          : 'Back',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
    );
  }
}
