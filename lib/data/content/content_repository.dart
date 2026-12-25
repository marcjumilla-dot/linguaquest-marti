import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/models/curriculum_models.dart';

/// Abstraction for loading raw JSON strings so curriculum loading can be
/// verified both from Flutter asset bundles and directly from disk in tests.
abstract class RawContentSource {
  Future<String> loadString(String assetPath);
}

class AssetBundleContentSource implements RawContentSource {
  AssetBundleContentSource([AssetBundle? bundle])
      : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  @override
  Future<String> loadString(String assetPath) => _bundle.loadString(assetPath);
}

class LoadedCurriculum {
  LoadedCurriculum({
    required this.manifest,
    required this.levels,
    required this.placementTest,
  }) {
    for (final level in levels) {
      levelById[level.id] = level;
      for (final unit in level.units) {
        for (final lesson in unit.lessons) {
          lessonById[lesson.id] = lesson;
          lessonToLevelId[lesson.id] = level.id;
          lessonToUnit[lesson.id] = unit;
          for (final vocab in lesson.vocabulary) {
            vocabById[vocab.id] = vocab;
            vocabToLevelId[vocab.id] = level.id;
          }
        }
      }
    }
  }

  final ContentManifest manifest;
  final List<CourseLevel> levels;
  final PlacementTest placementTest;

  final Map<String, CourseLevel> levelById = {};
  final Map<String, Lesson> lessonById = {};
  final Map<String, String> lessonToLevelId = {};
  final Map<String, CourseUnit> lessonToUnit = {};
  final Map<String, VocabItem> vocabById = {};
  final Map<String, String> vocabToLevelId = {};
}

/// Loads and indexes all curriculum content from assets/content/*.json.
class ContentRepository {
  ContentRepository({RawContentSource? source})
      : _source = source ?? AssetBundleContentSource();

  static const String manifestPath = 'assets/content/content_manifest.json';

  final RawContentSource _source;

  Future<LoadedCurriculum> loadAll() async {
    final manifestRaw = await _source.loadString(manifestPath);
    final manifestJson = jsonDecode(manifestRaw) as Map<String, dynamic>;
    final manifest = ContentManifest.fromJson(manifestJson);

    final levels = <CourseLevel>[];
    for (final file in manifest.levelFiles) {
      final levelRaw = await _source.loadString('assets/content/$file');
      final levelJson = jsonDecode(levelRaw) as Map<String, dynamic>;
      levels.add(CourseLevel.fromJson(levelJson));
    }
    levels.sort((a, b) => a.order.compareTo(b.order));

    final placementRaw =
        await _source.loadString('assets/content/${manifest.placementTestFile}');
    final placementJson = jsonDecode(placementRaw) as Map<String, dynamic>;
    final placementTest = PlacementTest.fromJson(placementJson);

    return LoadedCurriculum(
      manifest: manifest,
      levels: levels,
      placementTest: placementTest,
    );
  }
}
