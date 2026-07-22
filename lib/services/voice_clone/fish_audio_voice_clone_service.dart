import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/env_config.dart';
import 'voice_clone_service.dart';

/// Creates a voice clone via Fish Audio's `/model` endpoint.
///
/// The sample audio must be WAV/MP3/FLAC — `AudioRecordingService`
/// records straight to WAV specifically so this never needs a
/// transcoding step. See https://docs.fish.audio for API details.
class FishAudioVoiceCloneService implements VoiceCloneService {
  final http.Client _client = http.Client();

  @override
  Future<String?> createVoiceClone({
    required String name,
    required String sampleFilePath,
    String? transcript,
  }) async {
    if (!EnvConfig.hasVoiceCloneApiKey) {
      throw StateError(
        'No VOICE_CLONE_API_KEY set in .env — sign up at fish.audio, '
        'create an API key, and add it before recording with '
        'TTS_PROVIDER=cloud.',
      );
    }

    final uri = Uri.parse('${EnvConfig.voiceCloneApiBaseUrl}/model');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer ${EnvConfig.voiceCloneApiKey}'
      ..fields['type'] = 'tts'
      ..fields['title'] = name
      ..fields['train_mode'] = 'fast'
      // Keep clones private to the account that created them — the
      // Fish Audio API defaults new models to public otherwise.
      ..fields['visibility'] = 'private'
      // Explicit even though it's the API default: denoises/normalizes
      // the sample before training, which matters a lot for a phone-mic
      // recording rather than a studio one.
      ..fields['enhance_audio_quality'] = 'true'
      ..files.add(await http.MultipartFile.fromPath('voices', sampleFilePath));

    // An exact transcript of the sample sharpens pronunciation in the
    // resulting clone (per Fish Audio's docs). Omitting it still works —
    // Fish Audio falls back to its own ASR — but it's worth passing when
    // the user provides one.
    final trimmedTranscript = transcript?.trim();
    if (trimmedTranscript != null && trimmedTranscript.isNotEmpty) {
      request.fields['texts'] = trimmedTranscript;
    }

    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 201) {
      throw StateError(
        'Fish Audio voice clone creation failed '
        '(${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    return decoded['_id'] as String?;
  }
}
