import 'package:uuid/uuid.dart';

/// Single place that generates entity IDs, so the ID strategy (currently
/// UUID v4) can change without touching every repository.
class IdGenerator {
  IdGenerator._();

  static const _uuid = Uuid();

  static String generate() => _uuid.v4();
}
