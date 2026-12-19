import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/models/report_model.dart';
import 'package:sigap_kampus/models/user_profile.dart';
import 'package:sigap_kampus/providers/draft_provider.dart';
import 'package:sigap_kampus/providers/report_provider.dart';
import 'package:sigap_kampus/repositories/draft_repository.dart';
import 'package:sigap_kampus/repositories/report_repository.dart';
import 'package:sigap_kampus/screens/home_screen.dart';
import 'package:sigap_kampus/screens/report_form_screen.dart';

class _FakeReportRepository extends ReportRepository {
  List<ReportModel> reportsToReturn = <ReportModel>[];
  Object? uploadError;
  Object? createError;
  Object? updateError;

  int fetchCallCount = 0;
  int uploadPathCallCount = 0;
  int createCallCount = 0;
  int updateCallCount = 0;

  String? lastUploadedFilePath;
  String? lastCreatedUserId;
  String? lastCreatedTitle;
  String? lastCreatedDescription;
  String? lastCreatedCategory;
  String? lastCreatedLocation;
  double? lastCreatedLatitude;
  double? lastCreatedLongitude;
  String? lastCreatedPhotoUrl;

  String? lastUpdatedReportId;
  String? lastUpdatedPhotoUrl;
  String? lastUpdatedTitle;
  double? lastUpdatedLatitude;
  double? lastUpdatedLongitude;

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
    if (uploadError != null) throw uploadError!;
    return 'https://example.supabase.co/storage/v1/object/public/report-photos/${userId ?? 'u'}/foto.jpg';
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
    lastCreatedDescription = description;
    lastCreatedCategory = category;
    lastCreatedLocation = locationText;
    lastCreatedLatitude = latitude;
    lastCreatedLongitude = longitude;
    lastCreatedPhotoUrl = photoUrl;
    if (createError != null) throw createError!;

    return ReportModel(
      id: 'rep-created-$createCallCount',
      userId: userId ?? 'pelapor-1',
      title: title,
      description: description,
      category: category,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      photoUrl: photoUrl,
      status: AppConstants.statusMenunggu,
      createdAt: DateTime.utc(2026, 12, 19, 10, 0),
      reporterName: 'Indah',
    );
  }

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
  }) async {
    updateCallCount++;
    lastUpdatedReportId = reportId;
    lastUpdatedTitle = title;
    lastUpdatedPhotoUrl = photoUrl;
    lastUpdatedLatitude = latitude;
    lastUpdatedLongitude = longitude;
    if (updateError != null) throw updateError!;

    return ReportModel(
      id: reportId,
      userId: 'pelapor-1',
      title: title,
      description: description,
      category: category,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      photoUrl: photoUrl,
      status: AppConstants.statusMenunggu,
      createdAt: DateTime.utc(2026, 12, 19, 8, 0),
      reporterName: 'Indah',
    );
  }
}

const _pelapor = UserProfile(
  id: 'pelapor-indah',
  fullName: 'Indah',
  email: 'indah@kampus.ac.id',
  role: AppConstants.rolePelapor,
);

Widget _buildTestHost({
  required ReportProvider reportProvider,
  required DraftProvider draftProvider,
  required Widget home,
  bool wrapInLauncher = false,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<ReportProvider>.value(value: reportProvider),
      ChangeNotifierProvider<DraftProvider>.value(value: draftProvider),
    ],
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
                    child: const Text('Buka Form'),
                  ),
                ),
              ),
            )
          : home,
    ),
  );
}

Future<void> _fillRequiredTextFields(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Judul Laporan'),
    'AC Lab 2 Tidak Dingin',
  );
  await tester.tap(find.byType(DropdownButtonFormField<String>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('AC / Pendingin').last);
  await tester.pumpAndSettle();
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Lokasi Gedung / Ruangan'),
    'Gedung B Lantai 2, Ruang B204',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Deskripsi Kerusakan'),
    'Udara yang keluar tidak dingin sejak pagi.',
  );
}

Future<void> _tapVisibleButton(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late _FakeReportRepository fakeReportRepo;
  late ReportProvider reportProvider;
  late DraftProvider draftProvider;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();
    fakeReportRepo = _FakeReportRepository();
    reportProvider = ReportProvider(repository: fakeReportRepo);
    draftProvider = DraftProvider(
      draftRepository: DraftRepository(preferences: prefs),
      reportRepository: fakeReportRepo,
      nowProvider: () => DateTime.utc(2026, 12, 19, 10, 30),
    );
  });

  group('ReportFormScreen validasi & media', () {
    testWidgets('validasi menolak submit online dan simpan draft jika field wajib kosong', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          home: ReportFormScreen(
            user: _pelapor,
            autoFetchGps: false,
            imagePicker: (_) async => null,
            locationFetcher: () async => null,
          ),
        ),
      );

      await _tapVisibleButton(
        tester,
        find.widgetWithText(FilledButton, 'Kirim Laporan'),
      );

      expect(find.text('Foto kerusakan wajib dipilih.'), findsOneWidget);
      expect(find.text('Judul laporan wajib diisi.'), findsOneWidget);
      expect(find.text('Kategori kerusakan wajib dipilih.'), findsOneWidget);
      expect(find.text('Lokasi gedung/ruangan wajib diisi.'), findsOneWidget);
      expect(find.text('Deskripsi kerusakan wajib diisi.'), findsOneWidget);
      expect(fakeReportRepo.createCallCount, 0);
      expect(draftProvider.draftCount, 0);

      await _tapVisibleButton(
        tester,
        find.widgetWithText(OutlinedButton, 'Simpan ke Draft Lokal'),
      );
      expect(fakeReportRepo.createCallCount, 0);
      expect(draftProvider.draftCount, 0);
    });

    testWidgets('tombol Kamera (utama) dan Galeri memanggil ImageSource yang sesuai', (
      WidgetTester tester,
    ) async {
      final pickedSources = <ImageSource>[];

      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          home: ReportFormScreen(
            user: _pelapor,
            autoFetchGps: false,
            imagePicker: (source) async {
              pickedSources.add(source);
              return source == ImageSource.camera
                  ? '/tmp/kamera.jpg'
                  : '/tmp/galeri.jpg';
            },
            locationFetcher: () async => null,
          ),
        ),
      );

      await tester.tap(find.text('Kamera'));
      await tester.pumpAndSettle();
      expect(pickedSources, [ImageSource.camera]);
      final cameraImage = tester.widget<Image>(find.byType(Image));
      expect((cameraImage.image as FileImage).file.path, '/tmp/kamera.jpg');

      await tester.tap(find.text('Galeri'));
      await tester.pumpAndSettle();
      expect(pickedSources, [ImageSource.camera, ImageSource.gallery]);
      final galleryImage = tester.widget<Image>(find.byType(Image));
      expect((galleryImage.image as FileImage).file.path, '/tmp/galeri.jpg');
    });

    testWidgets('tombol Ambil GPS dapat mengulang pembacaan dan menangani error sebagai fallback null', (
      WidgetTester tester,
    ) async {
      var callCount = 0;

      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          home: ReportFormScreen(
            user: _pelapor,
            autoFetchGps: false,
            imagePicker: (_) async => null,
            locationFetcher: () async {
              callCount++;
              if (callCount == 1) {
                throw Exception('GPS mati');
              }
              return const ReportCoordinates(
                latitude: -6.123456,
                longitude: 106.654321,
              );
            },
          ),
        ),
      );

      await _tapVisibleButton(tester, find.text('Ambil GPS'));
      expect(
        find.text('GPS tidak tersedia — gunakan teks lokasi gedung.'),
        findsOneWidget,
      );

      await _tapVisibleButton(tester, find.text('Ambil GPS'));
      expect(find.text('Lat: -6.123456, Lng: 106.654321'), findsOneWidget);
      expect(find.text('Perbarui'), findsOneWidget);
    });
  });

  group('ReportFormScreen GPS fallback & aksi kirim/draft', () {
    testWidgets('fallback GPS null tetap mengizinkan kirim laporan online dengan lokasi teks', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          wrapInLauncher: true,
          home: ReportFormScreen(
            user: _pelapor,
            imagePicker: (_) async => '/tmp/ac_rusak.jpg',
            locationFetcher: () async => null,
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      expect(
        find.text('GPS tidak tersedia — gunakan teks lokasi gedung.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Kamera'));
      await tester.pumpAndSettle();
      await _fillRequiredTextFields(tester);

      await _tapVisibleButton(
        tester,
        find.widgetWithText(FilledButton, 'Kirim Laporan'),
      );

      expect(fakeReportRepo.uploadPathCallCount, 1);
      expect(fakeReportRepo.lastUploadedFilePath, '/tmp/ac_rusak.jpg');
      expect(fakeReportRepo.createCallCount, 1);
      expect(fakeReportRepo.lastCreatedUserId, _pelapor.id);
      expect(fakeReportRepo.lastCreatedTitle, 'AC Lab 2 Tidak Dingin');
      expect(fakeReportRepo.lastCreatedCategory, 'AC / Pendingin');
      expect(
        fakeReportRepo.lastCreatedLocation,
        'Gedung B Lantai 2, Ruang B204',
      );
      expect(fakeReportRepo.lastCreatedLatitude, isNull);
      expect(fakeReportRepo.lastCreatedLongitude, isNull);
      expect(draftProvider.draftCount, 0);
      expect(find.text('Buka Form'), findsOneWidget);
    });

    testWidgets('mengambil GPS otomatis dan menyimpan ke Draft Lokal tanpa upload', (
      WidgetTester tester,
    ) async {
      final gpsCompleter = Completer<ReportCoordinates?>();

      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          wrapInLauncher: true,
          home: ReportFormScreen(
            user: _pelapor,
            imagePicker: (_) async => '/tmp/proyektor.jpg',
            locationFetcher: () => gpsCompleter.future,
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pump();
      await tester.pump();

      expect(find.text('Mengambil koordinat GPS...'), findsOneWidget);

      gpsCompleter.complete(
        const ReportCoordinates(latitude: -6.201234, longitude: 106.815678),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Lat: -6.201234, Lng: 106.815678'),
        findsOneWidget,
      );

      await tester.tap(find.text('Kamera'));
      await tester.pumpAndSettle();
      await _fillRequiredTextFields(tester);

      await _tapVisibleButton(
        tester,
        find.widgetWithText(OutlinedButton, 'Simpan ke Draft Lokal'),
      );

      expect(fakeReportRepo.uploadPathCallCount, 0);
      expect(fakeReportRepo.createCallCount, 0);
      expect(draftProvider.draftCount, 1);

      final saved = draftProvider.drafts.single;
      expect(saved.userId, _pelapor.id);
      expect(saved.title, 'AC Lab 2 Tidak Dingin');
      expect(saved.category, 'AC / Pendingin');
      expect(saved.localPhotoPath, '/tmp/proyektor.jpg');
      expect(saved.latitude, closeTo(-6.201234, 0.000001));
      expect(saved.longitude, closeTo(106.815678, 0.000001));
      expect(find.text('Buka Form'), findsOneWidget);
    });

    testWidgets('saat kirim online gagal menawarkan tombol Simpan Draft pada SnackBar', (
      WidgetTester tester,
    ) async {
      fakeReportRepo.uploadError = const ReportFailureException(
        'Tidak ada koneksi internet.',
      );

      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          wrapInLauncher: true,
          home: ReportFormScreen(
            user: _pelapor,
            imagePicker: (_) async => '/tmp/offline.jpg',
            locationFetcher: () async => null,
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Galeri'));
      await tester.pumpAndSettle();
      await _fillRequiredTextFields(tester);

      await _tapVisibleButton(
        tester,
        find.widgetWithText(FilledButton, 'Kirim Laporan'),
      );

      expect(find.text('Tidak ada koneksi internet.'), findsOneWidget);
      expect(find.text('Simpan Draft'), findsOneWidget);

      await tester.tap(find.text('Simpan Draft'));
      await tester.pumpAndSettle();

      expect(draftProvider.draftCount, 1);
      expect(draftProvider.drafts.single.localPhotoPath, '/tmp/offline.jpg');
      expect(find.text('Buka Form'), findsOneWidget);
    });
  });

  group('ReportFormScreen mode edit & integrasi HomeScreen', () {
    testWidgets('mode Edit Draft Lokal memperbarui draft yang sama dan menghapusnya saat kirim sukses', (
      WidgetTester tester,
    ) async {
      final existingDraft = await draftProvider.saveDraft(
        localId: 'draft-lama-1',
        userId: _pelapor.id,
        title: 'Lampu Mati',
        description: 'Koridor lantai 1 gelap.',
        category: 'Listrik / Lampu',
        locationText: 'Gedung A Lt 1',
        latitude: -6.2,
        longitude: 106.8,
        localPhotoPath: '/tmp/lampu.jpg',
      );

      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          wrapInLauncher: true,
          home: ReportFormScreen(
            user: _pelapor,
            initialDraft: existingDraft,
            imagePicker: (_) async => null,
            locationFetcher: () async => null,
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Draft Lokal'), findsOneWidget);
      expect(find.text('Lampu Mati'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Laporan'),
        'Lampu Koridor Mati Total',
      );

      await _tapVisibleButton(
        tester,
        find.widgetWithText(FilledButton, 'Kirim Laporan'),
      );

      expect(fakeReportRepo.createCallCount, 1);
      expect(fakeReportRepo.lastCreatedTitle, 'Lampu Koridor Mati Total');
      expect(draftProvider.draftCount, 0);
      expect(find.text('Buka Form'), findsOneWidget);
    });

    testWidgets('mode Edit Laporan Online menampilkan Simpan Perubahan tanpa tombol draft', (
      WidgetTester tester,
    ) async {
      final existingReport = ReportModel(
        id: 'rep-edit-1',
        userId: _pelapor.id,
        title: 'Kursi Patah',
        description: 'Sandaran kursi lepas.',
        category: 'Furnitur',
        locationText: 'Ruang C101',
        latitude: null,
        longitude: null,
        photoUrl: 'https://example.supabase.co/storage/v1/object/public/report-photos/u/old.jpg',
        status: AppConstants.statusMenunggu,
        createdAt: DateTime.utc(2026, 12, 19, 8, 0),
        reporterName: 'Indah',
      );

      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          wrapInLauncher: true,
          home: ReportFormScreen(
            user: _pelapor,
            initialReport: existingReport,
            imagePicker: (_) async => null,
            locationFetcher: () async => null,
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Laporan'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('Simpan ke Draft Lokal'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul Laporan'),
        'Kursi Baris Depan Patah',
      );

      await _tapVisibleButton(
        tester,
        find.widgetWithText(FilledButton, 'Simpan Perubahan'),
      );

      expect(fakeReportRepo.uploadPathCallCount, 0);
      expect(fakeReportRepo.updateCallCount, 1);
      expect(fakeReportRepo.lastUpdatedReportId, 'rep-edit-1');
      expect(fakeReportRepo.lastUpdatedTitle, 'Kursi Baris Depan Patah');
      expect(fakeReportRepo.lastUpdatedPhotoUrl, existingReport.photoUrl);
      expect(fakeReportRepo.lastUpdatedLatitude, isNull);
      expect(fakeReportRepo.lastUpdatedLongitude, isNull);
      expect(find.text('Buka Form'), findsOneWidget);
    });

    testWidgets('FAB Buat Laporan di HomeScreen membuka ReportFormScreen', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildTestHost(
          reportProvider: reportProvider,
          draftProvider: draftProvider,
          home: const HomeScreen(user: _pelapor),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.widgetWithText(FloatingActionButton, 'Buat Laporan'),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(ReportFormScreen), findsOneWidget);
      expect(find.text('Kirim Laporan'), findsOneWidget);
      expect(find.text('Simpan ke Draft Lokal'), findsOneWidget);
    });
  });
}
