import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/local_draft.dart';
import '../models/user_profile.dart';
import '../providers/draft_provider.dart';
import '../providers/report_provider.dart';
import 'report_form_screen.dart';

/// Callback untuk memeriksa apakah file foto lokal pada [path] masih tersedia.
typedef LocalPhotoFileExists = bool Function(String path);

/// Screen Daftar Draft Lokal milik akun `pelapor` yang sedang login.
class DraftListScreen extends StatefulWidget {
  const DraftListScreen({
    super.key,
    required this.user,
    this.onEditDraft,
    this.photoFileExists,
  });

  final UserProfile user;
  final ValueChanged<LocalDraft>? onEditDraft;
  final LocalPhotoFileExists? photoFileExists;

  @override
  State<DraftListScreen> createState() => _DraftListScreenState();
}

class _DraftListScreenState extends State<DraftListScreen> {
  @override
  void initState() {
    super.initState();
    _scheduleLoadDrafts();
  }

  @override
  void didUpdateWidget(covariant DraftListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id) {
      _scheduleLoadDrafts();
    }
  }

  void _scheduleLoadDrafts() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final draftProvider = context.read<DraftProvider>();
      if (draftProvider.activeUserId != widget.user.id &&
          !draftProvider.isLoading) {
        draftProvider.loadDrafts(widget.user.id);
      }
    });
  }

  bool _checkPhotoExists(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) return false;
    final checker = widget.photoFileExists ?? _defaultPhotoFileExists;
    try {
      return checker(trimmed);
    } catch (_) {
      return false;
    }
  }

  static bool _defaultPhotoFileExists(String path) => File(path).existsSync();

  Future<void> _onRefresh() async {
    await context.read<DraftProvider>().loadDrafts(widget.user.id);
  }

  void _handleEditDraft(LocalDraft draft) {
    if (widget.onEditDraft != null) {
      widget.onEditDraft!(draft);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => ReportFormScreen(
          user: widget.user,
          initialDraft: draft,
        ),
      ),
    );
  }

  Future<void> _handleDeleteDraft(LocalDraft draft) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Draft'),
        content: Text(
          'Draft "${draft.title}" akan dihapus dari perangkat ini. Lanjutkan?',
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final draftProvider = context.read<DraftProvider>();
    final success = await draftProvider.deleteDraft(
      draft.localId,
      userId: widget.user.id,
    );
    if (!mounted) return;

    if (success) {
      _showSnackBar('Draft berhasil dihapus.');
      return;
    }

    _showSnackBar(
      draftProvider.errorMessage ?? 'Gagal menghapus draft lokal.',
      isError: true,
    );
  }

  Future<void> _handleSubmitDraft(LocalDraft draft) async {
    if (!_checkPhotoExists(draft.localPhotoPath)) {
      _showSnackBar(
        'Foto lokal tidak ditemukan. Tekan Edit untuk memilih ulang foto sebelum mengirim.',
        isError: true,
      );
      return;
    }

    final draftProvider = context.read<DraftProvider>();
    final created = await draftProvider.submitDraft(draft);
    if (!mounted) return;

    if (created != null) {
      final reportProvider = _findReportProvider();
      if (reportProvider != null) {
        await reportProvider.fetchReports();
        if (!mounted) return;
      }
      _showSnackBar('Draft berhasil dikirim dan Beranda diperbarui.');
      return;
    }

    _showSnackBar(
      draftProvider.errorMessage ??
          'Gagal mengirim draft. Periksa koneksi internet Anda.',
      isError: true,
    );
  }

  ReportProvider? _findReportProvider() {
    try {
      return context.read<ReportProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colorScheme.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final draftProvider = context.watch<DraftProvider>();
    final isActiveUserLoaded = draftProvider.activeUserId == widget.user.id;
    final userDrafts = isActiveUserLoaded
        ? draftProvider.drafts
            .where((item) => item.userId == widget.user.id)
            .toList()
        : <LocalDraft>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Draft Lokal')),
      body: RefreshIndicator(
        onRefresh: _onRefresh,
        child: _buildBody(
          draftProvider: draftProvider,
          isActiveUserLoaded: isActiveUserLoaded,
          drafts: userDrafts,
        ),
      ),
    );
  }

  Widget _buildBody({
    required DraftProvider draftProvider,
    required bool isActiveUserLoaded,
    required List<LocalDraft> drafts,
  }) {
    if ((draftProvider.isLoading && drafts.isEmpty) || !isActiveUserLoaded) {
      if (!draftProvider.isLoading &&
          draftProvider.errorMessage != null &&
          drafts.isEmpty) {
        return _StateScrollView(
          icon: Icons.error_outline,
          iconColor: Theme.of(context).colorScheme.error,
          title: 'Gagal memuat draft lokal',
          message: draftProvider.errorMessage!,
          action: FilledButton.tonalIcon(
            onPressed: _onRefresh,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba Lagi'),
          ),
        );
      }
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 120),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Memuat draft lokal...'),
              ],
            ),
          ),
        ],
      );
    }

    if (draftProvider.errorMessage != null && drafts.isEmpty) {
      return _StateScrollView(
        icon: Icons.error_outline,
        iconColor: Theme.of(context).colorScheme.error,
        title: 'Gagal memuat draft lokal',
        message: draftProvider.errorMessage!,
        action: FilledButton.tonalIcon(
          onPressed: _onRefresh,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba Lagi'),
        ),
      );
    }

    if (drafts.isEmpty) {
      return const _StateScrollView(
        icon: Icons.drafts_outlined,
        title: 'Belum ada draft lokal',
        message:
            'Draft laporan yang Anda simpan saat offline akan tampil di sini dan hanya terlihat oleh akun ini.',
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: drafts.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final draft = drafts[index];
        final isPhotoAvailable = _checkPhotoExists(draft.localPhotoPath);
        final isSubmittingThis = draftProvider.isSubmittingDraft(draft.localId);
        final disableActions =
            draftProvider.isSubmitting || draftProvider.isSaving;

        return _DraftCard(
          draft: draft,
          isPhotoAvailable: isPhotoAvailable,
          isSubmitting: isSubmittingThis,
          disableActions: disableActions,
          onSend: () => _handleSubmitDraft(draft),
          onEdit: () => _handleEditDraft(draft),
          onDelete: () => _handleDeleteDraft(draft),
        );
      },
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.draft,
    required this.isPhotoAvailable,
    required this.isSubmitting,
    required this.disableActions,
    required this.onSend,
    required this.onEdit,
    required this.onDelete,
  });

  final LocalDraft draft;
  final bool isPhotoAvailable;
  final bool isSubmitting;
  final bool disableActions;
  final VoidCallback onSend;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DraftThumbnail(
                  localPhotoPath: draft.localPhotoPath,
                  isPhotoAvailable: isPhotoAvailable,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        draft.title.trim().isEmpty
                            ? '(Tanpa Judul)'
                            : draft.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        draft.category,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              draft.locationText,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_outlined,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'Disimpan ${_formatDateTime(draft.savedAt)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (!isPhotoAvailable) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Foto lokal tidak ditemukan. Pilih ulang melalui Edit sebelum mengirim.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: disableActions ? null : onSend,
                    icon: isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send_outlined, size: 18),
                    label: Text(isSubmitting ? 'Mengirim...' : 'Kirim'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: disableActions ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Hapus draft',
                  onPressed: disableActions ? null : onDelete,
                  icon: Icon(
                    Icons.delete_outline,
                    color: disableActions
                        ? colorScheme.onSurface.withValues(alpha: 0.38)
                        : colorScheme.error,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DraftThumbnail extends StatelessWidget {
  const _DraftThumbnail({
    required this.localPhotoPath,
    required this.isPhotoAvailable,
  });

  final String localPhotoPath;
  final bool isPhotoAvailable;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final trimmedPath = localPhotoPath.trim();

    Widget fallback(String label, IconData icon) {
      return ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: colorScheme.onSurfaceVariant,
                  size: 24,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 10,
                      ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 84,
        height: 84,
        child: (!isPhotoAvailable || trimmedPath.isEmpty)
            ? fallback('Foto hilang', Icons.broken_image_outlined)
            : Image.file(
                File(trimmedPath),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    fallback('Foto gagal dimuat', Icons.broken_image_outlined),
              ),
      ),
    );
  }
}

class _StateScrollView extends StatelessWidget {
  const _StateScrollView({
    required this.icon,
    this.iconColor,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final Color? iconColor;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 64),
      children: [
        Icon(
          icon,
          size: 56,
          color: iconColor ?? colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        if (action != null) ...[
          const SizedBox(height: 20),
          Center(child: action!),
        ],
      ],
    );
  }
}

String _formatDateTime(DateTime dateTime) {
  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final local = dateTime.toLocal();
  final monthLabel = months[local.month - 1];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} $monthLabel ${local.year}, $hour:$minute';
}
