import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/models/report_model.dart';
import 'package:sigap_kampus/models/user_profile.dart';
import 'package:sigap_kampus/providers/report_provider.dart';
import 'package:sigap_kampus/repositories/report_repository.dart';
import 'package:sigap_kampus/screens/home_screen.dart';
import 'package:sigap_kampus/screens/report_detail_screen.dart';
import 'package:sigap_kampus/screens/report_form_screen.dart';

class _FakeReportRepository extends ReportRepository {
  List<ReportModel> reportsToReturn = <ReportModel>[];
  Object? deleteError;
  Object? followUpError;

  int deleteCallCount = 0;
  int followUpCallCount = 0;

  String? lastDeletedReportId;
  String? lastFollowUpReportId;
  String? lastFollowUpStatus;
  String? lastFollowUpAdminNote;

  @override
  Future<List<ReportModel>> fetchReports() async {
    return List<ReportModel>.from(reportsToReturn);
  }

  @override
  Future<void> deleteReport({required String reportId}) async {
    deleteCallCount++;
    lastDeletedReportId = reportId;
    if (deleteError != null) throw deleteError!;
    reportsToReturn.removeWhere((item) => item.id == reportId);
  }

  @override
  Future<ReportModel> updateReportStatusByPetugas({
    required String reportId,
    required String status,
    required String adminNote,
  }) async {
    followUpCallCount++;
    lastFollowUpReportId = reportId;
    lastFollowUpStatus = status;
    lastFollowUpAdminNote = adminNote;
    if (followUpError != null) throw followUpError!;

    final index = reportsToReturn.indexWhere((item) => item.id == reportId);
    final current = index == -1
        ? _buildReport(id: reportId, userId: _ownerPelapor.id)
        : reportsToReturn[index];
    final updated = current.copyWith(
      status: status,
      adminNote: adminNote,
    );
    if (index != -1) {
      reportsToReturn[index] = updated;
    }
    return updated;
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
}

const _ownerPelapor = UserProfile(
  id: 'pelapor-ocepz',
  fullName: 'Ocepz',
  email: 'ocepz@kampus.ac.id',
  role: AppConstants.rolePelapor,
);

const _otherPelapor = UserProfile(
  id: 'pelapor-lain',
  fullName: 'Dhanil',
  email: 'dhanil@kampus.ac.id',
  role: AppConstants.rolePelapor,
);

const _petugas = UserProfile(
  id: 'petugas-1',
  fullName: 'Pak Budi Sarpras',
  email: 'budi@kampus.ac.id',
  role: AppConstants.rolePetugas,
);

ReportModel _buildReport({
  String id = 'rep-1',
  String userId = 'pelapor-ocepz',
  String title = 'AC Ruang Lab 2 Tidak Dingin',
  String description = 'Hanya mengeluarkan angin hangat sejak pagi.',
  String category = 'AC / Pendingin',
  String locationText = 'Gedung B Lantai 2, Ruang B204',
  double? latitude = -6.123456,
  double? longitude = 106.654321,
  String photoUrl = '',
  String status = AppConstants.statusMenunggu,
  String? adminNote,
  String? reporterName = 'Ocepz',
}) {
  return ReportModel(
    id: id,
    userId: userId,
    title: title,
    description: description,
    category: category,
    locationText: locationText,
    latitude: latitude,
    longitude: longitude,
    photoUrl: photoUrl,
    status: status,
    adminNote: adminNote,
    createdAt: DateTime.utc(2026, 12, 18, 8, 30),
    reporterName: reporterName,
  );
}

Widget _wrapWithProvider({
  required ReportProvider reportProvider,
  required Widget home,
  bool wrapInLauncher = false,
}) {
  return ChangeNotifierProvider<ReportProvider>.value(
    value: reportProvider,
    child: MaterialApp(
      home: wrapInLauncher
          ? Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<bool>(builder: (_) => home),
                      );
                    },
                    child: const Text('Buka Detail'),
                  ),
                ),
              ),
            )
          : home,
    ),
  );
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late _FakeReportRepository fakeRepo;
  late ReportProvider reportProvider;

  setUp(() {
    fakeRepo = _FakeReportRepository();
    reportProvider = ReportProvider(repository: fakeRepo);
  });

  group('ReportDetailScreen tampilan informasi', () {
    testWidgets('menampilkan seluruh detail laporan, GPS, dan catatan petugas jika ada', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        status: AppConstants.statusDiproses,
        adminNote: 'Teknisi AC sedang memeriksa kompresor.',
      );
      fakeRepo.reportsToReturn = <ReportModel>[report];
      await reportProvider.fetchReports();

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _otherPelapor, report: report),
        ),
      );

      expect(find.text('Detail Laporan'), findsOneWidget);
      expect(find.text('AC Ruang Lab 2 Tidak Dingin'), findsOneWidget);
      expect(find.text('AC / Pendingin'), findsOneWidget);
      expect(find.text('Diproses'), findsOneWidget);
      expect(
        find.text('Hanya mengeluarkan angin hangat sejak pagi.'),
        findsOneWidget,
      );
      expect(find.text('Gedung B Lantai 2, Ruang B204'), findsOneWidget);
      expect(find.text('Lat: -6.123456, Lng: 106.654321'), findsOneWidget);
      expect(find.text('Ocepz'), findsOneWidget);
      expect(find.text('Foto laporan tidak tersedia'), findsOneWidget);
      expect(find.text('Catatan Tindak Lanjut Petugas'), findsOneWidget);
      expect(
        find.text('Teknisi AC sedang memeriksa kompresor.'),
        findsOneWidget,
      );
    });

    testWidgets('menampilkan keterangan fallback bila koordinat GPS null dan tanpa catatan petugas', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        latitude: null,
        longitude: null,
        adminNote: null,
        reporterName: null,
      );

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _otherPelapor, report: report),
        ),
      );

      expect(find.text('Koordinat GPS tidak tersedia.'), findsOneWidget);
      expect(find.text('Pelapor'), findsOneWidget);
      expect(find.text('Catatan Tindak Lanjut Petugas'), findsNothing);
    });
  });

  group('ReportDetailScreen visibilitas aksi Edit/Hapus pelapor', () {
    testWidgets('pemilik laporan melihat Edit & Hapus saat status Menunggu tanpa panel petugas', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        userId: _ownerPelapor.id,
        status: AppConstants.statusMenunggu,
      );

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _ownerPelapor, report: report),
        ),
      );

      expect(find.widgetWithText(FilledButton, 'Edit Laporan'), findsOneWidget);
      expect(
        find.widgetWithText(OutlinedButton, 'Hapus Laporan'),
        findsOneWidget,
      );
      expect(find.text('Panel Tindak Lanjut Petugas'), findsNothing);
    });

    testWidgets('non-pemilik tidak melihat Edit & Hapus meski status Menunggu', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        userId: _ownerPelapor.id,
        status: AppConstants.statusMenunggu,
      );

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _otherPelapor, report: report),
        ),
      );

      expect(find.text('Edit Laporan'), findsNothing);
      expect(find.text('Hapus Laporan'), findsNothing);
      expect(find.text('Panel Tindak Lanjut Petugas'), findsNothing);
    });

    testWidgets('pemilik tidak melihat Edit & Hapus saat status Diproses atau Selesai', (
      WidgetTester tester,
    ) async {
      final processingReport = _buildReport(
        id: 'rep-diproses',
        userId: _ownerPelapor.id,
        status: AppConstants.statusDiproses,
      );
      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(
            user: _ownerPelapor,
            report: processingReport,
          ),
        ),
      );
      expect(find.text('Edit Laporan'), findsNothing);
      expect(find.text('Hapus Laporan'), findsNothing);

      final doneReport = _buildReport(
        id: 'rep-selesai',
        userId: _ownerPelapor.id,
        status: AppConstants.statusSelesai,
      );
      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _ownerPelapor, report: doneReport),
        ),
      );
      expect(find.text('Edit Laporan'), findsNothing);
      expect(find.text('Hapus Laporan'), findsNothing);
    });

    testWidgets('tombol Edit Laporan membuka ReportFormScreen mode edit', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        userId: _ownerPelapor.id,
        status: AppConstants.statusMenunggu,
      );

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _ownerPelapor, report: report),
        ),
      );

      await _tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Edit Laporan'),
      );

      expect(find.byType(ReportFormScreen), findsOneWidget);
      expect(find.text('Edit Laporan'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
    });

    testWidgets('konfirmasi Hapus Laporan memanggil deleteReport dan kembali ke layar sebelumnya', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        id: 'rep-del',
        userId: _ownerPelapor.id,
        status: AppConstants.statusMenunggu,
      );
      fakeRepo.reportsToReturn = <ReportModel>[report];
      await reportProvider.fetchReports();

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          wrapInLauncher: true,
          home: ReportDetailScreen(user: _ownerPelapor, report: report),
        ),
      );

      await tester.tap(find.text('Buka Detail'));
      await tester.pumpAndSettle();

      // Batalkan dialog terlebih dahulu
      await _tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Hapus Laporan'),
      );
      expect(find.text('Hapus Laporan?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Batal'));
      await tester.pumpAndSettle();
      expect(fakeRepo.deleteCallCount, 0);

      // Konfirmasi hapus
      await _tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Hapus Laporan'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(fakeRepo.deleteCallCount, 1);
      expect(fakeRepo.lastDeletedReportId, 'rep-del');
      expect(reportProvider.findById('rep-del'), isNull);
      expect(find.text('Buka Detail'), findsOneWidget);
    });

    testWidgets('gagal menghapus laporan menampilkan pesan error dan tetap di detail', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        id: 'rep-del-fail',
        userId: _ownerPelapor.id,
        status: AppConstants.statusMenunggu,
      );
      fakeRepo.deleteError = const ReportFailureException(
        'Status laporan sudah berubah.',
      );

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _ownerPelapor, report: report),
        ),
      );

      await _tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Hapus Laporan'),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(fakeRepo.deleteCallCount, 1);
      expect(find.text('Status laporan sudah berubah.'), findsOneWidget);
      expect(find.byType(ReportDetailScreen), findsOneWidget);
    });
  });

  group('ReportDetailScreen panel tindak lanjut petugas', () {
    testWidgets('petugas melihat panel tindak lanjut tanpa tombol Edit/Hapus dan validasi menolak catatan kosong/spasi', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        id: 'rep-follow-1',
        status: AppConstants.statusMenunggu,
      );
      fakeRepo.reportsToReturn = <ReportModel>[report];
      await reportProvider.fetchReports();

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _petugas, report: report),
        ),
      );

      expect(find.text('Edit Laporan'), findsNothing);
      expect(find.text('Hapus Laporan'), findsNothing);
      expect(find.text('Panel Tindak Lanjut Petugas'), findsOneWidget);

      await _tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Simpan Tindak Lanjut'),
      );
      expect(find.text('Catatan tindak lanjut wajib diisi.'), findsOneWidget);
      expect(fakeRepo.followUpCallCount, 0);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Catatan Tindak Lanjut *'),
        '   ',
      );
      await _tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Simpan Tindak Lanjut'),
      );
      expect(find.text('Catatan tindak lanjut wajib diisi.'), findsOneWidget);
      expect(fakeRepo.followUpCallCount, 0);
    });

    testWidgets('petugas menyimpan status baru dan catatan wajib lalu UI detail langsung diperbarui', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        id: 'rep-follow-2',
        status: AppConstants.statusMenunggu,
      );
      fakeRepo.reportsToReturn = <ReportModel>[report];
      await reportProvider.fetchReports();

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _petugas, report: report),
        ),
      );

      await _tapVisible(tester, find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.text(AppConstants.statusSelesai).last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Catatan Tindak Lanjut *'),
        '  Freon AC sudah diisi ulang dan dingin normal.  ',
      );
      await _tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Simpan Tindak Lanjut'),
      );

      expect(fakeRepo.followUpCallCount, 1);
      expect(fakeRepo.lastFollowUpReportId, 'rep-follow-2');
      expect(fakeRepo.lastFollowUpStatus, AppConstants.statusSelesai);
      expect(
        fakeRepo.lastFollowUpAdminNote,
        'Freon AC sudah diisi ulang dan dingin normal.',
      );
      expect(find.text('Catatan Tindak Lanjut Petugas'), findsOneWidget);
      expect(
        find.text('Tindak lanjut laporan berhasil disimpan.'),
        findsOneWidget,
      );
      expect(
        reportProvider.findById('rep-follow-2')?.status,
        AppConstants.statusSelesai,
      );
    });

    testWidgets('gagal menyimpan tindak lanjut menampilkan SnackBar error', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        id: 'rep-follow-fail',
        status: AppConstants.statusMenunggu,
      );
      fakeRepo.reportsToReturn = <ReportModel>[report];
      fakeRepo.followUpError = const ReportFailureException(
        'Gagal terhubung ke server.',
      );
      await reportProvider.fetchReports();

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: ReportDetailScreen(user: _petugas, report: report),
        ),
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Catatan Tindak Lanjut *'),
        'Sudah dijadwalkan pemeriksaan.',
      );
      await _tapVisible(
        tester,
        find.widgetWithText(FilledButton, 'Simpan Tindak Lanjut'),
      );

      expect(fakeRepo.followUpCallCount, 1);
      expect(find.text('Gagal terhubung ke server.'), findsOneWidget);
    });
  });

  group('Integrasi HomeScreen ke ReportDetailScreen', () {
    testWidgets('tap kartu laporan di HomeScreen membuka ReportDetailScreen', (
      WidgetTester tester,
    ) async {
      final report = _buildReport(
        id: 'rep-nav',
        userId: _ownerPelapor.id,
        title: 'Proyektor Ruang A101 Mati',
        status: AppConstants.statusMenunggu,
      );
      fakeRepo.reportsToReturn = <ReportModel>[report];

      await tester.pumpWidget(
        _wrapWithProvider(
          reportProvider: reportProvider,
          home: const HomeScreen(user: _ownerPelapor),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Proyektor Ruang A101 Mati'));
      await tester.pumpAndSettle();

      expect(find.byType(ReportDetailScreen), findsOneWidget);
      expect(find.text('Detail Laporan'), findsOneWidget);
      expect(find.text('Edit Laporan'), findsOneWidget);
      expect(find.text('Hapus Laporan'), findsOneWidget);
    });
  });
}
