import 'package:flutter_test/flutter_test.dart';
import 'package:linguaquest_marti/core/utils/text_normalizer.dart';
import 'package:linguaquest_marti/domain/models/curriculum_models.dart';
import 'package:linguaquest_marti/domain/models/progress_models.dart';
import 'package:linguaquest_marti/domain/services/evaluation_engine.dart';
import 'package:linguaquest_marti/domain/services/mission_engine.dart';
import 'package:linguaquest_marti/domain/services/placement_engine.dart';
import 'package:linguaquest_marti/domain/services/srs_scheduler.dart';

void main() {
  group('TextNormalizer', () {
    test('expands contractions and ignores punctuation/case', () {
      expect(
        TextNormalizer.normalize("I'm ten, and I don't fly!"),
        'i am ten and i do not fly',
      );
      expect(
        TextNormalizer.similarity(
          "She's wearing a blue jacket.",
          'she is wearing a blue jacket',
        ),
        1.0,
      );
    });

    test('computes tolerant similarity for minor pronunciation slips', () {
      final sim = TextNormalizer.similarity(
        'My favourite colour is purple.',
        'my favorite color is purple',
      );
      expect(sim, greaterThan(EvaluationEngine.speakingPassThreshold));
    });
  });

  group('EvaluationEngine', () {
    const engine = EvaluationEngine();

    test('evaluates sentence_builder with normalized matching', () {
      const ex = Exercise(
        id: 'ex_1',
        type: ExerciseType.sentenceBuilder,
        promptEs: 'Construye la frase',
        hintEs: 'Usa is',
        wordBank: ['Purple', 'is', 'my', 'favourite', 'colour'],
        correctSentence: 'Purple is my favourite colour',
      );

      final ok = engine.evaluateSentence(
        ex,
        ['Purple', 'is', 'my', 'favourite', 'colour'],
      );
      expect(ok.isCorrect, isTrue);

      final bad = engine.evaluateSentence(
        ex,
        ['My', 'colour', 'purple', 'is', 'favourite'],
      );
      expect(bad.isCorrect, isFalse);
      expect(bad.hintEs, 'Usa is');
    });

    test('evaluates speaking with on-device STT and offline fallback', () {
      const ex = Exercise(
        id: 'ex_speak',
        type: ExerciseType.speakRepeat,
        promptEs: 'Pronuncia',
        hintEs: 'Despacio',
        targetPhrase: 'I wake up early and have breakfast.',
      );

      final goodStt = engine.evaluateSpeaking(
        ex,
        recognizedText: 'I wake up early and have breakfast',
      );
      expect(goodStt.isCorrect, isTrue);

      final offline = engine.evaluateSpeaking(ex, practicedOffline: true);
      expect(offline.isCorrect, isTrue);

      final poorStt = engine.evaluateSpeaking(ex, recognizedText: 'hello');
      expect(poorStt.isCorrect, isFalse);
    });

    test('computes 1..3 stars without blocking progress', () {
      expect(EvaluationEngine.computeStars(100), 3);
      expect(EvaluationEngine.computeStars(90), 3);
      expect(EvaluationEngine.computeStars(75), 2);
      expect(EvaluationEngine.computeStars(40), 1);
    });
  });

  group('SrsScheduler (Leitner 5 boxes)', () {
    const scheduler = SrsScheduler();
    final baseTime = DateTime(2026, 12, 25, 10, 0);

    test('promotes card through boxes 1..5 with 1d, 3d, 7d, 14d, 30d intervals', () {
      var card = scheduler.createInitialCard(
        profileId: 'p1',
        vocabId: 'v1',
        levelId: 'level_1_pre_a1',
        now: baseTime,
      );
      expect(card.box, 1);
      expect(card.nextReviewAt, baseTime.add(const Duration(days: 1)));

      card = scheduler.reviewCard(card: card, wasCorrect: true, now: baseTime);
      expect(card.box, 2);
      expect(card.correctStreak, 1);
      expect(card.nextReviewAt, baseTime.add(const Duration(days: 3)));

      card = scheduler.reviewCard(card: card, wasCorrect: true, now: baseTime);
      expect(card.box, 3);
      expect(card.nextReviewAt, baseTime.add(const Duration(days: 7)));

      card = scheduler.reviewCard(card: card, wasCorrect: true, now: baseTime);
      expect(card.box, 4);
      expect(card.nextReviewAt, baseTime.add(const Duration(days: 14)));

      card = scheduler.reviewCard(card: card, wasCorrect: true, now: baseTime);
      expect(card.box, 5);
      expect(card.nextReviewAt, baseTime.add(const Duration(days: 30)));
    });

    test('resets card to box 1 on incorrect review', () {
      final card = SrsCard(
        profileId: 'p1',
        vocabId: 'v1',
        levelId: 'level_1_pre_a1',
        box: 4,
        nextReviewAt: baseTime,
        correctStreak: 3,
      );
      final updated =
          scheduler.reviewCard(card: card, wasCorrect: false, now: baseTime);
      expect(updated.box, 1);
      expect(updated.correctStreak, 0);
      expect(updated.nextReviewAt, baseTime.add(const Duration(days: 1)));
    });
  });

  group('PlacementEngine & MissionEngine', () {
    test('recommends A1 when Pre-A1 >= 75% and A1 < 75%', () {
      const engine = PlacementEngine();
      final levels = [
        const CourseLevel(
          schemaVersion: 1,
          id: 'level_1_pre_a1',
          cefr: 'Pre-A1',
          order: 1,
          title: 'Explorador',
          subtitle: '',
          accentColorHex: '#1F7A6E',
          units: [],
        ),
        const CourseLevel(
          schemaVersion: 1,
          id: 'level_2_a1',
          cefr: 'A1',
          order: 2,
          title: 'Aventurero',
          subtitle: '',
          accentColorHex: '#2B6CB0',
          units: [],
        ),
        const CourseLevel(
          schemaVersion: 1,
          id: 'level_3_a1_plus',
          cefr: 'A1+',
          order: 3,
          title: 'Navegante',
          subtitle: '',
          accentColorHex: '#7C4DFF',
          units: [],
        ),
      ];

      PlacementQuestion q(String id, String levelId, String cefr) =>
          PlacementQuestion(
            id: id,
            levelId: levelId,
            cefr: cefr,
            exercise: const Exercise(
              id: 'e',
              type: ExerciseType.fillBlank,
              promptEs: 'p',
              hintEs: 'h',
              options: ['a', 'b', 'c'],
              correctIndex: 0,
            ),
          );

      final testObj = PlacementTest(
        schemaVersion: 1,
        title: 'Test',
        descriptionEs: 'Desc',
        questions: [
          q('q1', 'level_1_pre_a1', 'Pre-A1'),
          q('q2', 'level_1_pre_a1', 'Pre-A1'),
          q('q3', 'level_1_pre_a1', 'Pre-A1'),
          q('q4', 'level_1_pre_a1', 'Pre-A1'),
          q('q5', 'level_2_a1', 'A1'),
          q('q6', 'level_2_a1', 'A1'),
          q('q7', 'level_2_a1', 'A1'),
          q('q8', 'level_2_a1', 'A1'),
        ],
      );

      final result = engine.evaluate(
        test: testObj,
        orderedLevels: levels,
        answersByQuestionId: {
          'q1': true,
          'q2': true,
          'q3': true,
          'q4': false, // 75% Pre-A1 -> advances to A1
          'q5': true,
          'q6': false,
          'q7': false,
          'q8': false, // 25% A1 -> stays at A1
        },
      );

      expect(result.recommendedLevelId, 'level_2_a1');
      expect(result.totalCorrect, 4);
    });

    test('builds 3 healthy daily missions', () {
      const missionEngine = MissionEngine();
      final missions = missionEngine.buildDailyMissions(
        todayActivity: const DailyActivity(
          profileId: 'p1',
          dateKey: '2026-12-25',
          lessonsCompleted: 1,
          reviewsCompleted: 2,
          minutesPracticed: 6,
        ),
        dueSrsCount: 3,
      );
      expect(missions.length, 3);
      expect(missions[0].isCompleted, isTrue);
      expect(missions[1].isCompleted, isFalse);
      expect(missions[2].isCompleted, isTrue);
    });
  });
}
