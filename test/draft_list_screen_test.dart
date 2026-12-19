import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/models/report_model.dart';
import 'package:sigap_kampus/models/user_profile.dart';
import 'package:sigap_kampus/providers/auth_provider.dart';
import 'package:sigap_kampus/providers/draft_provider.dart';
import 'package:sigap_kampus/providers/report_provider.dart';
import 'package:sigap_kampus/repositories/auth_repository.dart';
import 'package:sigap_kampus/repositories/draft_repository.dart';
import 'package:sigap_kampus/repositories/report_repository.dart';
import 'package:sigap_kampus/screens/draft_list_screen.dart';
import 'package:sigap_kampus/screens/main_shell.dart';
import 'package:sigap_kampus/screens/report_form_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeReportRepository extends ReportRepository {
  List<ReportModel> reportsToReturn = <ReportModel>[];
  Object? uploadError;
  Object? createError;
  Completer<String>? pendingUploadCompleter;

  int fetchCallCount = 0;
  int uploadPathCallCount = 0;
  int createCallCount = 0;
  String? lastUploadedFilePath;
  String? lastCreatedTitle;
  String? lastCreatedUserId;

  @override
  Future<List<ReportModel>> fetchReports() async {
    fetchCallCount++;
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
  }) async {
    uploadPathCallCount++;
    lastUploadedFilePath = filePath;
    if (pendingUploadCompleter != null) {
      return pendingUploadCompleter!.future;
    }
    if (uploadError != null) throw uploadError!;
    return 'https://example.supabase.co/storage/v1/object/public/report-photos/${userId ?? 'u'}/draft.jpg';
  }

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
  }) async {
    createCallCount++;
    lastCreatedUserId = userId;
    lastCreatedTitle = title;
    if (createError != null) throw createError!;

    final created = ReportModel(
      id: 'rep-from-draft-$createCallCount',
      userId: userId ?? 'pelapor-a',
      title: title,
      description: description,
      category: category,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      photoUrl: photoUrl,
      status: AppConstants.statusMenunggu,
      createdAt: DateTime.utc(2026, 12, 19, 11, 0),
      reporterName: 'Indah',
    );
    reportsToReturn = <ReportModel>[created, ...reportsToReturn];
    return created;
  }
}

class _FakeAuthRepository implements AuthRepository {
  @override
  SupabaseClient? get client => null;

  @override
  bool get hasActiveSession => false;

  @override
  Future<UserProfile?> getCurrentUserProfile() async => null;

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> logout() async {}

  @override
  Future<UserProfile?> register({
    required String fullName,
    required String email,
    required String password,
  }) =>
      throw UnimplementedError();
}

const _pelaporA = UserProfile(
  id: 'pelapor-a',
  fullName: 'Indah',
  email: 'indah@kampus.ac.id',
  role: AppConstants.rolePelapor,
);

const _pelaporB = UserProfile(
  id: 'pelapor-b',
  fullName: 'Yogaa',
  email: 'yogaa@kampus.ac.id',
  role: AppConstants.rolePelapor,
);

const _petugas = UserProfile(
  id: 'petugas-1',
  fullName: 'Pak Budi',
  email: 'budi@kampus.ac.id',
  role: AppConstants.rolePetugas,
);

Widget _buildHost({
  required AuthProvider authProvider,
  required ReportProvider reportProvider,
  required DraftProvider draftProvider,
  required Widget child,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<ReportProvider>.value(value: reportProvider),
      ChangeNotifierProvider<DraftProvider>.value(value: draftProvider),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  late _FakeReportRepository fakeReportRepo;
  late AuthProvider authProvider;
  late ReportProvider reportProvider;
  late DraftRepository draftRepository;
  late DraftProvider draftProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    fakeReportRepo = _FakeReportRepository();
    authProvider = AuthProvider(repository: _FakeAuthRepository());
    reportProvider = ReportProvider(repository: fakeReportRepo);
    draftRepository = DraftRepository(preferences: prefs);
    draftProvider = DraftProvider(
      draftRepository: draftRepository,
      reportRepository: fakeReportRepo,
      nowProvider: () => DateTime.utc(2026, 12, 19, 10, 45),
    );
  });

  group('DraftListScreen tampilan & fallback foto lokal', () {
    testWidgets('menampilkan empty state saat belum ada draft untuk akun aktif', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: const DraftListScreen(user: _pelaporA),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada draft lokal'), findsOneWidget);
      expect(draftProvider.activeUserId, _pelaporA.id);
    });

    testWidgets('menampilkan detail draft dan isolasi draft antar user_id', (
      WidgetTester tester,
    ) async {
      await draftProvider.saveDraft(
        localId: 'draft-a1',
        userId: _pelaporA.id,
        title: 'AC Ruang B204 Bocor',
        description: 'Air menetes di meja dosen.',
        category: 'AC / Pendingin',
        locationText: 'Gedung B Lantai 2',
        localPhotoPath: '/tmp/ac_bocor.jpg',
      );
      await draftProvider.saveDraft(
        localId: 'draft-b1',
        userId: _pelaporB.id,
        title: 'Proyektor Aula Gelap',
        description: 'Lampu proyektor mati.',
        category: 'Proyektor / AV',
        locationText: 'Aula Utama',
        localPhotoPath: '/tmp/proyektor.jpg',
      );

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: DraftListScreen(
            user: _pelaporA,
            photoFileExists: (_) => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('AC Ruang B204 Bocor'), findsOneWidget);
      expect(find.text('AC / Pendingin'), findsOneWidget);
      expect(find.text('Gedung B Lantai 2'), findsOneWidget);
      expect(find.textContaining('Disimpan '), findsOneWidget);
      expect(find.text('Proyektor Aula Gelap'), findsNothing);

      // Ganti ke akun pelapor B: hanya draft milik B yang tampil.
      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: DraftListScreen(
            user: _pelaporB,
            photoFileExists: (_) => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Proyektor Aula Gelap'), findsOneWidget);
      expect(find.text('AC Ruang B204 Bocor'), findsNothing);
    });

    testWidgets('menampilkan fallback saat file foto lokal hilang dan menolak kirim', (
      WidgetTester tester,
    ) async {
      await draftProvider.saveDraft(
        localId: 'draft-missing-photo',
        userId: _pelaporA.id,
        title: 'Lampu Tangga Mati',
        description: 'Tangga barat gelap.',
        category: 'Listrik / Lampu',
        locationText: 'Gedung A Barat',
        localPhotoPath: '/tmp/hilang.jpg',
      );

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: DraftListScreen(
            user: _pelaporA,
            photoFileExists: (_) => false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Foto hilang'), findsOneWidget);
      expect(
        find.text(
          'Foto lokal tidak ditemukan. Pilih ulang melalui Edit sebelum mengirim.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Kirim'));
      await tester.pumpAndSettle();

      expect(fakeReportRepo.uploadPathCallCount, 0);
      expect(fakeReportRepo.createCallCount, 0);
      expect(draftProvider.draftCount, 1);
      expect(
        find.text(
          'Foto lokal tidak ditemukan. Tekan Edit untuk memilih ulang foto sebelum mengirim.',
        ),
        findsOneWidget,
      );
    });
  });

  group('DraftListScreen aksi Kirim, Edit, dan Hapus', () {
    testWidgets('tombol Edit membuka ReportFormScreen mode Edit Draft Lokal', (
      WidgetTester tester,
    ) async {
      await draftProvider.saveDraft(
        localId: 'draft-edit-1',
        userId: _pelaporA.id,
        title: 'Kursi Auditorium Patah',
        description: 'Kaki kursi goyang.',
        category: 'Furnitur',
        locationText: 'Auditorium',
        localPhotoPath: '/tmp/kursi.jpg',
      );

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: DraftListScreen(
            user: _pelaporA,
            photoFileExists: (_) => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Edit'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ReportFormScreen), findsOneWidget);
      expect(find.text('Edit Draft Lokal'), findsOneWidget);
      expect(find.text('Kursi Auditorium Patah'), findsOneWidget);
    });

    testWidgets('tombol Hapus meminta konfirmasi sebelum menghapus draft', (
      WidgetTester tester,
    ) async {
      await draftProvider.saveDraft(
        localId: 'draft-del-1',
        userId: _pelaporA.id,
        title: 'Keran Toilet Rusak',
        description: 'Air mengalir terus.',
        category: 'Plumbing / Air',
        locationText: 'Toilet Lt 1',
        localPhotoPath: '/tmp/keran.jpg',
      );

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: DraftListScreen(
            user: _pelaporA,
            photoFileExists: (_) => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Batalkan konfirmasi hapus.
      await tester.tap(find.byTooltip('Hapus draft'));
      await tester.pumpAndSettle();
      expect(find.text('Hapus Draft'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pumpAndSettle();
      expect(draftProvider.draftCount, 1);
      expect(find.text('Keran Toilet Rusak'), findsOneWidget);

      // Konfirmasi hapus.
      await tester.tap(find.byTooltip('Hapus draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(draftProvider.draftCount, 0);
      expect(find.text('Belum ada draft lokal'), findsOneWidget);
      expect(find.text('Draft berhasil dihapus.'), findsOneWidget);
    });

    testWidgets('tombol Kirim menampilkan loading, menghapus draft, dan me-refresh Beranda', (
      WidgetTester tester,
    ) async {
      final uploadCompleter = Completer<String>();
      fakeReportRepo.pendingUploadCompleter = uploadCompleter;

      await draftProvider.saveDraft(
        localId: 'draft-send-1',
        userId: _pelaporA.id,
        title: 'Lampu Lab 3 Padam',
        description: 'Dua lampu neon mati.',
        category: 'Listrik / Lampu',
        locationText: 'Lab Komputer 3',
        localPhotoPath: '/tmp/lab3.jpg',
      );

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: DraftListScreen(
            user: _pelaporA,
            photoFileExists: (_) => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Kirim'));
      await tester.pump();

      expect(find.text('Mengirim...'), findsOneWidget);

      uploadCompleter.complete(
        'https://example.supabase.co/storage/v1/object/public/report-photos/pelapor-a/lab3.jpg',
      );
      await tester.pumpAndSettle();

      expect(fakeReportRepo.uploadPathCallCount, 1);
      expect(fakeReportRepo.lastUploadedFilePath, '/tmp/lab3.jpg');
      expect(fakeReportRepo.createCallCount, 1);
      expect(fakeReportRepo.lastCreatedUserId, _pelaporA.id);
      expect(fakeReportRepo.lastCreatedTitle, 'Lampu Lab 3 Padam');
      expect(fakeReportRepo.fetchCallCount, 1);
      expect(reportProvider.allReports.map((r) => r.title), [
        'Lampu Lab 3 Padam',
      ]);
      expect(draftProvider.draftCount, 0);
      expect(find.text('Belum ada draft lokal'), findsOneWidget);
      expect(
        find.text('Draft berhasil dikirim dan Beranda diperbarui.'),
        findsOneWidget,
      );
    });

    testWidgets('saat Kirim gagal draft tidak terhapus dan error ditampilkan', (
      WidgetTester tester,
    ) async {
      fakeReportRepo.uploadError = const ReportFailureException(
        'Tidak ada koneksi internet.',
      );

      await draftProvider.saveDraft(
        localId: 'draft-fail-1',
        userId: _pelaporA.id,
        title: 'Pintu Kelas Macet',
        description: 'Engsel rusak.',
        category: 'Lainnya',
        locationText: 'Ruang D102',
        localPhotoPath: '/tmp/pintu.jpg',
      );

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: DraftListScreen(
            user: _pelaporA,
            photoFileExists: (_) => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Kirim'));
      await tester.pumpAndSettle();

      expect(draftProvider.draftCount, 1);
      expect(fakeReportRepo.fetchCallCount, 0);
      expect(find.text('Pintu Kelas Macet'), findsOneWidget);
      expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
    });
  });

  group('Integrasi MainShell dengan DraftListScreen dan badge', () {
    testWidgets('badge jumlah draft tampil otomatis untuk pelapor dan hilang saat draft dihapus', (
      WidgetTester tester,
    ) async {
      await draftRepository.saveDraft(
        (await draftProvider.saveDraft(
          localId: 'draft-nav-1',
          userId: _pelaporA.id,
          title: 'AC Ruang C201 Mati',
          description: 'Tidak menyala.',
          category: 'AC / Pendingin',
          locationText: 'Gedung C',
          localPhotoPath: '/tmp/c201.jpg',
        ))!,
      );
      await draftProvider.saveDraft(
        localId: 'draft-nav-2',
        userId: _pelaporA.id,
        title: 'Kursi Rusak C202',
        description: 'Meja goyang.',
        category: 'Furnitur',
        locationText: 'Gedung C',
        localPhotoPath: '/tmp/c202.jpg',
      );
      // Reset agar MainShell memicu loadDrafts sendiri.
      draftProvider.reset();

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: const MainShell(user: _pelaporA),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(Badge), findsWidgets);
      expect(find.text('2'), findsOneWidget);

      await tester.tap(find.text('Draft Lokal'));
      await tester.pumpAndSettle();

      expect(find.byType(DraftListScreen), findsOneWidget);
      expect(find.text('AC Ruang C201 Mati'), findsOneWidget);
      expect(find.text('Kursi Rusak C202'), findsOneWidget);

      // Hapus 1 draft -> badge turun menjadi 1.
      await tester.tap(find.byTooltip('Hapus draft').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(draftProvider.draftCount, 1);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('petugas tidak melihat tab Draft Lokal maupun badge draft', (
      WidgetTester tester,
    ) async {
      await draftProvider.saveDraft(
        localId: 'draft-other-user',
        userId: _pelaporA.id,
        title: 'Draft Milik Pelapor',
        description: 'Tidak boleh tampil di petugas.',
        category: 'Lainnya',
        locationText: 'Gedung A',
        localPhotoPath: '/tmp/a.jpg',
      );

      await tester.pumpWidget(
        _buildHost(
          authProvider: authProvider,
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          child: const MainShell(user: _petugas),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Draft Lokal'), findsNothing);
      expect(find.byType(DraftListScreen), findsNothing);
      expect(find.byType(Badge), findsNothing);
    });
  });
}
