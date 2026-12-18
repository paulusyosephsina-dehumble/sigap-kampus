import '../core/app_constants.dart';

/// Model data laporan kerusakan fasilitas kampus sesuai tabel `reports`.
class ReportModel {
  const ReportModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.photoUrl,
    this.status = AppConstants.statusMenunggu,
    this.adminNote,
    required this.createdAt,
    this.reporterName,
  });

  final String id;
  final String userId;
  final String title;
  final String description;
  final String category;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final String photoUrl;
  final String status;
  final String? adminNote;
  final DateTime createdAt;
  final String? reporterName;

  /// Membuat [ReportModel] dari respons JSON tabel `reports` (termasuk join `profiles`).
  factory ReportModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'] as String?;

    return ReportModel(
      id: (json['id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      locationText: (json['location_text'] as String?) ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      photoUrl: (json['photo_url'] as String?) ?? '',
      status: (rawStatus == null || rawStatus.trim().isEmpty)
          ? AppConstants.statusMenunggu
          : rawStatus,
      adminNote: json['admin_note'] as String?,
      createdAt: _parseDateTime(json['created_at']),
      reporterName: _extractReporterName(json),
    );
  }

  /// Mengonversi [ReportModel] menjadi map JSON sesuai kolom tabel `reports`.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'category': category,
      'location_text': locationText,
      'latitude': latitude,
      'longitude': longitude,
      'photo_url': photoUrl,
      'status': status,
      'admin_note': adminNote,
      'created_at': createdAt.toIso8601String(),
      if (reporterName != null) 'reporter_name': reporterName,
    };
  }

  /// Membuat salinan [ReportModel] dengan beberapa field yang diperbarui.
  ReportModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? description,
    String? category,
    String? locationText,
    double? latitude,
    bool clearLatitude = false,
    double? longitude,
    bool clearLongitude = false,
    String? photoUrl,
    String? status,
    String? adminNote,
    bool clearAdminNote = false,
    DateTime? createdAt,
    String? reporterName,
    bool clearReporterName = false,
  }) {
    return ReportModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      locationText: locationText ?? this.locationText,
      latitude: clearLatitude ? null : (latitude ?? this.latitude),
      longitude: clearLongitude ? null : (longitude ?? this.longitude),
      photoUrl: photoUrl ?? this.photoUrl,
      status: status ?? this.status,
      adminNote: clearAdminNote ? null : (adminNote ?? this.adminNote),
      createdAt: createdAt ?? this.createdAt,
      reporterName:
          clearReporterName ? null : (reporterName ?? this.reporterName),
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    }
    return DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  }

  static String? _extractReporterName(Map<String, dynamic> json) {
    final directName = json['reporter_name'] as String?;
    if (directName != null) return directName;

    final profileData = json['profiles'];
    if (profileData is Map) {
      return profileData['full_name'] as String?;
    }
    return null;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReportModel &&
        other.id == id &&
        other.userId == userId &&
        other.title == title &&
        other.description == description &&
        other.category == category &&
        other.locationText == locationText &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.photoUrl == photoUrl &&
        other.status == status &&
        other.adminNote == adminNote &&
        other.createdAt == createdAt &&
        other.reporterName == reporterName;
  }

  @override
  int get hashCode => Object.hash(
    id,
    userId,
    title,
    description,
    category,
    locationText,
    latitude,
    longitude,
    photoUrl,
    status,
    adminNote,
    createdAt,
    reporterName,
  );
}
