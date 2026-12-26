import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../data/staff_menu_repository.dart';
import '../domain/staff_menu.dart';
import 'menu_editor.dart';

/// Kept inside the authenticated board (not a route above it): loss of
/// membership, logout or backgrounding removes the editor and cancels I/O.
class MenuPanel extends ConsumerStatefulWidget {
  const MenuPanel(this.venue, this.onDenied, {super.key});
  final int venue;
  final void Function(AppError) onDenied;
  @override
  ConsumerState<MenuPanel> createState() => _MenuPanelState();
}

class _MenuPanelState extends ConsumerState<MenuPanel> {
  StaffMenu? menu;
  CancelToken? pending;
  int? selected;
  StaffItem? target;
  bool editing = false, archiving = false, saved = false;
  AppError? error;
  bool get busy => pending != null;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    pending?.cancel();
    super.dispose();
  }

  void resetEditor() {
    editing = false;
    archiving = false;
    target = null;
    error = null;
    saved = false;
  }

  Future<void> load({
    Future<void> Function(StaffMenuRepository, CancelToken)? write,
  }) async {
    if (busy) return;
    final token = CancelToken();
    setState(() {
      pending = token;
      error = null;
      saved = false;
    });
    final repo = ref.read(staffMenuProvider);
    bool writing = write != null;
    try {
      if (write != null) {
        await write(repo, token);
        if (!mounted) return;
        writing = false;
      }
      final fresh = await repo.load(widget.venue, token);
      if (!mounted) return;
      setState(() {
        resetEditor();
        menu = fresh;
        saved = write != null;
      });
    } catch (e) {
      if (!mounted || token.isCancelled) return;
      final failure = e is AppError ? e : const AppError('unexpected');
      if (failure.status == 401 || (!writing && failure.status == 403)) {
        widget.onDenied(failure);
        return;
      }
      setState(() {
        if (failure.status != 422 || !writing) {
          resetEditor();
          menu = null;
        }
        error = writing && (failure.status == null || failure.status! >= 500)
            ? const AppError('menu_uncertain')
            : failure;
      });
    } finally {
      if (mounted) setState(() => pending = null);
    }
  }

  String problem(AppLocalizations l, AppError e) => switch (e.status) {
    403 => l.menuForbidden,
    404 || 409 || 412 => l.menuChanged,
    422 => l.menuInvalid,
    429 => l.limited,
    _ =>
      e.code == 'network'
          ? l.menuOffline
          : e.code == 'menu_uncertain'
          ? l.menuUnsure
          : l.failure,
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final view = menu;
    if (view == null) {
      return Center(
        child: busy
            ? const CircularProgressIndicator()
            : SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(problem(l, error!), textAlign: TextAlign.center),
                    FilledButton(
                      onPressed: () => load(),
                      child: Text(l.refresh),
                    ),
                  ],
                ),
              ),
      );
    }
    if (view.categories.isEmpty) return Center(child: Text(l.menuEmpty));
    final group = view.categories.firstWhere(
      (c) => c.id == selected,
      orElse: () => view.categories.first,
    );
    return Column(
      children: [
        if (busy) const LinearProgressIndicator(),
        if (error != null)
          Text(
            problem(l, error!),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (saved) Semantics(liveRegion: true, child: Text(l.menuSaved)),
        if (editing)
          Expanded(
            child: MenuEditor(
              item: target,
              category: group,
              busy: busy,
              save: (values) => load(
                write: (repo, cancel) =>
                    repo.save(widget.venue, group.id, target, values, cancel),
              ),
              close: () => setState(resetEditor),
            ),
          )
        else if (archiving)
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      target!.label(locale),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(l.archivePrompt, textAlign: TextAlign.center),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      children: [
                        TextButton(
                          onPressed: busy ? null : () => setState(resetEditor),
                          child: Text(l.menuCancel),
                        ),
                        FilledButton(
                          key: const ValueKey('confirm-archive'),
                          onPressed: busy
                              ? null
                              : () => load(
                                  write: (repo, cancel) =>
                                      repo.archive(target!, cancel),
                                ),
                          child: Text(l.archiveItem),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          )
        else ...[
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      for (final category in view.categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(category.name),
                            selected: group.id == category.id,
                            onSelected: busy
                                ? null
                                : (_) => setState(() {
                                    resetEditor();
                                    selected = category.id;
                                  }),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (view.canEdit)
                IconButton(
                  key: const ValueKey('menu-add'),
                  tooltip: l.newItem,
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          resetEditor();
                          selected = group.id;
                          editing = true;
                        }),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              IconButton(
                key: const ValueKey('menu-reload'),
                tooltip: l.refresh,
                onPressed: busy ? null : () => load(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          Expanded(
            child: ListView.builder(
              key: PageStorageKey(group.id),
              padding: const EdgeInsets.all(12),
              itemCount: group.items.length,
              itemBuilder: (context, i) {
                final item = group.items[i], dish = item.dish;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 18,
                        runSpacing: 10,
                        children: [
                          SizedBox(
                            width: 252,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.label(locale),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    Text(
                                      formatMoney(
                                        dish.unitMinor,
                                        locale: locale,
                                      ),
                                    ),
                                    if (dish.discountPercent != null)
                                      Text('−${dish.discountPercent}%'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (item.archived)
                            Text(l.archivedItem)
                          else ...[
                            OutlinedButton(
                              key: ValueKey('menu-toggle-${item.id}'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(162, 58),
                              ),
                              onPressed: busy
                                  ? null
                                  : () => load(
                                      write: (repo, token) => repo.save(
                                        widget.venue,
                                        group.id,
                                        item,
                                        {'is_available': !dish.available},
                                        token,
                                      ),
                                    ),
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                children: [
                                  Icon(
                                    dish.available
                                        ? Icons.toggle_on
                                        : Icons.toggle_off,
                                    size: 38,
                                  ),
                                  Text(dish.available ? l.inStock : l.soldOut),
                                ],
                              ),
                            ),
                            if (view.canEdit)
                              Wrap(
                                children: [
                                  IconButton(
                                    key: ValueKey('menu-edit-${item.id}'),
                                    tooltip: l.editItem,
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: busy
                                        ? null
                                        : () => setState(() {
                                            resetEditor();
                                            selected = group.id;
                                            target = item;
                                            editing = true;
                                          }),
                                  ),
                                  IconButton(
                                    key: ValueKey('menu-archive-${item.id}'),
                                    tooltip: l.archiveItem,
                                    icon: const Icon(Icons.archive_outlined),
                                    onPressed: busy
                                        ? null
                                        : () => setState(() {
                                            resetEditor();
                                            target = item;
                                            archiving = true;
                                          }),
                                  ),
                                ],
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
