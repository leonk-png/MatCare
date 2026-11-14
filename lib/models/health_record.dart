class HealthRecord {
  const HealthRecord({
    required this.id,
    required this.title,
    required this.category,
    required this.fileName,
    required this.mimeType,
    required this.fileSize,
    required this.uploadedAt,
    this.pregnancyProfileId,
  });

  final String id;
  final String title;
  final String category;
  final String fileName;
  final String mimeType;
  final int fileSize;
  final DateTime uploadedAt;
  final String? pregnancyProfileId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'record_type': category,
    'original_filename': fileName,
    'mime_type': mimeType,
    'file_size': fileSize,
    'uploaded_at': uploadedAt.toIso8601String(),
    'pregnancy_profile_id': pregnancyProfileId,
  };

  factory HealthRecord.fromJson(Map<String, dynamic> json) => HealthRecord(
    id: json['id'] as String,
    title: json['title'] as String,
    category: json['record_type'] as String,
    fileName: json['original_filename'] as String? ?? 'Medical document',
    mimeType: json['mime_type'] as String? ?? 'application/octet-stream',
    fileSize: (json['file_size'] as num?)?.toInt() ?? 0,
    uploadedAt: DateTime.parse(json['uploaded_at'] as String),
    pregnancyProfileId: json['pregnancy_profile_id'] as String?,
  );
}
