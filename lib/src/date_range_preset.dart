import 'package:flutter/material.dart';

import 'search_filter_strings.dart';

/// Common date filter presets used across ledger, notes, quiz, and scanner apps.
enum SmartDatePreset {
  allTime,
  today,
  yesterday,
  last7Days,
  thisMonth,
  custom,
}

/// Resolves [SmartDatePreset] values into inclusive calendar bounds.
class SmartDatePresetResolver {
  const SmartDatePresetResolver._();

  static String labelOf(
    SmartDatePreset preset,
    SearchFilterStrings strings,
  ) {
    switch (preset) {
      case SmartDatePreset.allTime:
        return strings.allDatesLabel;
      case SmartDatePreset.today:
        return strings.todayLabel;
      case SmartDatePreset.yesterday:
        return strings.yesterdayLabel;
      case SmartDatePreset.last7Days:
        return strings.last7DaysLabel;
      case SmartDatePreset.thisMonth:
        return strings.thisMonthLabel;
      case SmartDatePreset.custom:
        return strings.customDateLabel;
    }
  }

  /// Checks whether [timestamp] falls inside [preset] (or [customRange] when
  /// [preset] is [SmartDatePreset.custom]) relative to [now].
  static bool matches({
    required DateTime timestamp,
    required SmartDatePreset preset,
    required DateTime now,
    DateTimeRange? customRange,
  }) {
    if (preset == SmartDatePreset.allTime) return true;
    final startOfToday = DateTime(now.year, now.month, now.day);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);

    switch (preset) {
      case SmartDatePreset.allTime:
        return true;
      case SmartDatePreset.today:
        return !timestamp.isBefore(startOfToday) &&
            !timestamp.isAfter(endOfToday);
      case SmartDatePreset.yesterday:
        final startYesterday = startOfToday.subtract(const Duration(days: 1));
        final endYesterday =
            startOfToday.subtract(const Duration(milliseconds: 1));
        return !timestamp.isBefore(startYesterday) &&
            !timestamp.isAfter(endYesterday);
      case SmartDatePreset.last7Days:
        final start7 = startOfToday.subtract(const Duration(days: 6));
        return !timestamp.isBefore(start7) && !timestamp.isAfter(endOfToday);
      case SmartDatePreset.thisMonth:
        final startMonth = DateTime(now.year, now.month, 1);
        return !timestamp.isBefore(startMonth) &&
            !timestamp.isAfter(endOfToday);
      case SmartDatePreset.custom:
        if (customRange == null) return true;
        final start = DateTime(
          customRange.start.year,
          customRange.start.month,
          customRange.start.day,
        );
        final end = DateTime(
          customRange.end.year,
          customRange.end.month,
          customRange.end.day,
          23,
          59,
          59,
          999,
        );
        return !timestamp.isBefore(start) && !timestamp.isAfter(end);
    }
  }
}

/// Named sorting option with localized English & Bengali labels.
@immutable
class SmartSortOption<T> {
  const SmartSortOption({
    required this.id,
    required this.labelEn,
    required this.labelBn,
    required this.comparator,
  });

  final String id;
  final String labelEn;
  final String labelBn;
  final Comparator<T> comparator;

  String label({required bool isBangla}) => isBangla ? labelBn : labelEn;
}
