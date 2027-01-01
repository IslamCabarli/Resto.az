import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../menu/presentation/cart_controller.dart';
import '../../settings/presentation/language_picker.dart';
import '../data/location_service.dart';
import '../domain/restaurant_filters.dart';
import 'restaurant_card.dart';
import 'restaurant_filters_sheet.dart';
import 'restaurant_list_controller.dart';

class RestaurantListScreen extends ConsumerStatefulWidget {
  const RestaurantListScreen({super.key});
  @override
  ConsumerState<RestaurantListScreen> createState() =>
      _RestaurantListScreenState();
}

class _RestaurantListScreenState extends ConsumerState<RestaurantListScreen> {
  late final TextEditingController _query = TextEditingController(
    text: ref.read(restaurantFiltersProvider).query,
  );
  Timer? _debounce;
  bool _locating = false;
  int _locationRequest = 0;
  int _sortRevision = 0;
  LocationIssue? _locationIssue;
  int _ownerRevision = 0;
  ModalRoute<dynamic>? _filterRoute;

  @override
  void initState() {
    super.initState();
    ref.listenManual(sessionProvider, (before, after) {
      if (!leftDiscoveryOwner(before, after)) return;
      _ownerRevision++;
      _debounce?.cancel();
      _query.clear();
      _locationRequest++;
      _locating = false;
      _locationIssue = null;
      // Dismiss only our own sheet, never an unrelated covering route.
      final sheet = _filterRoute;
      if (sheet != null && sheet.isActive) sheet.navigator?.removeRoute(sheet);
      setState(() {});
    });
  }

  @override
  void dispose() {
    _locationRequest++;
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref
          .read(restaurantFiltersProvider.notifier)
          .set(ref.read(restaurantFiltersProvider).withQuery(value));
    });
    setState(() {});
  }

  Future<void> _refresh() async {
    ref.invalidate(restaurantListProvider);
    try {
      await ref.read(restaurantListProvider.future);
    } catch (_) {
      /* Shown inline. */
    }
  }

  Future<void> _filters() async {
    // Include real cuisine codes (including LOCAL demo codes), without
    // losing the selected filter when a query returns an empty page.
    final cuisines = ref
        .read(restaurantListProvider)
        .asData
        ?.value
        .page
        .items
        .expand((restaurant) => restaurant.cuisines)
        .where((code) => code.trim().isNotEmpty)
        .toSet();
    final revision = _ownerRevision;
    final filters = ref.read(restaurantFiltersProvider);
    final result = await showModalBottomSheet<RestaurantFilterSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        final route = ModalRoute.of(sheetContext);
        if (!mounted || revision != _ownerRevision) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (route != null && route.isActive) {
              route.navigator?.removeRoute(route);
            }
          });
          return const SizedBox.shrink();
        }
        _filterRoute = route;
        return RestaurantFiltersSheet(
          filters: filters,
          cuisineCodes: cuisines ?? const {},
        );
      },
    );
    _filterRoute = null;
    if (result != null && mounted && revision == _ownerRevision) {
      // Neither a pending search nor a completed location lookup belongs to
      // the sheet snapshot. Merge only the fields the sheet actually edits.
      _debounce?.cancel();
      if (result.sort != null) {
        _sortRevision++;
      }
      ref
          .read(restaurantFiltersProvider.notifier)
          .set(
            result.applyTo(
              ref.read(restaurantFiltersProvider),
              query: _query.text,
            ),
          );
    }
  }

  Future<void> _location() async {
    if (_locating) return;
    final current = ref.read(restaurantFiltersProvider);
    if (current.location != null) {
      ref
          .read(restaurantFiltersProvider.notifier)
          .set(current.withLocation(null));
      setState(() => _locationIssue = null);
      return;
    }
    final request = ++_locationRequest;
    final sortRevision = _sortRevision;
    setState(() {
      _locating = true;
      _locationIssue = null;
    });
    try {
      final coordinates = await ref.read(locationServiceProvider).locate();
      if (!mounted || request != _locationRequest) return;
      ref
          .read(restaurantFiltersProvider.notifier)
          .set(
            ref
                .read(restaurantFiltersProvider)
                .withLocation(
                  coordinates,
                  // A sort explicitly applied after Near me must win over its late fix.
                  nearbyFirst: sortRevision == _sortRevision,
                ),
          );
    } on LocationFailure catch (failure) {
      if (mounted && request == _locationRequest) {
        setState(() => _locationIssue = failure.issue);
      }
    } catch (_) {
      if (mounted && request == _locationRequest) {
        setState(() => _locationIssue = LocationIssue.unavailable);
      }
    } finally {
      if (mounted && request == _locationRequest) {
        setState(() => _locating = false);
      }
    }
  }

  void _resetSearch() {
    _query.clear();
    _debounce?.cancel();
    setState(() {
      _locationRequest++; // Ignore a GPS result arriving after explicit reset.
      _locating = false;
      _locationIssue = null;
    });
    ref.read(restaurantFiltersProvider.notifier).set(const RestaurantFilters());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final filters = ref.watch(restaurantFiltersProvider);
    final results = ref.watch(restaurantListProvider);
    final signedIn = ref.watch(sessionProvider).asData?.value != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          l.appName,
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
        actions: [
          if (ref.watch(cartProvider.select((cart) => cart.lines.isNotEmpty)))
            IconButton(
              tooltip: l.cart,
              onPressed: () => context.pushNamed('cart'),
              icon: const Icon(AppTheme.cartIcon),
            ),
          if (!signedIn)
            TextButton(
              onPressed: () => context.pushNamed('phone'),
              child: Text(l.signIn),
            ),
          IconButton(
            tooltip: l.profile,
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.pushNamed('profile'),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.margin,
                  12,
                  AppTheme.margin,
                  12,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.welcomeTitle,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(l.guestNotice),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Expanded(child: LanguagePicker()),
                          const SizedBox(width: 12),
                          IconButton.filled(
                            key: const ValueKey('scan-table'),
                            tooltip: l.scanTable,
                            onPressed: () => context.pushNamed('scan'),
                            icon: const Icon(AppTheme.scanIcon),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        // Recreate editing state (including undo history).
                        key: ValueKey(_ownerRevision),
                        children: [
                          Expanded(
                            child: TextField(
                              key: const ValueKey('restaurant-search'),
                              controller: _query,
                              maxLength: 100,
                              textInputAction: TextInputAction.search,
                              onChanged: _search,
                              onSubmitted: (value) {
                                _debounce?.cancel();
                                ref
                                    .read(restaurantFiltersProvider.notifier)
                                    .set(
                                      ref
                                          .read(restaurantFiltersProvider)
                                          .withQuery(value),
                                    );
                              },
                              decoration: InputDecoration(
                                labelText: l.searchRestaurants,
                                counterText: '',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _query.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: l.clearSearch,
                                        onPressed: () {
                                          _query.clear();
                                          _debounce?.cancel();
                                          _search('');
                                        },
                                        icon: const Icon(Icons.clear),
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            key: const ValueKey('open-filters'),
                            tooltip: l.filters,
                            onPressed: _filters,
                            icon: Icon(
                              filters.hasFilters
                                  ? Icons.filter_alt
                                  : Icons.tune,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: _locating ? null : _location,
                            icon: _locating
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Icon(
                                    filters.location == null
                                        ? Icons.near_me_outlined
                                        : Icons.location_on,
                                  ),
                            label: Text(
                              filters.location == null
                                  ? l.nearMe
                                  : l.locationEnabled,
                            ),
                          ),
                          if (filters.hasFilters)
                            ActionChip(
                              label: Text(l.filtersActive),
                              onPressed: _filters,
                            ),
                        ],
                      ),
                      if (_locationIssue != null)
                        Text(switch (_locationIssue!) {
                          LocationIssue.disabled => l.locationDisabled,
                          LocationIssue.denied => l.locationDenied,
                          LocationIssue.deniedForever =>
                            l.locationDeniedForever,
                          LocationIssue.unavailable => l.locationUnavailable,
                        }, style: Theme.of(context).textTheme.bodySmall),
                      if (filters.location == null && _locationIssue == null)
                        Text(
                          l.locationOptional,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ),
              ...results.when(
                skipLoadingOnRefresh: false,
                skipLoadingOnReload: false,
                loading: () => [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(48),
                      child: Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: l.loadingRestaurants,
                        ),
                      ),
                    ),
                  ),
                ],
                error: (error, _) => [
                  _message(
                    context,
                    errorMessage(l, error),
                    Icons.wifi_off_outlined,
                    l.retry,
                    _refresh,
                  ),
                ],
                data: (data) => data.page.items.isEmpty
                    ? [
                        _message(
                          context,
                          l.noRestaurants,
                          Icons.search_off,
                          l.resetSearch,
                          _resetSearch,
                        ),
                      ]
                    : [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 8,
                            ),
                            child: Text(
                              l.restaurantsFound(data.page.meta.total),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.margin,
                          ),
                          sliver: SliverList.builder(
                            itemCount: data.page.items.length,
                            itemBuilder: (_, index) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: RestaurantCard(
                                restaurant: data.page.items[index],
                                showDistance: filters.location != null,
                              ),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                if (data.pageError != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Text(
                                      errorMessage(l, data.pageError!),
                                    ),
                                  ),
                                if (data.loadingMore)
                                  CircularProgressIndicator(
                                    semanticsLabel: l.loadingRestaurants,
                                  )
                                else if (data.hasMore)
                                  OutlinedButton(
                                    key: const ValueKey('load-more'),
                                    onPressed: () => ref
                                        .read(restaurantListProvider.notifier)
                                        .loadMore(),
                                    child: Text(
                                      data.pageError == null
                                          ? l.loadMore
                                          : l.retry,
                                    ),
                                  )
                                else
                                  Text(l.endOfResults),
                              ],
                            ),
                          ),
                        ),
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _message(
    BuildContext context,
    String message,
    IconData icon,
    String action,
    VoidCallback onPressed,
  ) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(icon, size: 48),
          const SizedBox(height: 16),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onPressed, child: Text(action)),
        ],
      ),
    ),
  );
}
