import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../core/constants/app_constants.dart';

/// Owns all filesystem paths for audio files. Every other layer asks this
/// service for a path rather than joining strings itself, so the on-disk
/// layout can change in one place.
///
/// [documentsDirBuilder]/[tempDirBuilder] are injectable so tests can point
/// this at a plain temp directory instead of going through path_provider's
/// platform channels — see `test/services/file_storage_service_test.dart`.
class FileStorageService {
  FileStorageService({
    Future<Directory> Function()? documentsDirBuilder,
    Future<Directory> Function()? tempDirBuilder,
  })  : _documentsDirBuilder =
            documentsDirBuilder ?? getApplicationDocumentsDirectory,
        _tempDirBuilder = tempDirBuilder ?? getTemporaryDirectory;

  final Future<Directory> Function() _documentsDirBuilder;
  final Future<Directory> Function() _tempDirBuilder;

  Future<Directory> _ensureDirectory(String name) async {
    final documentsDir = await _documentsDirBuilder();
    final dir = Directory(p.join(documentsDir.path, name));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> samplesDirectory() =>
      _ensureDirectory(StorageConstants.samplesDir);

  Future<Directory> generatedDirectory() =>
      _ensureDirectory(StorageConstants.generatedDir);

  /// A scratch path in the OS temp directory for an in-progress recording
  /// that hasn't been confirmed/saved yet.
  ///
  /// WAV (not the more compact AAC/m4a) so samples are directly usable as
  /// voice-clone reference audio — cloud providers like Fish Audio only
  /// accept WAV/MP3/FLAC uploads, and we'd rather not add an audio
  /// transcoding dependency just for this.
  Future<String> temporaryRecordingPath({String extension = 'wav'}) async {
    final tempDir = await _tempDirBuilder();
    final fileName = 'recording_${DateTime.now().millisecondsSinceEpoch}'
        '.$extension';
    return p.join(tempDir.path, fileName);
  }

  Future<String> newSamplePath({
    required String userId,
    String extension = 'wav',
  }) async {
    final dir = await samplesDirectory();
    final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}'
        '.$extension';
    return p.join(dir.path, fileName);
  }

  Future<String> newGeneratedAudioPath({
    required String userId,
    String extension = 'wav',
  }) async {
    final dir = await generatedDirectory();
    final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}'
        '.$extension';
    return p.join(dir.path, fileName);
  }

  /// Copies then removes the source — safer than a bare rename across
  /// platforms/filesystems (e.g. temp dir on a different volume).
  Future<void> moveFile(String fromPath, String toPath) async {
    final source = File(fromPath);
    if (!await source.exists()) return;
    await source.copy(toPath);
    await source.delete();
  }

  Future<void> deleteFile(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}
