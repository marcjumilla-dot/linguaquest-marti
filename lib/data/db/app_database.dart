import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database for LinguaQuest Martí.
/// 100% offline-first: no user accounts, no cloud sync, no PII.
class AppDatabase {
  AppDatabase._(this.db);

  static const int schemaVersion = 1;
  static const String dbFileName = 'linguaquest_marti.db';

  final Database db;

  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? customPath,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final String path;
    if (customPath != null) {
      path = customPath;
    } else {
      final dbDir = await dbFactory.getDatabasesPath();
      path = p.join(dbDir, dbFileName);
    }

    final db = await dbFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: _onCreate,
      ),
    );
    return AppDatabase._(db);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE user_profiles (
        id TEXT PRIMARY KEY,
        nickname TEXT NOT NULL,
        avatar_id TEXT NOT NULL,
        active_level_id TEXT NOT NULL,
        placement_completed INTEGER NOT NULL DEFAULT 0,
        tts_locale TEXT NOT NULL DEFAULT 'en-GB',
        tts_rate REAL NOT NULL DEFAULT 0.48,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE lesson_progress (
        profile_id TEXT NOT NULL,
        lesson_id TEXT NOT NULL,
        best_score INTEGER NOT NULL,
        stars INTEGER NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 1,
        completed_at INTEGER NOT NULL,
        PRIMARY KEY (profile_id, lesson_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE srs_cards (
        profile_id TEXT NOT NULL,
        vocab_id TEXT NOT NULL,
        level_id TEXT NOT NULL,
        box INTEGER NOT NULL DEFAULT 1,
        next_review_at INTEGER NOT NULL,
        last_reviewed_at INTEGER,
        correct_streak INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (profile_id, vocab_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE daily_activity (
        profile_id TEXT NOT NULL,
        date_key TEXT NOT NULL,
        lessons_completed INTEGER NOT NULL DEFAULT 0,
        reviews_completed INTEGER NOT NULL DEFAULT 0,
        minutes_practiced INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (profile_id, date_key)
      )
    ''');
  }

  Future<void> close() => db.close();
}
