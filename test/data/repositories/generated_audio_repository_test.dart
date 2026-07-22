import 'package:ai_voice_generator/data/models/user_model.dart';
import 'package:ai_voice_generator/data/models/voice_profile_model.dart';
import 'package:ai_voice_generator/data/repositories/generated_audio_repository.dart';
import 'package:ai_voice_generator/data/repositories/user_repository.dart';
import 'package:ai_voice_generator/data/repositories/voice_profile_repository.dart';
import 'package:ai_voice_generator/data/repositories/voice_sample_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_database_helper.dart';

void main() {
  setUpAll(initSqfliteFfiOnce);

  late UserRepository userRepository;
  late VoiceSampleRepository sampleRepository;
  late VoiceProfileRepository profileRepository;
  late GeneratedAudioRepository audioRepository;

  setUp(() {
    final dbHelper = createTestDatabaseHelper();
    userRepository = UserRepository(dbHelper: dbHelper);
    sampleRepository = VoiceSampleRepository(dbHelper: dbHelper);
    profileRepository = VoiceProfileRepository(dbHelper: dbHelper);
    audioRepository = GeneratedAudioRepository(dbHelper: dbHelper);
  });

  Future<({UserModel user, VoiceProfileModel profile})> seedUserAndProfile() async {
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
    return (user: user, profile: profile);
  }

  test('createGeneratedAudio is retrievable in history', () async {
    final seed = await seedUserAndProfile();

    final audio = await audioRepository.createGeneratedAudio(
      userId: seed.user.id,
      voiceProfileId: seed.profile.id,
      text: 'Hello world',
      filePath: '/tmp/generated.wav',
      durationMs: 1500,
    );

    final history = await audioRepository.getHistoryForUser(seed.user.id);

    expect(history, hasLength(1));
    expect(history.first.id, audio.id);
    expect(history.first.text, 'Hello world');
    expect(history.first.durationMs, 1500);
  });

  test('deleteGeneratedAudio removes it from history', () async {
    final seed = await seedUserAndProfile();
    final audio = await audioRepository.createGeneratedAudio(
      userId: seed.user.id,
      voiceProfileId: seed.profile.id,
      text: 'Hello world',
      filePath: '/tmp/generated.wav',
    );

    await audioRepository.deleteGeneratedAudio(audio.id);

    expect(await audioRepository.getHistoryForUser(seed.user.id), isEmpty);
  });

  test('getHistoryForUser orders newest first', () async {
    final seed = await seedUserAndProfile();
    final first = await audioRepository.createGeneratedAudio(
      userId: seed.user.id,
      voiceProfileId: seed.profile.id,
      text: 'First',
      filePath: '/tmp/first.wav',
    );
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final second = await audioRepository.createGeneratedAudio(
      userId: seed.user.id,
      voiceProfileId: seed.profile.id,
      text: 'Second',
      filePath: '/tmp/second.wav',
    );

    final history = await audioRepository.getHistoryForUser(seed.user.id);

    expect(history.map((a) => a.id), [second.id, first.id]);
  });
}
