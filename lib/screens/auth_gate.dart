import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import 'auth_screen.dart';

/// Gerbang routing awal berbasis sesi dan role dari [AuthProvider].
class AuthGate extends StatelessWidget {
  const AuthGate({super.key, this.authenticatedBuilder});

  /// Opsional builder untuk konten utama setelah user terautentikasi.
  final Widget Function(BuildContext context, UserProfile user)?
      authenticatedBuilder;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.isInitialized) {
      return const _StartupLoadingScreen();
    }

    final user = auth.currentUser;
    if (user == null) {
      return const AuthScreen();
    }

    if (authenticatedBuilder != null) {
      return authenticatedBuilder!(context, user);
    }

    return _SessionReadyScreen(user: user);
  }
}

class _StartupLoadingScreen extends StatelessWidget {
  const _StartupLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Memeriksa sesi pengguna...'),
          ],
        ),
      ),
    );
  }
}

class _SessionReadyScreen extends StatelessWidget {
  const _SessionReadyScreen({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final roleLabel = user.isPetugas ? 'Petugas' : 'Pelapor';

    return Scaffold(
      appBar: AppBar(
        title: const Text('SIGAP Kampus'),
        actions: [
          IconButton(
            onPressed: auth.isLoading ? null : () => auth.logout(),
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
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
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Selamat datang, ${user.fullName}',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                user.email,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Chip(label: Text('Role: $roleLabel')),
              const SizedBox(height: 20),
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
