import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../core/app_constants.dart';
import '../models/report_model.dart';

/// Exception khusus untuk kegagalan operasi laporan atau upload foto.
class ReportFailureException implements Exception {
  const ReportFailureException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstraksi sumber data remote untuk operasi tabel `reports` dan bucket `report-photos`.
abstract class ReportRemoteDataSource {
  String? get currentUserId;

  Future<List<Map<String, dynamic>>> fetchReports({
    required String selectQuery,
  });

  Future<Map<String, dynamic>> insertReport({
    required Map<String, dynamic> payload,
    required String selectQuery,
  });

  Future<Map<String, dynamic>?> updateReport({
    required String reportId,
    required Map<String, dynamic> payload,
    required String selectQuery,
  });

  Future<Map<String, dynamic>?> deleteReport({
    required String reportId,
  });

  Future<String> uploadPhoto({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> removePhoto({
    required String bucket,
    required List<String> paths,
  });
}

class _SupabaseReportRemoteDataSource implements ReportRemoteDataSource {
  _SupabaseReportRemoteDataSource([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? SupabaseConfig.client;

  @override
  String? get currentUserId => _supabase.auth.currentUser?.id;

  @override
  Future<List<Map<String, dynamic>>> fetchReports({
    required String selectQuery,
  }) async {
    final rows = await _supabase
        .from(AppConstants.reportsTable)
        .select(selectQuery)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  @override
  Future<Map<String, dynamic>> insertReport({
    required Map<String, dynamic> payload,
    required String selectQuery,
  }) async {
    final row = await _supabase
        .from(AppConstants.reportsTable)
        .insert(payload)
        .select(selectQuery)
        .single();

    return Map<String, dynamic>.from(row);
  }

  @override
  Future<Map<String, dynamic>?> updateReport({
    required String reportId,
    required Map<String, dynamic> payload,
    required String selectQuery,
  }) async {
    final row = await _supabase
        .from(AppConstants.reportsTable)
        .update(payload)
        .eq('id', reportId)
        .select(selectQuery)
        .maybeSingle();

    return row == null ? null : Map<String, dynamic>.from(row);
  }

  @override
  Future<Map<String, dynamic>?> deleteReport({
    required String reportId,
  }) async {
    final row = await _supabase
        .from(AppConstants.reportsTable)
        .delete()
        .eq('id', reportId)
        .select('id, photo_url')
        .maybeSingle();

    return row == null ? null : Map<String, dynamic>.from(row);
  }

  @override
  Future<String> uploadPhoto({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    await _supabase.storage.from(bucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

    return _supabase.storage.from(bucket).getPublicUrl(path);
  }

  @override
  Future<void> removePhoto({
    required String bucket,
    required List<String> paths,
  }) async {
    await _supabase.storage.from(bucket).remove(paths);
  }
}

/// Repository untuk operasi CRUD tabel `reports` dan upload foto ke bucket `report-photos`.
class ReportRepository {
  ReportRepository({
    this.client,
    this.remoteDataSource,
    DateTime Function()? nowProvider,
    Future<Uint8List> Function(String path)? fileBytesReader,
  })  : _now = nowProvider ?? DateTime.now,
        _fileBytesReader = fileBytesReader ?? _defaultFileBytesReader;

  /// Kolom query standar tabel `reports` beserta join `profiles(full_name)`.
  static const String reportSelectQuery =
      'id, user_id, title, description, category, location_text, '
      'latitude, longitude, photo_url, status, admin_note, created_at, '
      'profiles(full_name)';

  final SupabaseClient? client;
  final ReportRemoteDataSource? remoteDataSource;
  final DateTime Function() _now;
  final Future<Uint8List> Function(String path) _fileBytesReader;

  ReportRemoteDataSource? _cachedRemote;

  ReportRemoteDataSource get _remote =>
      remoteDataSource ??
      (_cachedRemote ??= _SupabaseReportRemoteDataSource(client));

  static Future<Uint8List> _defaultFileBytesReader(String path) {
    return XFile(path).readAsBytes();
  }

  /// Mengambil seluruh laporan terbaru beserta nama pelapor (`profiles.full_name`).
  Future<List<ReportModel>> fetchReports() async {
    try {
      final rows = await _remote.fetchReports(selectQuery: reportSelectQuery);
      return rows.map(ReportModel.fromJson).toList();
    } on ReportFailureException {
      rethrow;
    } on PostgrestException catch (error) {
      throw ReportFailureException(
        _mapPostgrestError(error, fallback: 'Gagal memuat daftar laporan.'),
      );
    } catch (_) {
      throw const ReportFailureException(
        'Terjadi gangguan jaringan saat memuat laporan. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Mengunggah foto kerusakan (byte) ke bucket `report-photos` pada path `<user_id>/<timestamp>.jpg`.
  Future<String> uploadReportPhoto({
    required Uint8List bytes,
    String? userId,
  }) async {
    final resolvedUserId = _requireUserId(userId);
    if (bytes.isEmpty) {
      throw const ReportFailureException(
        'File foto kerusakan tidak valid atau kosong.',
      );
    }

    final timestamp = _now().millisecondsSinceEpoch;
    final storagePath = '$resolvedUserId/$timestamp.jpg';

    try {
      return await _remote.uploadPhoto(
        bucket: AppConstants.reportPhotosBucket,
        path: storagePath,
        bytes: bytes,
        contentType: 'image/jpeg',
      );
    } on ReportFailureException {
      rethrow;
    } on StorageException catch (error) {
      throw ReportFailureException(_mapStorageError(error));
    } catch (_) {
      throw const ReportFailureException(
        'Gagal mengunggah foto kerusakan. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Membaca file foto dari [filePath] lokal lalu mengunggahnya ke bucket `report-photos`.
  Future<String> uploadReportPhotoFromPath({
    required String filePath,
    String? userId,
  }) async {
    final trimmedPath = filePath.trim();
    if (trimmedPath.isEmpty) {
      throw const ReportFailureException('Path foto kerusakan wajib diisi.');
    }

    final Uint8List bytes;
    try {
      bytes = await _fileBytesReader(trimmedPath);
    } catch (_) {
      throw const ReportFailureException(
        'File foto tidak ditemukan di perangkat. Silakan pilih foto ulang.',
      );
    }

    return uploadReportPhoto(bytes: bytes, userId: userId);
  }

  /// Membuat laporan baru milik `pelapor` dengan status awal `Menunggu`.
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
    final resolvedUserId = _requireUserId(userId);
    final payload = _buildPelaporReportPayload(
      title: title,
      description: description,
      category: category,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      photoUrl: photoUrl,
    );
    payload['user_id'] = resolvedUserId;
    payload['status'] = AppConstants.statusMenunggu;
    payload['admin_note'] = null;

    try {
      final row = await _remote.insertReport(
        payload: payload,
        selectQuery: reportSelectQuery,
      );
      return ReportModel.fromJson(row);
    } on ReportFailureException {
      rethrow;
    } on PostgrestException catch (error) {
      throw ReportFailureException(
        _mapPostgrestError(error, fallback: 'Gagal mengirim laporan baru.'),
      );
    } catch (_) {
      throw const ReportFailureException(
        'Terjadi gangguan jaringan saat mengirim laporan. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Memperbarui isi laporan milik `pelapor` (hanya valid jika status masih `Menunggu`).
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
    final trimmedId = _requireReportId(reportId);
    final payload = _buildPelaporReportPayload(
      title: title,
      description: description,
      category: category,
      locationText: locationText,
      latitude: latitude,
      longitude: longitude,
      photoUrl: photoUrl,
    );

    try {
      final row = await _remote.updateReport(
        reportId: trimmedId,
        payload: payload,
        selectQuery: reportSelectQuery,
      );
      if (row == null) {
        throw const ReportFailureException(
          'Laporan tidak dapat diubah. Hanya laporan milik Anda yang berstatus Menunggu yang dapat diedit.',
        );
      }
      return ReportModel.fromJson(row);
    } on ReportFailureException {
      rethrow;
    } on PostgrestException catch (error) {
      throw ReportFailureException(
        _mapPostgrestError(error, fallback: 'Gagal memperbarui laporan.'),
      );
    } catch (_) {
      throw const ReportFailureException(
        'Terjadi gangguan jaringan saat memperbarui laporan. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Menghapus laporan milik `pelapor` (hanya valid jika status masih `Menunggu`).
  Future<void> deleteReport({required String reportId}) async {
    final trimmedId = _requireReportId(reportId);

    try {
      final deletedRow = await _remote.deleteReport(reportId: trimmedId);
      if (deletedRow == null) {
        throw const ReportFailureException(
          'Laporan tidak dapat dihapus. Hanya laporan milik Anda yang berstatus Menunggu yang dapat dihapus.',
        );
      }

      final photoUrl = deletedRow['photo_url'] as String?;
      final storagePath =
          photoUrl == null ? null : extractStoragePathFromPublicUrl(photoUrl);
      if (storagePath != null) {
        // Pembersihan file storage bersifat best-effort setelah record DB terhapus.
        try {
          await _remote.removePhoto(
            bucket: AppConstants.reportPhotosBucket,
            paths: <String>[storagePath],
          );
        } catch (_) {}
      }
    } on ReportFailureException {
      rethrow;
    } on PostgrestException catch (error) {
      throw ReportFailureException(
        _mapPostgrestError(error, fallback: 'Gagal menghapus laporan.'),
      );
    } catch (_) {
      throw const ReportFailureException(
        'Terjadi gangguan jaringan saat menghapus laporan. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Memperbarui `status` dan `admin_note` laporan oleh `petugas`.
  ///
  /// Melempar [ReportFailureException] jika status tidak valid atau `adminNote` kosong.
  Future<ReportModel> updateReportStatusByPetugas({
    required String reportId,
    required String status,
    required String adminNote,
  }) async {
    final trimmedId = _requireReportId(reportId);
    final trimmedStatus = status.trim();
    final trimmedNote = adminNote.trim();

    if (!AppConstants.statuses.contains(trimmedStatus)) {
      throw const ReportFailureException(
        'Status laporan tidak valid. Pilih Menunggu, Diproses, atau Selesai.',
      );
    }
    if (trimmedNote.isEmpty) {
      throw const ReportFailureException(
        'Catatan tindak lanjut wajib diisi oleh petugas.',
      );
    }

    final payload = <String, dynamic>{
      'status': trimmedStatus,
      'admin_note': trimmedNote,
    };

    try {
      final row = await _remote.updateReport(
        reportId: trimmedId,
        payload: payload,
        selectQuery: reportSelectQuery,
      );
      if (row == null) {
        throw const ReportFailureException(
          'Laporan tidak ditemukan atau Anda tidak memiliki akses petugas.',
        );
      }
      return ReportModel.fromJson(row);
    } on ReportFailureException {
      rethrow;
    } on PostgrestException catch (error) {
      throw ReportFailureException(
        _mapPostgrestError(
          error,
          fallback: 'Gagal menyimpan tindak lanjut laporan.',
        ),
      );
    } catch (_) {
      throw const ReportFailureException(
        'Terjadi gangguan jaringan saat menyimpan tindak lanjut. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Mengekstrak path relatif bucket dari URL publik Supabase Storage `report-photos`.
  static String? extractStoragePathFromPublicUrl(String photoUrl) {
    const marker = '/object/public/${AppConstants.reportPhotosBucket}/';
    final index = photoUrl.indexOf(marker);
    if (index == -1) return null;

    final rawPath = photoUrl.substring(index + marker.length).trim();
    if (rawPath.isEmpty) return null;

    final queryIndex = rawPath.indexOf('?');
    final cleanPath =
        queryIndex == -1 ? rawPath : rawPath.substring(0, queryIndex);
    return cleanPath.isEmpty ? null : Uri.decodeFull(cleanPath);
  }

  String _requireUserId(String? userId) {
    final resolved = (userId ?? _remote.currentUserId)?.trim() ?? '';
    if (resolved.isEmpty) {
      throw const ReportFailureException(
        'Sesi pengguna tidak ditemukan. Silakan login kembali.',
      );
    }
    return resolved;
  }

  String _requireReportId(String reportId) {
    final trimmed = reportId.trim();
    if (trimmed.isEmpty) {
      throw const ReportFailureException('ID laporan tidak valid.');
    }
    return trimmed;
  }

  Map<String, dynamic> _buildPelaporReportPayload({
    required String title,
    required String description,
    required String category,
    required String locationText,
    required double? latitude,
    required double? longitude,
    required String photoUrl,
  }) {
    final trimmedTitle = title.trim();
    final trimmedDescription = description.trim();
    final trimmedCategory = category.trim();
    final trimmedLocation = locationText.trim();
    final trimmedPhotoUrl = photoUrl.trim();

    if (trimmedTitle.isEmpty) {
      throw const ReportFailureException('Judul laporan wajib diisi.');
    }
    if (trimmedDescription.isEmpty) {
      throw const ReportFailureException('Deskripsi kerusakan wajib diisi.');
    }
    if (!AppConstants.categories.contains(trimmedCategory)) {
      throw const ReportFailureException('Kategori kerusakan tidak valid.');
    }
    if (trimmedLocation.isEmpty) {
      throw const ReportFailureException('Lokasi gedung/ruangan wajib diisi.');
    }
    if (trimmedPhotoUrl.isEmpty) {
      throw const ReportFailureException('Foto kerusakan wajib tersedia.');
    }

    return <String, dynamic>{
      'title': trimmedTitle,
      'description': trimmedDescription,
      'category': trimmedCategory,
      'location_text': trimmedLocation,
      'latitude': latitude,
      'longitude': longitude,
      'photo_url': trimmedPhotoUrl,
    };
  }

  String _mapPostgrestError(
    PostgrestException error, {
    required String fallback,
  }) {
    final normalized = error.message.toLowerCase();
    if (error.code == '42501' ||
        normalized.contains('row-level security') ||
        normalized.contains('permission denied')) {
      return 'Anda tidak memiliki izin untuk melakukan aksi ini.';
    }
    return error.message.trim().isNotEmpty ? error.message : fallback;
  }

  String _mapStorageError(StorageException error) {
    if (error.message.trim().isNotEmpty) {
      return 'Gagal mengunggah foto: ${error.message}';
    }
    return 'Gagal mengakses penyimpanan foto.';
  }
}
