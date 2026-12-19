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
import 'package:sigap_kampus/screens/auth_gate.dart';
import 'package:sigap_kampus/screens/auth_screen.dart';
import 'package:sigap_kampus/screens/home_screen.dart';
import 'package:sigap_kampus/screens/main_shell.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeReportRepository extends ReportRepository {
  List<ReportModel> reportsToReturn = <ReportModel>[];
  Object? nextError;
  Completer<List<ReportModel>>? pendingFetchCompleter;
  int fetchCallCount = 0;

  @override
  Future<List<ReportModel>> fetchReports() async {
    fetchCallCount++;
    if (pendingFetchCompleter != null) {
      return pendingFetchCompleter!.future;
    }
    if (nextError != null) {
      throw nextError!;
    }
    return List<ReportModel>.from(reportsToReturn);
  }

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

class _FakeAuthRepository implements AuthRepository {
  UserProfile? currentProfile;
  int logoutCallCount = 0;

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

const _pelaporUser = UserProfile(
  id: 'pelapor-1',
  fullName: 'Dhanil Pelapor',
  email: 'dhanil@kampus.ac.id',
  role: AppConstants.rolePelapor,
);

const _petugasUser = UserProfile(
  id: 'petugas-1',
  fullName: 'Pak Budi Sarpras',
  email: 'budi@kampus.ac.id',
  role: AppConstants.rolePetugas,
);

List<ReportModel> _sampleReports() {
  return <ReportModel>[
    ReportModel(
      id: 'rep-1',
      userId: 'pelapor-1',
      title: 'AC Ruang Lab 2 Tidak Dingin',
      description: 'Hanya keluar angin hangat.',
      category: 'AC / Pendingin',
      locationText: 'Gedung B Lantai 2',
      photoUrl: '',
      status: AppConstants.statusMenunggu,
      createdAt: DateTime.utc(2026, 12, 18, 8, 30),
      reporterName: 'Dhanil',
    ),
    ReportModel(
      id: 'rep-2',
      userId: 'pelapor-2',
      title: 'Lampu Koridor Mati',
      description: 'Gelap saat malam hari.',
      category: 'Listrik / Lampu',
      locationText: 'Gedung B Lantai 1',
      photoUrl: '',
      status: AppConstants.statusDiproses,
      createdAt: DateTime.utc(2026, 12, 18, 9, 15),
      reporterName: 'Kynan',
    ),
    ReportModel(
      id: 'rep-3',
      userId: 'pelapor-3',
      title: 'Kursi Kuliah Patah',
      description: 'Sandaran lepas.',
      category: 'Furnitur',
      locationText: 'Gedung C Ruang C101',
      photoUrl: '',
      status: AppConstants.statusSelesai,
      createdAt: DateTime.utc(2026, 12, 18, 10, 0),
      reporterName: null,
    ),
  ];
}

Widget _wrapProviders({
  required AuthProvider authProvider,
  required ReportProvider reportProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<ReportProvider>.value(value: reportProvider),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  late _FakeReportRepository fakeReportRepo;
  late _FakeAuthRepository fakeAuthRepo;
  late ReportProvider reportProvider;
  late AuthProvider authProvider;

  setUp(() {
    fakeReportRepo = _FakeReportRepository();
    fakeAuthRepo = _FakeAuthRepository();
    reportProvider = ReportProvider(repository: fakeReportRepo);
    authProvider = AuthProvider(repository: fakeAuthRepo);
  });

  group('HomeScreen state loading, error, dan empty', () {
    testWidgets('menampilkan loading lalu daftar laporan saat auto-fetch selesai', (
      WidgetTester tester,
    ) async {
      final completer = Completer<List<ReportModel>>();
      fakeReportRepo.pendingFetchCompleter = completer;

      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const HomeScreen(user: _pelaporUser),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat daftar laporan...'), findsOneWidget);

      completer.complete(_sampleReports());
      await tester.pumpAndSettle();

      expect(fakeReportRepo.fetchCallCount, 1);
      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsOneWidget);
      expect(find.text('Lampu Koridor Mati'), findsOneWidget);
      expect(find.text('Kursi Kuliah Patah'), findsOneWidget);
      expect(find.text('Pelapor'), findsWidgets);
    });

    testWidgets('menampilkan error state dan tombol Coba Lagi berhasil memuat ulang', (
      WidgetTester tester,
    ) async {
      fakeReportRepo.nextError = const ReportFailureException(
        'Koneksi ke server gagal.',
      );

      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const HomeScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat laporan'), findsOneWidget);
      expect(find.text('Koneksi ke server gagal.'), findsOneWidget);

      fakeReportRepo.nextError = null;
      fakeReportRepo.reportsToReturn = _sampleReports();
      await tester.tap(find.widgetWithText(FilledButton, 'Coba Lagi'));
      await tester.pumpAndSettle();

      expect(fakeReportRepo.fetchCallCount, 2);
      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsOneWidget);
    });

    testWidgets('menampilkan empty state sesuai role saat belum ada laporan', (
      WidgetTester tester,
    ) async {
      fakeReportRepo.reportsToReturn = <ReportModel>[];

      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const HomeScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada laporan'), findsOneWidget);
      expect(
        find.text(
          'Tekan "Buat Laporan" untuk melaporkan kerusakan fasilitas kampus.',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const HomeScreen(user: _petugasUser),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Laporan kerusakan fasilitas kampus yang masuk akan tampil di sini.',
        ),
        findsOneWidget,
      );
    });
  });

  group('HomeScreen search, filter chip, pull-to-refresh, dan interaksi', () {
    setUp(() {
      fakeReportRepo.reportsToReturn = _sampleReports();
    });

    testWidgets('search bar memfilter judul & lokasi serta tombol clear mengembalikan daftar', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const HomeScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'gedung b');
      await tester.pump();

      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsOneWidget);
      expect(find.text('Lampu Koridor Mati'), findsOneWidget);
      expect(find.text('Kursi Kuliah Patah'), findsNothing);

      await tester.enterText(find.byType(TextField), 'kursi');
      await tester.pump();

      expect(find.text('Kursi Kuliah Patah'), findsOneWidget);
      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsNothing);

      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pump();

      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsOneWidget);
      expect(find.text('Lampu Koridor Mati'), findsOneWidget);
      expect(find.text('Kursi Kuliah Patah'), findsOneWidget);
    });

    testWidgets('filter chip status dan kombinasi search menampilkan empty filtered + Reset Filter', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const HomeScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Diproses'));
      await tester.pump();

      expect(find.text('Lampu Koridor Mati'), findsOneWidget);
      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsNothing);
      expect(find.text('Kursi Kuliah Patah'), findsNothing);

      await tester.enterText(find.byType(TextField), 'AC');
      await tester.pump();

      expect(find.text('Laporan tidak ditemukan'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Reset Filter'));
      await tester.pump();

      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsOneWidget);
      expect(find.text('Lampu Koridor Mati'), findsOneWidget);
      expect(find.text('Kursi Kuliah Patah'), findsOneWidget);
      expect(reportProvider.searchQuery, '');
      expect(reportProvider.selectedStatus, AppConstants.statusAll);
    });

    testWidgets('pull-to-refresh memuat ulang data dan menampilkan banner error jika gagal saat data sudah ada', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const HomeScreen(user: _pelaporUser),
        ),
      );
      await tester.pumpAndSettle();

      expect(fakeReportRepo.fetchCallCount, 1);

      fakeReportRepo.nextError = const ReportFailureException(
        'Gagal menyegarkan data.',
      );
      await tester.fling(
        find.byType(ListView).last,
        const Offset(0, 300),
        1000,
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(fakeReportRepo.fetchCallCount, 2);
      expect(find.text('Gagal menyegarkan data.'), findsOneWidget);
      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsOneWidget);
    });

    testWidgets('tap kartu laporan memanggil onReportTap', (
      WidgetTester tester,
    ) async {
      ReportModel? tappedReport;
      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: HomeScreen(
            user: _pelaporUser,
            onReportTap: (report) => tappedReport = report,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Lampu Koridor Mati'));
      await tester.pump();

      expect(tappedReport?.id, 'rep-2');
    });
  });

  group('Visibilitas FAB & tab MainShell berbasis role', () {
    setUp(() {
      fakeReportRepo.reportsToReturn = _sampleReports();
    });

    testWidgets('pelapor melihat FAB Buat Laporan dan 3 tab (Beranda, Draft Lokal, Profil & About)', (
      WidgetTester tester,
    ) async {
      var createTapped = false;

      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: MainShell(
            user: _pelaporUser,
            draftBadgeCount: 2,
            onCreateReport: () => createTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bottomNav = tester.widget<BottomNavigationBar>(
        find.byType(BottomNavigationBar),
      );
      expect(bottomNav.items, hasLength(3));
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Draft Lokal'), findsOneWidget);
      expect(find.text('Profil & About'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);

      final fab = find.widgetWithText(
        FloatingActionButton,
        'Buat Laporan',
      );
      expect(fab, findsOneWidget);
      await tester.tap(fab);
      await tester.pump();
      expect(createTapped, isTrue);

      await tester.enterText(find.byType(TextField), 'Lampu');
      await tester.pump();

      await tester.tap(find.text('Draft Lokal'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada draft lokal'), findsOneWidget);

      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(reportProvider.searchQuery, 'Lampu');
      expect(find.text('Lampu Koridor Mati'), findsOneWidget);
      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsNothing);
    });

    testWidgets('petugas tidak melihat FAB Buat Laporan maupun tab Draft Lokal', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const MainShell(user: _petugasUser),
        ),
      );
      await tester.pumpAndSettle();

      final bottomNav = tester.widget<BottomNavigationBar>(
        find.byType(BottomNavigationBar),
      );
      expect(bottomNav.items, hasLength(2));
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Draft Lokal'), findsNothing);
      expect(find.text('Profil & About'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);

      await tester.tap(find.text('Profil & About'));
      await tester.pumpAndSettle();
      expect(find.text('Pak Budi Sarpras'), findsOneWidget);
      expect(find.text('Role: Petugas'), findsOneWidget);
    });

    testWidgets('AuthGate mengarahkan sesi aktif ke MainShell dan logout kembali ke AuthScreen', (
      WidgetTester tester,
    ) async {
      fakeAuthRepo.currentProfile = _petugasUser;
      await authProvider.initialize();

      await tester.pumpWidget(
        _wrapProviders(
          authProvider: authProvider,
          reportProvider: reportProvider,
          child: const AuthGate(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Draft Lokal'), findsNothing);

      await tester.tap(find.text('Profil & About'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(OutlinedButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
      await tester.pumpAndSettle();

      expect(fakeAuthRepo.logoutCallCount, 1);
      expect(find.byType(AuthScreen), findsOneWidget);
    });
  });
}
