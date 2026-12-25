/// Curriculum domain models decoupled from UI and persistence.
/// All content is loaded declaratively from assets/content/*.json.
library;

enum ExerciseType {
  listenChoose('listen_choose'),
  matchPairs('match_pairs'),
  sentenceBuilder('sentence_builder'),
  fillBlank('fill_blank'),
  shortReading('short_reading'),
  speakRepeat('speak_repeat');

  const ExerciseType(this.jsonValue);
  final String jsonValue;

  static ExerciseType fromJson(String value) {
    for (final type in ExerciseType.values) {
      if (type.jsonValue == value) return type;
    }
    throw FormatException('Unsupported exercise type: $value');
  }
}

class ContentManifest {
  const ContentManifest({
    required this.schemaVersion,
    required this.placementTestFile,
    required this.levelFiles,
  });

  final int schemaVersion;
  final String placementTestFile;
  final List<String> levelFiles;

  factory ContentManifest.fromJson(Map<String, dynamic> json) {
    return ContentManifest(
      schemaVersion: json['schemaVersion'] as int,
      placementTestFile: json['placementTestFile'] as String,
      levelFiles: (json['levelFiles'] as List<dynamic>).cast<String>(),
    );
  }
}

class CourseLevel {
  const CourseLevel({
    required this.schemaVersion,
    required this.id,
    required this.cefr,
    required this.order,
    required this.title,
    required this.subtitle,
    required this.accentColorHex,
    required this.units,
  });

  final int schemaVersion;
  final String id;
  final String cefr;
  final int order;
  final String title;
  final String subtitle;
  final String accentColorHex;
  final List<CourseUnit> units;

  int get totalLessons =>
      units.fold(0, (sum, unit) => sum + unit.lessons.length);

  factory CourseLevel.fromJson(Map<String, dynamic> json) {
    final units = (json['units'] as List<dynamic>)
        .map((e) => CourseUnit.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return CourseLevel(
      schemaVersion: json['schemaVersion'] as int,
      id: json['id'] as String,
      cefr: json['cefr'] as String,
      order: json['order'] as int,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      accentColorHex: json['accentColor'] as String,
      units: units,
    );
  }
}

class CourseUnit {
  const CourseUnit({
    required this.id,
    required this.order,
    required this.title,
    required this.titleEs,
    required this.icon,
    required this.lessons,
  });

  final String id;
  final int order;
  final String title;
  final String titleEs;
  final String icon;
  final List<Lesson> lessons;

  factory CourseUnit.fromJson(Map<String, dynamic> json) {
    final lessons = (json['lessons'] as List<dynamic>)
        .map((e) => Lesson.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return CourseUnit(
      id: json['id'] as String,
      order: json['order'] as int,
      title: json['title'] as String,
      titleEs: json['titleEs'] as String,
      icon: json['icon'] as String,
      lessons: lessons,
    );
  }
}

class Lesson {
  const Lesson({
    required this.id,
    required this.order,
    required this.title,
    required this.titleEs,
    required this.estimatedMinutes,
    required this.vocabulary,
    required this.exercises,
  });

  final String id;
  final int order;
  final String title;
  final String titleEs;
  final int estimatedMinutes;
  final List<VocabItem> vocabulary;
  final List<Exercise> exercises;

  factory Lesson.fromJson(Map<String, dynamic> json) {
    return Lesson(
      id: json['id'] as String,
      order: json['order'] as int,
      title: json['title'] as String,
      titleEs: json['titleEs'] as String,
      estimatedMinutes: json['estimatedMinutes'] as int,
      vocabulary: (json['vocabulary'] as List<dynamic>)
          .map((e) => VocabItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      exercises: (json['exercises'] as List<dynamic>)
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class VocabItem {
  const VocabItem({
    required this.id,
    required this.word,
    required this.translation,
    required this.exampleEn,
    required this.exampleEs,
    this.audioAsset,
  });

  final String id;
  final String word;
  final String translation;
  final String exampleEn;
  final String exampleEs;
  final String? audioAsset;

  factory VocabItem.fromJson(Map<String, dynamic> json) {
    return VocabItem(
      id: json['id'] as String,
      word: json['word'] as String,
      translation: json['translation'] as String,
      exampleEn: json['exampleEn'] as String,
      exampleEs: json['exampleEs'] as String,
      audioAsset: json['audioAsset'] as String?,
    );
  }
}

class MatchPair {
  const MatchPair({
    required this.left,
    required this.right,
  });

  final String left;
  final String right;

  factory MatchPair.fromJson(Map<String, dynamic> json) {
    return MatchPair(
      left: json['left'] as String,
      right: json['right'] as String,
    );
  }
}

class Exercise {
  const Exercise({
    required this.id,
    required this.type,
    required this.promptEs,
    required this.hintEs,
    this.ttsText,
    this.audioAsset,
    this.readingText,
    this.questionEn,
    this.sentenceWithBlank,
    this.options = const [],
    this.correctIndex,
    this.pairs = const [],
    this.wordBank = const [],
    this.correctSentence,
    this.targetPhrase,
    this.translationEs,
    this.vocabIds = const [],
  });

  final String id;
  final ExerciseType type;
  final String promptEs;
  final String hintEs;
  final String? ttsText;
  final String? audioAsset;
  final String? readingText;
  final String? questionEn;
  final String? sentenceWithBlank;
  final List<String> options;
  final int? correctIndex;
  final List<MatchPair> pairs;
  final List<String> wordBank;
  final String? correctSentence;
  final String? targetPhrase;
  final String? translationEs;
  final List<String> vocabIds;

  factory Exercise.fromJson(Map<String, dynamic> json) {
    return Exercise(
      id: json['id'] as String,
      type: ExerciseType.fromJson(json['type'] as String),
      promptEs: json['promptEs'] as String,
      hintEs: json['hintEs'] as String,
      ttsText: json['ttsText'] as String?,
      audioAsset: json['audioAsset'] as String?,
      readingText: json['readingText'] as String?,
      questionEn: json['questionEn'] as String?,
      sentenceWithBlank: json['sentenceWithBlank'] as String?,
      options: (json['options'] as List<dynamic>?)?.cast<String>() ?? const [],
      correctIndex: json['correctIndex'] as int?,
      pairs: (json['pairs'] as List<dynamic>?)
              ?.map((e) => MatchPair.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      wordBank:
          (json['wordBank'] as List<dynamic>?)?.cast<String>() ?? const [],
      correctSentence: json['correctSentence'] as String?,
      targetPhrase: json['targetPhrase'] as String?,
      translationEs: json['translationEs'] as String?,
      vocabIds:
          (json['vocabIds'] as List<dynamic>?)?.cast<String>() ?? const [],
    );
  }
}

class PlacementQuestion {
  const PlacementQuestion({
    required this.id,
    required this.levelId,
    required this.cefr,
    required this.exercise,
  });

  final String id;
  final String levelId;
  final String cefr;
  final Exercise exercise;

  factory PlacementQuestion.fromJson(Map<String, dynamic> json) {
    return PlacementQuestion(
      id: json['id'] as String,
      levelId: json['levelId'] as String,
      cefr: json['cefr'] as String,
      exercise: Exercise.fromJson(json['exercise'] as Map<String, dynamic>),
    );
  }
}

class PlacementTest {
  const PlacementTest({
    required this.schemaVersion,
    required this.title,
    required this.descriptionEs,
    required this.questions,
  });

  final int schemaVersion;
  final String title;
  final String descriptionEs;
  final List<PlacementQuestion> questions;

  factory PlacementTest.fromJson(Map<String, dynamic> json) {
    return PlacementTest(
      schemaVersion: json['schemaVersion'] as int,
      title: json['title'] as String,
      descriptionEs: json['descriptionEs'] as String,
      questions: (json['questions'] as List<dynamic>)
          .map((e) => PlacementQuestion.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
