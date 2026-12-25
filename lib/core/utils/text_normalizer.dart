import 'dart:math';

/// Utility functions for normalizing English text and computing tolerant
/// similarity scores for pronunciation and sentence evaluation.
class TextNormalizer {
  TextNormalizer._();

  static const Map<String, String> _contractions = {
    "i'm": 'i am',
    "you're": 'you are',
    "he's": 'he is',
    "she's": 'she is',
    "it's": 'it is',
    "we're": 'we are',
    "they're": 'they are',
    "i've": 'i have',
    "you've": 'you have',
    "we've": 'we have',
    "they've": 'they have',
    "don't": 'do not',
    "doesn't": 'does not',
    "didn't": 'did not',
    "can't": 'cannot',
    "won't": 'will not',
    "isn't": 'is not',
    "aren't": 'are not',
    "wasn't": 'was not',
    "weren't": 'were not',
    "haven't": 'have not',
    "hasn't": 'has not',
    "let's": 'let us',
    "that's": 'that is',
    "there's": 'there is',
    "what's": 'what is',
    "where's": 'where is',
  };

  /// Normalizes English text for forgiving comparison:
  /// lowercases, unifies apostrophes, expands common contractions,
  /// strips punctuation, and collapses whitespace.
  static String normalize(String input) {
    var text = input
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('`', "'")
        .trim();

    // Expand common contractions word-by-word before stripping punctuation.
    final rawTokens = text.split(RegExp(r'\s+'));
    final expanded = <String>[];
    for (final raw in rawTokens) {
      final cleanToken = raw.replaceAll(RegExp(r"[^a-z0-9']"), '');
      if (cleanToken.isEmpty) continue;
      final mapped = _contractions[cleanToken];
      if (mapped != null) {
        expanded.addAll(mapped.split(' '));
      } else {
        expanded.add(cleanToken.replaceAll("'", ''));
      }
    }

    return expanded.join(' ').trim();
  }

  /// Splits normalized text into non-empty tokens.
  static List<String> tokenize(String input) {
    final norm = normalize(input);
    if (norm.isEmpty) return const [];
    return norm.split(' ');
  }

  /// Computes Levenshtein edit distance between two strings.
  static int levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);

    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = min(
          min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      for (var j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length];
  }

  /// Returns a similarity score in [0.0, 1.0] combining character similarity
  /// and word overlap so young learners are not penalized for minor slips.
  static double similarity(String expected, String actual) {
    final normExpected = normalize(expected);
    final normActual = normalize(actual);

    if (normExpected.isEmpty && normActual.isEmpty) return 1.0;
    if (normExpected.isEmpty || normActual.isEmpty) return 0.0;
    if (normExpected == normActual) return 1.0;

    final maxLen = max(normExpected.length, normActual.length);
    final charScore = 1.0 - (levenshteinDistance(normExpected, normActual) / maxLen);

    final expTokens = normExpected.split(' ');
    final actTokens = normActual.split(' ').toSet();
    final matchedTokens = expTokens.where(actTokens.contains).length;
    final wordScore = matchedTokens / expTokens.length;

    return (charScore * 0.55) + (wordScore * 0.45);
  }
}
