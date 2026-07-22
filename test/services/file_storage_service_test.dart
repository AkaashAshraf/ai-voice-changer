import 'dart:io';

import 'package:ai_voice_generator/services/file_storage_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory tempRoot;
  late FileStorageService storage;

  setUp(() async {
    tempRoot =
        await Directory.systemTemp.createTemp('ai_voice_generator_test_');
    storage = FileStorageService(
      documentsDirBuilder: () async => tempRoot,
      tempDirBuilder: () async => tempRoot,
    );
  });

  tearDown(() async {
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('samplesDirectory creates the folder on first use', () async {
    final dir = await storage.samplesDirectory();

    expect(await dir.exists(), isTrue);
    expect(dir.path, contains('voice_samples'));
  });

  test('newSamplePath returns unique paths inside samplesDirectory', () async {
    final path1 = await storage.newSamplePath(userId: 'u1');
    final path2 = await storage.newSamplePath(userId: 'u1');

    expect(path1, isNot(equals(path2)));
    expect(path1, contains('voice_samples'));
    expect(path1, endsWith('.m4a'));
  });

  test('newGeneratedAudioPath honors a custom extension', () async {
    final path = await storage.newGeneratedAudioPath(
      userId: 'u1',
      extension: 'caf',
    );

    expect(path, endsWith('.caf'));
    expect(path, contains('generated_audio'));
  });

  test('moveFile copies content then deletes the source', () async {
    final source = File('${tempRoot.path}/source.txt');
    await source.writeAsString('hello');
    final destPath = '${tempRoot.path}/dest.txt';

    await storage.moveFile(source.path, destPath);

    expect(await source.exists(), isFalse);
    final dest = File(destPath);
    expect(await dest.exists(), isTrue);
    expect(await dest.readAsString(), 'hello');
  });

  test('moveFile is a no-op if the source does not exist', () async {
    final destPath = '${tempRoot.path}/dest2.txt';

    await storage.moveFile('${tempRoot.path}/missing.txt', destPath);

    expect(await File(destPath).exists(), isFalse);
  });

  test('deleteFile removes an existing file and no-ops otherwise', () async {
    final file = File('${tempRoot.path}/to_delete.txt');
    await file.writeAsString('bye');

    await storage.deleteFile(file.path);
    expect(await file.exists(), isFalse);

    // Second call on an already-missing file must not throw.
    await storage.deleteFile(file.path);
  });
}
