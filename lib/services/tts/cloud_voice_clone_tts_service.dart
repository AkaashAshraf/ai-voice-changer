import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/config/env_config.dart';
import '../../data/models/voice_profile_model.dart';
import 'tts_service.dart';

/// Generates speech in a cloned voice via Fish Audio's `/v1/tts` endpoint,
/// using the model id stored on [VoiceProfileModel.providerReferenceId]
/// (created earlier by [FishAudioVoiceCloneService]).
///
/// Uses the free `s2.1-pro-free` model — see
/// https://docs.fish.audio/developer-guide/models-pricing/pricing-and-rate-limits.
class CloudVoiceCloneTtsService implements TtsService {
  final http.Client _client = http.Client();

  @override
  String get outputFileExtension => 'mp3';

  @override
  Future<int?> synthesizeToFile({
    required String text,
    required VoiceProfileModel voiceProfile,
    required String outputPath,
  }) async {
    if (!EnvConfig.hasVoiceCloneApiKey) {
      throw StateError('No VOICE_CLONE_API_KEY set in .env.');
    }

    final referenceId = voiceProfile.providerReferenceId;
    if (referenceId == null) {
      throw StateError(
        'Voice profile "${voiceProfile.name}" has no cloud voice clone '
        '(it was likely created before TTS_PROVIDER=cloud was set, or '
        'cloning failed). Record a new sample to create a cloud profile.',
      );
    }

    final uri = Uri.parse('${EnvConfig.voiceCloneApiBaseUrl}/v1/tts');
    final response = await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer ${EnvConfig.voiceCloneApiKey}',
        'Content-Type': 'application/json',
        'model': 's2.1-pro-free',
      },
      body: jsonEncode({
        'text': text,
        'reference_id': referenceId,
        'format': 'mp3',
      }),
    );

    if (response.statusCode != 200) {
      throw StateError(
        'Fish Audio speech generation failed '
        '(${response.statusCode}): ${response.body}',
      );
    }

    final file = File(outputPath);
    await file.writeAsBytes(response.bodyBytes);

    // Fish Audio doesn't report duration in this response; just_audio can
    // probe it from the file later if an exact value is ever needed.
    return null;
  }
}
