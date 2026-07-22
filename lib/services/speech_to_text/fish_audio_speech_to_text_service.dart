import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/env_config.dart';
import 'speech_to_text_service.dart';

/// Transcribes audio via Fish Audio's `/v1/asr` endpoint (currently a
/// beta endpoint — multipart/form-data only, per their docs).
///
/// Accepts WAV directly (the format `AudioRecordingService` records to),
/// so no transcoding step is needed here either.
class FishAudioSpeechToTextService implements SpeechToTextService {
  final http.Client _client = http.Client();

  @override
  Future<String> transcribe({
    required String audioFilePath,
    String? language,
  }) async {
    if (!EnvConfig.hasVoiceCloneApiKey) {
      throw StateError(
        'No VOICE_CLONE_API_KEY set in .env — sign up at fish.audio, '
        'create an API key, and add it before using voice notes with '
        'TTS_PROVIDER=cloud.',
      );
    }

    final uri = Uri.parse('${EnvConfig.voiceCloneApiBaseUrl}/v1/asr');
    final request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer ${EnvConfig.voiceCloneApiKey}'
      // We only want the transcript text, not per-segment timestamps —
      // skipping them is also faster on short clips per Fish Audio's docs.
      ..fields['ignore_timestamps'] = 'true'
      ..files.add(await http.MultipartFile.fromPath('audio', audioFilePath));

    final trimmedLanguage = language?.trim();
    if (trimmedLanguage != null && trimmedLanguage.isNotEmpty) {
      request.fields['language'] = trimmedLanguage;
    }

    final streamedResponse = await _client.send(request);
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode != 200) {
      throw StateError(
        'Fish Audio transcription failed '
        '(${response.statusCode}): ${response.body}',
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final text = decoded['text'] as String?;
    if (text == null || text.trim().isEmpty) {
      throw StateError(
        'Transcription came back empty — try a clearer or longer '
        'recording.',
      );
    }
    return text.trim();
  }
}
