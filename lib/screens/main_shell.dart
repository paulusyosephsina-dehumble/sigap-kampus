import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/report_model.dart';
import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import 'home_screen.dart';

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
      widget.profileScreen ?? _ProfilePlaceholderScreen(user: widget.user),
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

class _ProfilePlaceholderScreen extends StatelessWidget {
  const _ProfilePlaceholderScreen({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final roleLabel = user.isPetugas ? 'Petugas' : 'Pelapor';
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & About')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                user.isPetugas
                    ? Icons.admin_panel_settings_outlined
                    : Icons.verified_user_outlined,
                size: 56,
                color: colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                user.fullName,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                user.email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Chip(label: Text('Role: $roleLabel')),
              const SizedBox(height: 16),
              Text(
                'Informasi lengkap aplikasi dan tim pengembang akan ditambahkan pada tahap T12.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                onPressed: auth.isLoading ? null : () => auth.logout(),
                icon: const Icon(Icons.logout),
                label: const Text('Keluar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
