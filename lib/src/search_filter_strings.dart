import 'package:flutter/foundation.dart';

/// Localized strings for [smart_search_filter_kit] (`en` and `bn`).
@immutable
class SearchFilterStrings {
  const SearchFilterStrings({
    required this.searchHint,
    required this.clearSearchTooltip,
    required this.sortTooltip,
    required this.recentSearchesLabel,
    required this.clearRecentLabel,
    required this.allDatesLabel,
    required this.todayLabel,
    required this.yesterdayLabel,
    required this.last7DaysLabel,
    required this.thisMonthLabel,
    required this.customDateLabel,
    required this.sortSheetTitle,
    required this.resetFiltersLabel,
  });

  const SearchFilterStrings.en()
      : searchHint = 'Search...',
        clearSearchTooltip = 'Clear search',
        sortTooltip = 'Sort items',
        recentSearchesLabel = 'Recent',
        clearRecentLabel = 'Clear',
        allDatesLabel = 'All',
        todayLabel = 'Today',
        yesterdayLabel = 'Yesterday',
        last7DaysLabel = 'Last 7 days',
        thisMonthLabel = 'This month',
        customDateLabel = 'Custom range',
        sortSheetTitle = 'Sort by',
        resetFiltersLabel = 'Reset filters';

  const SearchFilterStrings.bn()
      : searchHint = 'খুঁজুন...',
        clearSearchTooltip = 'সার্চ মুছুন',
        sortTooltip = 'সাজান',
        recentSearchesLabel = 'সাম্প্রতিক',
        clearRecentLabel = 'মুছুন',
        allDatesLabel = 'সব',
        todayLabel = 'আজ',
        yesterdayLabel = 'গতকাল',
        last7DaysLabel = 'গত ৭ দিন',
        thisMonthLabel = 'এই মাস',
        customDateLabel = 'তারিখ বেছে নিন',
        sortSheetTitle = 'সাজানোর ক্রম',
        resetFiltersLabel = 'ফিল্টার রিসেট';

  factory SearchFilterStrings.of({required bool isBangla}) => isBangla
      ? const SearchFilterStrings.bn()
      : const SearchFilterStrings.en();

  final String searchHint;
  final String clearSearchTooltip;
  final String sortTooltip;
  final String recentSearchesLabel;
  final String clearRecentLabel;
  final String allDatesLabel;
  final String todayLabel;
  final String yesterdayLabel;
  final String last7DaysLabel;
  final String thisMonthLabel;
  final String customDateLabel;
  final String sortSheetTitle;
  final String resetFiltersLabel;
}
