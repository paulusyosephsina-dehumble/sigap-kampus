import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/main.dart';
import 'package:sigap_kampus/models/report_model.dart';
import 'package:sigap_kampus/models/user_profile.dart';
import 'package:sigap_kampus/providers/auth_provider.dart';
import 'package:sigap_kampus/providers/report_provider.dart';
import 'package:sigap_kampus/repositories/auth_repository.dart';
import 'package:sigap_kampus/repositories/report_repository.dart';
import 'package:sigap_kampus/screens/auth_gate.dart';
import 'package:sigap_kampus/screens/auth_screen.dart';
import 'package:sigap_kampus/screens/main_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  UserProfile? currentProfile;
  UserProfile? loginResult;
  UserProfile? registerResult;
  Object? nextError;
  Completer<UserProfile>? pendingLoginCompleter;

  int loginCallCount = 0;
  int registerCallCount = 0;
  int logoutCallCount = 0;

  @override
  SupabaseClient? get client => null;

  @override
  bool get hasActiveSession => currentProfile != null;

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    if (nextError != null) {
      throw nextError!;
    }
    return currentProfile;
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    loginCallCount++;
    if (pendingLoginCompleter != null) {
      final profile = await pendingLoginCompleter!.future;
      currentProfile = profile;
      return profile;
    }
    if (nextError != null) {
      throw nextError!;
    }
    final profile =
        loginResult ??
        UserProfile(
          id: 'user-1',
          fullName: 'Kynan Pelapor',
          email: email,
          role: AppConstants.rolePelapor,
        );
    currentProfile = profile;
    return profile;
  }

  @override
  Future<UserProfile?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    registerCallCount++;
    if (nextError != null) {
      throw nextError!;
    }
    currentProfile = registerResult;
    return registerResult;
  }

  @override
  Future<void> logout() async {
    logoutCallCount++;
    if (nextError != null) {
      throw nextError!;
    }
    currentProfile = null;
  }
}

class _FakeReportRepository extends ReportRepository {
  @override
  Future<List<ReportModel>> fetchReports() async => const <ReportModel>[];

  @override
  Future<String> uploadReportPhoto({
    required Uint8List bytes,
    String? userId,
  }) =>
      throw UnimplementedError();

  @override
  Future<String> uploadReportPhotoFromPath({
    required String filePath,
    String? userId,
  }) =>
      throw UnimplementedError();

  @override
  Future<ReportModel> createReport({
    String? userId,
    required String title,
    required String description,
    required String category,
    required String locationText,
    double? latitude,
    double? longitude,
    required String photoUrl,
  }) =>
      throw UnimplementedError();

  @override
  Future<ReportModel> updateReportByPelapor({
    required String reportId,
    required String title,
    required String description,
    required String category,
    required String locationText,
    double? latitude,
    double? longitude,
    required String photoUrl,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteReport({required String reportId}) =>
      throw UnimplementedError();

  @override
  Future<ReportModel> updateReportStatusByPetugas({
    required String reportId,
    required String status,
    required String adminNote,
  }) =>
      throw UnimplementedError();
}

Widget _buildWithAuth(
  AuthProvider authProvider,
  Widget child, {
  ReportProvider? reportProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<ReportProvider>.value(
        value: reportProvider ?? ReportProvider(repository: _FakeReportRepository()),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  late _FakeAuthRepository fakeRepo;
  late AuthProvider authProvider;

  setUp(() {
    fakeRepo = _FakeAuthRepository();
    authProvider = AuthProvider(repository: fakeRepo);
  });

  group('AuthScreen validasi form dan toggle UI', () {
    testWidgets('validasi email kosong, format email, dan password min. 6 karakter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_buildWithAuth(authProvider, const AuthScreen()));

      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pump();

      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Password wajib diisi.'), findsOneWidget);
      expect(fakeRepo.loginCallCount, 0);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'bukan-email',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '12345',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pump();

      expect(find.text('Format email tidak valid.'), findsOneWidget);
      expect(find.text('Password minimal 6 karakter.'), findsOneWidget);
      expect(fakeRepo.loginCallCount, 0);
    });

    testWidgets('toggle visibilitas password mengubah obscureText', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_buildWithAuth(authProvider, const AuthScreen()));

      EditableText passwordEditable() => tester.widget<EditableText>(
        find.descendant(
          of: find.widgetWithText(TextFormField, 'Password'),
          matching: find.byType(EditableText),
        ),
      );

      expect(passwordEditable().obscureText, isTrue);

      await tester.tap(find.byTooltip('Tampilkan password'));
      await tester.pump();
      expect(passwordEditable().obscureText, isFalse);

      await tester.tap(find.byTooltip('Sembunyikan password'));
      await tester.pump();
      expect(passwordEditable().obscureText, isTrue);
    });

    testWidgets('switch Login <-> Register tanpa pilihan role dan validasi konfirmasi password', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_buildWithAuth(authProvider, const AuthScreen()));

      expect(find.widgetWithText(TextFormField, 'Nama Lengkap'), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);

      await tester.tap(find.text('Daftar sekarang'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Nama Lengkap'), findsOneWidget);
      expect(
        find.widgetWithText(TextFormField, 'Konfirmasi Password'),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Daftar'), findsOneWidget);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'maba@kampus.ac.id',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'rahasia123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi Password'),
        'berbeda123',
      );
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.pump();

      expect(find.text('Nama lengkap wajib diisi.'), findsOneWidget);
      expect(find.text('Konfirmasi password tidak cocok.'), findsOneWidget);
      expect(fakeRepo.registerCallCount, 0);

      await tester.ensureVisible(find.text('Masuk di sini'));
      await tester.tap(find.text('Masuk di sini'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextFormField, 'Nama Lengkap'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    });
  });

  group('AuthScreen state loading, error, dan info', () {
    testWidgets('menampilkan loading saat login berjalan dan error saat gagal', (
      WidgetTester tester,
    ) async {
      final completer = Completer<UserProfile>();
      fakeRepo.pendingLoginCompleter = completer;

      await tester.pumpWidget(_buildWithAuth(authProvider, const AuthScreen()));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'kynan@kampus.ac.id',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memproses...'), findsOneWidget);

      completer.completeError(
        const AuthFailureException('Email atau password salah.'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Email atau password salah.'), findsOneWidget);
    });

    testWidgets('register tanpa sesi aktif kembali ke mode Login dengan infoMessage', (
      WidgetTester tester,
    ) async {
      fakeRepo.registerResult = null;

      await tester.pumpWidget(_buildWithAuth(authProvider, const AuthScreen()));

      await tester.tap(find.text('Daftar sekarang'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Mahasiswa Baru',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'maba@kampus.ac.id',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.pumpAndSettle();

      expect(fakeRepo.registerCallCount, 1);
      expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
      expect(
        find.text(
          'Pendaftaran berhasil. Silakan cek email untuk verifikasi lalu login.',
        ),
        findsOneWidget,
      );
    });
  });

  group('AuthGate routing berbasis sesi dan role', () {
    testWidgets('menampilkan loading saat belum initialize lalu AuthScreen saat belum login', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(_buildWithAuth(authProvider, const AuthGate()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memeriksa sesi pengguna...'), findsOneWidget);

      await authProvider.initialize();
      await tester.pumpAndSettle();

      expect(find.byType(AuthScreen), findsOneWidget);
    });

    testWidgets('otomatis masuk sesuai role pelapor setelah login dari AuthScreen', (
      WidgetTester tester,
    ) async {
      fakeRepo.loginResult = const UserProfile(
        id: 'pelapor-1',
        fullName: 'Kynan',
        email: 'kynan@kampus.ac.id',
        role: AppConstants.rolePelapor,
      );
      await authProvider.initialize();

      await tester.pumpWidget(
        SigapKampusApp(
          authProvider: authProvider,
          reportProvider: ReportProvider(repository: _FakeReportRepository()),
          enableAuthFlow: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AuthScreen), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'kynan@kampus.ac.id',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );

      final loginButton = find.widgetWithText(FilledButton, 'Masuk');
      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(AuthScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.text('Draft Lokal'), findsOneWidget);

      await tester.tap(find.text('Profil & About'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Kynan'), findsOneWidget);
      expect(find.text('Role: Pelapor'), findsOneWidget);
    });

    testWidgets('menampilkan role Petugas saat sesi aktif ber-role petugas dan kembali ke AuthScreen saat logout', (
      WidgetTester tester,
    ) async {
      fakeRepo.currentProfile = const UserProfile(
        id: 'petugas-1',
        fullName: 'Pak Budi Sarpras',
        email: 'budi@kampus.ac.id',
        role: AppConstants.rolePetugas,
      );
      await authProvider.initialize();

      await tester.pumpWidget(_buildWithAuth(authProvider, const AuthGate()));
      await tester.pumpAndSettle();

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.text('Draft Lokal'), findsNothing);
      await tester.tap(find.text('Profil & About'));
      await tester.pumpAndSettle();
      expect(find.text('Pak Budi Sarpras'), findsOneWidget);
      expect(find.text('Role: Petugas'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(fakeRepo.logoutCallCount, 1);
      expect(find.byType(AuthScreen), findsOneWidget);
    });
  });
}