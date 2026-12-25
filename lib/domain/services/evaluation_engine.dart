import '../../core/utils/text_normalizer.dart';
import '../models/curriculum_models.dart';

class EvaluationResult {
  const EvaluationResult({
    required this.isCorrect,
    required this.feedbackEs,
    this.hintEs,
    required this.scoreRatio,
  });

  final bool isCorrect;
  final String feedbackEs;
  final String? hintEs;
  final double scoreRatio;
}

/// Evaluates learner answers across all 6 exercise types with encouraging,
/// non-punitive Spanish feedback tailored for a 10-year-old learner.
class EvaluationEngine {
  const EvaluationEngine();

  /// Minimum normalized similarity score to accept spoken pronunciation.
  static const double speakingPassThreshold = 0.72;

  EvaluationResult evaluateChoice(Exercise exercise, int selectedIndex) {
    final correct = exercise.correctIndex == selectedIndex;
    if (correct) {
      return const EvaluationResult(
        isCorrect: true,
        feedbackEs: '¡Muy bien! Respuesta correcta.',
        scoreRatio: 1.0,
      );
    }
    return EvaluationResult(
      isCorrect: false,
      feedbackEs: 'Casi lo tienes. Revisa la pista y vuelve a intentarlo.',
      hintEs: exercise.hintEs,
      scoreRatio: 0.0,
    );
  }

  EvaluationResult evaluateSentence(
    Exercise exercise,
    List<String> selectedWords,
  ) {
    final expected = exercise.correctSentence ?? '';
    final actual = selectedWords.join(' ');
    final normExpected = TextNormalizer.normalize(expected);
    final normActual = TextNormalizer.normalize(actual);

    if (normExpected.isNotEmpty && normExpected == normActual) {
      return const EvaluationResult(
        isCorrect: true,
        feedbackEs: '¡Frase perfecta! Orden natural en inglés.',
        scoreRatio: 1.0,
      );
    }
    return EvaluationResult(
      isCorrect: false,
      feedbackEs: 'El orden no encaja del todo. Prueba otra vez.',
      hintEs: exercise.hintEs,
      scoreRatio: 0.0,
    );
  }

  /// Evaluates a matched pairs map (`left -> right`).
  EvaluationResult evaluateMatchPairs(
    Exercise exercise,
    Map<String, String> userMatches,
  ) {
    if (exercise.pairs.isEmpty) {
      return const EvaluationResult(
        isCorrect: false,
        feedbackEs: 'No hay parejas definidas en este ejercicio.',
        scoreRatio: 0.0,
      );
    }
    var matched = 0;
    for (final pair in exercise.pairs) {
      if (userMatches[pair.left] == pair.right) {
        matched++;
      }
    }
    final ratio = matched / exercise.pairs.length;
    if (matched == exercise.pairs.length) {
      return const EvaluationResult(
        isCorrect: true,
        feedbackEs: '¡Todas las parejas conectadas!',
        scoreRatio: 1.0,
      );
    }
    return EvaluationResult(
      isCorrect: false,
      feedbackEs: 'Has acertado $matched de ${exercise.pairs.length}.',
      hintEs: exercise.hintEs,
      scoreRatio: ratio,
    );
  }

  /// Evaluates a spoken attempt via on-device STT or offline self-practice.
  EvaluationResult evaluateSpeaking(
    Exercise exercise, {
    String? recognizedText,
    bool practicedOffline = false,
  }) {
    if (practicedOffline) {
      return const EvaluationResult(
        isCorrect: true,
        feedbackEs:
            '¡Genial! Has practicado escuchando y repitiendo en modo offline.',
        scoreRatio: 1.0,
      );
    }

    final target = exercise.targetPhrase ?? exercise.ttsText ?? '';
    final spoken = recognizedText ?? '';
    final sim = TextNormalizer.similarity(target, spoken);

    if (sim >= speakingPassThreshold) {
      return EvaluationResult(
        isCorrect: true,
        feedbackEs: sim >= 0.90
            ? '¡Pronunciación excelente!'
            : '¡Muy bien! Se entiende claramente.',
        scoreRatio: sim,
      );
    }

    return EvaluationResult(
      isCorrect: false,
      feedbackEs:
          'Buen intento. Escucha la frase despacio y repítela con calma.',
      hintEs: exercise.hintEs,
      scoreRatio: sim,
    );
  }

  /// Computes 1..3 stars for a completed lesson without ever blocking progress.
  static int computeStars(int scorePercent) {
    if (scorePercent >= 90) return 3;
    if (scorePercent >= 70) return 2;
    return 1;
  }
}
