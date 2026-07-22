import 'package:ai_voice_generator/data/models/user_model.dart';
import 'package:ai_voice_generator/data/models/voice_profile_model.dart';
import 'package:ai_voice_generator/data/models/voice_sample_model.dart';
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

  setUp(() {
    final dbHelper = createTestDatabaseHelper();
    userRepository = UserRepository(dbHelper: dbHelper);
    sampleRepository = VoiceSampleRepository(dbHelper: dbHelper);
    profileRepository = VoiceProfileRepository(dbHelper: dbHelper);
  });

  Future<({UserModel user, VoiceSampleModel sample})> seedUserAndSample() async {
    final user = await userRepository.createUser('Akaash');
    final sample = await sampleRepository.createSample(
      userId: user.id,
      filePath: '/tmp/sample.m4a',
    );
    return (user: user, sample: sample);
  }

  test('createProfile defaults to local_stub / ready', () async {
    final seed = await seedUserAndSample();

    final profile = await profileRepository.createProfile(
      userId: seed.user.id,
      voiceSampleId: seed.sample.id,
      name: 'My voice',
    );

    expect(profile.provider, 'local_stub');
    expect(profile.status, VoiceProfileStatus.ready);

    final profiles = await profileRepository.getProfilesForUser(seed.user.id);
    expect(profiles, hasLength(1));
    expect(profiles.first.name, 'My voice');
  });

  test('updateStatus persists the new status', () async {
    final seed = await seedUserAndSample();
    final profile = await profileRepository.createProfile(
      userId: seed.user.id,
      voiceSampleId: seed.sample.id,
      name: 'My voice',
    );

    await profileRepository.updateStatus(
      profile.id,
      VoiceProfileStatus.processing,
    );

    final fetched = await profileRepository.getProfileById(profile.id);
    expect(fetched!.status, VoiceProfileStatus.processing);
  });

  test('deleteProfile removes the row', () async {
    final seed = await seedUserAndSample();
    final profile = await profileRepository.createProfile(
      userId: seed.user.id,
      voiceSampleId: seed.sample.id,
      name: 'My voice',
    );

    await profileRepository.deleteProfile(profile.id);

    expect(await profileRepository.getProfileById(profile.id), isNull);
  });
}
