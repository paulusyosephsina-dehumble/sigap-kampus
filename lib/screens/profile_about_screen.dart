import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/auth_provider.dart';

/// Model sederhana untuk satu anggota kelompok pada halaman About.
class TeamMember {
  const TeamMember({
    required this.nim,
    required this.name,
  });

  final String nim;
  final String name;
}

/// Halaman Profil & About untuk pengguna `pelapor` maupun `petugas`.
///
/// Menampilkan informasi akun aktif, tombol Logout dengan dialog konfirmasi,
/// deskripsi aplikasi SIGAP Kampus V1, serta daftar NIM dan nama 5 anggota kelompok.
class ProfileAboutScreen extends StatelessWidget {
  const ProfileAboutScreen({
    super.key,
    required this.user,
  });

  final UserProfile user;

  /// Daftar 5 anggota kelompok.
  ///
  /// Catatan: data NIM dan nama lengkap belum tersedia di repository, sehingga
  /// sementara menggunakan placeholder berbasis nama PIC pada `docs/TASKS.md`.
  /// Silakan ganti dengan NIM dan nama lengkap asli sebelum rilis.
  static const List<TeamMember> teamMembers = <TeamMember>[
    TeamMember(nim: '[Isi NIM 1]', name: 'Yogaa (Isi Nama Lengkap)'),
    TeamMember(nim: '[Isi NIM 2]', name: 'Kynan (Isi Nama Lengkap)'),
    TeamMember(nim: '[Isi NIM 3]', name: 'Dhanil (Isi Nama Lengkap)'),
    TeamMember(nim: '[Isi NIM 4]', name: 'Indah (Isi Nama Lengkap)'),
    TeamMember(nim: '[Isi NIM 5]', name: 'Ocepz (Isi Nama Lengkap)'),
  ];

  static const String appDescription =
      'SIGAP Kampus (V1) adalah aplikasi mobile untuk pelaporan dan pemantauan '
      'penanganan kerusakan fasilitas kampus secara terpusat. Pelapor dapat '
      'mengirim laporan lengkap dengan foto, kategori, lokasi, dan dukungan '
      'Draft Lokal saat offline, sedangkan Petugas dapat meninjau laporan, '
      'memperbarui status penanganan, serta menambahkan catatan tindak lanjut.';

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    if (auth.isLoading) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Anda perlu login kembali untuk mengakses SIGAP Kampus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final success = await auth.logout();
    if (!context.mounted || success) return;

    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Gagal keluar dari akun.'),
          backgroundColor: colorScheme.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final roleLabel = user.isPetugas ? 'Petugas' : 'Pelapor';
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil & About'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildAccountCard(
            theme: theme,
            colorScheme: colorScheme,
            roleLabel: roleLabel,
            isLoading: auth.isLoading,
            onLogout: () => _confirmLogout(context),
          ),
          const SizedBox(height: 16),
          _buildAboutCard(theme: theme, colorScheme: colorScheme),
          const SizedBox(height: 16),
          _buildTeamCard(theme: theme, colorScheme: colorScheme),
        ],
      ),
    );
  }

  Widget _buildAccountCard({
    required ThemeData theme,
    required ColorScheme colorScheme,
    required String roleLabel,
    required bool isLoading,
    required VoidCallback onLogout,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: colorScheme.primaryContainer,
              child: Icon(
                user.isPetugas
                    ? Icons.admin_panel_settings_outlined
                    : Icons.verified_user_outlined,
                size: 32,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              user.fullName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              user.email,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Chip(
              avatar: Icon(
                user.isPetugas ? Icons.shield_outlined : Icons.person_outline,
                size: 18,
              ),
              label: Text('Role: $roleLabel'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isLoading ? null : onLogout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  side: BorderSide(color: colorScheme.error),
                ),
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout),
                label: const Text('Keluar'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAboutCard({
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tentang Aplikasi',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Chip(
                  label: Text('V1'),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'SIGAP Kampus',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              appDescription,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTeamCard({
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.groups_outlined, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Tim Pengembang (${teamMembers.length} Anggota)',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < teamMembers.length; i++) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: colorScheme.secondaryContainer,
                  foregroundColor: colorScheme.onSecondaryContainer,
                  child: Text('${i + 1}'),
                ),
                title: Text(
                  teamMembers[i].name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text('NIM: ${teamMembers[i].nim}'),
              ),
              if (i < teamMembers.length - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }
}
