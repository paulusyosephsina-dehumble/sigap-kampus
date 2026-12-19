/// Model data draft laporan lokal yang disimpan per akun (`user_id`).
class LocalDraft {
  const LocalDraft({
    required this.localId,
    required this.userId,
    required this.title,
    required this.description,
    required this.category,
    required this.locationText,
    this.latitude,
    this.longitude,
    required this.localPhotoPath,
    required this.savedAt,
  });

  final String localId;
  final String userId;
  final String title;
  final String description;
  final String category;
  final String locationText;
  final double? latitude;
  final double? longitude;
  final String localPhotoPath;
  final DateTime savedAt;

  /// Membuat [LocalDraft] dari map JSON yang tersimpan di `shared_preferences`.
  factory LocalDraft.fromJson(Map<String, dynamic> json) {
    return LocalDraft(
      localId: (json['local_id'] as String?) ?? '',
      userId: (json['user_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      locationText: (json['location_text'] as String?) ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      localPhotoPath: (json['local_photo_path'] as String?) ?? '',
      savedAt: _parseDateTime(json['saved_at']),
    );
  }

  /// Mengonversi [LocalDraft] menjadi map JSON untuk penyimpanan lokal.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'local_id': localId,
      'user_id': userId,
      'title': title,
      'description': description,
      'category': category,
      'location_text': locationText,
      'latitude': latitude,
      'longitude': longitude,
      'local_photo_path': localPhotoPath,
      'saved_at': savedAt.toIso8601String(),
    };
  }

  /// Membuat salinan [LocalDraft] dengan beberapa field yang diperbarui.
  LocalDraft copyWith({
    String? localId,
    String? userId,
    String? title,
    String? description,
    String? category,
    String? locationText,
    double? latitude,
    bool clearLatitude = false,
    double? longitude,
    bool clearLongitude = false,
    String? localPhotoPath,
    DateTime? savedAt,
  }) {
    return LocalDraft(
      localId: localId ?? this.localId,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      locationText: locationText ?? this.locationText,
      latitude: clearLatitude ? null : (latitude ?? this.latitude),
      longitude: clearLongitude ? null : (longitude ?? this.longitude),
      localPhotoPath: localPhotoPath ?? this.localPhotoPath,
      savedAt: savedAt ?? this.savedAt,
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

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LocalDraft &&
        other.localId == localId &&
        other.userId == userId &&
        other.title == title &&
        other.description == description &&
        other.category == category &&
        other.locationText == locationText &&
        other.latitude == latitude &&
        other.longitude == longitude &&
        other.localPhotoPath == localPhotoPath &&
        other.savedAt == savedAt;
  }

  @override
  int get hashCode => Object.hash(
    localId,
    userId,
    title,
    description,
    category,
    locationText,
    latitude,
    longitude,
    localPhotoPath,
    savedAt,
  );
}
