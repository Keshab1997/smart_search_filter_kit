import 'package:flutter/material.dart';

import 'date_range_preset.dart';
import 'search_filter_controller.dart';
import 'search_filter_strings.dart';

/// Material 3 search input bar with recent-search chips and optional sort button.
class SmartSearchBar<T> extends StatefulWidget {
  const SmartSearchBar({
    super.key,
    required this.controller,
    this.isBangla = false,
    this.strings,
    this.hintText,
    this.showRecentChips = true,
    this.showSortButton = true,
  });

  final SmartSearchFilterController<T> controller;
  final bool isBangla;
  final SearchFilterStrings? strings;
  final String? hintText;
  final bool showRecentChips;
  final bool showSortButton;

  @override
  State<SmartSearchBar<T>> createState() => _SmartSearchBarState<T>();
}

class _SmartSearchBarState<T> extends State<SmartSearchBar<T>> {
  late final TextEditingController _textController;

  SearchFilterStrings get _strings =>
      widget.strings ?? SearchFilterStrings.of(isBangla: widget.isBangla);

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.controller.rawQuery);
    widget.controller.addListener(_syncFromController);
  }

  @override
  void didUpdateWidget(covariant SmartSearchBar<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncFromController);
      _textController.text = widget.controller.rawQuery;
      widget.controller.addListener(_syncFromController);
    }
  }

  void _syncFromController() {
    if (_textController.text != widget.controller.rawQuery) {
      _textController.value = TextEditingValue(
        text: widget.controller.rawQuery,
        selection: TextSelection.collapsed(
          offset: widget.controller.rawQuery.length,
        ),
      );
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFromController);
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strings = _strings;
    final hasSort =
        widget.showSortButton && widget.controller.sortOptions.isNotEmpty;
    final recents = widget.controller.recentSearches;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _textController,
                textInputAction: TextInputAction.search,
                onChanged: widget.controller.setQuery,
                onSubmitted: (value) {
                  widget.controller.setQuery(value, immediate: true);
                  widget.controller.commitRecentSearch(value);
                },
                decoration: InputDecoration(
                  hintText: widget.hintText ?? strings.searchHint,
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: scheme.surfaceContainerLow,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: scheme.outlineVariant),
                  ),
                  suffixIcon: widget.controller.rawQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: strings.clearSearchTooltip,
                          onPressed: () {
                            widget.controller.setQuery('', immediate: true);
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
              ),
            ),
            if (hasSort) ...<Widget>[
              const SizedBox(width: 8),
              Badge(
                isLabelVisible: widget.controller.activeFilterCount > 0,
                label: Text('${widget.controller.activeFilterCount}'),
                child: IconButton.filledTonal(
                  tooltip: strings.sortTooltip,
                  onPressed: () {
                    SmartSortBottomSheet.show<T>(
                      context,
                      controller: widget.controller,
                      isBangla: widget.isBangla,
                      strings: strings,
                    );
                  },
                  icon: const Icon(Icons.tune_rounded),
                ),
              ),
            ],
          ],
        ),
        if (widget.showRecentChips &&
            widget.controller.rawQuery.trim().isEmpty &&
            recents.isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                Text(
                  '${strings.recentSearchesLabel}:',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
                const SizedBox(width: 8),
                for (final term in recents) ...<Widget>[
                  InputChip(
                    label: Text(term),
                    onPressed: () {
                      widget.controller.setQuery(term, immediate: true);
                    },
                    onDeleted: () {
                      widget.controller.removeRecentSearch(term);
                    },
                  ),
                  const SizedBox(width: 6),
                ],
                TextButton(
                  onPressed: widget.controller.clearRecentSearches,
                  child: Text(strings.clearRecentLabel),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Horizontal 1-tap date filter strip (`All`, `Today`, `7 Days`, `This Month`, `Custom`).
class SmartDateFilterStrip<T> extends StatelessWidget {
  const SmartDateFilterStrip({
    super.key,
    required this.controller,
    this.presets = const <SmartDatePreset>[
      SmartDatePreset.allTime,
      SmartDatePreset.today,
      SmartDatePreset.last7Days,
      SmartDatePreset.thisMonth,
      SmartDatePreset.custom,
    ],
    this.isBangla = false,
    this.strings,
    this.firstPickerDate,
    this.lastPickerDate,
  });

  final SmartSearchFilterController<T> controller;
  final List<SmartDatePreset> presets;
  final bool isBangla;
  final SearchFilterStrings? strings;
  final DateTime? firstPickerDate;
  final DateTime? lastPickerDate;

  @override
  Widget build(BuildContext context) {
    final effectiveStrings =
        strings ?? SearchFilterStrings.of(isBangla: isBangla);

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: presets.map((preset) {
              final selected = controller.datePreset == preset;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: selected,
                  label: Text(
                    SmartDatePresetResolver.labelOf(preset, effectiveStrings),
                  ),
                  onSelected: (_) async {
                    if (preset == SmartDatePreset.custom) {
                      final now = DateTime.now();
                      final picked = await showDateRangePicker(
                        context: context,
                        firstDate: firstPickerDate ?? DateTime(now.year - 5),
                        lastDate: lastPickerDate ?? DateTime(now.year + 1),
                        initialDateRange: controller.customDateRange,
                      );
                      if (picked != null) {
                        controller.setDatePreset(
                          SmartDatePreset.custom,
                          customRange: picked,
                        );
                      }
                      return;
                    }
                    controller.setDatePreset(preset);
                  },
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

/// Material 3 modal bottom sheet for choosing a [SmartSortOption].
class SmartSortBottomSheet<T> extends StatelessWidget {
  const SmartSortBottomSheet({
    super.key,
    required this.controller,
    this.isBangla = false,
    this.strings,
  });

  final SmartSearchFilterController<T> controller;
  final bool isBangla;
  final SearchFilterStrings? strings;

  static Future<void> show<T>(
    BuildContext context, {
    required SmartSearchFilterController<T> controller,
    bool isBangla = false,
    SearchFilterStrings? strings,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SmartSortBottomSheet<T>(
        controller: controller,
        isBangla: isBangla,
        strings: strings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStrings =
        strings ?? SearchFilterStrings.of(isBangla: isBangla);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  effectiveStrings.sortSheetTitle,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                TextButton(
                  onPressed: () {
                    controller.resetAllFilters(clearQuery: false);
                    Navigator.of(context).pop();
                  },
                  child: Text(effectiveStrings.resetFiltersLabel),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final option in controller.sortOptions)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                leading: Icon(
                  controller.activeSortId == option.id
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: controller.activeSortId == option.id
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                title: Text(option.label(isBangla: isBangla)),
                onTap: () {
                  controller.setSortId(option.id);
                  Navigator.of(context).pop();
                },
              ),
          ],
        ),
      ),
    );
  }
}
