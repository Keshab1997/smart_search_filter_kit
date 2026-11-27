/// Pure-Dart search normalizer and multi-token scorer that treats Bengali
/// (`০-৯`), Devanagari (`०-९`), and ASCII (`0-9`) numerals equivalently.
class SmartQueryMatcher {
  const SmartQueryMatcher._();

  static const int _banglaZero = 0x09E6;
  static const int _banglaNine = 0x09EF;
  static const int _devanagariZero = 0x0966;
  static const int _devanagariNine = 0x096F;
  static const int _asciiZero = 0x30;

  /// Normalizes case, localized digits (`০-৯` -> `0-9`), currency symbols, and
  /// grouping commas for consistent matching.
  static String normalize(String input) {
    if (input.isEmpty) return '';
    final buffer = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      if (rune >= _banglaZero && rune <= _banglaNine) {
        buffer.writeCharCode(_asciiZero + (rune - _banglaZero));
      } else if (rune >= _devanagariZero && rune <= _devanagariNine) {
        buffer.writeCharCode(_asciiZero + (rune - _devanagariZero));
      } else if (rune == 0x2C) {
        // Ignore grouping commas so "1,250" matches "1250" or "১২৫০".
        continue;
      } else {
        buffer.writeCharCode(rune);
      }
    }
    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Splits a user query into normalized search tokens.
  static List<String> tokenize(String query) {
    final norm = normalize(query);
    if (norm.isEmpty) return const <String>[];
    return norm.split(' ').where((t) => t.isNotEmpty).toList(growable: false);
  }

  /// Computes a match score (`> 0` if all query tokens match across [fields],
  /// `0` if any token fails to match).
  static int scoreMatch({
    required List<String> tokens,
    required List<String> fields,
  }) {
    if (tokens.isEmpty) return 1;
    final normalizedFields = fields.map(normalize).toList(growable: false);
    final combined = normalizedFields.join(' ');
    var totalScore = 0;

    for (final token in tokens) {
      if (!combined.contains(token)) {
        return 0;
      }
      var bestTokenScore = 1;
      for (final field in normalizedFields) {
        if (field.startsWith(token)) {
          bestTokenScore = 3;
          break;
        }
        if (field.contains(' $token')) {
          bestTokenScore = 2;
        }
      }
      totalScore += bestTokenScore;
    }
    return totalScore;
  }

  /// Filters and ranks [items] against [query], preserving original order when
  /// [query] is blank or when two items tie in relevance score.
  static List<T> filterAndRank<T>({
    required List<T> items,
    required String query,
    required List<String> Function(T item) fieldsOf,
  }) {
    final tokens = tokenize(query);
    if (tokens.isEmpty) {
      return List<T>.of(items);
    }

    final scored = <_ScoredItem<T>>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final score = scoreMatch(tokens: tokens, fields: fieldsOf(item));
      if (score > 0) {
        scored.add(_ScoredItem<T>(item: item, score: score, index: i));
      }
    }

    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.index.compareTo(b.index);
    });

    return scored.map((e) => e.item).toList(growable: false);
  }
}

class _ScoredItem<T> {
  const _ScoredItem({
    required this.item,
    required this.score,
    required this.index,
  });

  final T item;
  final int score;
  final int index;
}
