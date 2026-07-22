import 'package:ai_voice_generator/data/repositories/user_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_database_helper.dart';

void main() {
  setUpAll(initSqfliteFfiOnce);

  late UserRepository repository;

  setUp(() {
    repository = UserRepository(dbHelper: createTestDatabaseHelper());
  });

  test('createUser then getUserById returns the same user', () async {
    final created = await repository.createUser('Akaash');
    final fetched = await repository.getUserById(created.id);

    expect(fetched, isNotNull);
    expect(fetched!.name, 'Akaash');
    expect(fetched.id, created.id);
  });

  test('getAllUsers orders newest first', () async {
    final first = await repository.createUser('First');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    final second = await repository.createUser('Second');

    final all = await repository.getAllUsers();

    expect(all.map((u) => u.id), [second.id, first.id]);
  });

  test('renameUser updates the name', () async {
    final user = await repository.createUser('Old name');
    await repository.renameUser(user.id, 'New name');

    final fetched = await repository.getUserById(user.id);

    expect(fetched!.name, 'New name');
  });

  test('deleteUser removes the user', () async {
    final user = await repository.createUser('Temp');
    await repository.deleteUser(user.id);

    expect(await repository.getUserById(user.id), isNull);
  });

  test('getUserById returns null for an unknown id', () async {
    expect(await repository.getUserById('does-not-exist'), isNull);
  });
}
