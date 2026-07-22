import '../../data/models/voice_profile_model.dart';

/// Converts text into a speech audio file "in" a given voice profile.
///
/// This is the one seam meant to be replaced: [LocalTtsService] is an
/// on-device stand-in for the MVP. A real voice-cloning integration later
/// becomes a second implementation of this interface (e.g.
/// `CloudVoiceCloneTtsService`) selected in `providers/tts_providers.dart`
/// based on `EnvConfig.useCloudTts` — nothing in the UI or database layer
/// needs to change.
abstract class TtsService {
  /// File extension (no dot) this implementation writes, so callers can
  /// ask [FileStorageService] for a correctly-named output path.
  String get outputFileExtension;

  /// Synthesizes [text] and writes it to [outputPath]. [voiceProfile] is
  /// accepted so implementations that support real per-user voices have
  /// what they need to select one; the local stub ignores it beyond
  /// logging/metadata.
  ///
  /// Returns the audio duration in milliseconds if the implementation can
  /// determine it, otherwise null.
  Future<int?> synthesizeToFile({
    required String text,
    required VoiceProfileModel voiceProfile,
    required String outputPath,
  });
}
