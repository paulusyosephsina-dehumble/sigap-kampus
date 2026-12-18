import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_constants.dart';
import '../models/report_model.dart';
import '../models/user_profile.dart';
import '../providers/report_provider.dart';

/// Halaman Beranda yang menampilkan seluruh laporan kampus, pencarian, dan filter status.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.user,
    this.onCreateReport,
    this.onReportTap,
  });

  final UserProfile user;
  final VoidCallback? onCreateReport;
  final ValueChanged<ReportModel>? onReportTap;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final reportProvider = context.read<ReportProvider>();
      if (!reportProvider.hasLoaded &&
          !reportProvider.isLoading &&
          reportProvider.errorMessage == null) {
        reportProvider.fetchReports();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await context.read<ReportProvider>().fetchReports();
  }

  void _onResetFilters() {
    _searchController.clear();
    context.read<ReportProvider>().clearFilters();
  }

  void _handleCreateReport() {
    if (widget.onCreateReport != null) {
      widget.onCreateReport!();
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Form Buat Laporan akan tersedia pada tahap berikutnya.'),
        ),
      );
  }

  void _handleReportTap(ReportModel report) {
    if (widget.onReportTap != null) {
      widget.onReportTap!(report);
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Detail laporan "${report.title}" akan segera tersedia.'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final reportProvider = context.watch<ReportProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SIGAP Kampus'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Chip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(
                widget.user.isPetugas
                    ? Icons.admin_panel_settings_outlined
                    : Icons.person_outline,
                size: 16,
              ),
              label: Text(widget.user.isPetugas ? 'Petugas' : 'Pelapor'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: reportProvider.setSearchQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari judul atau lokasi gedung...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: reportProvider.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          reportProvider.setSearchQuery('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
                filled: true,
                fillColor: colorScheme.surfaceContainerLowest,
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: AppConstants.statusFilters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final status = AppConstants.statusFilters[index];
                final isSelected = reportProvider.selectedStatus == status;
                return ChoiceChip(
                  label: Text(status),
                  selected: isSelected,
                  onSelected: (_) => reportProvider.setStatusFilter(status),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              child: _buildBodyContent(reportProvider),
            ),
          ),
        ],
      ),
      floatingActionButton: widget.user.isPelapor
          ? FloatingActionButton.extended(
              onPressed: _handleCreateReport,
              icon: const Icon(Icons.add),
              label: const Text('Buat Laporan'),
            )
          : null,
    );
  }

  Widget _buildBodyContent(ReportProvider reportProvider) {
    if (reportProvider.isLoading && reportProvider.isAllReportsEmpty) {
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
                Text('Memuat daftar laporan...'),
              ],
            ),
          ),
        ],
      );
    }

    if (reportProvider.errorMessage != null &&
        reportProvider.isAllReportsEmpty) {
      return _StateScrollView(
        icon: Icons.cloud_off_outlined,
        iconColor: Theme.of(context).colorScheme.error,
        title: 'Gagal memuat laporan',
        message: reportProvider.errorMessage!,
        action: FilledButton.tonalIcon(
          onPressed: reportProvider.fetchReports,
          icon: const Icon(Icons.refresh),
          label: const Text('Coba Lagi'),
        ),
      );
    }

    if (reportProvider.isAllReportsEmpty) {
      return _StateScrollView(
        icon: Icons.assignment_outlined,
        title: 'Belum ada laporan',
        message: widget.user.isPelapor
            ? 'Tekan "Buat Laporan" untuk melaporkan kerusakan fasilitas kampus.'
            : 'Laporan kerusakan fasilitas kampus yang masuk akan tampil di sini.',
      );
    }

    final reports = reportProvider.filteredReports;
    if (reports.isEmpty) {
      return _StateScrollView(
        icon: Icons.search_off_outlined,
        title: 'Laporan tidak ditemukan',
        message: 'Tidak ada laporan yang sesuai dengan pencarian atau filter.',
        action: OutlinedButton.icon(
          onPressed: _onResetFilters,
          icon: const Icon(Icons.filter_alt_off_outlined),
          label: const Text('Reset Filter'),
        ),
      );
    }

    final hasRefreshError = reportProvider.errorMessage != null;
    final headerCount = hasRefreshError ? 1 : 0;

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        4,
        16,
        widget.user.isPelapor ? 96 : 24,
      ),
      itemCount: reports.length + headerCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (hasRefreshError && index == 0) {
          return _InlineErrorBanner(
            message: reportProvider.errorMessage!,
            onRetry: reportProvider.fetchReports,
          );
        }

        final report = reports[index - headerCount];
        return _ReportCard(
          report: report,
          onTap: () => _handleReportTap(report),
        );
      },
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

class _InlineErrorBanner extends StatelessWidget {
  const _InlineErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline,
            size: 20,
            color: colorScheme.onErrorContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                  ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Ulangi'),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.report,
    required this.onTap,
  });

  final ReportModel report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final reporterLabel =
        (report.reporterName == null || report.reporterName!.trim().isEmpty)
            ? 'Pelapor'
            : report.reporterName!.trim();

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ReportThumbnail(photoUrl: report.photoUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            report.title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _StatusBadge(status: report.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      report.category,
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
                            report.locationText,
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
                        Expanded(
                          child: Text(
                            reporterLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDateTime(report.createdAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportThumbnail extends StatelessWidget {
  const _ReportThumbnail({required this.photoUrl});

  final String photoUrl;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final trimmedUrl = photoUrl.trim();

    Widget fallback(IconData icon) {
      return ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Center(
          child: Icon(
            icon,
            color: colorScheme.onSurfaceVariant,
            size: 28,
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 84,
        height: 84,
        child: trimmedUrl.isEmpty
            ? fallback(Icons.image_not_supported_outlined)
            : Image.network(
                trimmedUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return ColoredBox(
                    color: colorScheme.surfaceContainerHighest,
                    child: const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  );
                },
                errorBuilder: (_, _, _) =>
                    fallback(Icons.broken_image_outlined),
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
