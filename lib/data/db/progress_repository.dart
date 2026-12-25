import 'package:sqflite/sqflite.dart';

import '../../domain/models/progress_models.dart';
import 'app_database.dart';

/// Persistence layer for local profile, lesson completion, SRS cards,
/// and daily activity statistics.
class ProgressRepository {
  ProgressRepository(this._appDatabase);

  final AppDatabase _appDatabase;

  Database get _db => _appDatabase.db;

  Future<UserProfile?> getDefaultProfile() async {
    final rows = await _db.query('user_profiles', limit: 1);
    if (rows.isEmpty) return null;
    return UserProfile.fromMap(rows.first);
  }

  Future<void> saveProfile(UserProfile profile) async {
    await _db.insert(
      'user_profiles',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, LessonProgress>> getLessonProgressMap(
    String profileId,
  ) async {
    final rows = await _db.query(
      'lesson_progress',
      where: 'profile_id = ?',
      whereArgs: [profileId],
    );
    return {
      for (final row in rows)
        row['lesson_id'] as String: LessonProgress.fromMap(row),
    };
  }

  Future<LessonProgress> upsertLessonCompletion({
    required String profileId,
    required String lessonId,
    required int scorePercent,
    required int stars,
    required DateTime completedAt,
  }) async {
    final existing = await _db.query(
      'lesson_progress',
      where: 'profile_id = ? AND lesson_id = ?',
      whereArgs: [profileId, lessonId],
      limit: 1,
    );

    final LessonProgress next;
    if (existing.isEmpty) {
      next = LessonProgress(
        profileId: profileId,
        lessonId: lessonId,
        bestScore: scorePercent,
        stars: stars,
        attempts: 1,
        completedAt: completedAt,
      );
    } else {
      final prev = LessonProgress.fromMap(existing.first);
      next = LessonProgress(
        profileId: profileId,
        lessonId: lessonId,
        bestScore: scorePercent > prev.bestScore ? scorePercent : prev.bestScore,
        stars: stars > prev.stars ? stars : prev.stars,
        attempts: prev.attempts + 1,
        completedAt: completedAt,
      );
    }

    await _db.insert(
      'lesson_progress',
      next.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return next;
  }

  Future<List<SrsCard>> getAllSrsCards(String profileId) async {
    final rows = await _db.query(
      'srs_cards',
      where: 'profile_id = ?',
      whereArgs: [profileId],
    );
    return rows.map(SrsCard.fromMap).toList();
  }

  Future<void> upsertSrsCard(SrsCard card) async {
    await _db.insert(
      'srs_cards',
      card.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertSrsCardIfMissing(SrsCard card) async {
    await _db.insert(
      'srs_cards',
      card.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<DailyActivity?> getDailyActivity(
    String profileId,
    String dateKey,
  ) async {
    final rows = await _db.query(
      'daily_activity',
      where: 'profile_id = ? AND date_key = ?',
      whereArgs: [profileId, dateKey],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return DailyActivity.fromMap(rows.first);
  }

  Future<List<DailyActivity>> getRecentDailyActivity(
    String profileId, {
    int limit = 14,
  }) async {
    final rows = await _db.query(
      'daily_activity',
      where: 'profile_id = ?',
      whereArgs: [profileId],
      orderBy: 'date_key DESC',
      limit: limit,
    );
    return rows.map(DailyActivity.fromMap).toList();
  }

  Future<DailyActivity> recordActivity({
    required String profileId,
    required DateTime date,
    int addLessons = 0,
    int addReviews = 0,
    int addMinutes = 0,
  }) async {
    final key = DailyActivity.formatDateKey(date);
    final prev = await getDailyActivity(profileId, key);
    final updated = DailyActivity(
      profileId: profileId,
      dateKey: key,
      lessonsCompleted: (prev?.lessonsCompleted ?? 0) + addLessons,
      reviewsCompleted: (prev?.reviewsCompleted ?? 0) + addReviews,
      minutesPracticed: (prev?.minutesPracticed ?? 0) + addMinutes,
    );

    await _db.insert(
      'daily_activity',
      updated.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return updated;
  }

  /// Clears all learning progress for a profile while keeping the profile row
  /// (or resetting everything when requested from the Parent Panel).
  Future<void> resetProfileProgress(String profileId) async {
    await _db.delete(
      'lesson_progress',
      where: 'profile_id = ?',
      whereArgs: [profileId],
    );
    await _db.delete(
      'srs_cards',
      where: 'profile_id = ?',
      whereArgs: [profileId],
    );
    await _db.delete(
      'daily_activity',
      where: 'profile_id = ?',
      whereArgs: [profileId],
    );
  }
}
