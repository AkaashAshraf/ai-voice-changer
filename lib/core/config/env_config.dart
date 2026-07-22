import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Typed access to values loaded from `.env`.
///
/// This is the one place that reads environment configuration. Nothing
/// outside this file (or the `services/tts` and voice-clone services)
/// should call `dotenv` directly — that keeps swapping cloud providers
/// to a single, well-contained change.
///
/// Call [EnvConfig.load] once in `main()` before running the app.
class EnvConfig {
  EnvConfig._();

  static const String _defaultCloudBaseUrl = 'https://api.fish.audio';

  static Future<void> load() => dotenv.load(fileName: '.env');

  /// "local" (default, on-device TTS) or "cloud" (Fish Audio).
  static String get ttsProvider =>
      dotenv.maybeGet('TTS_PROVIDER')?.trim().isNotEmpty == true
          ? dotenv.get('TTS_PROVIDER').trim()
          : 'local';

  static bool get useCloudTts => ttsProvider.toLowerCase() == 'cloud';

  /// Defaults to Fish Audio's API if unset, since that's the only cloud
  /// provider wired up today — override only if pointing at a different
  /// provider or a self-hosted equivalent.
  static String get voiceCloneApiBaseUrl {
    final configured = dotenv.maybeGet('VOICE_CLONE_API_BASE_URL')?.trim();
    return (configured != null && configured.isNotEmpty)
        ? configured
        : _defaultCloudBaseUrl;
  }

  static String get voiceCloneApiKey =>
      dotenv.maybeGet('VOICE_CLONE_API_KEY') ?? '';

  static bool get hasVoiceCloneApiKey => voiceCloneApiKey.trim().isNotEmpty;
}
