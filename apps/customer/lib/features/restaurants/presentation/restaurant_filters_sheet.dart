import 'package:flutter/services.dart' show MaxLengthEnforcement;
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../domain/restaurant_filters.dart';

String cuisineLabel(AppLocalizations l, String code) => switch (code) {
  'azerbaijani' => l.cuisineAzerbaijani,
  'demo-azerbaijani' => l.cuisineDemoAzerbaijani,
  'grill' => l.cuisineGrill,
  _ => code,
};
String sortLabel(AppLocalizations l, RestaurantSort sort) => switch (sort) {
  RestaurantSort.rating => l.sortRating,
  RestaurantSort.priceAsc => l.sortPriceAsc,
  RestaurantSort.priceDesc => l.sortPriceDesc,
  RestaurantSort.distance => l.sortDistance,
};

/// Only editable sheet values: location/query are merged from current state.
class RestaurantFilterSelection {
  const RestaurantFilterSelection({
    this.minMinor,
    this.maxMinor,
    this.cuisine,
    this.discountOnly = false,
    this.sort,
  });
  final int? minMinor, maxMinor;
  final String? cuisine;
  final bool discountOnly;
  // Null means sorting was not edited; preserve a concurrent Near me opt-in.
  final RestaurantSort? sort;

  RestaurantFilters applyTo(
    RestaurantFilters current, {
    required String query,
  }) => RestaurantFilters(
    query: query,
    minMinor: minMinor,
    maxMinor: maxMinor,
    cuisine: cuisine,
    discountOnly: discountOnly,
    sort: sort ?? current.sort,
    location: current.location,
  );
}

class RestaurantFiltersSheet extends StatefulWidget {
  const RestaurantFiltersSheet({
    super.key,
    required this.filters,
    this.cuisineCodes = const {},
  });
  final RestaurantFilters filters;
  final Set<String> cuisineCodes;
  @override
  State<RestaurantFiltersSheet> createState() => _RestaurantFiltersSheetState();
}

class _RestaurantFiltersSheetState extends State<RestaurantFiltersSheet> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _min = TextEditingController(
    text: budgetInput(widget.filters.minMinor),
  );
  late final TextEditingController _max = TextEditingController(
    text: budgetInput(widget.filters.maxMinor),
  );
  late String? _cuisine = widget.filters.cuisine;
  late bool _discount = widget.filters.discountOnly;
  late RestaurantSort _sort = widget.filters.sort;
  bool _sortChanged = false;
  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  String? _validate(String? value) {
    final l = AppLocalizations.of(context);
    if (value != null && value.length > 10) return l.budgetInvalid;
    try {
      parseBudgetMinor(value ?? '');
      return null;
    } on FormatException {
      return l.budgetInvalid;
    }
  }

  bool _submitted = false;

  String? _validateMax(String? value) {
    final issue = _validate(value);
    if (issue != null || _validate(_min.text) != null) return issue;
    final min = parseBudgetMinor(_min.text),
        max = parseBudgetMinor(value ?? '');
    if (min != null && max != null && min > max) {
      return AppLocalizations.of(context).budgetRangeInvalid;
    }
    return null;
  }

  Widget _budget({required bool minimum}) {
    final l = AppLocalizations.of(context);
    return TextFormField(
      key: ValueKey(minimum ? 'min-budget' : 'max-budget'),
      controller: minimum ? _min : _max,
      decoration: InputDecoration(
        labelText: minimum ? l.budgetMin : l.budgetMax,
        errorMaxLines: 5,
      ),
      validator: minimum ? _validate : _validateMax,
      // Preserve pasted text for validation: stripping a sign or silently
      // truncating fractions would turn invalid input into a different price.
      maxLength: 10,
      maxLengthEnforcement: MaxLengthEnforcement.none,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );
  }

  void _apply() {
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      setState(() => _submitted = true);
      final first = invalid.first;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (first.mounted) {
          Scrollable.ensureVisible(first.context, alignment: 0.25);
        }
      });
      return;
    }
    final min = parseBudgetMinor(_min.text), max = parseBudgetMinor(_max.text);
    Navigator.pop(
      context,
      RestaurantFilterSelection(
        minMinor: min,
        maxMinor: max,
        cuisine: _cuisine,
        discountOnly: _discount,
        sort: _sortChanged ? _sort : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            autovalidateMode: _submitted
                ? AutovalidateMode.always
                : AutovalidateMode.disabled,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.filters,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: l.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(l.budgetPerPerson),
                const SizedBox(height: 12),
                if (MediaQuery.textScalerOf(context).scale(16) > 22 ||
                    MediaQuery.sizeOf(context).width < 360) ...[
                  _budget(minimum: true),
                  const SizedBox(height: 12),
                  _budget(minimum: false),
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _budget(minimum: true)),
                      const SizedBox(width: 12),
                      Expanded(child: _budget(minimum: false)),
                    ],
                  ),
                Text(l.cuisine, style: Theme.of(context).textTheme.titleMedium),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l.allCuisines),
                      selected: _cuisine == null,
                      onSelected: (_) => setState(() => _cuisine = null),
                    ),
                    for (final code in <String>{
                      'azerbaijani',
                      'grill',
                      ...widget.cuisineCodes,
                      ?widget.filters.cuisine,
                    })
                      ChoiceChip(
                        label: Text(cuisineLabel(l, code)),
                        selected: _cuisine == code,
                        onSelected: (on) =>
                            setState(() => _cuisine = on ? code : null),
                      ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.discountsOnly),
                  value: _discount,
                  onChanged: (v) => setState(() => _discount = v),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<RestaurantSort>(
                  initialValue: _sort,
                  itemHeight: null,
                  isDense: false,
                  decoration: InputDecoration(labelText: l.sortBy),
                  isExpanded: true,
                  items: [
                    for (final sort in RestaurantSort.values)
                      if (sort != RestaurantSort.distance ||
                          widget.filters.location != null)
                        DropdownMenuItem(
                          key: ValueKey('sort-option-${sort.name}'),
                          value: sort,
                          child: Text(sortLabel(l, sort)),
                        ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() {
                        _sort = v;
                        _sortChanged = true;
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('apply-filters'),
                    onPressed: _apply,
                    child: Text(l.applyFilters),
                  ),
                ),
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pop(
                      context,
                      const RestaurantFilterSelection(
                        sort: RestaurantSort.rating,
                      ),
                    ),
                    child: Text(l.resetFilters),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
