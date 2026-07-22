import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/id_generator.dart';
import '../local/database_helper.dart';
import '../models/voice_sample_model.dart';

/// CRUD access to raw voice samples (the recording/upload, before it
/// becomes a named voice profile).
class VoiceSampleRepository {
  VoiceSampleRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<VoiceSampleModel> createSample({
    required String userId,
    required String filePath,
    int? durationMs,
  }) async {
    final db = await _dbHelper.database;
    final sample = VoiceSampleModel(
      id: IdGenerator.generate(),
      userId: userId,
      filePath: filePath,
      durationMs: durationMs,
      createdAt: DateTime.now(),
    );
    await db.insert(
      DbConstants.voiceSamplesTable,
      sample.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return sample;
  }

  Future<List<VoiceSampleModel>> getSamplesForUser(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DbConstants.voiceSamplesTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(VoiceSampleModel.fromMap).toList();
  }

  Future<VoiceSampleModel?> getSampleById(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DbConstants.voiceSamplesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return VoiceSampleModel.fromMap(rows.first);
  }

  /// Deletes the DB row only. Callers should delete the file at
  /// [VoiceSampleModel.filePath] themselves — the repository layer never
  /// touches the filesystem so it stays trivially testable.
  Future<void> deleteSample(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      DbConstants.voiceSamplesTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
