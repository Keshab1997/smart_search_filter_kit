# `smart_search_filter_kit`

Bangla-digit-safe search, persistent recent searches, date-range filter strip, and sort sheet for Flutter (`EN` + `বাংলা`):

- **`SmartQueryMatcher`**: Bidirectional Bangla (`০-৯`) ↔ English (`0-9`) search normalization with multi-token ranking (`'500'` matches `'₹৫০০'` and vice versa).
- **`SmartSearchFilterController<T>`**: Debounced query state, `SharedPreferences`-backed recent search chips, date presets (`today`, `last7Days`, `thisMonth`, `custom`), category tags, and comparators.
- **`SmartSearchBar`, `SmartDateFilterStrip` & `SmartSortBottomSheet`**: Material 3 theme-driven widgets (`Theme.of(context).colorScheme`).
