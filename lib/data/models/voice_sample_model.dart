/// A raw recorded/uploaded voice sample belonging to a user, before it's
/// turned into a named voice profile.
class VoiceSampleModel {
  const VoiceSampleModel({
    required this.id,
    required this.userId,
    required this.filePath,
    required this.createdAt,
    this.durationMs,
  });

  final String id;
  final String userId;
  final String filePath;
  final int? durationMs;
  final DateTime createdAt;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'file_path': filePath,
      'duration_ms': durationMs,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory VoiceSampleModel.fromMap(Map<String, Object?> map) {
    return VoiceSampleModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      filePath: map['file_path']! as String,
      durationMs: map['duration_ms'] as int?,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }
}
