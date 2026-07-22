import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/id_generator.dart';
import '../local/database_helper.dart';
import '../models/user_model.dart';

/// CRUD access to local users. Pure Dart — no Flutter imports — so it can
/// be unit tested against a real temp-file sqflite database.
class UserRepository {
  UserRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<UserModel> createUser(String name) async {
    final db = await _dbHelper.database;
    final user = UserModel(
      id: IdGenerator.generate(),
      name: name,
      createdAt: DateTime.now(),
    );
    await db.insert(
      DbConstants.usersTable,
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return user;
  }

  Future<List<UserModel>> getAllUsers() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DbConstants.usersTable,
      orderBy: 'created_at DESC',
    );
    return rows.map(UserModel.fromMap).toList();
  }

  Future<UserModel?> getUserById(String id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      DbConstants.usersTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  Future<void> renameUser(String id, String name) async {
    final db = await _dbHelper.database;
    await db.update(
      DbConstants.usersTable,
      {'name': name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes the user and cascades to their samples/profiles/generated
  /// audio via the DB foreign keys. Callers are responsible for deleting
  /// the associated files on disk first (see the other repositories).
  Future<void> deleteUser(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      DbConstants.usersTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
