import '../core/app_constants.dart';

/// Model profil pengguna yang terhubung dengan tabel `profiles` dan Supabase Auth.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    this.role = AppConstants.rolePelapor,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;

  /// Mengembalikan `true` jika pengguna berperan sebagai pelapor.
  bool get isPelapor => role == AppConstants.rolePelapor;

  /// Mengembalikan `true` jika pengguna berperan sebagai petugas.
  bool get isPetugas => role == AppConstants.rolePetugas;

  /// Membuat [UserProfile] dari data JSON tabel `profiles` dan opsional [email] dari sesi Auth.
  factory UserProfile.fromJson(Map<String, dynamic> json, {String? email}) {
    final rawRole = json['role'] as String?;
    return UserProfile(
      id: (json['id'] as String?) ?? '',
      fullName: (json['full_name'] as String?) ?? '',
      email: (json['email'] as String?) ?? email ?? '',
      role: (rawRole == null || rawRole.trim().isEmpty)
          ? AppConstants.rolePelapor
          : rawRole,
    );
  }

  /// Mengonversi [UserProfile] menjadi map JSON.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'full_name': fullName,
      'email': email,
      'role': role,
    };
  }

  /// Membuat salinan [UserProfile] dengan beberapa field yang diperbarui.
  UserProfile copyWith({
    String? id,
    String? fullName,
    String? email,
    String? role,
  }) {
    return UserProfile(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      role: role ?? this.role,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserProfile &&
        other.id == id &&
        other.fullName == fullName &&
        other.email == email &&
        other.role == role;
  }

  @override
  int get hashCode => Object.hash(id, fullName, email, role);
}
