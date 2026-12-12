import 'package:flutter/material.dart';
import '../main.dart';
import 'report_completion.dart'; // Ensure this points to where UserReportData is defined
// import 'package:your_app_name/main.dart'; // Import this if AnalysisScreen is in main.dart

class ModeSelectionScreen extends StatelessWidget {
  final UserReportData userData;

  const ModeSelectionScreen({super.key, required this.userData});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Analysis Mode', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      body: Container(
        color: Colors.grey.shade100,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Choose the testing module to run:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0D47A1)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 40),

            // Option 1: ECTDS
            _buildModeCard(
              context: context,
              title: 'EC / TDS / Salinity / Temp',
              icon: Icons.water_drop,
              color: Colors.blue.shade700,
              modeKey: 'ECTDS',
            ),
            const SizedBox(height: 20),

            // Option 2: Microplastics
            _buildModeCard(
              context: context,
              title: 'Microplastic Screening (Fluorescence)',
              icon: Icons.biotech,
              color: Colors.purple.shade700,
              modeKey: 'MICROPLASTIC',
            ),
            const SizedBox(height: 20),

            // Option 3: Turbidity
            _buildModeCard(
              context: context,
              title: 'Turbidity Analysis',
              icon: Icons.lens_blur,
              color: Colors.teal.shade700,
              modeKey: 'TURBIDITY',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required String modeKey
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 20),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: color.withOpacity(0.3), width: 2),
        ),
      ),
      onPressed: () {
        // Navigate to Analysis Screen and pass the selected mode
        Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => AnalysisScreen(userData: userData, selectedMode: modeKey)
            )
        );
      },
      child: Row(
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
            ),
          ),
          Icon(Icons.arrow_forward_ios, color: Colors.grey.shade400),
        ],
      ),
    );
  }
}