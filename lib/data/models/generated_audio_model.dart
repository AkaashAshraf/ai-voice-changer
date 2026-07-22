/// One piece of generated speech: the text that produced it, which voice
/// profile was used, and where the resulting audio file lives.
class GeneratedAudioModel {
  const GeneratedAudioModel({
    required this.id,
    required this.userId,
    required this.voiceProfileId,
    required this.text,
    required this.filePath,
    required this.createdAt,
    this.durationMs,
  });

  final String id;
  final String userId;
  final String voiceProfileId;
  final String text;
  final String filePath;
  final int? durationMs;
  final DateTime createdAt;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'voice_profile_id': voiceProfileId,
      'text': text,
      'file_path': filePath,
      'duration_ms': durationMs,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory GeneratedAudioModel.fromMap(Map<String, Object?> map) {
    return GeneratedAudioModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      voiceProfileId: map['voice_profile_id']! as String,
      text: map['text']! as String,
      filePath: map['file_path']! as String,
      durationMs: map['duration_ms'] as int?,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }
}
