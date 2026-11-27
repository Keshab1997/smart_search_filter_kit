import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_search_filter_kit/smart_search_filter_kit.dart';

class _ExpenseEntry {
  const _ExpenseEntry({
    required this.title,
    required this.amountText,
    required this.category,
    required this.amount,
    required this.date,
  });

  final String title;
  final String amountText;
  final String category;
  final double amount;
  final DateTime date;
}

void main() {
  final fixedNow = DateTime(2026, 11, 28, 14, 30);
  final sampleItems = <_ExpenseEntry>[
    _ExpenseEntry(
      title: 'মুদি বাজার চিনি',
      amountText: '₹৫০০',
      category: 'food',
      amount: 500,
      date: DateTime(2026, 11, 28, 10, 0),
    ),
    _ExpenseEntry(
      title: 'Electricity Bill',
      amountText: '₹1,250',
      category: 'utility',
      amount: 1250,
      date: DateTime(2026, 11, 25, 9, 0),
    ),
    _ExpenseEntry(
      title: 'Old October Note',
      amountText: '₹200',
      category: 'misc',
      amount: 200,
      date: DateTime(2026, 10, 10, 8, 0),
    ),
  ];

  group('SmartQueryMatcher & SmartSearchFilterController', () {
    test('matches English query 500 against Bangla ₹৫০০ and vice versa', () {
      final matchedByAscii = SmartQueryMatcher.filterAndRank<_ExpenseEntry>(
        items: sampleItems,
        query: '500',
        fieldsOf: (e) => <String>[e.title, e.amountText],
      );
      expect(matchedByAscii.length, 1);
      expect(matchedByAscii.first.title, 'মুদি বাজার চিনি');

      final matchedByBangla = SmartQueryMatcher.filterAndRank<_ExpenseEntry>(
        items: sampleItems,
        query: '১২৫০',
        fieldsOf: (e) => <String>[e.title, e.amountText],
      );
      expect(matchedByBangla.length, 1);
      expect(matchedByBangla.first.title, 'Electricity Bill');
    });

    test('applies date presets, category filters, recent searches & sorting',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final controller = SmartSearchFilterController<_ExpenseEntry>(
        debounceDuration: Duration.zero,
        clock: () => fixedNow,
        sortOptions: <SmartSortOption<_ExpenseEntry>>[
          SmartSortOption<_ExpenseEntry>(
            id: 'newest',
            labelEn: 'Newest first',
            labelBn: 'নতুন আগে',
            comparator: (a, b) => b.date.compareTo(a.date),
          ),
          SmartSortOption<_ExpenseEntry>(
            id: 'high_amount',
            labelEn: 'Highest amount',
            labelBn: 'বেশি টাকা আগে',
            comparator: (a, b) => b.amount.compareTo(a.amount),
          ),
        ],
        initialSortId: 'newest',
      );
      await controller.init();

      controller.setDatePreset(SmartDatePreset.thisMonth);
      controller.setSortId('high_amount');
      final novSorted = controller.apply(
        sampleItems,
        fieldsOf: (e) => <String>[e.title, e.amountText],
        dateOf: (e) => e.date,
        categoryOf: (e) => e.category,
      );
      expect(novSorted.length, 2);
      expect(novSorted.first.amount, 1250);
      expect(controller.activeFilterCount, 2);

      await controller.commitRecentSearch('চিনি');
      await controller.commitRecentSearch('Electricity');
      expect(controller.recentSearches, <String>['Electricity', 'চিনি']);
    });
  });

  group('SmartSearchBar & SmartDateFilterStrip widgets', () {
    testWidgets('renders recent chips, filters by Today, and opens sort sheet',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'smart_search_recent_v1': <String>['৫০০'],
      });
      final controller = SmartSearchFilterController<_ExpenseEntry>(
        debounceDuration: Duration.zero,
        clock: () => fixedNow,
        sortOptions: <SmartSortOption<_ExpenseEntry>>[
          SmartSortOption<_ExpenseEntry>(
            id: 'newest',
            labelEn: 'Newest',
            labelBn: 'নতুন আগে',
            comparator: (a, b) => b.date.compareTo(a.date),
          ),
          SmartSortOption<_ExpenseEntry>(
            id: 'high',
            labelEn: 'Highest',
            labelBn: 'বেশি টাকা আগে',
            comparator: (a, b) => b.amount.compareTo(a.amount),
          ),
        ],
        initialSortId: 'newest',
      );
      await controller.init();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                SmartSearchBar<_ExpenseEntry>(
                  controller: controller,
                  isBangla: true,
                ),
                SmartDateFilterStrip<_ExpenseEntry>(
                  controller: controller,
                  isBangla: true,
                ),
              ],
            ),
          ),
        ),
      );

      // Tap recent search chip '৫০০'
      await tester.tap(find.text('৫০০'));
      await tester.pump();
      expect(controller.query, '৫০০');

      // Tap 'আজ' (Today) date filter chip
      await tester.tap(find.text('আজ'));
      await tester.pump();
      expect(controller.datePreset, SmartDatePreset.today);

      // Open sort bottom sheet and choose 'বেশি টাকা আগে'
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('বেশি টাকা আগে'));
      await tester.pumpAndSettle();
      expect(controller.activeSortId, 'high');
    });
  });
}
