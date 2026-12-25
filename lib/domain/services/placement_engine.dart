import '../models/curriculum_models.dart';

class PlacementResult {
  const PlacementResult({
    required this.recommendedLevelId,
    required this.scoreByLevel,
    required this.totalCorrect,
    required this.totalQuestions,
    required this.summaryEs,
  });

  final String recommendedLevelId;
  final Map<String, double> scoreByLevel;
  final int totalCorrect;
  final int totalQuestions;
  final String summaryEs;
}

/// Evaluates the optional initial placement test to unlock an appropriate
/// starting level while keeping earlier levels accessible for review.
class PlacementEngine {
  const PlacementEngine();

  static const double advanceThreshold = 0.75;

  PlacementResult evaluate({
    required PlacementTest test,
    required List<CourseLevel> orderedLevels,
    required Map<String, bool> answersByQuestionId,
  }) {
    final countsByLevel = <String, int>{};
    final correctByLevel = <String, int>{};
    var totalCorrect = 0;

    for (final q in test.questions) {
      countsByLevel[q.levelId] = (countsByLevel[q.levelId] ?? 0) + 1;
      final isCorrect = answersByQuestionId[q.id] ?? false;
      if (isCorrect) {
        totalCorrect++;
        correctByLevel[q.levelId] = (correctByLevel[q.levelId] ?? 0) + 1;
      }
    }

    final scoreByLevel = <String, double>{};
    for (final entry in countsByLevel.entries) {
      final correct = correctByLevel[entry.key] ?? 0;
      scoreByLevel[entry.key] =
          entry.value == 0 ? 0.0 : correct / entry.value;
    }

    // Start at the first level and advance sequentially while each level's
    // diagnostic block meets the 75% mastery threshold.
    String recommended =
        orderedLevels.isNotEmpty ? orderedLevels.first.id : 'level_1_pre_a1';
    for (var i = 0; i < orderedLevels.length - 1; i++) {
      final currentLevel = orderedLevels[i];
      final ratio = scoreByLevel[currentLevel.id] ?? 0.0;
      if (ratio >= advanceThreshold) {
        recommended = orderedLevels[i + 1].id;
      } else {
        break;
      }
    }

    final targetLevel = orderedLevels.firstWhere(
      (l) => l.id == recommended,
      orElse: () => orderedLevels.first,
    );

    final summary =
        'Has acertado $totalCorrect de ${test.questions.length} preguntas. '
        'Te recomendamos empezar en ${targetLevel.title} (${targetLevel.cefr}), '
        'y siempre podrás repasar los niveles anteriores.';

    return PlacementResult(
      recommendedLevelId: recommended,
      scoreByLevel: scoreByLevel,
      totalCorrect: totalCorrect,
      totalQuestions: test.questions.length,
      summaryEs: summary,
    );
  }
}
