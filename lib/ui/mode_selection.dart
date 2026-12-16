import 'package:flutter/material.dart';
import '../main.dart';
import 'report_completion.dart';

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
      backgroundColor: Colors.grey.shade100,
      body: Column(
        children: [
          // Main Analysis Module Cards
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Choose the testing module to run:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0D47A1),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 36),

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
                  ],
                ),
              ),
            ),
          ),

          // Responsive Bottom 3-Button Dock
          _buildBottomNavigationDock(context),
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required String title,
    required IconData icon,
    required Color color,
    required String modeKey,
  }) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 20),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: color.withAlpha(77), width: 2),
        ),
      ),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AnalysisScreen(userData: userData, selectedMode: modeKey),
          ),
        );
      },
      child: Row(
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
          ),
          Icon(Icons.arrow_forward_ios, color: Colors.grey.shade400),
        ],
      ),
    );
  }

  Widget _buildBottomNavigationDock(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: Colors.blue.shade100, width: 1.5),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D47A1).withAlpha(24),
            blurRadius: 14,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isCompact = constraints.maxWidth < 360;
            final double horizontalPadding = isCompact ? 12 : 16;
            final double gap = isCompact ? 8 : 10;

            return Padding(
              padding: EdgeInsets.fromLTRB(horizontalPadding, 14, horizontalPadding, 14),
              child: Row(
                children: [
                  Expanded(
                    child: _buildBottomNavButton(
                      context: context,
                      label: 'Team Details',
                      icon: Icons.groups_rounded,
                      accentColor: const Color(0xFF0D47A1),
                      isCompact: isCompact,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const TeamDetailsScreen()),
                        );
                      },
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: _buildBottomNavButton(
                      context: context,
                      label: 'Research Blogs',
                      icon: Icons.article_rounded,
                      accentColor: const Color(0xFF00695C),
                      isCompact: isCompact,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ResearchBlogsScreen()),
                        );
                      },
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: _buildBottomNavButton(
                      context: context,
                      label: 'Contacts',
                      icon: Icons.contact_phone_rounded,
                      accentColor: const Color(0xFF283593),
                      isCompact: isCompact,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ContactsScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBottomNavButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required Color accentColor,
    required bool isCompact,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFFAFCFF),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: accentColor.withAlpha(30),
        highlightColor: accentColor.withAlpha(18),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: isCompact ? 10 : 12,
            horizontal: isCompact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accentColor.withAlpha(65), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(isCompact ? 8 : 10),
                decoration: BoxDecoration(
                  color: accentColor.withAlpha(26),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: accentColor,
                  size: isCompact ? 20 : 24,
                ),
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: isCompact ? 12 : 13,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==========================================
// Destination Screens (Ready for Content)
// ==========================================
class TeamDetailsScreen extends StatelessWidget {
  const TeamDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Details', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.grey.shade100,
      body: const Center(
        child: Text(
          'Team Details Content Coming Soon',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0D47A1)),
        ),
      ),
    );
  }
}

class ResearchBlogsScreen extends StatelessWidget {
  const ResearchBlogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Research Blogs', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.grey.shade100,
      body: const Center(
        child: Text(
          'Research Blogs Content Coming Soon',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0D47A1)),
        ),
      ),
    );
  }
}

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.grey.shade100,
      body: const Center(
        child: Text(
          'Contacts Content Coming Soon',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0D47A1)),
        ),
      ),
    );
  }
}