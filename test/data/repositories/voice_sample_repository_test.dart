import 'package:ai_voice_generator/data/repositories/user_repository.dart';
import 'package:ai_voice_generator/data/repositories/voice_sample_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_database_helper.dart';

void main() {
  setUpAll(initSqfliteFfiOnce);

  late UserRepository userRepository;
  late VoiceSampleRepository sampleRepository;

  setUp(() {
    final dbHelper = createTestDatabaseHelper();
    userRepository = UserRepository(dbHelper: dbHelper);
    sampleRepository = VoiceSampleRepository(dbHelper: dbHelper);
  });

  test('createSample links to its user and is retrievable', () async {
    final user = await userRepository.createUser('Akaash');
    final sample = await sampleRepository.createSample(
      userId: user.id,
      filePath: '/tmp/sample.m4a',
      durationMs: 4200,
    );

    final samples = await sampleRepository.getSamplesForUser(user.id);
    expect(samples, hasLength(1));
    expect(samples.first.id, sample.id);
    expect(samples.first.durationMs, 4200);

    final fetched = await sampleRepository.getSampleById(sample.id);
    expect(fetched, isNotNull);
  });

  test('getSamplesForUser only returns that user\'s samples', () async {
    final userA = await userRepository.createUser('A');
    final userB = await userRepository.createUser('B');
    await sampleRepository.createSample(
      userId: userA.id,
      filePath: '/tmp/a.m4a',
    );
    await sampleRepository.createSample(
      userId: userB.id,
      filePath: '/tmp/b.m4a',
    );

    final samplesForA = await sampleRepository.getSamplesForUser(userA.id);

    expect(samplesForA, hasLength(1));
    expect(samplesForA.first.filePath, '/tmp/a.m4a');
  });

  test('deleteSample removes the row', () async {
    final user = await userRepository.createUser('Akaash');
    final sample = await sampleRepository.createSample(
      userId: user.id,
      filePath: '/tmp/sample.m4a',
    );

    await sampleRepository.deleteSample(sample.id);

    expect(await sampleRepository.getSampleById(sample.id), isNull);
  });
}
