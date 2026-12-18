import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/repositories/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeReportRemoteDataSource implements ReportRemoteDataSource {
  @override
  String? currentUserId = 'user-pelapor-1';

  List<Map<String, dynamic>> fetchResult = <Map<String, dynamic>>[];
  Map<String, dynamic>? insertResult;
  Map<String, dynamic>? updateResult;
  Map<String, dynamic>? deleteResult;
  String? uploadUrlResult;

  Object? nextError;
  Object? removePhotoError;

  String? lastSelectQuery;
  String? lastReportId;
  Map<String, dynamic>? lastPayload;
  String? lastUploadBucket;
  String? lastUploadPath;
  Uint8List? lastUploadBytes;
  String? lastUploadContentType;
  String? lastRemovedBucket;
  List<String>? lastRemovedPaths;

  int fetchCallCount = 0;
  int insertCallCount = 0;
  int updateCallCount = 0;
  int deleteCallCount = 0;
  int uploadCallCount = 0;
  int removePhotoCallCount = 0;

  @override
  Future<List<Map<String, dynamic>>> fetchReports({
    required String selectQuery,
  }) async {
    fetchCallCount++;
    lastSelectQuery = selectQuery;
    if (nextError != null) throw nextError!;
    return fetchResult;
  }

  @override
  Future<Map<String, dynamic>> insertReport({
    required Map<String, dynamic> payload,
    required String selectQuery,
  }) async {
    insertCallCount++;
    lastPayload = Map<String, dynamic>.from(payload);
    lastSelectQuery = selectQuery;
    if (nextError != null) throw nextError!;
    return insertResult ??
        <String, dynamic>{
          'id': 'rep-new-1',
          ...payload,
          'created_at': '2026-12-18T10:00:00.000Z',
          'profiles': <String, dynamic>{'full_name': 'Kynan'},
        };
  }

  @override
  Future<Map<String, dynamic>?> updateReport({
    required String reportId,
    required Map<String, dynamic> payload,
    required String selectQuery,
  }) async {
    updateCallCount++;
    lastReportId = reportId;
    lastPayload = Map<String, dynamic>.from(payload);
    lastSelectQuery = selectQuery;
    if (nextError != null) throw nextError!;
    return updateResult;
  }

  @override
  Future<Map<String, dynamic>?> deleteReport({
    required String reportId,
  }) async {
    deleteCallCount++;
    lastReportId = reportId;
    if (nextError != null) throw nextError!;
    return deleteResult;
  }

  @override
  Future<String> uploadPhoto({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    uploadCallCount++;
    lastUploadBucket = bucket;
    lastUploadPath = path;
    lastUploadBytes = bytes;
    lastUploadContentType = contentType;
    if (nextError != null) throw nextError!;
    return uploadUrlResult ??
        'https://example.supabase.co/storage/v1/object/public/$bucket/$path';
  }

  @override
  Future<void> removePhoto({
    required String bucket,
    required List<String> paths,
  }) async {
    removePhotoCallCount++;
    lastRemovedBucket = bucket;
    lastRemovedPaths = List<String>.from(paths);
    if (removePhotoError != null) throw removePhotoError!;
  }
}

void main() {
  late FakeReportRemoteDataSource fakeRemote;
  late ReportRepository repository;
  final fixedNow = DateTime.utc(2026, 12, 18, 12, 30, 0);

  setUp(() {
    fakeRemote = FakeReportRemoteDataSource();
    repository = ReportRepository(
      remoteDataSource: fakeRemote,
      nowProvider: () => fixedNow,
    );
  });

  group('fetchReports', () {
    test('menggunakan selectQuery join profiles(full_name) dan memetakan ReportModel', () async {
      fakeRemote.fetchResult = <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'rep-1',
          'user_id': 'user-pelapor-1',
          'title': 'AC Lab 2 Tidak Dingin',
          'description': 'Hanya keluar angin biasa.',
          'category': 'AC / Pendingin',
          'location_text': 'Gedung B Lantai 2',
          'latitude': -6.9147,
          'longitude': 107.6098,
          'photo_url': 'https://example.com/ac.jpg',
          'status': 'Menunggu',
          'admin_note': null,
          'created_at': '2026-12-18T09:00:00.000Z',
          'profiles': <String, dynamic>{'full_name': 'Kynan'},
        },
        <String, dynamic>{
          'id': 'rep-2',
          'user_id': 'user-pelapor-2',
          'title': 'Kursi Patah',
          'description': 'Kaki kursi patah di baris depan.',
          'category': 'Furnitur',
          'location_text': 'Ruang A101',
          'latitude': null,
          'longitude': null,
          'photo_url': 'https://example.com/kursi.jpg',
          'status': 'Diproses',
          'admin_note': 'Sedang diperbaiki teknisi.',
          'created_at': '2026-12-18T08:00:00.000Z',
          'profiles': <String, dynamic>{'full_name': 'Yogaa'},
        },
      ];

      final reports = await repository.fetchReports();

      expect(fakeRemote.fetchCallCount, 1);
      expect(fakeRemote.lastSelectQuery, contains('profiles(full_name)'));
      expect(reports, hasLength(2));
      expect(reports[0].id, 'rep-1');
      expect(reports[0].reporterName, 'Kynan');
      expect(reports[0].latitude, -6.9147);
      expect(reports[1].id, 'rep-2');
      expect(reports[1].reporterName, 'Yogaa');
      expect(reports[1].latitude, isNull);
      expect(reports[1].adminNote, 'Sedang diperbaiki teknisi.');
    });

    test('melempar ReportFailureException saat PostgrestException terjadi', () async {
      fakeRemote.nextError = const PostgrestException(message: 'Koneksi database gagal');

      expect(
        () => repository.fetchReports(),
        throwsA(
          isA<ReportFailureException>().having(
            (e) => e.message,
            'message',
            'Koneksi database gagal',
          ),
        ),
      );
    });
  });

  group('uploadReportPhoto', () {
    test('mengunggah foto ke bucket report-photos dengan path <user_id>/<timestamp>.jpg', () async {
      final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);

      final publicUrl = await repository.uploadReportPhoto(bytes: bytes);

      final expectedTimestamp = fixedNow.millisecondsSinceEpoch;
      final expectedPath = 'user-pelapor-1/$expectedTimestamp.jpg';

      expect(fakeRemote.uploadCallCount, 1);
      expect(fakeRemote.lastUploadBucket, AppConstants.reportPhotosBucket);
      expect(fakeRemote.lastUploadPath, expectedPath);
      expect(fakeRemote.lastUploadBytes, bytes);
      expect(fakeRemote.lastUploadContentType, 'image/jpeg');
      expect(
        publicUrl,
        'https://example.supabase.co/storage/v1/object/public/report-photos/$expectedPath',
      );
    });

    test('uploadReportPhotoFromPath membaca file lokal lalu mengunggah ke storage', () async {
      final fakeBytes = Uint8List.fromList(<int>[10, 20, 30]);
      final repoWithReader = ReportRepository(
        remoteDataSource: fakeRemote,
        nowProvider: () => fixedNow,
        fileBytesReader: (path) async {
          expect(path, '/tmp/foto_rusak.jpg');
          return fakeBytes;
        },
      );

      final publicUrl = await repoWithReader.uploadReportPhotoFromPath(
        filePath: '  /tmp/foto_rusak.jpg  ',
        userId: 'user-custom',
      );

      expect(fakeRemote.uploadCallCount, 1);
      expect(
        fakeRemote.lastUploadPath,
        'user-custom/${fixedNow.millisecondsSinceEpoch}.jpg',
      );
      expect(publicUrl, contains('user-custom/${fixedNow.millisecondsSinceEpoch}.jpg'));
    });

    test('uploadReportPhotoFromPath melempar ReportFailureException jika file lokal hilang', () async {
      final repoWithFailingReader = ReportRepository(
        remoteDataSource: fakeRemote,
        fileBytesReader: (_) async => throw Exception('File not found'),
      );

      await expectLater(
        () => repoWithFailingReader.uploadReportPhotoFromPath(
          filePath: '/tmp/hilang.jpg',
        ),
        throwsA(isA<ReportFailureException>()),
      );
      expect(fakeRemote.uploadCallCount, 0);
    });

    test('menolak byte kosong atau sesi user kosong', () async {
      await expectLater(
        () => repository.uploadReportPhoto(bytes: Uint8List(0)),
        throwsA(isA<ReportFailureException>()),
      );

      fakeRemote.currentUserId = null;
      await expectLater(
        () => repository.uploadReportPhoto(bytes: Uint8List.fromList(<int>[1])),
        throwsA(isA<ReportFailureException>()),
      );
      expect(fakeRemote.uploadCallCount, 0);
    });

    test('memetakan StorageException menjadi ReportFailureException', () async {
      fakeRemote.nextError = const StorageException('Bucket policy denied');

      expect(
        () => repository.uploadReportPhoto(bytes: Uint8List.fromList(<int>[1, 2])),
        throwsA(
          isA<ReportFailureException>().having(
            (e) => e.message,
            'message',
            contains('Bucket policy denied'),
          ),
        ),
      );
    });
  });

  group('createReport', () {
    test('mengirim payload lengkap berstatus Menunggu dan memetakan ReportModel', () async {
      final created = await repository.createReport(
        title: '  Proyektor Buram  ',
        description: '  Lensa proyektor sangat redup.  ',
        category: 'Proyektor / AV',
        locationText: '  Ruang C302  ',
        latitude: null,
        longitude: null,
        photoUrl: 'https://example.com/proyektor.jpg',
      );

      expect(fakeRemote.insertCallCount, 1);
      expect(fakeRemote.lastSelectQuery, contains('profiles(full_name)'));
      expect(fakeRemote.lastPayload, <String, dynamic>{
        'user_id': 'user-pelapor-1',
        'title': 'Proyektor Buram',
        'description': 'Lensa proyektor sangat redup.',
        'category': 'Proyektor / AV',
        'location_text': 'Ruang C302',
        'latitude': null,
        'longitude': null,
        'photo_url': 'https://example.com/proyektor.jpg',
        'status': AppConstants.statusMenunggu,
        'admin_note': null,
      });
      expect(created.title, 'Proyektor Buram');
      expect(created.status, AppConstants.statusMenunggu);
      expect(created.reporterName, 'Kynan');
    });

    test('menolak field wajib kosong atau kategori tidak valid', () async {
      await expectLater(
        () => repository.createReport(
          title: '   ',
          description: 'Deskripsi valid',
          category: 'Lainnya',
          locationText: 'Gedung A',
          photoUrl: 'https://example.com/a.jpg',
        ),
        throwsA(isA<ReportFailureException>()),
      );

      await expectLater(
        () => repository.createReport(
          title: 'Judul valid',
          description: 'Deskripsi valid',
          category: 'Kategori Tidak Ada',
          locationText: 'Gedung A',
          photoUrl: 'https://example.com/a.jpg',
        ),
        throwsA(isA<ReportFailureException>()),
      );

      expect(fakeRemote.insertCallCount, 0);
    });
  });

  group('updateReportByPelapor & deleteReport', () {
    test('updateReportByPelapor mengirim payload edit tanpa mengubah status/admin_note', () async {
      fakeRemote.updateResult = <String, dynamic>{
        'id': 'rep-10',
        'user_id': 'user-pelapor-1',
        'title': 'Lampu Koridor Mati (Revisi)',
        'description': 'Dua lampu di depan tangga mati.',
        'category': 'Listrik / Lampu',
        'location_text': 'Gedung D Lantai 1',
        'latitude': -6.9,
        'longitude': 107.6,
        'photo_url': 'https://example.com/lampu2.jpg',
        'status': 'Menunggu',
        'admin_note': null,
        'created_at': '2026-12-18T11:00:00.000Z',
        'profiles': <String, dynamic>{'full_name': 'Kynan'},
      };

      final updated = await repository.updateReportByPelapor(
        reportId: 'rep-10',
        title: 'Lampu Koridor Mati (Revisi)',
        description: 'Dua lampu di depan tangga mati.',
        category: 'Listrik / Lampu',
        locationText: 'Gedung D Lantai 1',
        latitude: -6.9,
        longitude: 107.6,
        photoUrl: 'https://example.com/lampu2.jpg',
      );

      expect(fakeRemote.updateCallCount, 1);
      expect(fakeRemote.lastReportId, 'rep-10');
      expect(fakeRemote.lastPayload, <String, dynamic>{
        'title': 'Lampu Koridor Mati (Revisi)',
        'description': 'Dua lampu di depan tangga mati.',
        'category': 'Listrik / Lampu',
        'location_text': 'Gedung D Lantai 1',
        'latitude': -6.9,
        'longitude': 107.6,
        'photo_url': 'https://example.com/lampu2.jpg',
      });
      expect(fakeRemote.lastPayload!.containsKey('status'), isFalse);
      expect(fakeRemote.lastPayload!.containsKey('admin_note'), isFalse);
      expect(updated.title, 'Lampu Koridor Mati (Revisi)');
    });

    test('updateReportByPelapor melempar ReportFailureException jika row null (ditolak RLS)', () async {
      fakeRemote.updateResult = null;

      expect(
        () => repository.updateReportByPelapor(
          reportId: 'rep-10',
          title: 'Judul Baru',
          description: 'Deskripsi Baru',
          category: 'Lainnya',
          locationText: 'Gedung A',
          photoUrl: 'https://example.com/a.jpg',
        ),
        throwsA(isA<ReportFailureException>()),
      );
    });

    test('deleteReport menghapus laporan dan membersihkan foto di storage', () async {
      fakeRemote.deleteResult = <String, dynamic>{
        'id': 'rep-10',
        'photo_url':
            'https://example.supabase.co/storage/v1/object/public/report-photos/user-pelapor-1/1700000000.jpg',
      };

      await repository.deleteReport(reportId: 'rep-10');

      expect(fakeRemote.deleteCallCount, 1);
      expect(fakeRemote.lastReportId, 'rep-10');
      expect(fakeRemote.removePhotoCallCount, 1);
      expect(fakeRemote.lastRemovedBucket, AppConstants.reportPhotosBucket);
      expect(
        fakeRemote.lastRemovedPaths,
        <String>['user-pelapor-1/1700000000.jpg'],
      );
    });

    test('deleteReport tetap sukses walau hapus foto di storage gagal', () async {
      fakeRemote.deleteResult = <String, dynamic>{
        'id': 'rep-10',
        'photo_url':
            'https://example.supabase.co/storage/v1/object/public/report-photos/user-pelapor-1/1700000000.jpg',
      };
      fakeRemote.removePhotoError = const StorageException('Storage unavailable');

      await repository.deleteReport(reportId: 'rep-10');

      expect(fakeRemote.deleteCallCount, 1);
      expect(fakeRemote.removePhotoCallCount, 1);
    });

    test('deleteReport melempar ReportFailureException jika row null', () async {
      fakeRemote.deleteResult = null;

      expect(
        () => repository.deleteReport(reportId: 'rep-10'),
        throwsA(isA<ReportFailureException>()),
      );
    });
  });

  group('updateReportStatusByPetugas', () {
    test('mengirim hanya status dan admin_note yang di-trim serta memetakan ReportModel', () async {
      fakeRemote.updateResult = <String, dynamic>{
        'id': 'rep-20',
        'user_id': 'user-pelapor-2',
        'title': 'Keran Bocor',
        'description': 'Air terus menetes.',
        'category': 'Plumbing / Air',
        'location_text': 'Toilet Gedung C',
        'latitude': null,
        'longitude': null,
        'photo_url': 'https://example.com/keran.jpg',
        'status': 'Diproses',
        'admin_note': 'Teknisi plumbing sedang menuju lokasi.',
        'created_at': '2026-12-18T11:30:00.000Z',
        'profiles': <String, dynamic>{'full_name': 'Dhanil'},
      };

      final updated = await repository.updateReportStatusByPetugas(
        reportId: 'rep-20',
        status: AppConstants.statusDiproses,
        adminNote: '  Teknisi plumbing sedang menuju lokasi.  ',
      );

      expect(fakeRemote.updateCallCount, 1);
      expect(fakeRemote.lastReportId, 'rep-20');
      expect(fakeRemote.lastPayload, <String, dynamic>{
        'status': 'Diproses',
        'admin_note': 'Teknisi plumbing sedang menuju lokasi.',
      });
      expect(updated.status, AppConstants.statusDiproses);
      expect(updated.adminNote, 'Teknisi plumbing sedang menuju lokasi.');
      expect(updated.reporterName, 'Dhanil');
    });

    test('menolak admin_note kosong atau hanya spasi sebelum memanggil remote', () async {
      await expectLater(
        () => repository.updateReportStatusByPetugas(
          reportId: 'rep-20',
          status: AppConstants.statusDiproses,
          adminNote: '',
        ),
        throwsA(
          isA<ReportFailureException>().having(
            (e) => e.message,
            'message',
            'Catatan tindak lanjut wajib diisi oleh petugas.',
          ),
        ),
      );

      await expectLater(
        () => repository.updateReportStatusByPetugas(
          reportId: 'rep-20',
          status: AppConstants.statusSelesai,
          adminNote: '   \n\t  ',
        ),
        throwsA(
          isA<ReportFailureException>().having(
            (e) => e.message,
            'message',
            'Catatan tindak lanjut wajib diisi oleh petugas.',
          ),
        ),
      );

      expect(fakeRemote.updateCallCount, 0);
    });

    test('menolak status tidak valid sebelum memanggil remote', () async {
      await expectLater(
        () => repository.updateReportStatusByPetugas(
          reportId: 'rep-20',
          status: 'Ditolak',
          adminNote: 'Catatan valid',
        ),
        throwsA(isA<ReportFailureException>()),
      );

      expect(fakeRemote.updateCallCount, 0);
    });

    test('memetakan error RLS PostgrestException kode 42501', () async {
      fakeRemote.nextError = const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      );

      expect(
        () => repository.updateReportStatusByPetugas(
          reportId: 'rep-20',
          status: AppConstants.statusSelesai,
          adminNote: 'Perbaikan selesai.',
        ),
        throwsA(
          isA<ReportFailureException>().having(
            (e) => e.message,
            'message',
            'Anda tidak memiliki izin untuk melakukan aksi ini.',
          ),
        ),
      );
    });
  });

  group('extractStoragePathFromPublicUrl', () {
    test('mengekstrak path relatif bucket dari URL publik Supabase Storage', () {
      const url =
          'https://xyz.supabase.co/storage/v1/object/public/report-photos/user-1/1700000.jpg?t=123';
      expect(
        ReportRepository.extractStoragePathFromPublicUrl(url),
        'user-1/1700000.jpg',
      );
      expect(
        ReportRepository.extractStoragePathFromPublicUrl('https://example.com/a.jpg'),
        isNull,
      );
    });
  });
}
