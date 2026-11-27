import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'date_range_preset.dart';
import 'smart_query_matcher.dart';

/// Decoupled controller managing debounced search text, persistent recent
/// searches, date-range filters, category tags, and sorting.
class SmartSearchFilterController<T> extends ChangeNotifier {
  SmartSearchFilterController({
    this.prefsKey = 'smart_search_recent_v1',
    this.maxRecentSearches = 8,
    this.debounceDuration = const Duration(milliseconds: 220),
    this.sortOptions = const <Never>[],
    String? initialSortId,
    DateTime Function()? clock,
  })  : _activeSortId = initialSortId,
        _clock = clock ?? DateTime.now;

  final String prefsKey;
  final int maxRecentSearches;
  final Duration debounceDuration;
  final List<SmartSortOption<T>> sortOptions;
  final DateTime Function() _clock;

  SharedPreferences? _prefs;
  Timer? _debounceTimer;

  String _rawQuery = '';
  String _debouncedQuery = '';
  SmartDatePreset _datePreset = SmartDatePreset.allTime;
  DateTimeRange? _customDateRange;
  String? _selectedCategory;
  String? _activeSortId;
  List<String> _recentSearches = const <String>[];

  String get rawQuery => _rawQuery;
  String get query => _debouncedQuery;
  SmartDatePreset get datePreset => _datePreset;
  DateTimeRange? get customDateRange => _customDateRange;
  String? get selectedCategory => _selectedCategory;
  String? get activeSortId => _activeSortId;
  List<String> get recentSearches => List<String>.unmodifiable(_recentSearches);

  SmartSortOption<T>? get activeSortOption {
    final target = _activeSortId;
    if (target == null) return null;
    for (final opt in sortOptions) {
      if (opt.id == target) return opt;
    }
    return null;
  }

  /// Number of non-default filters currently active (excluding search query).
  int get activeFilterCount {
    var count = 0;
    if (_datePreset != SmartDatePreset.allTime) count++;
    if (_selectedCategory != null && _selectedCategory!.isNotEmpty) count++;
    if (_activeSortId != null &&
        sortOptions.isNotEmpty &&
        _activeSortId != sortOptions.first.id) {
      count++;
    }
    return count;
  }

  bool get hasAnyFilterOrQuery =>
      _debouncedQuery.trim().isNotEmpty || activeFilterCount > 0;

  /// Loads persisted recent search queries from [SharedPreferences].
  Future<void> init({SharedPreferences? prefs}) async {
    _prefs = prefs ?? await SharedPreferences.getInstance();
    final stored = _prefs?.getStringList(prefsKey);
    if (stored != null) {
      _recentSearches = stored
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(maxRecentSearches)
          .toList(growable: false);
      notifyListeners();
    }
  }

  /// Updates the search text with optional debounce.
  void setQuery(String value, {bool immediate = false}) {
    _rawQuery = value;
    _debounceTimer?.cancel();
    if (immediate || debounceDuration <= Duration.zero) {
      if (_debouncedQuery != value) {
        _debouncedQuery = value;
      }
      notifyListeners();
      return;
    }
    notifyListeners();
    _debounceTimer = Timer(debounceDuration, () {
      _debouncedQuery = _rawQuery;
      notifyListeners();
    });
  }

  /// Saves a non-empty query to the persistent recent-searches list.
  Future<void> commitRecentSearch([String? queryOverride]) async {
    final candidate = (queryOverride ?? _rawQuery).trim();
    if (candidate.isEmpty) return;
    final updated = <String>[
      candidate,
      ..._recentSearches.where(
        (existing) => existing.toLowerCase() != candidate.toLowerCase(),
      ),
    ].take(maxRecentSearches).toList(growable: false);
    _recentSearches = updated;
    await _prefs?.setStringList(prefsKey, updated);
    notifyListeners();
  }

  Future<void> removeRecentSearch(String term) async {
    _recentSearches =
        _recentSearches.where((e) => e != term).toList(growable: false);
    await _prefs?.setStringList(prefsKey, _recentSearches);
    notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    _recentSearches = const <String>[];
    await _prefs?.remove(prefsKey);
    notifyListeners();
  }

  void setDatePreset(SmartDatePreset preset, {DateTimeRange? customRange}) {
    _datePreset = preset;
    if (preset == SmartDatePreset.custom) {
      _customDateRange = customRange;
    } else {
      _customDateRange = null;
    }
    notifyListeners();
  }

  void setCategory(String? category) {
    _selectedCategory =
        (category == null || category.trim().isEmpty) ? null : category.trim();
    notifyListeners();
  }

  void setSortId(String? sortId) {
    _activeSortId = sortId;
    notifyListeners();
  }

  void resetAllFilters({bool clearQuery = true}) {
    _debounceTimer?.cancel();
    if (clearQuery) {
      _rawQuery = '';
      _debouncedQuery = '';
    }
    _datePreset = SmartDatePreset.allTime;
    _customDateRange = null;
    _selectedCategory = null;
    _activeSortId = sortOptions.isEmpty ? null : sortOptions.first.id;
    notifyListeners();
  }

  /// Applies date, category, Bangla-safe query matching, and active sorting to
  /// [source].
  List<T> apply(
    List<T> source, {
    required List<String> Function(T item) fieldsOf,
    DateTime? Function(T item)? dateOf,
    String? Function(T item)? categoryOf,
  }) {
    final now = _clock();
    final filtered = source.where((item) {
      if (_selectedCategory != null && categoryOf != null) {
        if (categoryOf(item) != _selectedCategory) return false;
      }
      if (_datePreset != SmartDatePreset.allTime && dateOf != null) {
        final ts = dateOf(item);
        if (ts == null) return false;
        if (!SmartDatePresetResolver.matches(
          timestamp: ts,
          preset: _datePreset,
          now: now,
          customRange: _customDateRange,
        )) {
          return false;
        }
      }
      return true;
    }).toList(growable: false);

    final searched = SmartQueryMatcher.filterAndRank<T>(
      items: filtered,
      query: _debouncedQuery,
      fieldsOf: fieldsOf,
    );

    final sortOpt = activeSortOption;
    if (sortOpt == null) {
      return searched;
    }
    final sorted = List<T>.of(searched)..sort(sortOpt.comparator);
    return sorted;
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
