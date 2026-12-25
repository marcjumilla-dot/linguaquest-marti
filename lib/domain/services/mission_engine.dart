import '../models/progress_models.dart';

/// Builds gentle, healthy daily missions with zero punitive mechanics.
class MissionEngine {
  const MissionEngine();

  List<DailyMission> buildDailyMissions({
    required DailyActivity? todayActivity,
    required int dueSrsCount,
  }) {
    final lessons = todayActivity?.lessonsCompleted ?? 0;
    final reviews = todayActivity?.reviewsCompleted ?? 0;
    final minutes = todayActivity?.minutesPracticed ?? 0;

    return [
      DailyMission(
        id: 'mission_lesson',
        title: 'Completa 1 lección hoy',
        current: lessons.clamp(0, 1),
        target: 1,
        iconName: 'explore',
      ),
      DailyMission(
        id: 'mission_review',
        title: dueSrsCount > 0
            ? 'Repasa 4 palabras del baúl'
            : 'Practica 4 tarjetas de vocabulario',
        current: reviews.clamp(0, 4),
        target: 4,
        iconName: 'replay',
      ),
      DailyMission(
        id: 'mission_minutes',
        title: 'Dedica 5 minutos al inglés',
        current: minutes.clamp(0, 5),
        target: 5,
        iconName: 'timer',
      ),
    ];
  }
}
