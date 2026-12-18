import 'package:flutter_test/flutter_test.dart';
import 'package:sigap_kampus/core/app_constants.dart';
import 'package:sigap_kampus/models/user_profile.dart';
import 'package:sigap_kampus/providers/auth_provider.dart';
import 'package:sigap_kampus/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FakeAuthRepository implements AuthRepository {
  UserProfile? currentProfile;
  UserProfile? loginResult;
  UserProfile? registerResult;
  Object? nextError;
  bool sessionActive = false;

  int loginCallCount = 0;
  int registerCallCount = 0;
  int logoutCallCount = 0;

  @override
  SupabaseClient? get client => null;

  @override
  bool get hasActiveSession => sessionActive;

  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    if (nextError != null) {
      throw nextError!;
    }
    return currentProfile;
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    loginCallCount++;
    if (nextError != null) {
      throw nextError!;
    }
    final profile = loginResult ??
        UserProfile(
          id: 'user-1',
          fullName: 'Pelapor Kampus',
          email: email,
          role: AppConstants.rolePelapor,
        );
    currentProfile = profile;
    sessionActive = true;
    return profile;
  }

  @override
  Future<UserProfile?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    registerCallCount++;
    if (nextError != null) {
      throw nextError!;
    }
    currentProfile = registerResult;
    sessionActive = registerResult != null;
    return registerResult;
  }

  @override
  Future<void> logout() async {
    logoutCallCount++;
    if (nextError != null) {
      throw nextError!;
    }
    currentProfile = null;
    sessionActive = false;
  }
}

void main() {
  late FakeAuthRepository fakeRepo;
  late AuthProvider authProvider;

  setUp(() {
    fakeRepo = FakeAuthRepository();
    authProvider = AuthProvider(repository: fakeRepo);
  });

  group('AuthProvider state awal & initialize', () {
    test('state awal belum terautentikasi dan tidak loading', () {
      expect(authProvider.currentUser, isNull);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.isLoading, isFalse);
      expect(authProvider.isInitialized, isFalse);
      expect(authProvider.isPelapor, isFalse);
      expect(authProvider.isPetugas, isFalse);
      expect(authProvider.errorMessage, isNull);
      expect(authProvider.infoMessage, isNull);
    });

    test('initialize memuat profil petugas dari sesi aktif', () async {
      fakeRepo.currentProfile = const UserProfile(
        id: 'petugas-1',
        fullName: 'Pak Budi Sarpras',
        email: 'budi@kampus.ac.id',
        role: AppConstants.rolePetugas,
      );

      await authProvider.initialize();

      expect(authProvider.isInitialized, isTrue);
      expect(authProvider.isLoading, isFalse);
      expect(authProvider.isAuthenticated, isTrue);
      expect(authProvider.userId, 'petugas-1');
      expect(authProvider.role, AppConstants.rolePetugas);
      expect(authProvider.isPetugas, isTrue);
      expect(authProvider.isPelapor, isFalse);
      expect(authProvider.errorMessage, isNull);
    });

    test('initialize tanpa sesi menghasilkan currentUser null', () async {
      fakeRepo.currentProfile = null;

      await authProvider.initialize();

      expect(authProvider.isInitialized, isTrue);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.currentUser, isNull);
      expect(authProvider.isPelapor, isFalse);
      expect(authProvider.isPetugas, isFalse);
    });

    test('initialize menangani error tanpa membiarkan loading menggantung', () async {
      fakeRepo.nextError = const AuthFailureException('Gagal memuat profil.');

      await authProvider.initialize();

      expect(authProvider.isInitialized, isTrue);
      expect(authProvider.isLoading, isFalse);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.errorMessage, 'Gagal memuat profil.');
    });
  });

  group('AuthProvider login', () {
    test('login berhasil sebagai pelapor dan memicu transisi loading', () async {
      final loadingStates = <bool>[];
      authProvider.addListener(() {
        loadingStates.add(authProvider.isLoading);
      });

      fakeRepo.loginResult = const UserProfile(
        id: 'pelapor-1',
        fullName: 'Kynan',
        email: 'kynan@kampus.ac.id',
        role: AppConstants.rolePelapor,
      );

      final success = await authProvider.login(
        email: '  kynan@kampus.ac.id  ',
        password: 'password123',
      );

      expect(success, isTrue);
      expect(fakeRepo.loginCallCount, 1);
      expect(loadingStates, const <bool>[true, false]);
      expect(authProvider.isAuthenticated, isTrue);
      expect(authProvider.isPelapor, isTrue);
      expect(authProvider.isPetugas, isFalse);
      expect(authProvider.errorMessage, isNull);
    });

    test('login berhasil sebagai petugas mengatur isPetugas true', () async {
      fakeRepo.loginResult = const UserProfile(
        id: 'petugas-2',
        fullName: 'Admin Sarpras',
        email: 'admin@kampus.ac.id',
        role: AppConstants.rolePetugas,
      );

      final success = await authProvider.login(
        email: 'admin@kampus.ac.id',
        password: 'password123',
      );

      expect(success, isTrue);
      expect(authProvider.isPetugas, isTrue);
      expect(authProvider.isPelapor, isFalse);
      expect(authProvider.role, AppConstants.rolePetugas);
    });

    test('login menolak input kosong sebelum memanggil repository', () async {
      final success = await authProvider.login(email: '   ', password: '');

      expect(success, isFalse);
      expect(fakeRepo.loginCallCount, 0);
      expect(authProvider.errorMessage, 'Email dan password wajib diisi.');
      expect(authProvider.isLoading, isFalse);
    });

    test('login gagal menyimpan errorMessage dan mereset isLoading', () async {
      fakeRepo.nextError = const AuthFailureException('Email atau password salah.');

      final success = await authProvider.login(
        email: 'salah@kampus.ac.id',
        password: 'wrongpassword',
      );

      expect(success, isFalse);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.isLoading, isFalse);
      expect(authProvider.errorMessage, 'Email atau password salah.');
    });
  });

  group('AuthProvider register', () {
    test('register berhasil dengan sesi aktif otomatis ber-role pelapor', () async {
      fakeRepo.registerResult = const UserProfile(
        id: 'pelapor-baru',
        fullName: 'Mahasiswa Baru',
        email: 'maba@kampus.ac.id',
        role: AppConstants.rolePelapor,
      );

      final success = await authProvider.register(
        fullName: 'Mahasiswa Baru',
        email: 'maba@kampus.ac.id',
        password: 'password123',
      );

      expect(success, isTrue);
      expect(fakeRepo.registerCallCount, 1);
      expect(authProvider.isAuthenticated, isTrue);
      expect(authProvider.isPelapor, isTrue);
      expect(authProvider.isPetugas, isFalse);
      expect(authProvider.infoMessage, isNull);
      expect(authProvider.errorMessage, isNull);
    });

    test('register tanpa sesi aktif menampilkan infoMessage verifikasi email', () async {
      fakeRepo.registerResult = null;

      final success = await authProvider.register(
        fullName: 'Mahasiswa Baru',
        email: 'maba@kampus.ac.id',
        password: 'password123',
      );

      expect(success, isTrue);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.infoMessage, isNotNull);
      expect(authProvider.errorMessage, isNull);
    });

    test('register menolak password kurang dari 6 karakter', () async {
      final success = await authProvider.register(
        fullName: 'Mahasiswa Baru',
        email: 'maba@kampus.ac.id',
        password: '12345',
      );

      expect(success, isFalse);
      expect(fakeRepo.registerCallCount, 0);
      expect(authProvider.errorMessage, 'Password minimal 6 karakter.');
    });

    test('register gagal dari repository mengatur errorMessage', () async {
      fakeRepo.nextError = const AuthFailureException(
        'Email sudah terdaftar. Silakan masuk dengan akun tersebut.',
      );

      final success = await authProvider.register(
        fullName: 'Mahasiswa Baru',
        email: 'maba@kampus.ac.id',
        password: 'password123',
      );

      expect(success, isFalse);
      expect(authProvider.isLoading, isFalse);
      expect(
        authProvider.errorMessage,
        'Email sudah terdaftar. Silakan masuk dengan akun tersebut.',
      );
    });
  });

  group('AuthProvider logout & clearMessages', () {
    test('logout membersihkan currentUser dan role', () async {
      fakeRepo.loginResult = const UserProfile(
        id: 'pelapor-1',
        fullName: 'Kynan',
        email: 'kynan@kampus.ac.id',
        role: AppConstants.rolePelapor,
      );
      await authProvider.login(
        email: 'kynan@kampus.ac.id',
        password: 'password123',
      );
      expect(authProvider.isAuthenticated, isTrue);

      final success = await authProvider.logout();

      expect(success, isTrue);
      expect(fakeRepo.logoutCallCount, 1);
      expect(authProvider.currentUser, isNull);
      expect(authProvider.isAuthenticated, isFalse);
      expect(authProvider.isPelapor, isFalse);
      expect(authProvider.isPetugas, isFalse);
      expect(authProvider.isLoading, isFalse);
    });

    test('logout gagal mempertahankan currentUser dan menyimpan errorMessage', () async {
      fakeRepo.loginResult = const UserProfile(
        id: 'pelapor-1',
        fullName: 'Kynan',
        email: 'kynan@kampus.ac.id',
        role: AppConstants.rolePelapor,
      );
      await authProvider.login(
        email: 'kynan@kampus.ac.id',
        password: 'password123',
      );

      fakeRepo.nextError = const AuthFailureException('Gagal keluar dari akun.');
      final success = await authProvider.logout();

      expect(success, isFalse);
      expect(authProvider.isAuthenticated, isTrue);
      expect(authProvider.errorMessage, 'Gagal keluar dari akun.');
      expect(authProvider.isLoading, isFalse);
    });

    test('clearMessages menghapus errorMessage dan infoMessage', () async {
      fakeRepo.registerResult = null;
      await authProvider.register(
        fullName: 'User',
        email: 'user@kampus.ac.id',
        password: 'password123',
      );
      expect(authProvider.infoMessage, isNotNull);

      authProvider.clearMessages();

      expect(authProvider.infoMessage, isNull);
      expect(authProvider.errorMessage, isNull);
    });
  });
}
