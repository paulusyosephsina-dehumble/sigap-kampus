import 'package:flutter/foundation.dart';

import '../core/app_constants.dart';
import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';

/// State management autentikasi dan role aktif (`pelapor` vs `petugas`).
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository();

  final AuthRepository _repository;

  UserProfile? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;
  String? _infoMessage;

  /// Profil user yang sedang login, atau `null` jika belum login.
  UserProfile? get currentUser => _currentUser;

  /// Menandakan operasi autentikasi sedang berlangsung.
  bool get isLoading => _isLoading;

  /// Menandakan pengecekan sesi startup sudah selesai dijalankan.
  bool get isInitialized => _isInitialized;

  /// Pesan kesalahan terakhir dari proses autentikasi.
  String? get errorMessage => _errorMessage;

  /// Pesan informasi tambahan (mis. instruksi verifikasi email saat register).
  String? get infoMessage => _infoMessage;

  /// Mengembalikan `true` jika pengguna sudah login dan profilnya termuat.
  bool get isAuthenticated => _currentUser != null;

  /// ID pengguna aktif jika sudah login.
  String? get userId => _currentUser?.id;

  /// Role aktif pengguna (`pelapor` atau `petugas`), default `pelapor`.
  String get role => _currentUser?.role ?? AppConstants.rolePelapor;

  /// Mengembalikan `true` jika user aktif login dengan role `pelapor`.
  bool get isPelapor => _currentUser?.isPelapor ?? false;

  /// Mengembalikan `true` jika user aktif login dengan role `petugas`.
  bool get isPetugas => _currentUser?.isPetugas ?? false;

  /// Memuat sesi aktif dan profil dari `profiles` saat aplikasi dibuka.
  Future<void> initialize() async {
    _startLoading();
    try {
      _currentUser = await _repository.getCurrentUserProfile();
    } catch (error) {
      _currentUser = null;
      _errorMessage = _formatError(error);
    } finally {
      _isInitialized = true;
      _stopLoading();
    }
  }

  /// Melakukan login dan menyimpan profil beserta role ke state.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      _errorMessage = 'Email dan password wajib diisi.';
      _infoMessage = null;
      notifyListeners();
      return false;
    }

    _startLoading();
    try {
      _currentUser = await _repository.login(
        email: email.trim(),
        password: password,
      );
      _isInitialized = true;
      return true;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _stopLoading();
    }
  }

  /// Mendaftarkan akun baru sebagai `pelapor`.
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    if (fullName.trim().isEmpty || email.trim().isEmpty) {
      _errorMessage = 'Nama lengkap dan email wajib diisi.';
      _infoMessage = null;
      notifyListeners();
      return false;
    }
    if (password.length < 6) {
      _errorMessage = 'Password minimal 6 karakter.';
      _infoMessage = null;
      notifyListeners();
      return false;
    }

    _startLoading();
    try {
      final profile = await _repository.register(
        fullName: fullName.trim(),
        email: email.trim(),
        password: password,
      );
      _currentUser = profile;
      if (profile == null) {
        _infoMessage =
            'Pendaftaran berhasil. Silakan cek email untuk verifikasi lalu login.';
      }
      _isInitialized = true;
      return true;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _stopLoading();
    }
  }

  /// Mengakhiri sesi login dan menghapus state pengguna aktif.
  Future<bool> logout() async {
    _startLoading();
    try {
      await _repository.logout();
      _currentUser = null;
      return true;
    } catch (error) {
      _errorMessage = _formatError(error);
      return false;
    } finally {
      _stopLoading();
    }
  }

  /// Menghapus pesan error dan info yang sedang tampil.
  void clearMessages() {
    if (_errorMessage == null && _infoMessage == null) return;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  void _startLoading() {
    _isLoading = true;
    _errorMessage = null;
    _infoMessage = null;
    notifyListeners();
  }

  void _stopLoading() {
    _isLoading = false;
    notifyListeners();
  }

  String _formatError(Object error) {
    if (error is AuthFailureException) {
      return error.message;
    }
    final text = error.toString().trim();
    if (text.startsWith('Exception: ')) {
      return text.substring('Exception: '.length).trim();
    }
    return text.isNotEmpty ? text : 'Terjadi kesalahan yang tidak diketahui.';
  }
}
