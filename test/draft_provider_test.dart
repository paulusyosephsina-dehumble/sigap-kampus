import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/main.dart';
import 'package:sigap_kampus/models/local_draft.dart';
import 'package:sigap_kampus/models/report_model.dart';
import 'package:sigap_kampus/models/user_profile.dart';
import 'package:sigap_kampus/providers/auth_provider.dart';
import 'package:sigap_kampus/providers/draft_provider.dart';
import 'package:sigap_kampus/repositories/auth_repository.dart';
import 'package:sigap_kampus/repositories/draft_repository.dart';
import 'package:sigap_kampus/repositories/report_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeReportRepository extends ReportRepository {
  FakeReportRepository();

  String uploadedUrlToReturn =
      'https://example.supabase.co/storage/v1/object/public/report-photos/u1/123.jpg';
  Object? uploadError;
  Object? createError;

  int uploadPathCallCount = 0;
  int createCallCount = 0;

  String? lastUploadedFilePath;
  String? lastUploadUserId;
  String? lastCreatedUserId;
  String? lastCreatedPhotoUrl;
  String? lastCreatedTitle;
  double? lastCreatedLatitude;
  double? lastCreatedLongitude;

  @override
  Future<String> uploadReportPhotoFromPath({
    required String filePath,
    String? userId,
  }) async {
    uploadPathCallCount++;
    lastUploadedFilePath = filePath;
    lastUploadUserId = userId;
    if (uploadError != null) throw uploadError!;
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
    lastCreatedUserId = userId;
    lastCreatedPhotoUrl = photoUrl;
    lastCreatedTitle = title;
    lastCreatedLatitude = latitude;
    lastCreatedLongitude = longitude;
    if (createError != null) throw createError!;

    return ReportModel(
      id: 'rep-from-draft-$createCallCount',
      userId: userId ?? 'user-1',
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

LocalDraft _sampleDraft({
  required String localId,
  required String userId,
  String title = 'AC Ruang B201 Mati',
  String description = 'Tidak keluar udara dingin',
  String category = 'AC / Pendingin',
  String locationText = 'Gedung B Ruang B201',
  double? latitude = -8.1167,
  double? longitude = 115.0833,
  String localPhotoPath = '/storage/emulated/0/photo_1.jpg',
  DateTime? savedAt,
}) {
  return LocalDraft(
    localId: localId,
    userId: userId,
    title: title,
    description: description,
    category: category,
    locationText: locationText,
    latitude: latitude,
    longitude: longitude,
    localPhotoPath: localPhotoPath,
    savedAt: savedAt ?? DateTime.utc(2026, 12, 19, 9, 0),
  );
}

void main() {
  late SharedPreferences prefs;
  late DraftRepository draftRepo;
  late FakeReportRepository reportRepo;
  late DraftProvider provider;
  late DateTime fakeNow;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    fakeNow = DateTime.utc(2026, 12, 19, 9, 30);
    draftRepo = DraftRepository(preferences: prefs);
    reportRepo = FakeReportRepository();
    provider = DraftProvider(
      draftRepository: draftRepo,
      reportRepository: reportRepo,
      nowProvider: () => fakeNow,
    );
  });

  group('LocalDraft model', () {
    test('toJson dan fromJson mempertahankan seluruh field termasuk GPS nullable', () {
      final draft = _sampleDraft(
        localId: 'draft-1',
        userId: 'user-a',
        latitude: null,
        longitude: null,
      );

      final json = draft.toJson();
      final decoded = LocalDraft.fromJson(json);

      expect(decoded, equals(draft));
      expect(decoded.latitude, isNull);
      expect(decoded.longitude, isNull);
      expect(json['local_id'], 'draft-1');
      expect(json['user_id'], 'user-a');
      expect(json['location_text'], 'Gedung B Ruang B201');
      expect(json['local_photo_path'], '/storage/emulated/0/photo_1.jpg');
    });

    test('copyWith dapat menghapus nilai koordinat GPS dengan clearLatitude/clearLongitude', () {
      final draft = _sampleDraft(localId: 'd1', userId: 'u1');
      final cleared = draft.copyWith(
        clearLatitude: true,
        clearLongitude: true,
      );

      expect(cleared.latitude, isNull);
      expect(cleared.longitude, isNull);
      expect(cleared.title, draft.title);
    });
  });

  group('DraftRepository isolasi & CRUD', () {
    test('storageKeyForUser membentuk key local_drafts_<user_id> dan menolak ID kosong', () {
      expect(
        DraftRepository.storageKeyForUser('user-123'),
        'local_drafts_user-123',
      );
      expect(
        () => DraftRepository.storageKeyForUser('   '),
        throwsA(isA<DraftFailureException>()),
      );
    });

    test('menyimpan, membaca, dan menghapus draft terisolasi antar user_id', () async {
      final draftA1 = _sampleDraft(
        localId: 'a-1',
        userId: 'user-a',
        title: 'Lampu Lab Padam',
        savedAt: DateTime.utc(2026, 12, 19, 8, 0),
      );
      final draftA2 = _sampleDraft(
        localId: 'a-2',
        userId: 'user-a',
        title: 'Kursi Patah',
        savedAt: DateTime.utc(2026, 12, 19, 9, 0),
      );
      final draftB1 = _sampleDraft(
        localId: 'b-1',
        userId: 'user-b',
        title: 'Proyektor Rusak',
        savedAt: DateTime.utc(2026, 12, 19, 10, 0),
      );

      await draftRepo.saveDraft(draftA1);
      await draftRepo.saveDraft(draftA2);
      await draftRepo.saveDraft(draftB1);

      expect(prefs.containsKey('local_drafts_user-a'), isTrue);
      expect(prefs.containsKey('local_drafts_user-b'), isTrue);

      final userADrafts = await draftRepo.getDrafts(userId: 'user-a');
      final userBDrafts = await draftRepo.getDrafts(userId: 'user-b');

      expect(userADrafts.map((e) => e.localId), const <String>['a-2', 'a-1']);
      expect(userBDrafts.map((e) => e.localId), const <String>['b-1']);

      // Hapus draft user-a tidak memengaruhi draft user-b.
      await draftRepo.deleteDraft(userId: 'user-a', localId: 'a-2');
      final afterDeleteA = await draftRepo.getDrafts(userId: 'user-a');
      final afterDeleteB = await draftRepo.getDrafts(userId: 'user-b');

      expect(afterDeleteA.map((e) => e.localId), const <String>['a-1']);
      expect(afterDeleteB.map((e) => e.localId), const <String>['b-1']);
    });

    test('saveDraft memperbarui draft yang sudah ada bila localId sama', () async {
      final original = _sampleDraft(
        localId: 'a-1',
        userId: 'user-a',
        title: 'Judul Awal',
      );
      await draftRepo.saveDraft(original);

      final updated = original.copyWith(
        title: 'Judul Baru',
        savedAt: DateTime.utc(2026, 12, 19, 11, 0),
      );
      await draftRepo.saveDraft(updated);

      final drafts = await draftRepo.getDrafts(userId: 'user-a');
      expect(drafts, hasLength(1));
      expect(drafts.first.title, 'Judul Baru');
    });

    test('getDrafts melempar DraftFailureException bila JSON lokal rusak dan memfilter user_id asing', () async {
      await prefs.setString('local_drafts_user-a', '{bukan-json');
      await expectLater(
        () => draftRepo.getDrafts(userId: 'user-a'),
        throwsA(isA<DraftFailureException>()),
      );

      final mixed = <Map<String, dynamic>>[
        _sampleDraft(localId: 'a-1', userId: 'user-a').toJson(),
        _sampleDraft(localId: 'b-1', userId: 'user-b').toJson(),
      ];
      await prefs.setString('local_drafts_user-a', jsonEncode(mixed));
      final loaded = await draftRepo.getDrafts(userId: 'user-a');
      expect(loaded.map((e) => e.localId), const <String>['a-1']);
    });
  });

  group('DraftProvider isolasi, simpan, dan hapus', () {
    test('state awal kosong dan tidak sedang loading/saving/submitting', () {
      expect(provider.activeUserId, isNull);
      expect(provider.drafts, isEmpty);
      expect(provider.draftCount, 0);
      expect(provider.isEmpty, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.isSaving, isFalse);
      expect(provider.isSubmitting, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('loadDrafts mengisolasi daftar draft saat berganti akun', () async {
      await draftRepo.saveDraft(
        _sampleDraft(localId: 'a-1', userId: 'user-a', title: 'Draft A'),
      );
      await draftRepo.saveDraft(
        _sampleDraft(localId: 'b-1', userId: 'user-b', title: 'Draft B'),
      );

      final okA = await provider.loadDrafts('user-a');
      expect(okA, isTrue);
      expect(provider.activeUserId, 'user-a');
      expect(provider.drafts.map((e) => e.title), const <String>['Draft A']);
      expect(provider.draftCount, 1);

      // Logout (reset state memori) tidak menghapus data lokal di shared_preferences.
      provider.reset();
      expect(provider.drafts, isEmpty);
      expect(provider.activeUserId, isNull);

      final okB = await provider.loadDrafts('user-b');
      expect(okB, isTrue);
      expect(provider.activeUserId, 'user-b');
      expect(provider.drafts.map((e) => e.title), const <String>['Draft B']);

      // Draft user-a tetap tersimpan aman di perangkat.
      final okAAgain = await provider.loadDrafts('user-a');
      expect(okAAgain, isTrue);
      expect(provider.drafts.map((e) => e.title), const <String>['Draft A']);
    });

    test('saveDraft membuat draft baru, memperbarui draft lama, dan deleteDraft menghapus dari storage', () async {
      await provider.loadDrafts('user-a');

      final saved = await provider.saveDraft(
        title: '  Kran Air Bocor  ',
        description: 'Air menetes terus',
        category: 'Plumbing / Air',
        locationText: 'Toilet Gedung A',
        latitude: null,
        longitude: null,
        localPhotoPath: '/tmp/kran.jpg',
      );
      expect(saved, isNotNull);
      expect(provider.draftCount, 1);
      expect(provider.drafts.first.title, 'Kran Air Bocor');
      expect(provider.drafts.first.latitude, isNull);

      fakeNow = DateTime.utc(2026, 12, 19, 10, 0);
      final updated = await provider.saveDraft(
        localId: saved!.localId,
        title: 'Kran Air Bocor Parah',
        description: 'Air menggenang',
        category: 'Plumbing / Air',
        locationText: 'Toilet Gedung A Lt 1',
        localPhotoPath: '/tmp/kran_baru.jpg',
      );
      expect(updated, isNotNull);
      expect(provider.draftCount, 1);
      expect(provider.findById(saved.localId)?.title, 'Kran Air Bocor Parah');

      final deleted = await provider.deleteDraft(saved.localId);
      expect(deleted, isTrue);
      expect(provider.drafts, isEmpty);
      expect(await draftRepo.getDrafts(userId: 'user-a'), isEmpty);
    });
  });

  group('DraftProvider kirim ulang manual (submitDraft)', () {
    test('upload dan insert sukses menghapus draft dari memori dan storage lokal', () async {
      await provider.loadDrafts('user-a');
      final draft = await provider.saveDraft(
        localId: 'draft-send-1',
        title: 'Proyektor Aula Buram',
        description: 'Lensa kotor dan redup',
        category: 'Proyektor / AV',
        locationText: 'Gedung A Aula',
        latitude: -8.11,
        longitude: 115.08,
        localPhotoPath: '/tmp/proyektor.jpg',
      );

      final submittingFlags = <bool>[];
      provider.addListener(() {
        submittingFlags.add(provider.isSubmittingDraft(draft!.localId));
      });

      final created = await provider.submitDraft(draft!);

      expect(created, isNotNull);
      expect(created!.title, 'Proyektor Aula Buram');
      expect(submittingFlags, const <bool>[true, false]);
      expect(provider.isSubmitting, isFalse);
      expect(provider.errorMessage, isNull);

      expect(reportRepo.uploadPathCallCount, 1);
      expect(reportRepo.lastUploadedFilePath, '/tmp/proyektor.jpg');
      expect(reportRepo.lastUploadUserId, 'user-a');
      expect(reportRepo.createCallCount, 1);
      expect(reportRepo.lastCreatedUserId, 'user-a');
      expect(reportRepo.lastCreatedPhotoUrl, reportRepo.uploadedUrlToReturn);
      expect(reportRepo.lastCreatedLatitude, -8.11);
      expect(reportRepo.lastCreatedLongitude, 115.08);

      // Draft terhapus dari memori maupun SharedPreferences.
      expect(provider.drafts, isEmpty);
      expect(await draftRepo.getDrafts(userId: 'user-a'), isEmpty);
    });

    test('gagal upload foto mempertahankan draft dan tidak memanggil createReport', () async {
      await provider.loadDrafts('user-a');
      final draft = await provider.saveDraft(
        localId: 'draft-fail-upload',
        title: 'Lampu Koridor Mati',
        description: 'Gelap saat malam',
        category: 'Listrik / Lampu',
        locationText: 'Koridor Gedung C',
        localPhotoPath: '/tmp/hilang.jpg',
      );

      reportRepo.uploadError = const ReportFailureException(
        'File foto tidak ditemukan di perangkat. Silakan pilih foto ulang.',
      );

      final created = await provider.submitDraft(draft!);

      expect(created, isNull);
      expect(reportRepo.uploadPathCallCount, 1);
      expect(reportRepo.createCallCount, 0);
      expect(provider.isSubmitting, isFalse);
      expect(
        provider.errorMessage,
        'File foto tidak ditemukan di perangkat. Silakan pilih foto ulang.',
      );

      // Draft tetap aman tersimpan di memori dan SharedPreferences.
      expect(provider.drafts.map((e) => e.localId), const <String>[
        'draft-fail-upload',
      ]);
      expect(
        (await draftRepo.getDrafts(userId: 'user-a')).map((e) => e.localId),
        const <String>['draft-fail-upload'],
      );
    });

    test('gagal insert laporan ke Supabase mempertahankan draft di storage lokal', () async {
      await provider.loadDrafts('user-a');
      final draft = await provider.saveDraft(
        localId: 'draft-fail-insert',
        title: 'Meja Kelas Patah',
        description: 'Kaki meja lepas',
        category: 'Furnitur',
        locationText: 'Ruang D202',
        localPhotoPath: '/tmp/meja.jpg',
      );

      reportRepo.createError = const ReportFailureException(
        'Terjadi gangguan jaringan saat mengirim laporan. Periksa koneksi internet Anda.',
      );

      final created = await provider.submitDraft(draft!);

      expect(created, isNull);
      expect(reportRepo.uploadPathCallCount, 1);
      expect(reportRepo.createCallCount, 1);
      expect(provider.isSubmitting, isFalse);
      expect(
        provider.errorMessage,
        'Terjadi gangguan jaringan saat mengirim laporan. Periksa koneksi internet Anda.',
      );

      // Draft tidak boleh terhapus jika insert gagal.
      expect(provider.drafts.map((e) => e.localId), const <String>[
        'draft-fail-insert',
      ]);
      expect(
        (await draftRepo.getDrafts(userId: 'user-a')).map((e) => e.localId),
        const <String>['draft-fail-insert'],
      );
    });

    test('submitDraft menolak draft milik akun lain saat user aktif berbeda', () async {
      await provider.loadDrafts('user-a');
      final otherUserDraft = _sampleDraft(
        localId: 'draft-other',
        userId: 'user-b',
      );

      final created = await provider.submitDraft(otherUserDraft);

      expect(created, isNull);
      expect(reportRepo.uploadPathCallCount, 0);
      expect(reportRepo.createCallCount, 0);
      expect(
        provider.errorMessage,
        'Draft tidak dapat dikirim karena bukan milik akun aktif.',
      );
    });

    test('submitDraft menolak path foto lokal kosong dan clearError membersihkan error', () async {
      await provider.loadDrafts('user-a');
      final emptyPhotoDraft = _sampleDraft(
        localId: 'draft-no-photo',
        userId: 'user-a',
        localPhotoPath: '   ',
      );

      final created = await provider.submitDraft(emptyPhotoDraft);
      expect(created, isNull);
      expect(reportRepo.uploadPathCallCount, 0);
      expect(provider.errorMessage, isNotNull);

      provider.clearError();
      expect(provider.errorMessage, isNull);
    });
  });

  group('Integrasi MultiProvider di SigapKampusApp', () {
    testWidgets('SigapKampusApp menyediakan DraftProvider di widget tree', (
      WidgetTester tester,
    ) async {
      final authProvider = AuthProvider(repository: _StubAuthRepository());
      await authProvider.initialize();

      await tester.pumpWidget(
        SigapKampusApp(
          authProvider: authProvider,
          draftProvider: provider,
          enableAuthFlow: true,
        ),
      );
      await tester.pumpAndSettle();

      final element = tester.element(find.byType(Scaffold).first);
      final providedDraftProvider = Provider.of<DraftProvider>(
        element,
        listen: false,
      );
      expect(identical(providedDraftProvider, provider), isTrue);
    });
  });
}
