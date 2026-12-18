import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/report_model.dart';
import '../repositories/report_repository.dart';

/// State management untuk daftar laporan, pencarian, filter status, dan mutasi laporan.
class ReportProvider extends ChangeNotifier {
  ReportProvider({ReportRepository? repository})
      : _repository = repository ?? ReportRepository();

  final ReportRepository _repository;

  List<ReportModel> _reports = <ReportModel>[];
  String _selectedStatus = AppConstants.statusAll;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  /// Seluruh daftar laporan tanpa filter.
  List<ReportModel> get allReports => List<ReportModel>.unmodifiable(_reports);

  /// Daftar laporan setelah menerapkan filter status dan kata kunci pencarian.
  List<ReportModel> get filteredReports {
    final normalizedQuery = _searchQuery.trim().toLowerCase();

    return List<ReportModel>.unmodifiable(
      _reports.where((report) {
        final matchesStatus = _selectedStatus == AppConstants.statusAll ||
            report.status == _selectedStatus;
        if (!matchesStatus) return false;

        if (normalizedQuery.isEmpty) return true;

        return report.title.toLowerCase().contains(normalizedQuery) ||
            report.locationText.toLowerCase().contains(normalizedQuery);
      }),
    );
  }

  /// Filter status aktif (`Semua`, `Menunggu`, `Diproses`, atau `Selesai`).
  String get selectedStatus => _selectedStatus;

  /// Kata kunci pencarian aktif untuk judul atau lokasi laporan.
  String get searchQuery => _searchQuery;

  /// Menandakan proses pengambilan daftar laporan sedang berlangsung.
  bool get isLoading => _isLoading;

  /// Menandakan operasi mutasi laporan (buat, edit, hapus, tindak lanjut) sedang berjalan.
  bool get isSubmitting => _isSubmitting;

  /// Menandakan pengambilan daftar laporan pernah selesai dijalankan minimal sekali.
  bool get hasLoaded => _hasLoaded;

  /// Pesan kesalahan terakhir dari operasi laporan, atau `null` jika tidak ada.
  String? get errorMessage => _errorMessage;

  /// Menandakan filter status atau kata kunci pencarian sedang aktif.
  bool get hasActiveFilter =>
      _selectedStatus != AppConstants.statusAll ||
      _searchQuery.trim().isNotEmpty;

  /// Menandakan daftar laporan hasil filter saat ini kosong.
  bool get isEmpty => filteredReports.isEmpty;

  /// Menandakan seluruh daftar laporan dari repository masih kosong.
  bool get isAllReportsEmpty => _reports.isEmpty;

  /// Mengambil seluruh daftar laporan terbaru dari [ReportRepository].
  Future<bool> fetchReports() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchReports();
      _reports = List<ReportModel>.from(fetched);
      _hasLoaded = true;
      return true;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengubah filter status aktif (`Semua`, `Menunggu`, `Diproses`, `Selesai`).
  void setStatusFilter(String status) {
    if (!AppConstants.statusFilters.contains(status) ||
        _selectedStatus == status) {
      return;
    }
    _selectedStatus = status;
    notifyListeners();
  }

  /// Mengubah kata kunci pencarian berdasarkan judul atau lokasi laporan.
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Mengatur ulang filter status ke `Semua` dan mengosongkan kata kunci pencarian.
  void clearFilters() {
    if (!hasActiveFilter && _searchQuery.isEmpty) return;
    _selectedStatus = AppConstants.statusAll;
    _searchQuery = '';
    notifyListeners();
  }

  /// Menghapus pesan error yang sedang tersimpan.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Mengembalikan laporan berdasarkan [reportId], atau `null` jika tidak ditemukan.
  ReportModel? findById(String reportId) {
    for (final report in _reports) {
      if (report.id == reportId) return report;
    }
    return null;
  }

  /// Membuat laporan baru milik `pelapor` (mengunggah foto bila diperlukan lalu insert).
  Future<bool> createReport({
    String? userId,
    required String title,
    required String description,
    required String category,
    required String locationText,
    double? latitude,
    double? longitude,
    String? photoUrl,
    Uint8List? photoBytes,
    String? photoFilePath,
  }) async {
    return _runMutation(() async {
      final resolvedPhotoUrl = await _resolvePhotoUrl(
        photoUrl: photoUrl,
        photoBytes: photoBytes,
        photoFilePath: photoFilePath,
        userId: userId,
      );

      final created = await _repository.createReport(
        userId: userId,
        title: title,
        description: description,
        category: category,
        locationText: locationText,
        latitude: latitude,
        longitude: longitude,
        photoUrl: resolvedPhotoUrl,
      );

      _reports = <ReportModel>[created, ..._reports];
    });
  }

  /// Memperbarui laporan milik `pelapor` (hanya valid selama status masih `Menunggu`).
  Future<bool> updateReportByPelapor({
    required String reportId,
    String? userId,
    required String title,
    required String description,
    required String category,
    required String locationText,
    double? latitude,
    double? longitude,
    String? photoUrl,
    Uint8List? photoBytes,
    String? photoFilePath,
  }) async {
    return _runMutation(() async {
      final resolvedPhotoUrl = await _resolvePhotoUrl(
        photoUrl: photoUrl,
        photoBytes: photoBytes,
        photoFilePath: photoFilePath,
        userId: userId,
      );

      final updated = await _repository.updateReportByPelapor(
        reportId: reportId,
        title: title,
        description: description,
        category: category,
        locationText: locationText,
        latitude: latitude,
        longitude: longitude,
        photoUrl: resolvedPhotoUrl,
      );

      _replaceReportInList(updated);
    });
  }

  /// Menghapus laporan milik `pelapor` (hanya valid selama status masih `Menunggu`).
  Future<bool> deleteReport(String reportId) async {
    return _runMutation(() async {
      await _repository.deleteReport(reportId: reportId);
      _reports = _reports.where((item) => item.id != reportId).toList();
    });
  }

  /// Memperbarui `status` dan `admin_note` laporan oleh `petugas`.
  Future<bool> updateReportStatusByPetugas({
    required String reportId,
    required String status,
    required String adminNote,
  }) async {
    return _runMutation(() async {
      final updated = await _repository.updateReportStatusByPetugas(
        reportId: reportId,
        status: status,
        adminNote: adminNote,
      );

      _replaceReportInList(updated);
    });
  }

  /// Mengatur ulang seluruh state laporan (mis. saat user logout).
  void reset() {
    _reports = <ReportModel>[];
    _selectedStatus = AppConstants.statusAll;
    _searchQuery = '';
    _isLoading = false;
    _isSubmitting = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> _runMutation(Future<void> Function() action) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await action();
      return true;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<String> _resolvePhotoUrl({
    String? photoUrl,
    Uint8List? photoBytes,
    String? photoFilePath,
    String? userId,
  }) async {
    if (photoBytes != null) {
      return _repository.uploadReportPhoto(bytes: photoBytes, userId: userId);
    }

    final trimmedPath = photoFilePath?.trim() ?? '';
    if (trimmedPath.isNotEmpty) {
      return _repository.uploadReportPhotoFromPath(
        filePath: trimmedPath,
        userId: userId,
      );
    }

    return photoUrl?.trim() ?? '';
  }

  void _replaceReportInList(ReportModel updated) {
    final index = _reports.indexWhere((item) => item.id == updated.id);
    if (index == -1) {
      _reports = <ReportModel>[updated, ..._reports];
      return;
    }
    final nextList = List<ReportModel>.from(_reports);
    nextList[index] = updated;
    _reports = nextList;
  }

  String _formatError(Object error) {
    if (error is ReportFailureException) {
      return error.message;
    }
    final text = error.toString().trim();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length).trim();
    }
    return text.isNotEmpty ? text : 'Terjadi kesalahan yang tidak diketahui.';
  }
}
