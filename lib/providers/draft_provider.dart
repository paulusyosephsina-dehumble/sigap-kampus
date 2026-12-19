import 'package:flutter/foundation.dart';

import '../models/local_draft.dart';
import '../models/report_model.dart';
import '../repositories/draft_repository.dart';
import '../repositories/report_repository.dart';

/// State management untuk penyimpanan dan kirim ulang manual Draft Lokal per `user_id`.
class DraftProvider extends ChangeNotifier {
  DraftProvider({
    DraftRepository? draftRepository,
    ReportRepository? reportRepository,
    DateTime Function()? nowProvider,
  })  : _draftRepository = draftRepository ?? DraftRepository(),
        _reportRepository = reportRepository ?? ReportRepository(),
        _now = nowProvider ?? DateTime.now;

  final DraftRepository _draftRepository;
  final ReportRepository _reportRepository;
  final DateTime Function() _now;

  String? _activeUserId;
  List<LocalDraft> _drafts = <LocalDraft>[];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _submittingDraftId;
  String? _errorMessage;

  /// ID pengguna yang draft-nya sedang aktif dimuat di memori.
  String? get activeUserId => _activeUserId;

  /// Daftar draft milik pengguna aktif, diurutkan dari yang terbaru.
  List<LocalDraft> get drafts => List<LocalDraft>.unmodifiable(_drafts);

  /// Jumlah draft lokal milik pengguna aktif.
  int get draftCount => _drafts.length;

  /// Menandakan proses pembacaan draft lokal sedang berlangsung.
  bool get isLoading => _isLoading;

  /// Menandakan proses simpan/hapus draft lokal sedang berlangsung.
  bool get isSaving => _isSaving;

  /// Menandakan salah satu draft sedang dikirim ulang ke server.
  bool get isSubmitting => _submittingDraftId != null;

  /// `localId` draft yang sedang dikirim ulang, atau `null` jika tidak ada.
  String? get submittingDraftId => _submittingDraftId;

  /// Mengembalikan `true` jika draft dengan [localId] sedang dikirim ulang.
  bool isSubmittingDraft(String localId) => _submittingDraftId == localId;

  /// Pesan kesalahan terakhir dari operasi draft lokal.
  String? get errorMessage => _errorMessage;

  /// Menandakan daftar draft milik pengguna aktif saat ini kosong.
  bool get isEmpty => _drafts.isEmpty;

  /// Memuat seluruh draft lokal milik [userId] dari [DraftRepository].
  Future<bool> loadDrafts(String userId) async {
    final trimmedUserId = userId.trim();
    if (trimmedUserId.isEmpty) {
      _activeUserId = null;
      _drafts = <LocalDraft>[];
      _errorMessage = 'ID pengguna tidak ditemukan. Silakan login kembali.';
      notifyListeners();
      return false;
    }

    if (_activeUserId != trimmedUserId) {
      _drafts = <LocalDraft>[];
    }
    _activeUserId = trimmedUserId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _draftRepository.getDrafts(userId: trimmedUserId);
      _drafts = List<LocalDraft>.from(loaded);
      return true;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengembalikan draft berdasarkan [localId], atau `null` jika tidak ditemukan.
  LocalDraft? findById(String localId) {
    for (final draft in _drafts) {
      if (draft.localId == localId) return draft;
    }
    return null;
  }

  /// Menyimpan draft baru atau memperbarui draft lama ke key terisolasi milik pengguna.
  Future<LocalDraft?> saveDraft({
    String? localId,
    String? userId,
    required String title,
    required String description,
    required String category,
    required String locationText,
    double? latitude,
    double? longitude,
    required String localPhotoPath,
  }) async {
    final resolvedUserId = (userId ?? _activeUserId)?.trim() ?? '';
    if (resolvedUserId.isEmpty) {
      _errorMessage = 'ID pengguna tidak ditemukan. Silakan login kembali.';
      notifyListeners();
      return null;
    }

    final now = _now();
    final trimmedLocalId = localId?.trim() ?? '';
    final resolvedLocalId = trimmedLocalId.isEmpty
        ? 'draft-${now.microsecondsSinceEpoch}'
        : trimmedLocalId;

    final draft = LocalDraft(
      localId: resolvedLocalId,
      userId: resolvedUserId,
      title: title.trim(),
      description: description.trim(),
      category: category.trim(),
      locationText: locationText.trim(),
      latitude: latitude,
      longitude: longitude,
      localPhotoPath: localPhotoPath.trim(),
      savedAt: now,
    );

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = await _draftRepository.saveDraft(draft);
      if (_activeUserId == null || _activeUserId == resolvedUserId) {
        _activeUserId = resolvedUserId;
        _upsertDraftInList(saved);
      }
      return saved;
    } catch (error) {
      _errorMessage = _formatError(error);
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Menghapus satu draft lokal milik akun aktif (atau [userId] bila ditentukan).
  Future<bool> deleteDraft(String localId, {String? userId}) async {
    final resolvedUserId = (userId ?? _activeUserId)?.trim() ?? '';
    if (resolvedUserId.isEmpty) {
      _errorMessage = 'ID pengguna tidak ditemukan. Silakan login kembali.';
      notifyListeners();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _draftRepository.deleteDraft(
        userId: resolvedUserId,
        localId: localId,
      );
      if (_activeUserId == resolvedUserId) {
        _drafts = _drafts.where((item) => item.localId != localId).toList();
      }
      return true;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Mengirim ulang satu draft secara manual ke [ReportRepository] saat online.
  ///
  /// Draft hanya dihapus dari penyimpanan lokal apabila proses upload foto dan
  /// insert laporan keduanya berhasil.
  Future<ReportModel?> submitDraft(LocalDraft draft) async {
    final draftUserId = draft.userId.trim();
    if (draftUserId.isEmpty) {
      _errorMessage = 'ID pemilik draft tidak valid.';
      notifyListeners();
      return null;
    }
    if (_activeUserId != null && _activeUserId != draftUserId) {
      _errorMessage = 'Draft tidak dapat dikirim karena bukan milik akun aktif.';
      notifyListeners();
      return null;
    }
    if (draft.localPhotoPath.trim().isEmpty) {
      _errorMessage =
          'Foto lokal tidak ditemukan pada draft. Silakan pilih foto ulang.';
      notifyListeners();
      return null;
    }

    _submittingDraftId = draft.localId;
    _errorMessage = null;
    notifyListeners();

    try {
      final photoUrl = await _reportRepository.uploadReportPhotoFromPath(
        filePath: draft.localPhotoPath,
        userId: draftUserId,
      );

      final createdReport = await _reportRepository.createReport(
        userId: draftUserId,
        title: draft.title,
        description: draft.description,
        category: draft.category,
        locationText: draft.locationText,
        latitude: draft.latitude,
        longitude: draft.longitude,
        photoUrl: photoUrl,
      );

      await _draftRepository.deleteDraft(
        userId: draftUserId,
        localId: draft.localId,
      );

      if (_activeUserId == draftUserId) {
        _drafts =
            _drafts.where((item) => item.localId != draft.localId).toList();
      }

      return createdReport;
    } catch (error) {
      _errorMessage = _formatError(error);
      return null;
    } finally {
      _submittingDraftId = null;
      notifyListeners();
    }
  }

  /// Menghapus pesan error yang sedang tersimpan.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Mengosongkan state draft di memori (mis. saat logout) tanpa menghapus data
  /// tersimpan di `shared_preferences`.
  void reset() {
    _activeUserId = null;
    _drafts = <LocalDraft>[];
    _isLoading = false;
    _isSaving = false;
    _submittingDraftId = null;
    _errorMessage = null;
    notifyListeners();
  }

  void _upsertDraftInList(LocalDraft draft) {
    final nextList = List<LocalDraft>.from(_drafts);
    final index = nextList.indexWhere((item) => item.localId == draft.localId);
    if (index == -1) {
      nextList.insert(0, draft);
    } else {
      nextList[index] = draft;
    }
    nextList.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    _drafts = nextList;
  }

  String _formatError(Object error) {
    if (error is DraftFailureException) {
      return error.message;
    }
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
