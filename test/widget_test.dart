import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigap_kampus/config/supabase_config.dart';
import 'package:sigap_kampus/main.dart';

void main() {
  group('SupabaseConfig', () {
    test('hasCredentials memvalidasi URL dan anon key tidak boleh kosong', () {
      expect(
        SupabaseConfig.hasCredentials(url: '', anonKey: 'dummy-key'),
        isFalse,
      );
      expect(
        SupabaseConfig.hasCredentials(
          url: 'https://example.supabase.co',
          anonKey: '   ',
        ),
        isFalse,
      );
      expect(
        SupabaseConfig.hasCredentials(
          url: 'https://example.supabase.co',
          anonKey: 'dummy-anon-key',
        ),
        isTrue,
      );
    });

    test('initialize melempar StateError saat --dart-define belum disetel', () {
      if (!SupabaseConfig.isConfigured) {
        expect(SupabaseConfig.initialize(), throwsA(isA<StateError>()));
      }
    });
  });

  group('SigapKampusApp', () {
    testWidgets('menampilkan status siap saat inisialisasi berhasil', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const SigapKampusApp());

      expect(find.text('SIGAP Kampus'), findsOneWidget);
      expect(find.text('SIGAP Kampus siap digunakan'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done_outlined), findsOneWidget);
    });

    testWidgets('menampilkan pesan error saat kredensial belum dikonfigurasi', (
      WidgetTester tester,
    ) async {
      const errorMessage = 'Kredensial Supabase belum disetel.';
      await tester.pumpWidget(
        const SigapKampusApp(supabaseInitError: errorMessage),
      );

      expect(find.text('Konfigurasi Supabase Diperlukan'), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });
  });
}
