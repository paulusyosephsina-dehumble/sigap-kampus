import 'package:supabase_flutter/supabase_flutter.dart';

/// Konfigurasi dan inisialisasi Supabase melalui `--dart-define`.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Mengembalikan `true` jika URL dan anon key Supabase sudah disuntikkan.
  static bool get isConfigured =>
      hasCredentials(url: supabaseUrl, anonKey: supabaseAnonKey);

  /// Memvalidasi pasangan URL dan anon key agar tidak kosong atau hanya spasi.
  static bool hasCredentials({required String url, required String anonKey}) {
    return url.trim().isNotEmpty && anonKey.trim().isNotEmpty;
  }

  /// Menginisialisasi SDK `supabase_flutter` dengan kredensial dari `--dart-define`.
  static Future<void> initialize() async {
    if (!isConfigured) {
      throw StateError(
        'SUPABASE_URL dan SUPABASE_ANON_KEY wajib disuntikkan melalui --dart-define.',
      );
    }

    await Supabase.initialize(
      url: supabaseUrl.trim(),
      publishableKey: supabaseAnonKey.trim(),
    );
  }

  /// Mengambil instance aktif [SupabaseClient] setelah inisialisasi berhasil.
  static SupabaseClient get client => Supabase.instance.client;
}
