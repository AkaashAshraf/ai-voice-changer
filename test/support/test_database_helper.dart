import 'package:ai_voice_generator/data/local/database_helper.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Call once (e.g. in `setUpAll`) before any test that touches the
/// database — initializes `sqflite_common_ffi`'s pure-Dart SQLite engine
/// so tests don't need a real device/emulator.
void initSqfliteFfiOnce() {
  sqfliteFfiInit();
}

/// Builds a fresh, isolated in-memory [DatabaseHelper]. Each call opens a
/// brand-new database, so tests never see another test's data.
DatabaseHelper createTestDatabaseHelper() {
  return DatabaseHelper(
    databaseFactory: databaseFactoryFfi,
    pathBuilder: () async => inMemoryDatabasePath,
  );
}
