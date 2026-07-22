import 'speech_to_text_service.dart';

/// Used in local mode: transcription needs a cloud ASR call, and there's
/// no on-device equivalent in this app, so the "voice note" flow is
/// disabled at the UI layer whenever `TTS_PROVIDER` isn't `cloud`. This
/// implementation only exists so `speechToTextServiceProvider` always
/// resolves to *something* — it should never actually be invoked.
class UnavailableSpeechToTextService implements SpeechToTextService {
  @override
  Future<String> transcribe({
    required String audioFilePath,
    String? language,
  }) {
    throw StateError(
      'Voice note transcription needs TTS_PROVIDER=cloud and a Fish Audio '
      'API key — see the README for setup.',
    );
  }
}
