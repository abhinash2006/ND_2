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
// Team Member Model & Team Details Screen
// ==========================================
class TeamMember {
  final String name;
  final String role;
  final String imagePath;

  const TeamMember({
    required this.name,
    required this.role,
    required this.imagePath,
  });
}

class TeamDetailsScreen extends StatelessWidget {
  const TeamDetailsScreen({super.key});

  static const List<TeamMember> _members = [
    TeamMember(
      name: 'Kumari Manshi',
      role: 'Documentation & Compliance Officer',
      imagePath: 'assets/team/member_01.jpeg',
    ),
    TeamMember(
      name: 'Sailoja Panda',
      role: 'Head of Research',
      imagePath: 'assets/team/member_02.jpeg',
    ),
    TeamMember(
      name: 'Asha Rani Rout',
      role: 'Human Resources (HR)',
      imagePath: 'assets/team/member_03.jpeg',
    ),
    TeamMember(
      name: 'Alok Kumar Padhi',
      role: 'DevOps Engineer',
      imagePath: 'assets/team/member_04.jpeg',
    ),
    TeamMember(
      name: 'Abhinash Kumar Singh',
      role: 'Software Engineer',
      imagePath: 'assets/team/member_05.jpeg',
    ),
    TeamMember(
      name: 'Deepak Prasad',
      role: 'Co-Founder & Chief Executive Officer (CEO)',
      imagePath: 'assets/team/member_06.jpeg',
    ),
    TeamMember(
      name: 'Rounak Singh',
      role: 'Co-Founder & Head of Finance',
      imagePath: 'assets/team/member_07.jpeg',
    ),
    TeamMember(
      name: 'D Yogendra Patnaik',
      role: 'Head of Operations',
      imagePath: 'assets/team/member_08.jpeg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Team Details', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
      ),
      backgroundColor: Colors.grey.shade100,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Meet Our Members',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D47A1),
              ),
            ),
            const SizedBox(height: 20),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _members.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: 0.70,
              ),
              itemBuilder: (context, index) {
                final member = _members[index];
                return _buildMemberCard(member);
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Built with Purpose',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0D47A1),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberCard(TeamMember member) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF0D47A1).withAlpha(55),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D47A1).withAlpha(20),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: const Color(0xFF1565C0).withAlpha(90),
                width: 2,
              ),
            ),
            child: ClipOval(
              child: Image.asset(
                member.imagePath,
                width: 88,
                height: 88,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.blue.shade50,
                  child: const Icon(
                    Icons.person,
                    size: 46,
                    color: Color(0xFF0D47A1),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            member.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0D47A1),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            member.role,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.25,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// Remaining Destination Screens
// ==========================================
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