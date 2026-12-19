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
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeReportRepository extends ReportRepository {
  FakeReportRepository();

  List<ReportModel> reportsToReturn = <ReportModel>[];
  String uploadedUrlToReturn =
      'https://example.supabase.co/storage/v1/object/public/report-photos/u1/123.jpg';
  Object? nextError;

  int fetchCallCount = 0;
  int uploadBytesCallCount = 0;
  int uploadPathCallCount = 0;
  int createCallCount = 0;
  int updatePelaporCallCount = 0;
  int deleteCallCount = 0;
  int updatePetugasCallCount = 0;

  String? lastUploadedFilePath;
  Uint8List? lastUploadedBytes;
  String? lastCreatedPhotoUrl;
  String? lastDeletedReportId;

  @override
  Future<List<ReportModel>> fetchReports() async {
    fetchCallCount++;
    if (nextError != null) throw nextError!;
    return List<ReportModel>.from(reportsToReturn);
  }

  @override
  Future<String> uploadReportPhoto({
    required Uint8List bytes,
    String? userId,
  }) async {
    uploadBytesCallCount++;
    lastUploadedBytes = bytes;
    if (nextError != null) throw nextError!;
    return uploadedUrlToReturn;
  }

  @override
  Future<String> uploadReportPhotoFromPath({
    required String filePath,
    String? userId,
  }) async {
    uploadPathCallCount++;
    lastUploadedFilePath = filePath;
    if (nextError != null) throw nextError!;
    return uploadedUrlToReturn;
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
    lastCreatedPhotoUrl = photoUrl;
    if (nextError != null) throw nextError!;
    if (photoUrl.trim().isEmpty) {
      throw const ReportFailureException('Foto kerusakan wajib tersedia.');
    }
    return ReportModel(
      id: 'rep-created-$createCallCount',
      userId: userId ?? 'user-1',
      title: title,
      description: description,
      category: category,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      photoUrl: photoUrl,
      status: AppConstants.statusMenunggu,
      createdAt: DateTime.utc(2026, 12, 18, 12, 0),
      reporterName: 'Dhanil',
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
    updatePelaporCallCount++;
    if (nextError != null) throw nextError!;
    return ReportModel(
      id: reportId,
      userId: 'user-1',
      title: title,
      description: description,
      category: category,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      photoUrl: photoUrl,
      status: AppConstants.statusMenunggu,
      createdAt: DateTime.utc(2026, 12, 18, 10, 0),
      reporterName: 'Dhanil',
    );
  }

  @override
  Future<void> deleteReport({required String reportId}) async {
    deleteCallCount++;
    lastDeletedReportId = reportId;
    if (nextError != null) throw nextError!;
  }

  @override
  Future<ReportModel> updateReportStatusByPetugas({
    required String reportId,
    required String status,
    required String adminNote,
  }) async {
    updatePetugasCallCount++;
    if (nextError != null) throw nextError!;
    if (adminNote.trim().isEmpty) {
      throw const ReportFailureException(
        'Catatan tindak lanjut wajib diisi oleh petugas.',
      );
    }
    return ReportModel(
      id: reportId,
      userId: 'user-1',
      title: 'AC Lab B201 Bocor',
      description: 'Menetes ke lantai',
      category: AppConstants.categories.first,
      locationText: 'Gedung B Lantai 2',
      photoUrl: 'https://example.supabase.co/photo-1.jpg',
      status: status,
      adminNote: adminNote.trim(),
      createdAt: DateTime.utc(2026, 12, 18, 9, 0),
      reporterName: 'Dhanil',
    );
  }
}

class _StubAuthRepository implements AuthRepository {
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
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}

  @override
  Future<UserProfile?> register({
    required String fullName,
    required String email,
    required String password,
  }) {
    throw UnimplementedError();
  }
}

ReportModel _sampleReport({
  required String id,
  required String title,
  required String locationText,
  String status = AppConstants.statusMenunggu,
  String category = 'AC / Pendingin',
  String? adminNote,
}) {
  return ReportModel(
    id: id,
    userId: 'user-1',
    title: title,
    description: 'Deskripsi $title',
    category: category,
    locationText: locationText,
    photoUrl: 'https://example.supabase.co/$id.jpg',
    status: status,
    adminNote: adminNote,
    createdAt: DateTime.utc(2026, 12, 18, 8, 0),
    reporterName: 'Dhanil',
  );
}

void main() {
  late FakeReportRepository fakeRepo;
  late ReportProvider provider;

  setUp(() {
    fakeRepo = FakeReportRepository();
    provider = ReportProvider(repository: fakeRepo);
  });

  group('ReportProvider state awal & fetchReports', () {
    test('state awal kosong, tidak loading, filter Semua, dan query kosong', () {
      expect(provider.allReports, isEmpty);
      expect(provider.filteredReports, isEmpty);
      expect(provider.selectedStatus, AppConstants.statusAll);
      expect(provider.searchQuery, '');
      expect(provider.isLoading, isFalse);
      expect(provider.isSubmitting, isFalse);
      expect(provider.hasLoaded, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.hasActiveFilter, isFalse);
      expect(provider.isEmpty, isTrue);
      expect(provider.isAllReportsEmpty, isTrue);
    });

    test('fetchReports memuat data laporan dan memicu transisi loading [true, false]', () async {
      final loadingStates = <bool>[];
      provider.addListener(() {
        loadingStates.add(provider.isLoading);
      });

      fakeRepo.reportsToReturn = <ReportModel>[
        _sampleReport(
          id: 'rep-1',
          title: 'AC Ruang B201 Mati',
          locationText: 'Gedung B Lantai 2',
          status: AppConstants.statusMenunggu,
        ),
        _sampleReport(
          id: 'rep-2',
          title: 'Proyektor Aula Buram',
          locationText: 'Gedung A Aula',
          status: AppConstants.statusDiproses,
        ),
      ];

      final success = await provider.fetchReports();

      expect(success, isTrue);
      expect(fakeRepo.fetchCallCount, 1);
      expect(loadingStates, const <bool>[true, false]);
      expect(provider.hasLoaded, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.allReports, hasLength(2));
      expect(provider.filteredReports, hasLength(2));
      expect(provider.isEmpty, isFalse);
      expect(provider.isAllReportsEmpty, isFalse);
    });

    test('fetchReports saat data kosong menandai state kosong tanpa error', () async {
      fakeRepo.reportsToReturn = <ReportModel>[];

      final success = await provider.fetchReports();

      expect(success, isTrue);
      expect(provider.hasLoaded, isTrue);
      expect(provider.isAllReportsEmpty, isTrue);
      expect(provider.isEmpty, isTrue);
      expect(provider.errorMessage, isNull);
    });

    test('fetchReports gagal menyimpan errorMessage dan mereset isLoading', () async {
      fakeRepo.nextError = const ReportFailureException(
        'Terjadi gangguan jaringan saat memuat laporan.',
      );

      final success = await provider.fetchReports();

      expect(success, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isFalse);
      expect(
        provider.errorMessage,
        'Terjadi gangguan jaringan saat memuat laporan.',
      );
    });
  });

  group('ReportProvider pencarian & filter status', () {
    setUp(() async {
      fakeRepo.reportsToReturn = <ReportModel>[
        _sampleReport(
          id: 'rep-1',
          title: 'AC Ruang Lab 2 Tidak Dingin',
          locationText: 'Gedung B Lantai 2',
          status: AppConstants.statusMenunggu,
        ),
        _sampleReport(
          id: 'rep-2',
          title: 'Lampu Koridor Mati',
          locationText: 'Gedung B Lantai 1',
          status: AppConstants.statusDiproses,
        ),
        _sampleReport(
          id: 'rep-3',
          title: 'Kursi Kuliah Patah',
          locationText: 'Gedung C Ruang C101',
          status: AppConstants.statusSelesai,
        ),
      ];
      await provider.fetchReports();
    });

    test('filter status menyaring sesuai Menunggu, Diproses, Selesai, dan Semua', () {
      provider.setStatusFilter(AppConstants.statusMenunggu);
      expect(provider.selectedStatus, AppConstants.statusMenunggu);
      expect(provider.filteredReports.map((e) => e.id), const <String>['rep-1']);

      provider.setStatusFilter(AppConstants.statusDiproses);
      expect(provider.filteredReports.map((e) => e.id), const <String>['rep-2']);

      provider.setStatusFilter(AppConstants.statusSelesai);
      expect(provider.filteredReports.map((e) => e.id), const <String>['rep-3']);

      provider.setStatusFilter(AppConstants.statusAll);
      expect(provider.filteredReports, hasLength(3));
    });

    test('setStatusFilter mengabaikan status yang tidak valid', () {
      provider.setStatusFilter('TidakValid');
      expect(provider.selectedStatus, AppConstants.statusAll);
      expect(provider.filteredReports, hasLength(3));
    });

    test('pencarian kata kunci mencocokkan title dan locationText secara case-insensitive', () {
      provider.setSearchQuery('  lampu ');
      expect(provider.filteredReports.map((e) => e.id), const <String>['rep-2']);

      provider.setSearchQuery('gedung b');
      expect(
        provider.filteredReports.map((e) => e.id),
        const <String>['rep-1', 'rep-2'],
      );
    });

    test('kombinasi filter status + search query menyaring secara akurat dan menandai empty state terfilter', () {
      provider.setStatusFilter(AppConstants.statusDiproses);
      provider.setSearchQuery('gedung b');
      expect(provider.filteredReports.map((e) => e.id), const <String>['rep-2']);
      expect(provider.hasActiveFilter, isTrue);

      provider.setSearchQuery('AC');
      expect(provider.filteredReports, isEmpty);
      expect(provider.isEmpty, isTrue);
      expect(provider.isAllReportsEmpty, isFalse);

      provider.clearFilters();
      expect(provider.selectedStatus, AppConstants.statusAll);
      expect(provider.searchQuery, '');
      expect(provider.hasActiveFilter, isFalse);
      expect(provider.filteredReports, hasLength(3));
    });
  });

  group('ReportProvider mutasi laporan', () {
    test('createReport dengan photoUrl menambah laporan baru di urutan teratas', () async {
      final submittingStates = <bool>[];
      provider.addListener(() {
        submittingStates.add(provider.isSubmitting);
      });

      final success = await provider.createReport(
        userId: 'user-1',
        title: 'Kran Air Wastafel Bocor',
        description: 'Air menetes terus',
        category: 'Plumbing / Air',
        locationText: 'Toilet Gedung A',
        latitude: -6.2,
        longitude: 106.8,
        photoUrl: 'https://example.supabase.co/wastafel.jpg',
      );

      expect(success, isTrue);
      expect(submittingStates, const <bool>[true, false]);
      expect(fakeRepo.createCallCount, 1);
      expect(provider.allReports, hasLength(1));
      expect(provider.allReports.first.title, 'Kran Air Wastafel Bocor');
      expect(provider.allReports.first.status, AppConstants.statusMenunggu);
      expect(provider.errorMessage, isNull);
    });

    test('createReport dengan photoBytes dan photoFilePath mengunggah foto sebelum insert', () async {
      final okBytes = await provider.createReport(
        userId: 'user-1',
        title: 'Lampu Lab Padam',
        description: 'Mati total',
        category: 'Listrik / Lampu',
        locationText: 'Lab Komputer 1',
        photoBytes: Uint8List.fromList(<int>[1, 2, 3]),
      );
      expect(okBytes, isTrue);
      expect(fakeRepo.uploadBytesCallCount, 1);
      expect(fakeRepo.lastCreatedPhotoUrl, fakeRepo.uploadedUrlToReturn);

      final okPath = await provider.createReport(
        userId: 'user-1',
        title: 'Meja Rusak',
        description: 'Kaki meja patah',
        category: 'Furnitur',
        locationText: 'Ruang D102',
        photoFilePath: '/tmp/meja.jpg',
      );
      expect(okPath, isTrue);
      expect(fakeRepo.uploadPathCallCount, 1);
      expect(fakeRepo.lastUploadedFilePath, '/tmp/meja.jpg');
    });

    test('createReport gagal menyimpan errorMessage dan mereset isSubmitting', () async {
      fakeRepo.nextError = const ReportFailureException('Gagal upload foto.');

      final success = await provider.createReport(
        userId: 'user-1',
        title: 'AC Mati',
        description: 'Tidak menyala',
        category: 'AC / Pendingin',
        locationText: 'Ruang B101',
        photoBytes: Uint8List.fromList(<int>[1, 2]),
      );

      expect(success, isFalse);
      expect(provider.isSubmitting, isFalse);
      expect(provider.errorMessage, 'Gagal upload foto.');
      expect(provider.allReports, isEmpty);
    });

    test('updateReportByPelapor memperbarui item laporan di state', () async {
      fakeRepo.reportsToReturn = <ReportModel>[
        _sampleReport(
          id: 'rep-1',
          title: 'AC Lama',
          locationText: 'Ruang B201',
        ),
      ];
      await provider.fetchReports();

      final success = await provider.updateReportByPelapor(
        reportId: 'rep-1',
        title: 'AC Ruang B201 Mati Total',
        description: 'Sudah dicek sekring',
        category: 'AC / Pendingin',
        locationText: 'Gedung B Ruang B201',
        photoUrl: 'https://example.supabase.co/rep-1.jpg',
      );

      expect(success, isTrue);
      expect(fakeRepo.updatePelaporCallCount, 1);
      expect(provider.findById('rep-1')?.title, 'AC Ruang B201 Mati Total');
      expect(provider.findById('rep-1')?.locationText, 'Gedung B Ruang B201');
    });

    test('deleteReport menghapus laporan dari state dan mempertahankan saat gagal', () async {
      fakeRepo.reportsToReturn = <ReportModel>[
        _sampleReport(id: 'rep-1', title: 'Item 1', locationText: 'Gedung A'),
        _sampleReport(id: 'rep-2', title: 'Item 2', locationText: 'Gedung B'),
      ];
      await provider.fetchReports();

      fakeRepo.nextError = const ReportFailureException('Tidak punya izin.');
      final failedDelete = await provider.deleteReport('rep-1');
      expect(failedDelete, isFalse);
      expect(provider.allReports, hasLength(2));
      expect(provider.errorMessage, 'Tidak punya izin.');

      fakeRepo.nextError = null;
      final successDelete = await provider.deleteReport('rep-1');
      expect(successDelete, isTrue);
      expect(fakeRepo.lastDeletedReportId, 'rep-1');
      expect(provider.allReports.map((e) => e.id), const <String>['rep-2']);
    });

    test('updateReportStatusByPetugas memperbarui status & adminNote serta menyesuaikan hasil filter', () async {
      fakeRepo.reportsToReturn = <ReportModel>[
        _sampleReport(
          id: 'rep-1',
          title: 'AC Lab B201 Bocor',
          locationText: 'Gedung B Lantai 2',
          status: AppConstants.statusMenunggu,
        ),
      ];
      await provider.fetchReports();
      provider.setStatusFilter(AppConstants.statusMenunggu);
      expect(provider.filteredReports, hasLength(1));

      final invalidSuccess = await provider.updateReportStatusByPetugas(
        reportId: 'rep-1',
        status: AppConstants.statusDiproses,
        adminNote: '   ',
      );
      expect(invalidSuccess, isFalse);
      expect(
        provider.errorMessage,
        'Catatan tindak lanjut wajib diisi oleh petugas.',
      );

      final success = await provider.updateReportStatusByPetugas(
        reportId: 'rep-1',
        status: AppConstants.statusDiproses,
        adminNote: 'Teknisi sedang menuju lokasi.',
      );
      expect(success, isTrue);
      expect(fakeRepo.updatePetugasCallCount, 2);
      expect(provider.findById('rep-1')?.status, AppConstants.statusDiproses);
      expect(
        provider.findById('rep-1')?.adminNote,
        'Teknisi sedang menuju lokasi.',
      );
      // Karena filter aktif Menunggu, laporan yang kini Diproses otomatis keluar dari filteredReports.
      expect(provider.filteredReports, isEmpty);

      provider.setStatusFilter(AppConstants.statusDiproses);
      expect(provider.filteredReports, hasLength(2));
      expect(
        provider.filteredReports.any((report) => report.id == 'rep-1'),
        isTrue,
      );
    });

    test('clearError dan reset membersihkan state dengan benar', () async {
      fakeRepo.nextError = const ReportFailureException('Error jaringan');
      await provider.fetchReports();
      expect(provider.errorMessage, 'Error jaringan');

      provider.clearError();
      expect(provider.errorMessage, isNull);

      fakeRepo.nextError = null;
      fakeRepo.reportsToReturn = <ReportModel>[
        _sampleReport(id: 'rep-1', title: 'AC', locationText: 'Gedung A'),
      ];
      await provider.fetchReports();
      provider.setStatusFilter(AppConstants.statusSelesai);
      provider.setSearchQuery('AC');

      provider.reset();
      expect(provider.allReports, isEmpty);
      expect(provider.selectedStatus, AppConstants.statusAll);
      expect(provider.searchQuery, '');
      expect(provider.hasLoaded, isFalse);
      expect(provider.errorMessage, isNull);
    });
  });

  group('Integrasi MultiProvider di SigapKampusApp', () {
    testWidgets('SigapKampusApp menyediakan ReportProvider di widget tree', (
      WidgetTester tester,
    ) async {
      final authProvider = AuthProvider(repository: _StubAuthRepository());
      await authProvider.initialize();

      await tester.pumpWidget(
        SigapKampusApp(
          authProvider: authProvider,
          reportProvider: provider,
          enableAuthFlow: true,
        ),
      );
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(Scaffold).first);
      final providedReportProvider = Provider.of<ReportProvider>(
        element,
        listen: false,
      );
      expect(identical(providedReportProvider, provider), isTrue);
    });
  });
}
