import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import 'auth_screen.dart';
import 'main_shell.dart';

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

    return MainShell(user: user);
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
