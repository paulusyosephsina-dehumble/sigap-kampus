import 'package:flutter_test/flutter_test.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/models/report_model.dart';
import 'package:sigap_kampus/models/user_profile.dart';

void main() {
  group('AppConstants', () {
    test('memiliki tepat 6 kategori kerusakan tetap', () {
      expect(AppConstants.categories, hasLength(6));
      expect(AppConstants.categories, const <String>[
        'AC / Pendingin',
        'Proyektor / AV',
        'Listrik / Lampu',
        'Furnitur',
        'Plumbing / Air',
        'Lainnya',
      ]);
    });

    test('memiliki tepat 3 status laporan tetap dan 4 filter status', () {
      expect(AppConstants.statuses, hasLength(3));
      expect(AppConstants.statuses, const <String>[
        'Menunggu',
        'Diproses',
        'Selesai',
      ]);
      expect(AppConstants.statusFilters, const <String>[
        'Semua',
        'Menunggu',
        'Diproses',
        'Selesai',
      ]);
    });

    test('menyediakan konstanta role pelapor dan petugas', () {
      expect(AppConstants.rolePelapor, 'pelapor');
      expect(AppConstants.rolePetugas, 'petugas');
    });
  });

  group('UserProfile', () {
    test('fromJson dan toJson memetakan seluruh field dengan benar', () {
      final json = <String, dynamic>{
        'id': 'user-123',
        'full_name': 'Budi Santoso',
        'email': 'budi@kampus.ac.id',
        'role': 'petugas',
      };

      final profile = UserProfile.fromJson(json);

      expect(profile.id, 'user-123');
      expect(profile.fullName, 'Budi Santoso');
      expect(profile.email, 'budi@kampus.ac.id');
      expect(profile.role, 'petugas');
      expect(profile.isPetugas, isTrue);
      expect(profile.isPelapor, isFalse);
      expect(profile.toJson(), json);
    });

    test('fromJson mendukung fallback email dan default role pelapor', () {
      final profile = UserProfile.fromJson(
        <String, dynamic>{
          'id': 'user-456',
          'full_name': 'Siti Aminah',
        },
        email: 'siti@kampus.ac.id',
      );

      expect(profile.id, 'user-456');
      expect(profile.fullName, 'Siti Aminah');
      expect(profile.email, 'siti@kampus.ac.id');
      expect(profile.role, AppConstants.rolePelapor);
      expect(profile.isPelapor, isTrue);
      expect(profile.isPetugas, isFalse);
    });

    test('copyWith memperbarui field tertentu tanpa mengubah yang lain', () {
      const original = UserProfile(
        id: 'user-1',
        fullName: 'Nama Awal',
        email: 'awal@kampus.ac.id',
      );

      final updated = original.copyWith(
        fullName: 'Nama Baru',
        role: AppConstants.rolePetugas,
      );

      expect(updated.id, 'user-1');
      expect(updated.fullName, 'Nama Baru');
      expect(updated.email, 'awal@kampus.ac.id');
      expect(updated.isPetugas, isTrue);
    });
  });

  group('ReportModel', () {
    test('fromJson dan toJson memetakan seluruh field termasuk join profiles', () {
      final createdAt = DateTime.utc(2026, 12, 18, 10, 30, 0);
      final json = <String, dynamic>{
        'id': 'rep-001',
        'user_id': 'user-123',
        'title': 'AC Ruang Lab 2 Tidak Dingin',
        'description': 'Udara keluar panas sejak pagi.',
        'category': 'AC / Pendingin',
        'location_text': 'Gedung B Lantai 2, Ruang B204',
        'latitude': -6.914744,
        'longitude': 107.60981,
        'photo_url': 'https://example.supabase.co/storage/v1/object/public/report-photos/user-123/1700000000.jpg',
        'status': 'Diproses',
        'admin_note': 'Teknisi sedang mengecek freon AC.',
        'created_at': createdAt.toIso8601String(),
        'profiles': <String, dynamic>{'full_name': 'Budi Santoso'},
      };

      final report = ReportModel.fromJson(json);

      expect(report.id, 'rep-001');
      expect(report.userId, 'user-123');
      expect(report.title, 'AC Ruang Lab 2 Tidak Dingin');
      expect(report.description, 'Udara keluar panas sejak pagi.');
      expect(report.category, 'AC / Pendingin');
      expect(report.locationText, 'Gedung B Lantai 2, Ruang B204');
      expect(report.latitude, -6.914744);
      expect(report.longitude, 107.60981);
      expect(report.photoUrl, contains('report-photos'));
      expect(report.status, 'Diproses');
      expect(report.adminNote, 'Teknisi sedang mengecek freon AC.');
      expect(report.createdAt, createdAt);
      expect(report.reporterName, 'Budi Santoso');

      final serialized = report.toJson();
      expect(serialized['reporter_name'], 'Budi Santoso');
      expect(ReportModel.fromJson(serialized), report);
    });

    test('menangani nilai nullable latitude, longitude, adminNote, dan reporterName', () {
      final json = <String, dynamic>{
        'id': 'rep-002',
        'user_id': 'user-789',
        'title': 'Kursi Patah',
        'description': 'Kaki kursi patah di baris depan.',
        'category': 'Furnitur',
        'location_text': 'Ruang A101',
        'latitude': null,
        'longitude': null,
        'photo_url': 'https://example.com/photo.jpg',
        'status': null,
        'admin_note': null,
        'created_at': '2026-12-18T12:00:00.000Z',
      };

      final report = ReportModel.fromJson(json);

      expect(report.latitude, isNull);
      expect(report.longitude, isNull);
      expect(report.adminNote, isNull);
      expect(report.reporterName, isNull);
      expect(report.status, AppConstants.statusMenunggu);

      final roundTrip = ReportModel.fromJson(report.toJson());
      expect(roundTrip, report);
    });

    test('fromJson mengonversi koordinat bertipe int menjadi double', () {
      final report = ReportModel.fromJson(<String, dynamic>{
        'id': 'rep-003',
        'user_id': 'user-1',
        'title': 'Lampu Mati',
        'description': 'Lampu utama berkedip lalu mati.',
        'category': 'Listrik / Lampu',
        'location_text': 'Koridor Lantai 1',
        'latitude': -7,
        'longitude': 110,
        'photo_url': 'https://example.com/lampu.jpg',
        'status': 'Menunggu',
        'created_at': '2026-12-18T13:00:00.000Z',
      });

      expect(report.latitude, -7.0);
      expect(report.longitude, 110.0);
    });

    test('copyWith dapat memperbarui dan menghapus field nullable', () {
      final original = ReportModel(
        id: 'rep-004',
        userId: 'user-1',
        title: 'Keran Bocor',
        description: 'Air menetes terus.',
        category: 'Plumbing / Air',
        locationText: 'Toilet Gedung C',
        latitude: -6.2,
        longitude: 106.8,
        photoUrl: 'https://example.com/keran.jpg',
        status: AppConstants.statusDiproses,
        adminNote: 'Menunggu penggantian seal.',
        createdAt: DateTime.utc(2026, 12, 18, 14, 0, 0),
        reporterName: 'Andi',
      );

      final updated = original.copyWith(
        status: AppConstants.statusSelesai,
        clearLatitude: true,
        clearLongitude: true,
        clearAdminNote: true,
      );

      expect(updated.status, AppConstants.statusSelesai);
      expect(updated.latitude, isNull);
      expect(updated.longitude, isNull);
      expect(updated.adminNote, isNull);
      expect(updated.reporterName, 'Andi');
    });
  });
}
