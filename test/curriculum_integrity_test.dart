import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:linguaquest_marti/core/utils/text_normalizer.dart';
import 'package:linguaquest_marti/data/content/content_repository.dart';
import 'package:linguaquest_marti/domain/models/curriculum_models.dart';

class _DiskContentSource implements RawContentSource {
  @override
  Future<String> loadString(String assetPath) => File(assetPath).readAsString();
}

void main() {
  group('Curriculum JSON integrity', () {
    late LoadedCurriculum curriculum;

    setUpAll(() async {
      final repo = ContentRepository(source: _DiskContentSource());
      curriculum = await repo.loadAll();
    });

    test('loads all 3 CEFR levels with 9 units, 27 lessons and 162 exercises', () {
      expect(curriculum.levels.length, 3);
      expect(
        curriculum.levels.map((l) => l.cefr).toList(),
        ['Pre-A1', 'A1', 'A1+'],
      );

      var unitCount = 0;
      var lessonCount = 0;
      var exerciseCount = 0;
      for (final level in curriculum.levels) {
        expect(level.units.length, 3, reason: '${level.id} should have 3 units');
        for (final unit in level.units) {
          unitCount++;
          expect(
            unit.lessons.length,
            3,
            reason: '${unit.id} should have 3 lessons',
          );
          for (final lesson in unit.lessons) {
            lessonCount++;
            expect(
              lesson.exercises.length,
              6,
              reason: '${lesson.id} should have 6 exercises',
            );
            expect(
              lesson.vocabulary.length,
              greaterThanOrEqualTo(4),
              reason: '${lesson.id} should have at least 4 vocab items',
            );
            exerciseCount += lesson.exercises.length;
          }
        }
      }

      expect(unitCount, 9);
      expect(lessonCount, 27);
      expect(exerciseCount, 162);
      expect(curriculum.placementTest.questions.length, 12);
    });

    test('every exercise is structurally valid with unique IDs and zero placeholders', () {
      final seenExerciseIds = <String>{};
      final seenVocabIds = <String>{};
      final forbidden = RegExp(r'\b(lorem|ipsum|placeholder|todo|test 1)\b',
          caseSensitive: false);

      for (final level in curriculum.levels) {
        for (final unit in level.units) {
          for (final lesson in unit.lessons) {
            for (final vocab in lesson.vocabulary) {
              expect(
                seenVocabIds.add(vocab.id),
                isTrue,
                reason: 'Duplicate vocab id ${vocab.id}',
              );
              expect(forbidden.hasMatch(vocab.word), isFalse);
              expect(forbidden.hasMatch(vocab.exampleEn), isFalse);
            }

            final typesInLesson = <ExerciseType>{};
            for (final ex in lesson.exercises) {
              typesInLesson.add(ex.type);
              expect(
                seenExerciseIds.add(ex.id),
                isTrue,
                reason: 'Duplicate exercise id ${ex.id}',
              );
              expect(ex.promptEs.trim(), isNotEmpty);
              expect(ex.hintEs.trim(), isNotEmpty);
              expect(forbidden.hasMatch(ex.promptEs), isFalse);
              expect(forbidden.hasMatch(ex.hintEs), isFalse);

              for (final vId in ex.vocabIds) {
                expect(
                  curriculum.vocabById.containsKey(vId),
                  isTrue,
                  reason: 'Unknown vocabId $vId in ${ex.id}',
                );
              }

              switch (ex.type) {
                case ExerciseType.listenChoose:
                  expect(ex.ttsText, isNotNull);
                  expect(ex.options.length, greaterThanOrEqualTo(3));
                  expect(
                    ex.correctIndex,
                    inInclusiveRange(0, ex.options.length - 1),
                  );
                case ExerciseType.fillBlank:
                  expect(ex.sentenceWithBlank, contains('___'));
                  expect(ex.options.length, greaterThanOrEqualTo(3));
                  expect(
                    ex.correctIndex,
                    inInclusiveRange(0, ex.options.length - 1),
                  );
                case ExerciseType.shortReading:
                  expect(ex.readingText, isNotNull);
                  expect(ex.questionEn, isNotNull);
                  expect(ex.options.length, greaterThanOrEqualTo(3));
                  expect(
                    ex.correctIndex,
                    inInclusiveRange(0, ex.options.length - 1),
                  );
                case ExerciseType.matchPairs:
                  expect(ex.pairs.length, 4);
                  expect(ex.pairs.map((p) => p.left).toSet().length, 4);
                  expect(ex.pairs.map((p) => p.right).toSet().length, 4);
                case ExerciseType.sentenceBuilder:
                  expect(ex.correctSentence, isNotNull);
                  expect(ex.wordBank, isNotEmpty);
                  // Every token in correctSentence must be buildable from wordBank.
                  final remaining = ex.wordBank
                      .map(TextNormalizer.normalize)
                      .toList();
                  for (final token in ex.correctSentence!.split(' ')) {
                    final norm = TextNormalizer.normalize(token);
                    final idx = remaining.indexOf(norm);
                    expect(
                      idx,
                      isNonNegative,
                      reason:
                          'Word "$token" missing from wordBank in ${ex.id}',
                    );
                    remaining.removeAt(idx);
                  }
                case ExerciseType.speakRepeat:
                  expect(ex.targetPhrase, isNotNull);
                  expect(ex.targetPhrase!.trim(), isNotEmpty);
              }
            }

            // Each lesson must cover all 6 balanced competencies.
            expect(
              typesInLesson.length,
              6,
              reason: '${lesson.id} should include all 6 exercise types',
            );
          }
        }
      }
    });

    test('placement test covers all 3 levels equally (4 questions each)', () {
      final counts = <String, int>{};
      for (final q in curriculum.placementTest.questions) {
        counts[q.levelId] = (counts[q.levelId] ?? 0) + 1;
        expect(q.exercise.options.length, greaterThanOrEqualTo(3));
        expect(
          q.exercise.correctIndex,
          inInclusiveRange(0, q.exercise.options.length - 1),
        );
      }
      expect(counts['level_1_pre_a1'], 4);
      expect(counts['level_2_a1'], 4);
      expect(counts['level_3_a1_plus'], 4);
    });
  });
}
