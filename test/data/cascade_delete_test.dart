import 'package:ai_voice_generator/data/repositories/generated_audio_repository.dart';
import 'package:ai_voice_generator/data/repositories/user_repository.dart';
import 'package:ai_voice_generator/data/repositories/voice_profile_repository.dart';
import 'package:ai_voice_generator/data/repositories/voice_sample_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_database_helper.dart';

/// Verifies the `ON DELETE CASCADE` foreign keys declared in
/// `DatabaseHelper` actually take effect — this depends on
/// `PRAGMA foreign_keys = ON` being set in `onConfigure`, which is easy to
/// silently lose track of if the schema changes later.
void main() {
  setUpAll(initSqfliteFfiOnce);

  test(
    'deleting a user cascades to samples, profiles, and generated audio',
    () async {
      final dbHelper = createTestDatabaseHelper();
      final userRepository = UserRepository(dbHelper: dbHelper);
      final sampleRepository = VoiceSampleRepository(dbHelper: dbHelper);
      final profileRepository = VoiceProfileRepository(dbHelper: dbHelper);
      final audioRepository = GeneratedAudioRepository(dbHelper: dbHelper);

      final user = await userRepository.createUser('Akaash');
      final sample = await sampleRepository.createSample(
        userId: user.id,
        filePath: '/tmp/sample.m4a',
      );
      final profile = await profileRepository.createProfile(
        userId: user.id,
        voiceSampleId: sample.id,
        name: 'My voice',
      );
      await audioRepository.createGeneratedAudio(
        userId: user.id,
        voiceProfileId: profile.id,
        text: 'Hello',
        filePath: '/tmp/out.wav',
      );

      await userRepository.deleteUser(user.id);

      expect(await sampleRepository.getSamplesForUser(user.id), isEmpty);
      expect(await profileRepository.getProfilesForUser(user.id), isEmpty);
      expect(await audioRepository.getHistoryForUser(user.id), isEmpty);
    },
  );
}
