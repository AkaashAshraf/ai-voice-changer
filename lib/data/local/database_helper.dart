import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';

/// Owns the single sqflite [Database] instance for the app.
///
/// Every repository goes through a [DatabaseHelper] (by default
/// [DatabaseHelper.instance]) rather than opening its own connection, so
/// schema/migration logic lives in exactly one place.
///
/// [databaseFactory] and [pathBuilder] are injectable so tests can swap in
/// `sqflite_common_ffi`'s in-memory factory instead of the real
/// path_provider + platform-channel sqflite used on device — see
/// `test/support/test_database_helper.dart`.
class DatabaseHelper {
  DatabaseHelper({
    DatabaseFactory? databaseFactory,
    Future<String> Function()? pathBuilder,
  })  : _databaseFactory = databaseFactory,
        _pathBuilder = pathBuilder ?? _defaultPathBuilder;

  static final DatabaseHelper instance = DatabaseHelper();

  final DatabaseFactory? _databaseFactory;
  final Future<String> Function() _pathBuilder;

  Database? _database;

  static Future<String> _defaultPathBuilder() async {
    final documentsDir = await getApplicationDocumentsDirectory();
    return p.join(documentsDir.path, DbConstants.dbName);
  }

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) return existing;
    final opened = await _open();
    _database = opened;
    return opened;
  }

  Future<Database> _open() async {
    final dbPath = await _pathBuilder();
    // Falls back to sqflite's global factory (the real platform-channel
    // implementation) when none was injected — that's the production path.
    final factory = _databaseFactory ?? databaseFactory;

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: DbConstants.dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE ${DbConstants.usersTable} (
              id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              created_at TEXT NOT NULL
            )
          ''');

          await db.execute('''
            CREATE TABLE ${DbConstants.voiceSamplesTable} (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              file_path TEXT NOT NULL,
              duration_ms INTEGER,
              created_at TEXT NOT NULL,
              FOREIGN KEY (user_id) REFERENCES ${DbConstants.usersTable} (id)
                ON DELETE CASCADE
            )
          ''');

          await db.execute('''
            CREATE TABLE ${DbConstants.voiceProfilesTable} (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              voice_sample_id TEXT NOT NULL,
              name TEXT NOT NULL,
              provider TEXT NOT NULL DEFAULT 'local_stub',
              provider_reference_id TEXT,
              status TEXT NOT NULL DEFAULT 'ready',
              created_at TEXT NOT NULL,
              FOREIGN KEY (user_id) REFERENCES ${DbConstants.usersTable} (id)
                ON DELETE CASCADE,
              FOREIGN KEY (voice_sample_id)
                REFERENCES ${DbConstants.voiceSamplesTable} (id)
                ON DELETE CASCADE
            )
          ''');

          await db.execute('''
            CREATE TABLE ${DbConstants.generatedAudioTable} (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              voice_profile_id TEXT NOT NULL,
              text TEXT NOT NULL,
              file_path TEXT NOT NULL,
              duration_ms INTEGER,
              created_at TEXT NOT NULL,
              FOREIGN KEY (user_id) REFERENCES ${DbConstants.usersTable} (id)
                ON DELETE CASCADE,
              FOREIGN KEY (voice_profile_id)
                REFERENCES ${DbConstants.voiceProfilesTable} (id)
                ON DELETE CASCADE
            )
          ''');
        },
        // Bump DbConstants.dbVersion and add `if (oldVersion < N) ...`
        // branches here when the schema needs to change later.
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            // Stores a cloud voice-clone provider's own id (e.g. Fish
            // Audio's model id) against a voice profile, so generation
            // knows which remote voice to use. Null for local_stub
            // profiles.
            await db.execute(
              'ALTER TABLE ${DbConstants.voiceProfilesTable} '
              'ADD COLUMN provider_reference_id TEXT',
            );
          }
        },
      ),
    );
  }

  /// Test/debug helper — closes and clears the cached connection.
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
