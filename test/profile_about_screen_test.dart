import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/models/report_model.dart';
import 'package:sigap_kampus/models/user_profile.dart';
import 'package:sigap_kampus/providers/auth_provider.dart';
import 'package:sigap_kampus/providers/report_provider.dart';
import 'package:sigap_kampus/repositories/auth_repository.dart';
import 'package:sigap_kampus/repositories/report_repository.dart';
import 'package:sigap_kampus/screens/main_shell.dart';
import 'package:sigap_kampus/screens/profile_about_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  UserProfile? currentProfile;
  int logoutCallCount = 0;
  Object? nextLogoutError;
  Completer<void>? pendingLogoutCompleter;

  @override
  SupabaseClient? get client => null;

  @override
  bool get hasActiveSession => currentProfile != null;

  @override
  Future<UserProfile?> getCurrentUserProfile() async => currentProfile;

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {
    logoutCallCount++;
    if (pendingLogoutCompleter != null) {
      await pendingLogoutCompleter!.future;
    }
    if (nextLogoutError != null) {
      throw nextLogoutError!;
    }
    currentProfile = null;
  }

  @override
  Future<UserProfile?> register({
    required String fullName,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();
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

const _pelaporUser = UserProfile(
  id: 'pelapor-1',
  fullName: 'Ocepz Mahasiswa',
  email: 'ocepz@kampus.ac.id',
  role: AppConstants.rolePelapor,
);

const _petugasUser = UserProfile(
  id: 'petugas-1',
  fullName: 'Pak Budi Sarpras',
  email: 'budi@kampus.ac.id',
  role: AppConstants.rolePetugas,
);

Widget _wrapScreen({
  required AuthProvider authProvider,
  required Widget child,
  ReportProvider? reportProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      if (reportProvider != null)
        ChangeNotifierProvider<ReportProvider>.value(value: reportProvider),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  late _FakeAuthRepository fakeAuthRepo;
  late AuthProvider authProvider;

  setUp(() {
    fakeAuthRepo = _FakeAuthRepository();
    authProvider = AuthProvider(repository: fakeAuthRepo);
  });

  group('ProfileAboutScreen informasi akun & About', () {
    testWidgets('menampilkan nama, email, dan role Pelapor', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          child: const ProfileAboutScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profil & About'), findsOneWidget);
      expect(find.text('Ocepz Mahasiswa'), findsOneWidget);
      expect(find.text('ocepz@kampus.ac.id'), findsOneWidget);
      expect(find.text('Role: Pelapor'), findsOneWidget);
      expect(find.byIcon(Icons.verified_user_outlined), findsOneWidget);
    });

    testWidgets('menampilkan nama, email, dan role Petugas', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          child: const ProfileAboutScreen(user: _petugasUser),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pak Budi Sarpras'), findsOneWidget);
      expect(find.text('budi@kampus.ac.id'), findsOneWidget);
      expect(find.text('Role: Petugas'), findsOneWidget);
      expect(find.byIcon(Icons.admin_panel_settings_outlined), findsOneWidget);
    });

    testWidgets('menampilkan deskripsi SIGAP Kampus V1 dan 5 anggota kelompok beserta NIM', (
      WidgetTester tester,
    ) async {
      expect(ProfileAboutScreen.teamMembers, hasLength(5));

      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          child: const ProfileAboutScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tentang Aplikasi'), findsOneWidget);
      expect(find.text('SIGAP Kampus'), findsOneWidget);
      expect(find.text('V1'), findsOneWidget);
      expect(find.text(ProfileAboutScreen.appDescription), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Tim Pengembang (5 Anggota)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tim Pengembang (5 Anggota)'), findsOneWidget);

      for (final member in ProfileAboutScreen.teamMembers) {
        final nameFinder = find.text(member.name);
        await tester.scrollUntilVisible(
          nameFinder,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        expect(nameFinder, findsOneWidget);
        expect(find.text('NIM: ${member.nim}'), findsOneWidget);
      }
    });
  });

  group('ProfileAboutScreen konfirmasi Logout', () {
    testWidgets('membatalkan dialog konfirmasi tidak memanggil logout', (
      WidgetTester tester,
    ) async {
      fakeAuthRepo.currentProfile = _pelaporUser;
      await authProvider.initialize();

      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          child: const ProfileAboutScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pumpAndSettle();

      expect(fakeAuthRepo.logoutCallCount, 0);
      expect(authProvider.isAuthenticated, isTrue);
    });

    testWidgets('menyetujui dialog konfirmasi memanggil logout dan mengosongkan sesi', (
      WidgetTester tester,
    ) async {
      fakeAuthRepo.currentProfile = _pelaporUser;
      await authProvider.initialize();

      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          child: const ProfileAboutScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(fakeAuthRepo.logoutCallCount, 1);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.currentUser, isNull);
    });

    testWidgets('menampilkan SnackBar error saat logout gagal', (
      WidgetTester tester,
    ) async {
      fakeAuthRepo.currentProfile = _pelaporUser;
      await authProvider.initialize();
      fakeAuthRepo.nextLogoutError = const AuthFailureException(
        'Gagal mengakhiri sesi di server.',
      );

      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          child: const ProfileAboutScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(fakeAuthRepo.logoutCallCount, 1);
      expect(find.text('Gagal mengakhiri sesi di server.'), findsOneWidget);
      expect(authProvider.isAuthenticated, isTrue);
    });

    testWidgets('tombol Keluar dinonaktifkan selama proses logout berlangsung', (
      WidgetTester tester,
    ) async {
      final completer = Completer<void>();
      fakeAuthRepo.currentProfile = _pelaporUser;
      await authProvider.initialize();
      fakeAuthRepo.pendingLogoutCompleter = completer;

      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          child: const ProfileAboutScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pump();

      final logoutButton = tester.widget<OutlinedButton>(
        find.byType(OutlinedButton),
      );
      expect(logoutButton.onPressed, isNull);

      completer.complete();
      await tester.pumpAndSettle();
      expect(authProvider.isAuthenticated, isFalse);
    });
  });

  group('Integrasi MainShell', () {
    testWidgets('tab Profil & About menampilkan ProfileAboutScreen untuk pelapor dan petugas', (
      WidgetTester tester,
    ) async {
      final reportProvider = ReportProvider(repository: _FakeReportRepository());

      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const MainShell(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Profil & About'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfileAboutScreen), findsOneWidget);
      expect(find.text('Ocepz Mahasiswa'), findsOneWidget);
      expect(find.text('Role: Pelapor'), findsOneWidget);

      await tester.pumpWidget(
        _wrapScreen(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const MainShell(user: _petugasUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Profil & About'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ProfileAboutScreen), findsOneWidget);
      expect(find.text('Pak Budi Sarpras'), findsOneWidget);
      expect(find.text('Role: Petugas'), findsOneWidget);
    });
  });
}
