import 'package:ai_voice_generator/data/models/generated_audio_model.dart';
import 'package:ai_voice_generator/data/models/user_model.dart';
import 'package:ai_voice_generator/data/models/voice_profile_model.dart';
import 'package:ai_voice_generator/data/models/voice_sample_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserModel', () {
    test('round-trips through toMap/fromMap', () {
      final user = UserModel(
        id: 'u1',
        name: 'Akaash',
        createdAt: DateTime(2026, 1, 1, 12),
      );
      final restored = UserModel.fromMap(user.toMap());

      expect(restored.id, user.id);
      expect(restored.name, user.name);
      expect(restored.createdAt, user.createdAt);
    });

    test('copyWith only changes the given field', () {
      final user = UserModel(id: 'u1', name: 'Old', createdAt: DateTime(2026));
      final renamed = user.copyWith(name: 'New');

      expect(renamed.name, 'New');
      expect(renamed.id, user.id);
      expect(renamed.createdAt, user.createdAt);
    });
  });

  group('VoiceSampleModel', () {
    test('round-trips through toMap/fromMap, including a null duration', () {
      final sample = VoiceSampleModel(
        id: 's1',
        userId: 'u1',
        filePath: '/tmp/a.m4a',
        createdAt: DateTime(2026, 2, 2),
      );
      final restored = VoiceSampleModel.fromMap(sample.toMap());

      expect(restored.durationMs, isNull);
      expect(restored.filePath, sample.filePath);
      expect(restored.userId, sample.userId);
    });
  });

  group('VoiceProfileModel', () {
    test('round-trips the status enum correctly', () {
      final profile = VoiceProfileModel(
        id: 'p1',
        userId: 'u1',
        voiceSampleId: 's1',
        name: 'My voice',
        status: VoiceProfileStatus.processing,
        createdAt: DateTime(2026, 3, 3),
      );
      final restored = VoiceProfileModel.fromMap(profile.toMap());

      expect(restored.status, VoiceProfileStatus.processing);
      expect(restored.provider, 'local_stub');
    });

    test('VoiceProfileStatus.fromValue falls back to ready for unknown '
        'strings', () {
      expect(VoiceProfileStatus.fromValue('bogus'), VoiceProfileStatus.ready);
    });

    test('copyWith updates status without touching other fields', () {
      final profile = VoiceProfileModel(
        id: 'p1',
        userId: 'u1',
        voiceSampleId: 's1',
        name: 'My voice',
        createdAt: DateTime(2026),
      );
      final updated = profile.copyWith(status: VoiceProfileStatus.failed);

      expect(updated.status, VoiceProfileStatus.failed);
      expect(updated.name, profile.name);
    });
  });

  group('GeneratedAudioModel', () {
    test('round-trips through toMap/fromMap', () {
      final audio = GeneratedAudioModel(
        id: 'a1',
        userId: 'u1',
        voiceProfileId: 'p1',
        text: 'Hello there',
        filePath: '/tmp/out.wav',
        durationMs: 2500,
        createdAt: DateTime(2026, 4, 4),
      );
      final restored = GeneratedAudioModel.fromMap(audio.toMap());

      expect(restored.text, audio.text);
      expect(restored.durationMs, 2500);
      expect(restored.voiceProfileId, audio.voiceProfileId);
    });
  });
}
