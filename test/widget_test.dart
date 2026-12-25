import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:linguaquest_marti/data/audio/audio_services.dart';
import 'package:linguaquest_marti/data/content/content_repository.dart';
import 'package:linguaquest_marti/data/db/progress_repository.dart';
import 'package:linguaquest_marti/domain/models/progress_models.dart';
import 'package:linguaquest_marti/main.dart';
import 'package:linguaquest_marti/presentation/state/app_controller.dart';

class _DiskContentSource implements RawContentSource {
  @override
  Future<String> loadString(String assetPath) =>
      Future.value(File(assetPath).readAsStringSync());
}

class _FakeTtsService implements TtsService {
  final List<String> spoken = [];
  @override
  Future<void> configure({required String locale, required double speechRate}) async {}
  @override
  Future<void> speak(String text, {bool slow = false}) async {
    spoken.add(text);
  }
  @override
  Future<void> stop() async {}
}

class _FakeSttService implements SttService {
  @override
  bool get isAvailable => false;
  @override
  bool get isListening => false;
  @override
  Future<bool> initialize() async => false;
  @override
  Future<void> startListening({
    required String localeId,
    required void Function(String recognizedWords, bool isFinal) onResult,
  }) async {}
  @override
  Future<void> stopListening() async {}
}

/// In-memory ProgressRepository for deterministic widget tests under FakeAsync.
/// Real SQLite persistence is tested separately in test/progress_repository_test.dart.
class _InMemoryProgressRepository implements ProgressRepository {
  UserProfile? _profile;
  final Map<String, LessonProgress> _lessons = {};
  final Map<String, SrsCard> _srs = {};
  final Map<String, DailyActivity> _activity = {};

  @override
  Future<UserProfile?> getDefaultProfile() async => _profile;

  @override
  Future<void> saveProfile(UserProfile profile) async {
    _profile = profile;
  }

  @override
  Future<Map<String, LessonProgress>> getLessonProgressMap(
    String profileId,
  ) async =>
      Map<String, LessonProgress>.from(_lessons);

  @override
  Future<LessonProgress> upsertLessonCompletion({
    required String profileId,
    required String lessonId,
    required int scorePercent,
    required int stars,
    required DateTime completedAt,
  }) async {
    final prev = _lessons[lessonId];
    final next = LessonProgress(
      profileId: profileId,
      lessonId: lessonId,
      bestScore:
          prev != null && prev.bestScore > scorePercent ? prev.bestScore : scorePercent,
      stars: prev != null && prev.stars > stars ? prev.stars : stars,
      attempts: (prev?.attempts ?? 0) + 1,
      completedAt: completedAt,
    );
    _lessons[lessonId] = next;
    return next;
  }

  @override
  Future<List<SrsCard>> getAllSrsCards(String profileId) async =>
      _srs.values.toList();

  @override
  Future<void> upsertSrsCard(SrsCard card) async {
    _srs[card.vocabId] = card;
  }

  @override
  Future<void> insertSrsCardIfMissing(SrsCard card) async {
    _srs.putIfAbsent(card.vocabId, () => card);
  }

  @override
  Future<DailyActivity?> getDailyActivity(
    String profileId,
    String dateKey,
  ) async =>
      _activity[dateKey];

  @override
  Future<List<DailyActivity>> getRecentDailyActivity(
    String profileId, {
    int limit = 14,
  }) async =>
      _activity.values.take(limit).toList();

  @override
  Future<DailyActivity> recordActivity({
    required String profileId,
    required DateTime date,
    int addLessons = 0,
    int addReviews = 0,
    int addMinutes = 0,
  }) async {
    final key = DailyActivity.formatDateKey(date);
    final prev = _activity[key];
    final next = DailyActivity(
      profileId: profileId,
      dateKey: key,
      lessonsCompleted: (prev?.lessonsCompleted ?? 0) + addLessons,
      reviewsCompleted: (prev?.reviewsCompleted ?? 0) + addReviews,
      minutesPracticed: (prev?.minutesPracticed ?? 0) + addMinutes,
    );
    _activity[key] = next;
    return next;
  }

  @override
  Future<void> resetProfileProgress(String profileId) async {
    _lessons.clear();
    _srs.clear();
    _activity.clear();
  }
}

void main() {
  testWidgets('Onboarding -> Home -> Lesson flow renders cleanly', (tester) async {
    final controller = AppController(
      contentRepository: ContentRepository(source: _DiskContentSource()),
      progressRepository: _InMemoryProgressRepository(),
      ttsService: _FakeTtsService(),
      sttService: _FakeSttService(),
    );
    await controller.initialize();

    await tester.pumpWidget(LinguaQuestApp(controller: controller));
    await tester.pumpAndSettle();

    // Onboarding renders LinguaQuest Martí branding and start buttons.
    expect(find.text('LinguaQuest Martí'), findsOneWidget);
    expect(find.text('Empezar desde el Nivel 1 (Pre-A1)'), findsOneWidget);

    // Start from Level 1 -> navigates to Home explorer map.
    await tester.ensureVisible(find.text('Empezar desde el Nivel 1 (Pre-A1)'));
    await tester.tap(find.text('Empezar desde el Nivel 1 (Pre-A1)'));
    await tester.pumpAndSettle();

    expect(find.text('¡Hola, Martí!'), findsOneWidget);
    expect(find.text('Repaso Inteligente (Baúl SRS)'), findsOneWidget);

    // Scroll down the Home ListView to reach Unit 1's first lesson.
    await tester.scrollUntilVisible(
      find.text('Hello & Introductions'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Hello & Introductions'), findsOneWidget);

    // Open first lesson -> renders first listening exercise.
    await tester.tap(find.text('Hello & Introductions'));
    await tester.pumpAndSettle();

    expect(find.text('Escucha activa'), findsOneWidget);
    expect(find.text('Escucha y elige lo que dice'), findsOneWidget);
  });
}
