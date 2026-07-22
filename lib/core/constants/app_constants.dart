/// App-wide constants: database schema names and route paths.
///
/// Centralizing these avoids magic strings scattered across the data and
/// presentation layers, and makes future renames a one-line change.
library;

class DbConstants {
  DbConstants._();

  static const String dbName = 'ai_voice_generator.db';
  static const int dbVersion = 2;

  static const String usersTable = 'users';
  static const String voiceSamplesTable = 'voice_samples';
  static const String voiceProfilesTable = 'voice_profiles';
  static const String generatedAudioTable = 'generated_audio';
}

class StorageConstants {
  StorageConstants._();

  static const String samplesDir = 'voice_samples';
  static const String generatedDir = 'generated_audio';
}

class RoutePaths {
  RoutePaths._();

  static const String userList = '/';
  static const String userProfile = '/user/:userId';
  static const String record = '/user/:userId/record';
  static const String generate = '/user/:userId/generate';
  static const String history = '/user/:userId/history';

  static String userProfilePath(String userId) => '/user/$userId';
  static String recordPath(String userId) => '/user/$userId/record';
  static String generatePath(String userId) => '/user/$userId/generate';
  static String historyPath(String userId) => '/user/$userId/history';
}
