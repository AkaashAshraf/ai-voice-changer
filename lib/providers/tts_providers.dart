import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/env_config.dart';
import '../data/models/generated_audio_model.dart';
import '../data/models/voice_profile_model.dart';
import '../data/repositories/generated_audio_repository.dart';
import '../services/tts/cloud_voice_clone_tts_service.dart';
import '../services/tts/local_tts_service.dart';
import '../services/tts/tts_service.dart';
import 'recording_providers.dart' show fileStorageServiceProvider;

/// Selects the TTS backend based on `TTS_PROVIDER` in `.env`: `local` uses
/// the on-device stub, `cloud` uses Fish Audio via [CloudVoiceCloneTtsService].
final ttsServiceProvider = Provider<TtsService>((ref) {
  if (EnvConfig.useCloudTts) {
    return CloudVoiceCloneTtsService();
  }
  return LocalTtsService();
});

final generatedAudioRepositoryProvider =
    Provider<GeneratedAudioRepository>((ref) {
  return GeneratedAudioRepository();
});

final generatedAudioForUserProvider =
    FutureProvider.family<List<GeneratedAudioModel>, String>((ref, userId) {
  return ref
      .read(generatedAudioRepositoryProvider)
      .getHistoryForUser(userId);
});

/// Mutating actions for the history screen — deletes both the DB row and
/// the audio file, then refreshes the list.
class GeneratedAudioActions {
  GeneratedAudioActions(this._ref);

  final Ref _ref;

  Future<void> delete(GeneratedAudioModel audio) async {
    await _ref.read(fileStorageServiceProvider).deleteFile(audio.filePath);
    await _ref
        .read(generatedAudioRepositoryProvider)
        .deleteGeneratedAudio(audio.id);
    _ref.invalidate(generatedAudioForUserProvider(audio.userId));
  }
}

final generatedAudioActionsProvider = Provider<GeneratedAudioActions>((ref) {
  return GeneratedAudioActions(ref);
});

enum GenerationPhase { idle, generating, error }

class GenerationState {
  const GenerationState({
    this.phase = GenerationPhase.idle,
    this.errorMessage,
  });

  final GenerationPhase phase;
  final String? errorMessage;
}

/// Drives the "enter text, pick a profile, generate" flow on
/// [TextInputScreen].
class TextToSpeechController extends Notifier<GenerationState> {
  @override
  GenerationState build() => const GenerationState();

  Future<GeneratedAudioModel?> generate({
    required String userId,
    required VoiceProfileModel voiceProfile,
    required String text,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return null;

    state = const GenerationState(phase: GenerationPhase.generating);
    try {
      final tts = ref.read(ttsServiceProvider);
      final storage = ref.read(fileStorageServiceProvider);
      final outputPath = await storage.newGeneratedAudioPath(
        userId: userId,
        extension: tts.outputFileExtension,
      );

      final durationMs = await tts.synthesizeToFile(
        text: trimmed,
        voiceProfile: voiceProfile,
        outputPath: outputPath,
      );

      final audio = await ref
          .read(generatedAudioRepositoryProvider)
          .createGeneratedAudio(
            userId: userId,
            voiceProfileId: voiceProfile.id,
            text: trimmed,
            filePath: outputPath,
            durationMs: durationMs,
          );

      ref.invalidate(generatedAudioForUserProvider(userId));
      state = const GenerationState();
      return audio;
    } catch (e) {
      state = GenerationState(
        phase: GenerationPhase.error,
        errorMessage: e.toString(),
      );
      return null;
    }
  }
}

final textToSpeechControllerProvider =
    NotifierProvider<TextToSpeechController, GenerationState>(
  TextToSpeechController.new,
);
