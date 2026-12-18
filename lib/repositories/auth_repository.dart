import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../core/app_constants.dart';
import '../models/user_profile.dart';

/// Exception khusus untuk kegagalan autentikasi atau pembacaan profil.
class AuthFailureException implements Exception {
  const AuthFailureException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository untuk operasi autentikasi Supabase Auth dan pembacaan tabel `profiles`.
class AuthRepository {
  AuthRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient get _supabase => client ?? SupabaseConfig.client;

  /// Mengembalikan `true` jika terdapat sesi dan user aktif di Supabase Auth.
  bool get hasActiveSession =>
      _supabase.auth.currentSession != null &&
      _supabase.auth.currentUser != null;

  /// Mengambil profil pengguna aktif saat startup atau refresh sesi.
  ///
  /// Mengembalikan `null` jika tidak ada sesi login aktif.
  Future<UserProfile?> getCurrentUserProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null || _supabase.auth.currentSession == null) {
      return null;
    }
    return _fetchProfile(user);
  }

  /// Melakukan login dengan [email] dan [password], lalu memuat data dari tabel `profiles`.
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null || response.session == null) {
        throw const AuthFailureException(
          'Login gagal. Sesi pengguna tidak ditemukan.',
        );
      }

      return await _fetchProfile(user);
    } on AuthFailureException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthFailureException(_mapAuthErrorMessage(error.message));
    } on PostgrestException catch (error) {
      throw AuthFailureException(
        error.message.isNotEmpty
            ? error.message
            : 'Gagal memuat profil pengguna dari server.',
      );
    } catch (_) {
      throw const AuthFailureException(
        'Terjadi gangguan jaringan saat login. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Mendaftarkan akun baru sebagai `pelapor` (melalui trigger database `profiles`).
  ///
  /// Mengembalikan [UserProfile] jika sesi langsung aktif, atau `null` jika
  /// proyek Supabase mewajibkan verifikasi email sebelum login.
  Future<UserProfile?> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedEmail = email.trim();

    try {
      final response = await _supabase.auth.signUp(
        email: trimmedEmail,
        password: password,
        data: <String, dynamic>{'full_name': trimmedName},
      );

      final user = response.user;
      if (user == null) {
        throw const AuthFailureException(
          'Pendaftaran gagal. Data akun tidak dibuat.',
        );
      }

      if (response.session == null) {
        return null;
      }

      return await _fetchProfile(user, fallbackName: trimmedName);
    } on AuthFailureException {
      rethrow;
    } on AuthException catch (error) {
      throw AuthFailureException(_mapAuthErrorMessage(error.message));
    } on PostgrestException catch (error) {
      throw AuthFailureException(
        error.message.isNotEmpty
            ? error.message
            : 'Gagal menyimpan profil pengguna baru.',
      );
    } catch (_) {
      throw const AuthFailureException(
        'Terjadi gangguan jaringan saat mendaftar. Periksa koneksi internet Anda.',
      );
    }
  }

  /// Mengakhiri sesi login pengguna aktif.
  Future<void> logout() async {
    try {
      await _supabase.auth.signOut();
    } on AuthException catch (error) {
      throw AuthFailureException(_mapAuthErrorMessage(error.message));
    } catch (_) {
      throw const AuthFailureException(
        'Gagal keluar dari akun. Periksa koneksi internet Anda.',
      );
    }
  }

  Future<UserProfile> _fetchProfile(
    User user, {
    String? fallbackName,
  }) async {
    try {
      final data = await _supabase
          .from(AppConstants.profilesTable)
          .select('id, full_name, role')
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        final metadataName =
            (user.userMetadata?['full_name'] as String?)?.trim();
        final resolvedName = (fallbackName != null && fallbackName.isNotEmpty)
            ? fallbackName
            : (metadataName != null && metadataName.isNotEmpty)
                ? metadataName
                : (user.email?.split('@').first ?? 'Pengguna');

        return UserProfile(
          id: user.id,
          fullName: resolvedName,
          email: user.email ?? '',
          role: AppConstants.rolePelapor,
        );
      }

      return UserProfile.fromJson(data, email: user.email ?? '');
    } on PostgrestException catch (error) {
      throw AuthFailureException(
        error.message.isNotEmpty
            ? error.message
            : 'Gagal membaca role pengguna dari tabel profiles.',
      );
    }
  }

  String _mapAuthErrorMessage(String rawMessage) {
    final normalized = rawMessage.toLowerCase();
    if (normalized.contains('invalid login credentials')) {
      return 'Email atau password salah.';
    }
    if (normalized.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Silakan cek kotak masuk email Anda.';
    }
    if (normalized.contains('user already registered') ||
        normalized.contains('already been registered')) {
      return 'Email sudah terdaftar. Silakan masuk dengan akun tersebut.';
    }
    if (normalized.contains('password should be at least')) {
      return 'Password minimal 6 karakter.';
    }
    return rawMessage.trim().isNotEmpty
        ? rawMessage
        : 'Terjadi kesalahan autentikasi.';
  }
}
