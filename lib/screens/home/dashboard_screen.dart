import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../home/home_screen.dart';
import '../upload/upload_evidence_screen.dart';
import '../verify/verify_screen.dart';
import '../profile/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  List<_NavItem> _navItems(bool isPolice) {
    if (isPolice) {
      return [
        _NavItem(
          icon: Icons.home_outlined,
          activeIcon: Icons.home,
          label: 'Home',
          screen: const HomeScreen(),
        ),
        _NavItem(
          icon: Icons.upload_file_outlined,
          activeIcon: Icons.upload_file,
          label: 'Upload',
          screen: const UploadEvidenceScreen(),
        ),
        _NavItem(
          icon: Icons.verified_outlined,
          activeIcon: Icons.verified,
          label: 'Verify',
          screen: const VerifyScreen(),
        ),
        _NavItem(
          icon: Icons.person_outline,
          activeIcon: Icons.person,
          label: 'Profile',
          screen: const ProfileScreen(),
        ),
      ];
    }
    // court
    return [
      _NavItem(
        icon: Icons.home_outlined,
        activeIcon: Icons.home,
        label: 'Home',
        screen: const HomeScreen(),
      ),
      _NavItem(
        icon: Icons.verified_outlined,
        activeIcon: Icons.verified,
        label: 'Verify',
        screen: const VerifyScreen(),
      ),
      _NavItem(
        icon: Icons.person_outline,
        activeIcon: Icons.person,
        label: 'Profile',
        screen: const ProfileScreen(),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final isPolice = user?.canUpload ?? false;
    final items = _navItems(isPolice);

    // Guard current index
    if (_currentIndex >= items.length) _currentIndex = 0;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: items.map((i) => i.screen).toList(),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        items: items
            .map((i) => BottomNavigationBarItem(
                  icon: Icon(i.icon),
                  activeIcon: Icon(i.activeIcon),
                  label: i.label,
                ))
            .toList(),
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Widget screen;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.screen,
  });
}