import 'package:flutter/foundation.dart';

import '../../data/audio/audio_services.dart';
import '../../data/content/content_repository.dart';
import '../../data/db/progress_repository.dart';
import '../../domain/models/curriculum_models.dart';
import '../../domain/models/progress_models.dart';
import '../../domain/services/evaluation_engine.dart';
import '../../domain/services/mission_engine.dart';
import '../../domain/services/placement_engine.dart';
import '../../domain/services/srs_scheduler.dart';

/// Central application state controller bridging decoupled curriculum JSON,
/// local SQLite persistence, spaced repetition, and audio services.
class AppController extends ChangeNotifier {
  AppController({
    required this.contentRepository,
    required this.progressRepository,
    required this.ttsService,
    required this.sttService,
    this.evaluationEngine = const EvaluationEngine(),
    this.srsScheduler = const SrsScheduler(),
    this.placementEngine = const PlacementEngine(),
    this.missionEngine = const MissionEngine(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const String defaultProfileId = 'local_marti';

  final ContentRepository contentRepository;
  final ProgressRepository progressRepository;
  final TtsService ttsService;
  final SttService sttService;
  final EvaluationEngine evaluationEngine;
  final SrsScheduler srsScheduler;
  final PlacementEngine placementEngine;
  final MissionEngine missionEngine;
  final DateTime Function() _clock;

  bool _isLoading = true;
  String? _errorMessage;
  LoadedCurriculum? _curriculum;
  UserProfile? _profile;
  Map<String, LessonProgress> _lessonProgress = {};
  List<SrsCard> _srsCards = [];
  DailyActivity? _todayActivity;
  List<DailyActivity> _recentActivity = [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  LoadedCurriculum? get curriculum => _curriculum;
  UserProfile? get profile => _profile;
  bool get hasProfile => _profile != null;
  Map<String, LessonProgress> get lessonProgress => _lessonProgress;
  List<SrsCard> get srsCards => _srsCards;
  DailyActivity? get todayActivity => _todayActivity;
  List<DailyActivity> get recentActivity => _recentActivity;

  DateTime get now => _clock();

  List<SrsCard> get dueSrsCards =>
      srsScheduler.selectDueCards(_srsCards, now: now, limit: 12);

  List<DailyMission> get dailyMissions => missionEngine.buildDailyMissions(
        todayActivity: _todayActivity,
        dueSrsCount: dueSrsCards.length,
      );

  int get totalStars =>
      _lessonProgress.values.fold(0, (sum, p) => sum + p.stars);

  int get completedLessonsCount => _lessonProgress.length;

  int get masteredVocabCount =>
      _srsCards.where((c) => c.box >= 3).length;

  int get totalMinutesRecent => _recentActivity.fold(
        0,
        (sum, day) => sum + day.minutesPracticed,
      );

  Future<void> initialize() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _curriculum = await contentRepository.loadAll();
      _profile = await progressRepository.getDefaultProfile();
      if (_profile != null) {
        await _reloadUserProgress(_profile!);
        await ttsService.configure(
          locale: _profile!.ttsLocale,
          speechRate: _profile!.ttsRate,
        );
      }
    } catch (e) {
      _errorMessage = 'No se pudo cargar el contenido: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reloadUserProgress(UserProfile profile) async {
    _lessonProgress = await progressRepository.getLessonProgressMap(profile.id);
    _srsCards = await progressRepository.getAllSrsCards(profile.id);
    final todayKey = DailyActivity.formatDateKey(now);
    _todayActivity =
        await progressRepository.getDailyActivity(profile.id, todayKey);
    _recentActivity =
        await progressRepository.getRecentDailyActivity(profile.id);
  }

  Future<void> createProfile({
    required String nickname,
    required String avatarId,
    String? initialLevelId,
    bool placementCompleted = false,
  }) async {
    final firstLevelId =
        _curriculum?.levels.first.id ?? 'level_1_pre_a1';
    final profile = UserProfile(
      id: defaultProfileId,
      nickname: nickname.trim().isEmpty ? 'Martí' : nickname.trim(),
      avatarId: avatarId,
      activeLevelId: initialLevelId ?? firstLevelId,
      placementCompleted: placementCompleted,
      ttsLocale: 'en-GB',
      ttsRate: 0.48,
      createdAt: now,
    );
    await progressRepository.saveProfile(profile);
    _profile = profile;
    await _reloadUserProgress(profile);
    await ttsService.configure(
      locale: profile.ttsLocale,
      speechRate: profile.ttsRate,
    );
    notifyListeners();
  }

  Future<void> applyPlacementResult(PlacementResult result) async {
    final current = _profile;
    if (current == null) return;
    final updated = current.copyWith(
      activeLevelId: result.recommendedLevelId,
      placementCompleted: true,
    );
    await progressRepository.saveProfile(updated);
    _profile = updated;
    notifyListeners();
  }

  Future<void> setActiveLevel(String levelId) async {
    final current = _profile;
    if (current == null) return;
    final updated = current.copyWith(activeLevelId: levelId);
    await progressRepository.saveProfile(updated);
    _profile = updated;
    notifyListeners();
  }

  /// Determines if a level is unlocked:
  /// - Level 1 is always unlocked.
  /// - Any level up to the profile's activeLevelId (e.g. from placement test)
  ///   is unlocked.
  /// - Completing at least 60% of the previous level unlocks the next level.
  bool isLevelUnlocked(CourseLevel level) {
    final levels = _curriculum?.levels ?? const [];
    if (level.order <= 1) return true;

    final activeOrder = _curriculum?.levelById[_profile?.activeLevelId]?.order ?? 1;
    if (level.order <= activeOrder) return true;

    final prevLevel = levels.where((l) => l.order == level.order - 1).firstOrNull;
    if (prevLevel == null) return true;
    return levelCompletionRatio(prevLevel) >= 0.6;
  }

  double levelCompletionRatio(CourseLevel level) {
    final total = level.totalLessons;
    if (total == 0) return 0.0;
    var done = 0;
    for (final unit in level.units) {
      for (final lesson in unit.lessons) {
        if (_lessonProgress.containsKey(lesson.id)) done++;
      }
    }
    return done / total;
  }

  Future<LessonProgress> completeLesson({
    required Lesson lesson,
    required int scorePercent,
    required Set<String> missedVocabIds,
    required int elapsedMinutes,
  }) async {
    final profile = _profile!;
    final levelId =
        _curriculum?.lessonToLevelId[lesson.id] ?? profile.activeLevelId;
    final stars = EvaluationEngine.computeStars(scorePercent);

    final progress = await progressRepository.upsertLessonCompletion(
      profileId: profile.id,
      lessonId: lesson.id,
      scorePercent: scorePercent,
      stars: stars,
      completedAt: now,
    );

    // Enroll all vocabulary from the lesson into the local SRS deck.
    for (final vocab in lesson.vocabulary) {
      final wasMissed = missedVocabIds.contains(vocab.id);
      final card = srsScheduler.createInitialCard(
        profileId: profile.id,
        vocabId: vocab.id,
        levelId: levelId,
        now: now,
        dueImmediately: wasMissed,
      );
      if (wasMissed) {
        await progressRepository.upsertSrsCard(card);
      } else {
        await progressRepository.insertSrsCardIfMissing(card);
      }
    }

    await progressRepository.recordActivity(
      profileId: profile.id,
      date: now,
      addLessons: 1,
      addMinutes: elapsedMinutes < 1 ? 1 : elapsedMinutes,
    );

    await _reloadUserProgress(profile);
    notifyListeners();
    return progress;
  }

  Future<SrsCard> submitSrsReview({
    required SrsCard card,
    required bool wasCorrect,
  }) async {
    final profile = _profile!;
    final updated = srsScheduler.reviewCard(
      card: card,
      wasCorrect: wasCorrect,
      now: now,
    );
    await progressRepository.upsertSrsCard(updated);
    await progressRepository.recordActivity(
      profileId: profile.id,
      date: now,
      addReviews: 1,
      addMinutes: 1,
    );
    await _reloadUserProgress(profile);
    notifyListeners();
    return updated;
  }

  Future<void> updateAudioPreferences({
    String? ttsLocale,
    double? ttsRate,
  }) async {
    final current = _profile;
    if (current == null) return;
    final updated = current.copyWith(
      ttsLocale: ttsLocale ?? current.ttsLocale,
      ttsRate: ttsRate ?? current.ttsRate,
    );
    await progressRepository.saveProfile(updated);
    _profile = updated;
    await ttsService.configure(
      locale: updated.ttsLocale,
      speechRate: updated.ttsRate,
    );
    notifyListeners();
  }

  Future<void> resetAllProgress() async {
    final current = _profile;
    if (current == null) return;
    await progressRepository.resetProfileProgress(current.id);
    final resetProfile = current.copyWith(
      activeLevelId: _curriculum?.levels.first.id ?? 'level_1_pre_a1',
      placementCompleted: false,
    );
    await progressRepository.saveProfile(resetProfile);
    _profile = resetProfile;
    await _reloadUserProgress(resetProfile);
    notifyListeners();
  }
}
