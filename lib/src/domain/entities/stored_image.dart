class StoredImage {
  final String key;
  final String path;
  final String extension;
  final String? mimeType;
  final int byteSize;
  final DateTime createdAt;
  final DateTime lastAccessedAt;
  final DateTime? expiredAt;
  final Map<String, dynamic>? extraMetadata;

  const StoredImage({
    required this.key,
    required this.path,
    required this.extension,
    this.mimeType,
    required this.byteSize,
    required this.createdAt,
    required this.lastAccessedAt,
    this.expiredAt,
    this.extraMetadata,
  });

  bool get isExpired =>
      expiredAt != null && DateTime.now().isAfter(expiredAt!);

  StoredImage copyWith({
    String? key,
    String? path,
    String? extension,
    String? mimeType,
    int? byteSize,
    DateTime? createdAt,
    DateTime? lastAccessedAt,
    DateTime? expiredAt,
    Map<String, dynamic>? extraMetadata,
    bool clearExpiredAt = false,
  }) {
    return StoredImage(
      key: key ?? this.key,
      path: path ?? this.path,
      extension: extension ?? this.extension,
      mimeType: mimeType ?? this.mimeType,
      byteSize: byteSize ?? this.byteSize,
      createdAt: createdAt ?? this.createdAt,
      lastAccessedAt: lastAccessedAt ?? this.lastAccessedAt,
      expiredAt: clearExpiredAt ? null : expiredAt ?? this.expiredAt,
      extraMetadata: extraMetadata ?? this.extraMetadata,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'path': path,
      'extension': extension,
      'mimeType': mimeType,
      'byteSize': byteSize,
      'createdAt': createdAt.toIso8601String(),
      'lastAccessedAt': lastAccessedAt.toIso8601String(),
      'expiredAt': expiredAt?.toIso8601String(),
      'extraMetadata': extraMetadata,
    };
  }

  factory StoredImage.fromJson(Map<String, dynamic> json) {
    final rawMetadata = json['extraMetadata'];

    return StoredImage(
      key: json['key'] as String,
      path: json['path'] as String,
      extension: json['extension'] as String,
      mimeType: json['mimeType'] as String?,
      byteSize: json['byteSize'] as int,
      createdAt: DateTime.parse(json['createdAt'] as String),
      lastAccessedAt: DateTime.parse(json['lastAccessedAt'] as String),
      expiredAt: json['expiredAt'] != null
          ? DateTime.parse(json['expiredAt'] as String)
          : null,
      extraMetadata: rawMetadata is Map<String, dynamic>
          ? rawMetadata
          : rawMetadata is Map
              ? Map<String, dynamic>.from(rawMetadata)
              : null,
    );
  }
}

