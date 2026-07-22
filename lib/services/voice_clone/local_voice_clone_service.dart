import 'voice_clone_service.dart';

/// MVP default: no real cloning happens, so there's no remote reference
/// id to track. Profiles created with this service use the on-device
/// [LocalTtsService] for generation instead of a cloned voice.
class LocalVoiceCloneService implements VoiceCloneService {
  @override
  Future<String?> createVoiceClone({
    required String name,
    required String sampleFilePath,
    String? transcript,
  }) async {
    return null;
  }
}
