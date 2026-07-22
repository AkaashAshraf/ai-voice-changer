import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/id_generator.dart';
import '../local/database_helper.dart';
import '../models/voice_profile_model.dart';

/// CRUD access to voice profiles (a named, usable voice built from a
/// sample). [provider] on the model is what makes this swappable for a
/// real cloning API later without changing this repository's shape.
class VoiceProfileRepository {
  VoiceProfileRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<VoiceProfileModel> createProfile({
    required String userId,
    required String voiceSampleId,
    required String name,
    String provider = 'local_stub',
    String? providerReferenceId,
    VoiceProfileStatus status = VoiceProfileStatus.ready,
  }) async {
    final db = await _dbHelper.database;
    final profile = VoiceProfileModel(
      id: IdGenerator.generate(),
      userId: userId,
      voiceSampleId: voiceSampleId,
      name: name,
      provider: provider,
      providerReferenceId: providerReferenceId,
      status: status,
      createdAt: DateTime.now(),
    );
    await db.insert(
      DbConstants.voiceProfilesTable,
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return profile;
  }

  Future<List<VoiceProfileModel>> getProfilesForUser(String userId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DbConstants.voiceProfilesTable,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return rows.map(VoiceProfileModel.fromMap).toList();
  }

  Future<VoiceProfileModel?> getProfileById(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DbConstants.voiceProfilesTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return VoiceProfileModel.fromMap(rows.first);
  }

  Future<void> updateStatus(String id, VoiceProfileStatus status) async {
    final db = await _dbHelper.database;
    await db.update(
      DbConstants.voiceProfilesTable,
      {'status': status.name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteProfile(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      DbConstants.voiceProfilesTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
