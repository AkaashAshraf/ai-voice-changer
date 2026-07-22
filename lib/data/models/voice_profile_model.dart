/// Lifecycle state of a voice profile. [ready] is immediate for the local
/// stub; a real cloning API (e.g. Fish Audio) can also land in
/// [processing] (upload/clone still in flight) or [failed] (the clone
/// call errored) without any schema change.
enum VoiceProfileStatus {
  ready,
  processing,
  failed;

  static VoiceProfileStatus fromValue(String value) {
    return VoiceProfileStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => VoiceProfileStatus.ready,
    );
  }
}

/// A named voice profile built from one voice sample. [provider] records
/// which engine "owns" this profile — `local_stub`, or `fishaudio` once a
/// real clone has been created. [providerReferenceId] is that provider's
/// own id for the cloned voice (e.g. Fish Audio's model `_id`), used when
/// generating speech; it's null for `local_stub` profiles.
class VoiceProfileModel {
  const VoiceProfileModel({
    required this.id,
    required this.userId,
    required this.voiceSampleId,
    required this.name,
    required this.createdAt,
    this.provider = 'local_stub',
    this.providerReferenceId,
    this.status = VoiceProfileStatus.ready,
  });

  final String id;
  final String userId;
  final String voiceSampleId;
  final String name;
  final String provider;
  final String? providerReferenceId;
  final VoiceProfileStatus status;
  final DateTime createdAt;

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'voice_sample_id': voiceSampleId,
      'name': name,
      'provider': provider,
      'provider_reference_id': providerReferenceId,
      'status': status.name,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory VoiceProfileModel.fromMap(Map<String, Object?> map) {
    return VoiceProfileModel(
      id: map['id']! as String,
      userId: map['user_id']! as String,
      voiceSampleId: map['voice_sample_id']! as String,
      name: map['name']! as String,
      provider: map['provider']! as String,
      providerReferenceId: map['provider_reference_id'] as String?,
      status: VoiceProfileStatus.fromValue(map['status']! as String),
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }

  VoiceProfileModel copyWith({
    String? name,
    String? provider,
    String? providerReferenceId,
    VoiceProfileStatus? status,
  }) {
    return VoiceProfileModel(
      id: id,
      userId: userId,
      voiceSampleId: voiceSampleId,
      name: name ?? this.name,
      provider: provider ?? this.provider,
      providerReferenceId: providerReferenceId ?? this.providerReferenceId,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
