import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_constants.dart';
import '../models/report_model.dart';
import '../models/user_profile.dart';
import '../providers/report_provider.dart';
import 'report_form_screen.dart';

/// Halaman detail laporan kerusakan fasilitas kampus beserta aksi berbasis role.
///
/// - `pelapor`: dapat mengedit atau menghapus hanya laporannya sendiri saat status `Menunggu`.
/// - `petugas`: dapat mengubah status (`Menunggu`/`Diproses`/`Selesai`) dengan catatan wajib.
class ReportDetailScreen extends StatefulWidget {
  const ReportDetailScreen({
    super.key,
    required this.user,
    required this.report,
  });

  final UserProfile user;
  final ReportModel report;

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final GlobalKey<FormState> _followUpFormKey = GlobalKey<FormState>();
  late final TextEditingController _adminNoteController;
  late String _selectedStatus;
  bool _isDeleting = false;
  bool _isSavingFollowUp = false;

  @override
  void initState() {
    super.initState();
    _selectedStatus = AppConstants.statuses.contains(widget.report.status)
        ? widget.report.status
        : AppConstants.statusMenunggu;
    _adminNoteController = TextEditingController(
      text: widget.report.adminNote ?? '',
    );
  }

  @override
  void dispose() {
    _adminNoteController.dispose();
    super.dispose();
  }

  Future<void> _handleEdit(ReportModel currentReport) async {
    if (_isDeleting || _isSavingFollowUp) return;

    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ReportFormScreen(
          user: widget.user,
          initialReport: currentReport,
        ),
      ),
    );
  }

  Future<void> _handleDelete(ReportModel currentReport) async {
    if (_isDeleting || _isSavingFollowUp) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Laporan?'),
        content: const Text(
          'Laporan yang sudah dihapus tidak dapat dikembalikan.',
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

    final reportProvider = context.read<ReportProvider>();
    setState(() {
      _isDeleting = true;
    });

    final success = await reportProvider.deleteReport(currentReport.id);
    if (!mounted) return;

    setState(() {
      _isDeleting = false;
    });

    if (success) {
      _showSnackBar('Laporan berhasil dihapus.');
      Navigator.of(context).pop(true);
      return;
    }

    _showSnackBar(
      reportProvider.errorMessage ?? 'Gagal menghapus laporan.',
      isError: true,
    );
  }

  Future<void> _handleSaveFollowUp(ReportModel currentReport) async {
    if (_isSavingFollowUp || _isDeleting) return;
    if (!(_followUpFormKey.currentState?.validate() ?? false)) return;

    final reportProvider = context.read<ReportProvider>();
    setState(() {
      _isSavingFollowUp = true;
    });

    final success = await reportProvider.updateReportStatusByPetugas(
      reportId: currentReport.id,
      status: _selectedStatus,
      adminNote: _adminNoteController.text.trim(),
    );

    if (!mounted) return;
    setState(() {
      _isSavingFollowUp = false;
    });

    if (success) {
      _showSnackBar('Tindak lanjut laporan berhasil disimpan.');
      return;
    }

    _showSnackBar(
      reportProvider.errorMessage ?? 'Gagal menyimpan tindak lanjut laporan.',
      isError: true,
    );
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
    final reportProvider = context.watch<ReportProvider>();
    final currentReport =
        reportProvider.findById(widget.report.id) ?? widget.report;

    final canEditOrDelete = widget.user.isPelapor &&
        currentReport.userId == widget.user.id &&
        currentReport.status == AppConstants.statusMenunggu;
    final isPetugas = widget.user.isPetugas;
    final isBusy = _isDeleting || _isSavingFollowUp || reportProvider.isSubmitting;

    final reporterLabel = (currentReport.reporterName == null ||
            currentReport.reporterName!.trim().isEmpty)
        ? 'Pelapor'
        : currentReport.reporterName!.trim();

    final hasAdminNote = currentReport.adminNote != null &&
        currentReport.adminNote!.trim().isNotEmpty;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Laporan'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailPhoto(photoUrl: currentReport.photoUrl),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _StatusBadge(status: currentReport.status),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      currentReport.category,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                currentReport.title,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 16,
                runSpacing: 6,
                children: [
                  _MetaRow(
                    icon: Icons.person_outline,
                    text: reporterLabel,
                  ),
                  _MetaRow(
                    icon: Icons.schedule_outlined,
                    text: _formatDateTime(currentReport.createdAt),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoCard(
                title: 'Deskripsi Kerusakan',
                icon: Icons.description_outlined,
                child: Text(
                  currentReport.description,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 12),
              _InfoCard(
                title: 'Lokasi & Koordinat',
                icon: Icons.location_on_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      currentReport.locationText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _CoordinatesRow(
                      latitude: currentReport.latitude,
                      longitude: currentReport.longitude,
                    ),
                  ],
                ),
              ),
              if (hasAdminNote) ...[
                const SizedBox(height: 12),
                _InfoCard(
                  title: 'Catatan Tindak Lanjut Petugas',
                  icon: Icons.assignment_turned_in_outlined,
                  backgroundColor: colorScheme.secondaryContainer.withValues(
                    alpha: 0.45,
                  ),
                  child: Text(
                    currentReport.adminNote!.trim(),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
              if (canEditOrDelete) ...[
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed:
                            isBusy ? null : () => _handleEdit(currentReport),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit Laporan'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colorScheme.error,
                          side: BorderSide(color: colorScheme.error),
                        ),
                        onPressed:
                            isBusy ? null : () => _handleDelete(currentReport),
                        icon: _isDeleting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_outline),
                        label: const Text('Hapus Laporan'),
                      ),
                    ),
                  ],
                ),
              ],
              if (isPetugas) ...[
                const SizedBox(height: 20),
                _FollowUpPanel(
                  formKey: _followUpFormKey,
                  selectedStatus: _selectedStatus,
                  noteController: _adminNoteController,
                  enabled: !isBusy,
                  isSaving: _isSavingFollowUp,
                  onStatusChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _selectedStatus = value;
                    });
                  },
                  onSubmit: () => _handleSaveFollowUp(currentReport),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailPhoto extends StatelessWidget {
  const _DetailPhoto({required this.photoUrl});

  final String photoUrl;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final trimmedUrl = photoUrl.trim();

    Widget fallback(IconData icon, String label) {
      return ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 44,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 240,
        width: double.infinity,
        child: trimmedUrl.isEmpty
            ? fallback(
                Icons.image_not_supported_outlined,
                'Foto laporan tidak tersedia',
              )
            : Image.network(
                trimmedUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return ColoredBox(
                    color: colorScheme.surfaceContainerHighest,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => fallback(
                  Icons.broken_image_outlined,
                  'Foto laporan gagal dimuat',
                ),
              ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (Color bgColor, Color fgColor) = switch (status) {
      AppConstants.statusDiproses => (
          const Color(0xFFE3F2FD),
          const Color(0xFF0D47A1),
        ),
      AppConstants.statusSelesai => (
          const Color(0xFFE8F5E9),
          const Color(0xFF1B5E20),
        ),
      _ => (
          const Color(0xFFFFF3E0),
          const Color(0xFFE65100),
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fgColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.text,
  });

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          text,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.icon,
    required this.child,
    this.backgroundColor,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor ?? colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: colorScheme.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _CoordinatesRow extends StatelessWidget {
  const _CoordinatesRow({
    required this.latitude,
    required this.longitude,
  });

  final double? latitude;
  final double? longitude;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final hasCoords = latitude != null && longitude != null;

    return Row(
      children: [
        Icon(
          hasCoords ? Icons.gps_fixed : Icons.location_off_outlined,
          size: 16,
          color: hasCoords
              ? Colors.green.shade700
              : colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            hasCoords
                ? 'Lat: ${latitude!.toStringAsFixed(6)}, Lng: ${longitude!.toStringAsFixed(6)}'
                : 'Koordinat GPS tidak tersedia.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }
}

class _FollowUpPanel extends StatelessWidget {
  const _FollowUpPanel({
    required this.formKey,
    required this.selectedStatus,
    required this.noteController,
    required this.enabled,
    required this.isSaving,
    required this.onStatusChanged,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final String selectedStatus;
  final TextEditingController noteController;
  final bool enabled;
  final bool isSaving;
  final ValueChanged<String?> onStatusChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colorScheme.primary.withValues(alpha: 0.4)),
      ),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.admin_panel_settings_outlined,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Panel Tindak Lanjut Petugas',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: selectedStatus,
              decoration: const InputDecoration(
                labelText: 'Status Penanganan',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: AppConstants.statuses
                  .map(
                    (status) => DropdownMenuItem<String>(
                      value: status,
                      child: Text(status),
                    ),
                  )
                  .toList(),
              onChanged: enabled ? onStatusChanged : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: noteController,
              enabled: enabled,
              minLines: 3,
              maxLines: 5,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                labelText: 'Catatan Tindak Lanjut *',
                hintText:
                    'Tuliskan tindakan yang diambil atau rencana perbaikan...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Catatan tindak lanjut wajib diisi.';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: enabled ? onSubmit : null,
              icon: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: const Text('Simpan Tindak Lanjut'),
            ),
          ],
        ),
      ),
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
