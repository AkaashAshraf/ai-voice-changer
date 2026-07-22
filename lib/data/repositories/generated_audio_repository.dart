import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/id_generator.dart';
import '../local/database_helper.dart';
import '../models/generated_audio_model.dart';

/// CRUD access to generated audio history.
class GeneratedAudioRepository {
  GeneratedAudioRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<GeneratedAudioModel> createGeneratedAudio({
    required String userId,
    required String voiceProfileId,
    required String text,
    required String filePath,
    int? durationMs,
  }) async {
    final db = await _dbHelper.database;
    final audio = GeneratedAudioModel(
      id: IdGenerator.generate(),
      userId: userId,
      voiceProfileId: voiceProfileId,
      text: text,
      filePath: filePath,
      durationMs: durationMs,
      createdAt: DateTime.now(),
    );
    await db.insert(
      DbConstants.generatedAudioTable,
      audio.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return audio;
  }

  Future<List<GeneratedAudioModel>> getHistoryForUser(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DbConstants.generatedAudioTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(GeneratedAudioModel.fromMap).toList();
  }

  /// Deletes the DB row only — callers delete the file at
  /// [GeneratedAudioModel.filePath] themselves (see
  /// `FileStorageService.deleteFile` in Step 4/7).
  Future<void> deleteGeneratedAudio(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      DbConstants.generatedAudioTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
