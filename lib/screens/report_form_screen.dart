import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/app_constants.dart';
import '../models/local_draft.dart';
import '../models/report_model.dart';
import '../models/user_profile.dart';
import '../providers/draft_provider.dart';
import '../providers/report_provider.dart';

/// Koordinat GPS opsional hasil pembacaan lokasi perangkat.
class ReportCoordinates {
  const ReportCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}

/// Callback pemilih foto dari Kamera atau Galeri yang mengembalikan path lokal.
typedef ReportImagePicker = Future<String?> Function(ImageSource source);

/// Callback pengambil koordinat GPS (`null` jika izin ditolak, GPS mati, atau timeout).
typedef ReportLocationFetcher = Future<ReportCoordinates?> Function();

enum _FormAction { submitOnline, saveDraft }

/// Screen Buat / Edit Laporan kerusakan fasilitas kampus (khusus `pelapor`).
class ReportFormScreen extends StatefulWidget {
  const ReportFormScreen({
    super.key,
    required this.user,
    this.initialReport,
    this.initialDraft,
    this.imagePicker,
    this.locationFetcher,
    this.autoFetchGps = true,
  }) : assert(
          initialReport == null || initialDraft == null,
          'Gunakan salah satu: initialReport atau initialDraft.',
        );

  final UserProfile user;
  final ReportModel? initialReport;
  final LocalDraft? initialDraft;
  final ReportImagePicker? imagePicker;
  final ReportLocationFetcher? locationFetcher;
  final bool autoFetchGps;

  @override
  State<ReportFormScreen> createState() => _ReportFormScreenState();
}

class _ReportFormScreenState extends State<ReportFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String? _selectedCategory;
  String? _localPhotoPath;
  String? _existingPhotoUrl;
  String? _photoError;

  double? _latitude;
  double? _longitude;
  bool _isFetchingGps = false;
  bool _gpsAttempted = false;
  _FormAction? _activeAction;

  bool get _isEditingOnline => widget.initialReport != null;
  bool get _isEditingDraft => widget.initialDraft != null;
  bool get _isBusy => _activeAction != null;

  bool get _hasPhoto =>
      (_localPhotoPath != null && _localPhotoPath!.trim().isNotEmpty) ||
      (_existingPhotoUrl != null && _existingPhotoUrl!.trim().isNotEmpty);

  @override
  void initState() {
    super.initState();

    final report = widget.initialReport;
    final draft = widget.initialDraft;

    if (report != null) {
      _titleController.text = report.title;
      _locationController.text = report.locationText;
      _descriptionController.text = report.description;
      _selectedCategory = AppConstants.categories.contains(report.category)
          ? report.category
          : null;
      _existingPhotoUrl =
          report.photoUrl.trim().isEmpty ? null : report.photoUrl.trim();
      _latitude = report.latitude;
      _longitude = report.longitude;
      _gpsAttempted = true;
    } else if (draft != null) {
      _titleController.text = draft.title;
      _locationController.text = draft.locationText;
      _descriptionController.text = draft.description;
      _selectedCategory = AppConstants.categories.contains(draft.category)
          ? draft.category
          : null;
      _localPhotoPath = draft.localPhotoPath.trim().isEmpty
          ? null
          : draft.localPhotoPath.trim();
      _latitude = draft.latitude;
      _longitude = draft.longitude;
      _gpsAttempted = true;
    } else if (widget.autoFetchGps) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _fetchGps();
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (_isBusy) return;

    final picker = widget.imagePicker ?? _defaultPickImage;
    try {
      final path = await picker(source);
      if (!mounted || path == null || path.trim().isEmpty) return;
      setState(() {
        _localPhotoPath = path.trim();
        _photoError = null;
      });
    } catch (_) {
      if (!mounted) return;
      _showSnackBar(
        'Gagal mengambil foto. Periksa izin kamera atau galeri perangkat.',
        isError: true,
      );
    }
  }

  Future<void> _fetchGps() async {
    if (_isFetchingGps || _isBusy) return;

    setState(() {
      _isFetchingGps = true;
      _gpsAttempted = true;
    });

    final fetcher = widget.locationFetcher ?? _defaultFetchLocation;
    ReportCoordinates? coords;
    try {
      coords = await fetcher();
    } catch (_) {
      coords = null;
    }

    if (!mounted) return;
    setState(() {
      _latitude = coords?.latitude;
      _longitude = coords?.longitude;
      _isFetchingGps = false;
    });
  }

  bool _validateForm({required bool allowExistingRemotePhoto}) {
    final isFieldsValid = _formKey.currentState?.validate() ?? false;
    final hasValidPhoto = allowExistingRemotePhoto
        ? _hasPhoto
        : (_localPhotoPath != null && _localPhotoPath!.trim().isNotEmpty);

    setState(() {
      _photoError = hasValidPhoto ? null : 'Foto kerusakan wajib dipilih.';
    });

    return isFieldsValid && hasValidPhoto;
  }

  Future<void> _handleSubmitOnline() async {
    if (_isBusy) return;
    if (!_validateForm(allowExistingRemotePhoto: _isEditingOnline)) return;

    final reportProvider = context.read<ReportProvider>();
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    final category = _selectedCategory!;
    final locationText = _locationController.text.trim();

    setState(() {
      _activeAction = _FormAction.submitOnline;
    });

    bool success;
    if (_isEditingOnline) {
      success = await reportProvider.updateReportByPelapor(
        reportId: widget.initialReport!.id,
        userId: widget.user.id,
        title: title,
        description: description,
        category: category,
        locationText: locationText,
        latitude: _latitude,
        longitude: _longitude,
        photoFilePath: _localPhotoPath,
        photoUrl: _localPhotoPath == null ? _existingPhotoUrl : null,
      );
    } else {
      success = await reportProvider.createReport(
        userId: widget.user.id,
        title: title,
        description: description,
        category: category,
        locationText: locationText,
        latitude: _latitude,
        longitude: _longitude,
        photoFilePath: _localPhotoPath,
      );
    }

    if (!mounted) return;

    if (success && _isEditingDraft) {
      final draftProvider = _findDraftProvider();
      if (draftProvider != null) {
        await draftProvider.deleteDraft(
          widget.initialDraft!.localId,
          userId: widget.user.id,
        );
      }
      if (!mounted) return;
    }

    setState(() {
      _activeAction = null;
    });

    if (success) {
      _showSnackBar(
        _isEditingOnline
            ? 'Perubahan laporan berhasil disimpan.'
            : 'Laporan berhasil dikirim.',
      );
      Navigator.of(context).pop(true);
      return;
    }

    final errorMessage = reportProvider.errorMessage ??
        'Gagal mengirim laporan. Periksa koneksi internet Anda.';
    _showSnackBar(
      errorMessage,
      isError: true,
      action: _isEditingOnline
          ? null
          : SnackBarAction(
              label: 'Simpan Draft',
              onPressed: _handleSaveDraft,
            ),
    );
  }

  Future<void> _handleSaveDraft() async {
    if (_isBusy || _isEditingOnline) return;
    if (!_validateForm(allowExistingRemotePhoto: false)) return;

    final draftProvider = _findDraftProvider();
    if (draftProvider == null) {
      _showSnackBar(
        'Penyimpanan draft lokal belum tersedia.',
        isError: true,
      );
      return;
    }

    setState(() {
      _activeAction = _FormAction.saveDraft;
    });

    final saved = await draftProvider.saveDraft(
      localId: widget.initialDraft?.localId,
      userId: widget.user.id,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _selectedCategory!,
      locationText: _locationController.text.trim(),
      latitude: _latitude,
      longitude: _longitude,
      localPhotoPath: _localPhotoPath!,
    );

    if (!mounted) return;
    setState(() {
      _activeAction = null;
    });

    if (saved != null) {
      _showSnackBar('Draft laporan disimpan secara lokal.');
      Navigator.of(context).pop(true);
      return;
    }

    _showSnackBar(
      draftProvider.errorMessage ?? 'Gagal menyimpan draft lokal.',
      isError: true,
    );
  }

  DraftProvider? _findDraftProvider() {
    try {
      return context.read<DraftProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _showSnackBar(
    String message, {
    bool isError = false,
    SnackBarAction? action,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colorScheme.error : null,
          action: action,
        ),
      );
  }

  static Future<String?> _defaultPickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 75,
      maxWidth: 1280,
    );
    return picked?.path;
  }

  static Future<ReportCoordinates?> _defaultFetchLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return ReportCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final appBarTitle = switch ((_isEditingOnline, _isEditingDraft)) {
      (true, _) => 'Edit Laporan',
      (_, true) => 'Edit Draft Lokal',
      _ => 'Buat Laporan',
    };

    return Scaffold(
      appBar: AppBar(title: Text(appBarTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PhotoPickerSection(
                  localPhotoPath: _localPhotoPath,
                  existingPhotoUrl: _existingPhotoUrl,
                  errorText: _photoError,
                  enabled: !_isBusy,
                  onPickCamera: () => _pickPhoto(ImageSource.camera),
                  onPickGallery: () => _pickPhoto(ImageSource.gallery),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _titleController,
                  enabled: !_isBusy,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Judul Laporan',
                    hintText: 'Contoh: AC Ruang Lab 2 Tidak Dingin',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.title),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Judul laporan wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Kerusakan',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: AppConstants.categories
                      .map(
                        (category) => DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: _isBusy
                      ? null
                      : (value) => setState(() => _selectedCategory = value),
                  validator: (value) {
                    if (value == null ||
                        !AppConstants.categories.contains(value)) {
                      return 'Kategori kerusakan wajib dipilih.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _locationController,
                  enabled: !_isBusy,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Lokasi Gedung / Ruangan',
                    hintText: 'Contoh: Gedung B Lantai 2, Ruang B204',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Lokasi gedung/ruangan wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                _GpsStatusCard(
                  latitude: _latitude,
                  longitude: _longitude,
                  isLoading: _isFetchingGps,
                  hasAttempted: _gpsAttempted,
                  enabled: !_isBusy,
                  onFetchGps: _fetchGps,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !_isBusy,
                  minLines: 3,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Kerusakan',
                    hintText: 'Jelaskan kondisi kerusakan secara rinci...',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Deskripsi kerusakan wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _isBusy ? null : _handleSubmitOnline,
                  icon: _activeAction == _FormAction.submitOnline
                      ? const _ButtonSpinner()
                      : Icon(_isEditingOnline ? Icons.save_outlined : Icons.send),
                  label: Text(
                    _isEditingOnline ? 'Simpan Perubahan' : 'Kirim Laporan',
                  ),
                ),
                if (!_isEditingOnline) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _isBusy ? null : _handleSaveDraft,
                    icon: _activeAction == _FormAction.saveDraft
                        ? const _ButtonSpinner()
                        : const Icon(Icons.drafts_outlined),
                    label: const Text('Simpan ke Draft Lokal'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoPickerSection extends StatelessWidget {
  const _PhotoPickerSection({
    required this.localPhotoPath,
    required this.existingPhotoUrl,
    required this.errorText,
    required this.enabled,
    required this.onPickCamera,
    required this.onPickGallery,
  });

  final String? localPhotoPath;
  final String? existingPhotoUrl;
  final String? errorText;
  final bool enabled;
  final VoidCallback onPickCamera;
  final VoidCallback onPickGallery;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasError = errorText != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Foto Kerusakan *',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 190,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: hasError ? colorScheme.error : colorScheme.outlineVariant,
            ),
          ),
          child: _buildPreview(context),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            errorText!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: enabled ? onPickCamera : null,
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Kamera'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: enabled ? onPickGallery : null,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galeri'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPreview(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final localPath = localPhotoPath?.trim() ?? '';
    final remoteUrl = existingPhotoUrl?.trim() ?? '';

    if (localPath.isNotEmpty) {
      return Image.file(
        File(localPath),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.image_outlined,
                  size: 40,
                  color: colorScheme.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  'Foto lokal dipilih',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  localPath,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (remoteUrl.isNotEmpty) {
      return Image.network(
        remoteUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.broken_image_outlined,
                size: 40,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                'Foto laporan gagal dimuat',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.add_a_photo_outlined,
            size: 44,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            'Ambil foto dari Kamera atau pilih dari Galeri',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _GpsStatusCard extends StatelessWidget {
  const _GpsStatusCard({
    required this.latitude,
    required this.longitude,
    required this.isLoading,
    required this.hasAttempted,
    required this.enabled,
    required this.onFetchGps,
  });

  final double? latitude;
  final double? longitude;
  final bool isLoading;
  final bool hasAttempted;
  final bool enabled;
  final VoidCallback onFetchGps;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasCoords = latitude != null && longitude != null;

    final String statusText;
    final IconData iconData;
    final Color iconColor;

    if (isLoading) {
      statusText = 'Mengambil koordinat GPS...';
      iconData = Icons.gps_not_fixed;
      iconColor = colorScheme.primary;
    } else if (hasCoords) {
      statusText =
          'Lat: ${latitude!.toStringAsFixed(6)}, Lng: ${longitude!.toStringAsFixed(6)}';
      iconData = Icons.gps_fixed;
      iconColor = Colors.green.shade700;
    } else if (hasAttempted) {
      statusText = 'GPS tidak tersedia — gunakan teks lokasi gedung.';
      iconData = Icons.location_off_outlined;
      iconColor = colorScheme.onSurfaceVariant;
    } else {
      statusText = 'Koordinat GPS opsional (otomatis/manual).';
      iconData = Icons.gps_not_fixed;
      iconColor = colorScheme.onSurfaceVariant;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          if (isLoading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            Icon(iconData, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Koordinat GPS (Opsional)',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  statusText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: enabled && !isLoading ? onFetchGps : null,
            child: Text(hasCoords ? 'Perbarui' : 'Ambil GPS'),
          ),
        ],
      ),
    );
  }
}

class _ButtonSpinner extends StatelessWidget {
  const _ButtonSpinner();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 16,
      height: 16,
      child: CircularProgressIndicator(strokeWidth: 2),
    );
  }
}
