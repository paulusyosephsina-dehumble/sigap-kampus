import 'package:flutter/material.dart';

import 'config/supabase_config.dart';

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

  runApp(SigapKampusApp(supabaseInitError: supabaseInitError));
}

/// Root widget aplikasi SIGAP Kampus.
class SigapKampusApp extends StatelessWidget {
  const SigapKampusApp({super.key, this.supabaseInitError});

  final String? supabaseInitError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SIGAP Kampus',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
      ),
      home: _BootstrapScreen(supabaseInitError: supabaseInitError),
    );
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
