/// Transcribes recorded audio to text, so a voice note can be re-spoken
/// in a cloned voice via the existing text-to-speech pipeline (record →
/// transcribe → generate, instead of typing text by hand).
abstract class SpeechToTextService {
  /// Returns the transcript of the audio at [audioFilePath]. [language]
  /// is an optional ISO code (e.g. `en`) to pin recognition — omit to
  /// auto-detect.
  Future<String> transcribe({
    required String audioFilePath,
    String? language,
  });
}
