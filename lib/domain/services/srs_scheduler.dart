import '../models/progress_models.dart';

/// Leitner 5-box spaced repetition scheduler (1d, 3d, 7d, 14d, 30d).
/// Pure DateTime injection keeps scheduling 100% deterministic and testable.
class SrsScheduler {
  const SrsScheduler();

  static const List<int> intervalDaysByBox = [1, 3, 7, 14, 30];

  int intervalDaysForBox(int box) {
    final clamped = box.clamp(1, intervalDaysByBox.length);
    return intervalDaysByBox[clamped - 1];
  }

  /// Creates an initial card for a newly learned vocabulary item, due tomorrow
  /// (or immediately if `dueImmediately` is true for missed items).
  SrsCard createInitialCard({
    required String profileId,
    required String vocabId,
    required String levelId,
    required DateTime now,
    bool dueImmediately = false,
  }) {
    final nextReview = dueImmediately
        ? now
        : now.add(Duration(days: intervalDaysForBox(1)));
    return SrsCard(
      profileId: profileId,
      vocabId: vocabId,
      levelId: levelId,
      box: 1,
      nextReviewAt: nextReview,
      lastReviewedAt: null,
      correctStreak: 0,
    );
  }

  /// Updates a card after a review attempt.
  SrsCard reviewCard({
    required SrsCard card,
    required bool wasCorrect,
    required DateTime now,
  }) {
    final nextBox = wasCorrect
        ? (card.box + 1).clamp(1, intervalDaysByBox.length)
        : 1;
    final nextStreak = wasCorrect ? card.correctStreak + 1 : 0;
    final nextReview = now.add(Duration(days: intervalDaysForBox(nextBox)));

    return SrsCard(
      profileId: card.profileId,
      vocabId: card.vocabId,
      levelId: card.levelId,
      box: nextBox,
      nextReviewAt: nextReview,
      lastReviewedAt: now,
      correctStreak: nextStreak,
    );
  }

  /// Filters cards due at or before [now], prioritizing lower boxes first.
  List<SrsCard> selectDueCards(
    List<SrsCard> allCards, {
    required DateTime now,
    int limit = 10,
  }) {
    final due = allCards.where((c) => c.isDue(now)).toList()
      ..sort((a, b) {
        final boxCmp = a.box.compareTo(b.box);
        if (boxCmp != 0) return boxCmp;
        return a.nextReviewAt.compareTo(b.nextReviewAt);
      });
    return due.take(limit).toList();
  }
}
