import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/supabase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/draft_provider.dart';
import 'providers/report_provider.dart';
import 'screens/auth_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? supabaseInitError;
  if (SupabaseConfig.isConfigured) {
    try {
      await SupabaseConfig.initialize();
    } catch (error) {
      supabaseInitError = 'Gagal menginisialisasi Supabase: $error';
    }
  } else {
    supabaseInitError =
        'Kredensial Supabase belum disetel. Jalankan dengan '
        '--dart-define=SUPABASE_URL=... dan --dart-define=SUPABASE_ANON_KEY=...';
  }

  runApp(
    SigapKampusApp(
      supabaseInitError: supabaseInitError,
      enableAuthFlow: true,
    ),
  );
}

/// Root widget aplikasi SIGAP Kampus.
class SigapKampusApp extends StatelessWidget {
  const SigapKampusApp({
    super.key,
    this.supabaseInitError,
    this.authProvider,
    this.reportProvider,
    this.draftProvider,
    this.enableAuthFlow = false,
  });

  final String? supabaseInitError;
  final AuthProvider? authProvider;
  final ReportProvider? reportProvider;
  final DraftProvider? draftProvider;
  final bool enableAuthFlow;

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'SIGAP Kampus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: _buildHome(),
    );

    if (supabaseInitError != null || (!enableAuthFlow && authProvider == null)) {
      return app;
    }

    return MultiProvider(
      providers: [
        if (authProvider != null)
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider!)
        else
          ChangeNotifierProvider<AuthProvider>(
            create: (_) => AuthProvider()..initialize(),
          ),
        if (reportProvider != null)
          ChangeNotifierProvider<ReportProvider>.value(value: reportProvider!)
        else
          ChangeNotifierProvider<ReportProvider>(
            create: (_) => ReportProvider(),
          ),
        if (draftProvider != null)
          ChangeNotifierProvider<DraftProvider>.value(value: draftProvider!)
        else
          ChangeNotifierProvider<DraftProvider>(
            create: (_) => DraftProvider(),
          ),
      ],
      child: app,
    );
  }

  Widget _buildHome() {
    if (supabaseInitError != null || (!enableAuthFlow && authProvider == null)) {
      return _BootstrapScreen(supabaseInitError: supabaseInitError);
    }
    return const AuthGate();
  }
}

class _BootstrapScreen extends StatelessWidget {
  const _BootstrapScreen({required this.supabaseInitError});

  final String? supabaseInitError;

  @override
  Widget build(BuildContext context) {
    final isReady = supabaseInitError == null;

    return Scaffold(
      appBar: AppBar(title: const Text('SIGAP Kampus')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isReady ? Icons.cloud_done_outlined : Icons.warning_amber_rounded,
                size: 56,
                color: isReady
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                isReady
                    ? 'SIGAP Kampus siap digunakan'
                    : 'Konfigurasi Supabase Diperlukan',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                supabaseInitError ??
                    'Koneksi Supabase berhasil diinisialisasi melalui --dart-define.',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
