/// User progress, local profile, spaced repetition, and healthy mission models.
library;

class UserProfile {
  const UserProfile({
    required this.id,
    required this.nickname,
    required this.avatarId,
    required this.activeLevelId,
    required this.placementCompleted,
    required this.ttsLocale,
    required this.ttsRate,
    required this.createdAt,
  });

  final String id;
  final String nickname;
  final String avatarId;
  final String activeLevelId;
  final bool placementCompleted;
  final String ttsLocale;
  final double ttsRate;
  final DateTime createdAt;

  UserProfile copyWith({
    String? nickname,
    String? avatarId,
    String? activeLevelId,
    bool? placementCompleted,
    String? ttsLocale,
    double? ttsRate,
  }) {
    return UserProfile(
      id: id,
      nickname: nickname ?? this.nickname,
      avatarId: avatarId ?? this.avatarId,
      activeLevelId: activeLevelId ?? this.activeLevelId,
      placementCompleted: placementCompleted ?? this.placementCompleted,
      ttsLocale: ttsLocale ?? this.ttsLocale,
      ttsRate: ttsRate ?? this.ttsRate,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'nickname': nickname,
        'avatar_id': avatarId,
        'active_level_id': activeLevelId,
        'placement_completed': placementCompleted ? 1 : 0,
        'tts_locale': ttsLocale,
        'tts_rate': ttsRate,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory UserProfile.fromMap(Map<String, Object?> map) {
    return UserProfile(
      id: map['id'] as String,
      nickname: map['nickname'] as String,
      avatarId: map['avatar_id'] as String,
      activeLevelId: map['active_level_id'] as String,
      placementCompleted: (map['placement_completed'] as int) == 1,
      ttsLocale: map['tts_locale'] as String,
      ttsRate: (map['tts_rate'] as num).toDouble(),
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}

class LessonProgress {
  const LessonProgress({
    required this.profileId,
    required this.lessonId,
    required this.bestScore,
    required this.stars,
    required this.attempts,
    required this.completedAt,
  });

  final String profileId;
  final String lessonId;
  final int bestScore;
  final int stars;
  final int attempts;
  final DateTime completedAt;

  Map<String, Object?> toMap() => {
        'profile_id': profileId,
        'lesson_id': lessonId,
        'best_score': bestScore,
        'stars': stars,
        'attempts': attempts,
        'completed_at': completedAt.millisecondsSinceEpoch,
      };

  factory LessonProgress.fromMap(Map<String, Object?> map) {
    return LessonProgress(
      profileId: map['profile_id'] as String,
      lessonId: map['lesson_id'] as String,
      bestScore: map['best_score'] as int,
      stars: map['stars'] as int,
      attempts: map['attempts'] as int,
      completedAt:
          DateTime.fromMillisecondsSinceEpoch(map['completed_at'] as int),
    );
  }
}

class SrsCard {
  const SrsCard({
    required this.profileId,
    required this.vocabId,
    required this.levelId,
    required this.box,
    required this.nextReviewAt,
    this.lastReviewedAt,
    required this.correctStreak,
  });

  final String profileId;
  final String vocabId;
  final String levelId;
  final int box; // 1..5 (Leitner)
  final DateTime nextReviewAt;
  final DateTime? lastReviewedAt;
  final int correctStreak;

  bool isDue(DateTime now) => !nextReviewAt.isAfter(now);

  Map<String, Object?> toMap() => {
        'profile_id': profileId,
        'vocab_id': vocabId,
        'level_id': levelId,
        'box': box,
        'next_review_at': nextReviewAt.millisecondsSinceEpoch,
        'last_reviewed_at': lastReviewedAt?.millisecondsSinceEpoch,
        'correct_streak': correctStreak,
      };

  factory SrsCard.fromMap(Map<String, Object?> map) {
    final last = map['last_reviewed_at'] as int?;
    return SrsCard(
      profileId: map['profile_id'] as String,
      vocabId: map['vocab_id'] as String,
      levelId: map['level_id'] as String,
      box: map['box'] as int,
      nextReviewAt:
          DateTime.fromMillisecondsSinceEpoch(map['next_review_at'] as int),
      lastReviewedAt:
          last == null ? null : DateTime.fromMillisecondsSinceEpoch(last),
      correctStreak: map['correct_streak'] as int,
    );
  }
}

class DailyActivity {
  const DailyActivity({
    required this.profileId,
    required this.dateKey,
    required this.lessonsCompleted,
    required this.reviewsCompleted,
    required this.minutesPracticed,
  });

  final String profileId;
  final String dateKey; // YYYY-MM-DD
  final int lessonsCompleted;
  final int reviewsCompleted;
  final int minutesPracticed;

  Map<String, Object?> toMap() => {
        'profile_id': profileId,
        'date_key': dateKey,
        'lessons_completed': lessonsCompleted,
        'reviews_completed': reviewsCompleted,
        'minutes_practiced': minutesPracticed,
      };

  factory DailyActivity.fromMap(Map<String, Object?> map) {
    return DailyActivity(
      profileId: map['profile_id'] as String,
      dateKey: map['date_key'] as String,
      lessonsCompleted: map['lessons_completed'] as int,
      reviewsCompleted: map['reviews_completed'] as int,
      minutesPracticed: map['minutes_practiced'] as int,
    );
  }

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}

class DailyMission {
  const DailyMission({
    required this.id,
    required this.title,
    required this.current,
    required this.target,
    required this.iconName,
  });

  final String id;
  final String title;
  final int current;
  final int target;
  final String iconName;

  bool get isCompleted => current >= target;

  double get progress => target <= 0 ? 1.0 : (current / target).clamp(0.0, 1.0);
}
