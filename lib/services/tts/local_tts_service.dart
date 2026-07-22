import 'dart:io';

import 'package:flutter_tts/flutter_tts.dart';

import '../../data/models/voice_profile_model.dart';
import 'tts_service.dart';

/// MVP text-to-speech: uses the device's built-in TTS engine as a
/// stand-in for real voice cloning. It does **not** actually speak in the
/// user's recorded voice yet — [voiceProfile] is accepted and threaded
/// through so a real cloning backend can slot in later without changing
/// callers. See [TtsService] for the swap plan.
class LocalTtsService implements TtsService {
  LocalTtsService() {
    _ready = _configure();
  }

  final FlutterTts _flutterTts = FlutterTts();
  late final Future<void> _ready;

  Future<void> _configure() async {
    // Makes synthesizeToFile's Future resolve only after the file is
    // fully written, instead of returning immediately.
    await _flutterTts.awaitSynthCompletion(true);
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setPitch(1.0);
    await _flutterTts.setVolume(1.0);
  }

  @override
  String get outputFileExtension => Platform.isIOS ? 'caf' : 'wav';

  @override
  Future<int?> synthesizeToFile({
    required String text,
    required VoiceProfileModel voiceProfile,
    required String outputPath,
  }) async {
    await _ready;

    final result = await _flutterTts.synthesizeToFile(text, outputPath, true);

    final file = File(outputPath);
    if (!await file.exists()) {
      throw StateError(
        'Text-to-speech did not produce an audio file (result: $result). '
        'This usually means no TTS voice is installed on the device — '
        'check Settings > Accessibility > Text-to-speech.',
      );
    }

    // flutter_tts doesn't report duration directly; if an exact duration
    // is ever needed, probe the file with just_audio after the fact.
    return null;
  }
}
