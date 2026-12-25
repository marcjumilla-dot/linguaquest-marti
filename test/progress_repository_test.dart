import 'package:flutter_test/flutter_test.dart';
import 'package:linguaquest_marti/data/db/app_database.dart';
import 'package:linguaquest_marti/data/db/progress_repository.dart';
import 'package:linguaquest_marti/domain/models/progress_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('ProgressRepository (SQLite)', () {
    late AppDatabase appDb;
    late ProgressRepository repo;

    setUp(() async {
      appDb = await AppDatabase.open(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      repo = ProgressRepository(appDb);
    });

    tearDown(() async {
      await appDb.close();
    });

    test('saves and loads local profile without PII', () async {
      final now = DateTime(2026, 12, 25, 10, 0);
      final profile = UserProfile(
        id: 'local_marti',
        nickname: 'Martí',
        avatarId: 'compass',
        activeLevelId: 'level_1_pre_a1',
        placementCompleted: false,
        ttsLocale: 'en-GB',
        ttsRate: 0.48,
        createdAt: now,
      );

      await repo.saveProfile(profile);
      final loaded = await repo.getDefaultProfile();
      expect(loaded, isNotNull);
      expect(loaded!.nickname, 'Martí');
      expect(loaded.ttsLocale, 'en-GB');
    });

    test('upserts lesson completion preserving best score and max stars', () async {
      final t1 = DateTime(2026, 12, 25, 10, 0);
      final first = await repo.upsertLessonCompletion(
        profileId: 'local_marti',
        lessonId: 'l1_u1_les1',
        scorePercent: 85,
        stars: 2,
        completedAt: t1,
      );
      expect(first.attempts, 1);
      expect(first.bestScore, 85);

      final second = await repo.upsertLessonCompletion(
        profileId: 'local_marti',
        lessonId: 'l1_u1_les1',
        scorePercent: 70,
        stars: 2,
        completedAt: t1.add(const Duration(hours: 1)),
      );
      expect(second.attempts, 2);
      expect(second.bestScore, 85); // Preserves higher score
    });

    test('persists SRS cards, daily activity, and resets cleanly', () async {
      final now = DateTime(2026, 12, 25, 10, 0);
      await repo.insertSrsCardIfMissing(
        SrsCard(
          profileId: 'local_marti',
          vocabId: 'v_l1_name',
          levelId: 'level_1_pre_a1',
          box: 1,
          nextReviewAt: now,
          correctStreak: 0,
        ),
      );
      await repo.recordActivity(
        profileId: 'local_marti',
        date: now,
        addLessons: 1,
        addReviews: 3,
        addMinutes: 6,
      );

      expect((await repo.getAllSrsCards('local_marti')).length, 1);
      final day = await repo.getDailyActivity('local_marti', '2026-12-25');
      expect(day?.lessonsCompleted, 1);
      expect(day?.reviewsCompleted, 3);
      expect(day?.minutesPracticed, 6);

      await repo.resetProfileProgress('local_marti');
      expect(await repo.getAllSrsCards('local_marti'), isEmpty);
      expect(await repo.getLessonProgressMap('local_marti'), isEmpty);
    });
  });
}
