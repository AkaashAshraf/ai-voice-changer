import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/env_config.dart';
import '../data/models/voice_profile_model.dart';
import '../data/repositories/voice_profile_repository.dart';
import '../services/voice_clone/fish_audio_voice_clone_service.dart';
import '../services/voice_clone/local_voice_clone_service.dart';
import '../services/voice_clone/voice_clone_service.dart';

final voiceProfileRepositoryProvider = Provider<VoiceProfileRepository>((ref) {
  return VoiceProfileRepository();
});

/// Selects the voice-clone backend, mirroring `ttsServiceProvider`: `local`
/// creates no remote clone (local stub TTS is used instead), `cloud` calls
/// Fish Audio to actually clone the recorded sample.
final voiceCloneServiceProvider = Provider<VoiceCloneService>((ref) {
  if (EnvConfig.useCloudTts) {
    return FishAudioVoiceCloneService();
  }
  return LocalVoiceCloneService();
});

final voiceProfilesForUserProvider =
    FutureProvider.family<List<VoiceProfileModel>, String>((ref, userId) {
  return ref.read(voiceProfileRepositoryProvider).getProfilesForUser(userId);
});

/// Mutating actions on voice profiles. Kept separate from the `FutureProvider`
/// above (which is read-only/cached) so callers have one obvious place for
/// writes, and every write invalidates the list so the UI stays in sync.
class VoiceProfileActions {
  VoiceProfileActions(this._ref);

  final Ref _ref;

  /// Turns a saved sample into a named, usable voice profile. When
  /// `TTS_PROVIDER=cloud`, this also calls out to the cloud provider to
  /// actually clone the voice from [sampleFilePath] — that call can fail
  /// (bad network, missing API key, provider rejects the sample), in
  /// which case the profile is still created so the user doesn't lose
  /// their recording, but flagged `VoiceProfileStatus.failed` so the UI
  /// can surface it instead of silently trying to generate with no
  /// clone attached.
  Future<VoiceProfileModel> createFromSample({
    required String userId,
    required String voiceSampleId,
    required String sampleFilePath,
    required String name,
    String? transcript,
  }) async {
    final useCloud = EnvConfig.useCloudTts;
    String? referenceId;
    var status = VoiceProfileStatus.ready;

    if (useCloud) {
      try {
        referenceId = await _ref.read(voiceCloneServiceProvider).createVoiceClone(
              name: name,
              sampleFilePath: sampleFilePath,
              transcript: transcript,
            );
        status = referenceId != null
            ? VoiceProfileStatus.ready
            : VoiceProfileStatus.failed;
      } catch (_) {
        status = VoiceProfileStatus.failed;
      }
    }

    final profile =
        await _ref.read(voiceProfileRepositoryProvider).createProfile(
              userId: userId,
              voiceSampleId: voiceSampleId,
              name: name,
              provider: useCloud ? 'fishaudio' : 'local_stub',
              providerReferenceId: referenceId,
              status: status,
            );
    _ref.invalidate(voiceProfilesForUserProvider(userId));
    return profile;
  }

  Future<void> deleteProfile({
    required String userId,
    required String profileId,
  }) async {
    await _ref.read(voiceProfileRepositoryProvider).deleteProfile(profileId);
    _ref.invalidate(voiceProfilesForUserProvider(userId));
  }
}

final voiceProfileActionsProvider = Provider<VoiceProfileActions>((ref) {
  return VoiceProfileActions(ref);
});
