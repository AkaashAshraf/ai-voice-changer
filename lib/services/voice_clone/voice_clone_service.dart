/// Creates a remote voice clone from a recorded sample.
///
/// This is a separate concern from [TtsService]: it runs once, when a
/// voice profile is created, rather than once per generation. Selected
/// in `providers/voice_profile_providers.dart` based on
/// `EnvConfig.useCloudTts`.
abstract class VoiceCloneService {
  /// Uploads the audio at [sampleFilePath] and creates a named voice
  /// clone. Returns the provider's own reference id for the created
  /// voice (to store on the [VoiceProfileModel] and use later for
  /// generation), or null if this implementation doesn't need one.
  ///
  /// [transcript] is an optional exact transcription of what's spoken in
  /// the sample — providers that support it (Fish Audio) use this to
  /// sharpen pronunciation in the resulting clone. Safe to omit.
  Future<String?> createVoiceClone({
    required String name,
    required String sampleFilePath,
    String? transcript,
  });
}
