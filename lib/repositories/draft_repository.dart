import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/local_draft.dart';

/// Exception khusus untuk kegagalan operasi draft lokal.
class DraftFailureException implements Exception {
  const DraftFailureException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository untuk membaca, menyimpan, dan menghapus draft lokal per `user_id`
/// menggunakan `shared_preferences` dengan key terisolasi `local_drafts_<user_id>`.
class DraftRepository {
  DraftRepository({this.preferences});

  /// Awalan key penyimpanan lokal sesuai aturan isolasi per akun.
  static const String storageKeyPrefix = 'local_drafts_';

  final SharedPreferences? preferences;

  /// Membentuk key penyimpanan lokal terisolasi untuk [userId].
  static String storageKeyForUser(String userId) {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) {
      throw const DraftFailureException(
        'ID pengguna tidak valid untuk mengakses draft lokal.',
      );
    }
    return '$storageKeyPrefix$trimmed';
  }

  Future<SharedPreferences> _getPrefs() async {
    return preferences ?? await SharedPreferences.getInstance();
  }

  /// Mengambil seluruh draft milik [userId], diurutkan dari yang terbaru.
  Future<List<LocalDraft>> getDrafts({required String userId}) async {
    final trimmedUserId = _requireUserId(userId);
    final key = storageKeyForUser(trimmedUserId);

    try {
      final prefs = await _getPrefs();
      final rawJson = prefs.getString(key);
      if (rawJson == null || rawJson.trim().isEmpty) {
        return <LocalDraft>[];
      }

      final decoded = jsonDecode(rawJson);
      if (decoded is! List) {
        throw const DraftFailureException(
          'Format data draft lokal tidak valid.',
        );
      }

      final drafts = decoded
          .whereType<Map>()
          .map((item) => LocalDraft.fromJson(Map<String, dynamic>.from(item)))
          .where((draft) => draft.userId == trimmedUserId)
          .toList()
        ..sort((a, b) => b.savedAt.compareTo(a.savedAt));

      return drafts;
    } on DraftFailureException {
      rethrow;
    } on FormatException {
      throw const DraftFailureException(
        'Data draft lokal rusak dan tidak dapat dibaca.',
      );
    } catch (_) {
      throw const DraftFailureException(
        'Gagal membaca daftar draft lokal dari perangkat.',
      );
    }
  }

  /// Menyimpan draft baru atau memperbarui draft lama dengan `localId` yang sama
  /// hanya pada key milik `draft.userId`.
  Future<LocalDraft> saveDraft(LocalDraft draft) async {
    final trimmedUserId = _requireUserId(draft.userId);
    final trimmedLocalId = _requireLocalId(draft.localId);
    final normalizedDraft = draft.copyWith(
      userId: trimmedUserId,
      localId: trimmedLocalId,
    );

    final existing = await getDrafts(userId: trimmedUserId);
    final updatedList = List<LocalDraft>.from(existing);
    final index = updatedList.indexWhere(
      (item) => item.localId == trimmedLocalId,
    );
    if (index == -1) {
      updatedList.insert(0, normalizedDraft);
    } else {
      updatedList[index] = normalizedDraft;
    }
    updatedList.sort((a, b) => b.savedAt.compareTo(a.savedAt));

    await _persistDrafts(userId: trimmedUserId, drafts: updatedList);
    return normalizedDraft;
  }

  /// Menghapus satu draft milik [userId] berdasarkan [localId].
  Future<void> deleteDraft({
    required String userId,
    required String localId,
  }) async {
    final trimmedUserId = _requireUserId(userId);
    final trimmedLocalId = _requireLocalId(localId);

    final existing = await getDrafts(userId: trimmedUserId);
    final remaining = existing
        .where((item) => item.localId != trimmedLocalId)
        .toList();

    if (remaining.length == existing.length) {
      return;
    }

    await _persistDrafts(userId: trimmedUserId, drafts: remaining);
  }

  Future<void> _persistDrafts({
    required String userId,
    required List<LocalDraft> drafts,
  }) async {
    final key = storageKeyForUser(userId);
    final encoded = jsonEncode(drafts.map((item) => item.toJson()).toList());

    try {
      final prefs = await _getPrefs();
      final saved = await prefs.setString(key, encoded);
      if (!saved) {
        throw const DraftFailureException(
          'Gagal menyimpan draft lokal ke perangkat.',
        );
      }
    } on DraftFailureException {
      rethrow;
    } catch (_) {
      throw const DraftFailureException(
        'Gagal menyimpan draft lokal ke perangkat.',
      );
    }
  }

  String _requireUserId(String userId) {
    final trimmed = userId.trim();
    if (trimmed.isEmpty) {
      throw const DraftFailureException(
        'ID pengguna tidak ditemukan. Silakan login kembali.',
      );
    }
    return trimmed;
  }

  String _requireLocalId(String localId) {
    final trimmed = localId.trim();
    if (trimmed.isEmpty) {
      throw const DraftFailureException('ID draft lokal tidak valid.');
    }
    return trimmed;
  }
}
