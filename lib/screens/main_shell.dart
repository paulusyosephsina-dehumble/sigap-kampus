import 'package:flutter/material.dart';

import '../models/report_model.dart';
import '../models/user_profile.dart';
import 'home_screen.dart';
import 'profile_about_screen.dart';

/// Shell navigasi utama berbasis role (`pelapor` vs `petugas`).
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.user,
    this.draftScreen,
    this.profileScreen,
    this.onCreateReport,
    this.onReportTap,
    this.draftBadgeCount = 0,
  });

  final UserProfile user;
  final Widget? draftScreen;
  final Widget? profileScreen;
  final VoidCallback? onCreateReport;
  final ValueChanged<ReportModel>? onReportTap;
  final int draftBadgeCount;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final isPelapor = widget.user.isPelapor;

    final pages = <Widget>[
      HomeScreen(
        user: widget.user,
        onCreateReport: widget.onCreateReport,
        onReportTap: widget.onReportTap,
      ),
      if (isPelapor) widget.draftScreen ?? const _DraftPlaceholderScreen(),
      widget.profileScreen ?? ProfileAboutScreen(user: widget.user),
    ];

    final navItems = <BottomNavigationBarItem>[
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home),
        label: 'Beranda',
      ),
      if (isPelapor)
        BottomNavigationBarItem(
          icon: _buildDraftIcon(Icons.drafts_outlined),
          activeIcon: _buildDraftIcon(Icons.drafts),
          label: 'Draft Lokal',
        ),
      const BottomNavigationBarItem(
        icon: Icon(Icons.person_outline),
        activeIcon: Icon(Icons.person),
        label: 'Profil & About',
      ),
    ];

    final safeIndex = _selectedIndex.clamp(0, pages.length - 1);

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: safeIndex,
        onTap: (index) {
          if (index == _selectedIndex) return;
          setState(() {
            _selectedIndex = index;
          });
        },
        items: navItems,
      ),
    );
  }

  Widget _buildDraftIcon(IconData iconData) {
    final icon = Icon(iconData);
    if (widget.draftBadgeCount <= 0) {
      return icon;
    }
    return Badge.count(
      count: widget.draftBadgeCount,
      child: icon,
    );
  }
}

class _DraftPlaceholderScreen extends StatelessWidget {
  const _DraftPlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Draft Lokal')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.drafts_outlined,
                size: 56,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(
                'Belum ada draft lokal',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Daftar draft tersimpan dan kirim ulang manual akan hadir pada tahap T10.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
