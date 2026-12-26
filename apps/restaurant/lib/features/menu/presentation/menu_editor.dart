import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../domain/staff_menu.dart';

class MenuEditor extends StatefulWidget {
  const MenuEditor({
    super.key,
    required this.item,
    required this.category,
    required this.save,
    required this.close,
    required this.busy,
  });
  final StaffItem? item;
  final StaffCategory category;
  final ValueChanged<Map<String, Object?>> save;
  final VoidCallback close;
  final bool busy;

  @override
  State<MenuEditor> createState() => _MenuEditorState();
}

class _MenuEditorState extends State<MenuEditor> {
  static const locales = LocaleController.supported;
  late final names = {
    for (final code in locales)
      code: TextEditingController(text: widget.item?.names[code]),
  };
  late final descriptions = {
    for (final code in locales)
      code: TextEditingController(text: widget.item?.descriptions[code]),
  };
  late final price = TextEditingController(
    text: widget.item == null
        ? ''
        : formatMoney(widget.item!.dish.priceMinor).split(' ').first,
  );
  late final sale = TextEditingController(
    text: widget.item?.dish.discountPercent?.toString(),
  );
  bool available = true;
  bool invalid = false;

  @override
  void dispose() {
    for (final c in [...names.values, ...descriptions.values, price, sale]) {
      c.dispose();
    }
    super.dispose();
  }

  void submit() {
    final old = widget.item;
    final minor = parseMenuPrice(price.text);
    final raw = sale.text.trim();
    final percent = RegExp(r'^[0-9]{1,2}$').hasMatch(raw)
        ? int.parse(raw)
        : null;
    final labels = {
      for (final code in locales)
        if (names[code]!.text.trim().isNotEmpty) code: names[code]!.text.trim(),
    };
    final texts = {
      for (final code in locales)
        if (labels.containsKey(code)) code: descriptions[code]!.text.trim(),
    };
    if (minor == null ||
        !labels.containsKey('az') ||
        labels.values.any((value) => value.runes.length > 255) ||
        locales.any(
          (code) =>
              !labels.containsKey(code) &&
              descriptions[code]!.text.trim().isNotEmpty,
        ) ||
        raw.isNotEmpty && (percent == null || percent < 1 || percent > 90)) {
      setState(() => invalid = true);
      return;
    }
    // Do not recreate an unchanged sale: it may have its own expiry window.
    final change = <String, Object?>{
      if (old == null ||
          labels.length != old.names.length ||
          labels.keys.any((k) => labels[k] != old.names[k]))
        'name': labels,
      if (old == null ||
          texts.keys.any((k) => texts[k] != (old.descriptions[k] ?? '')))
        'description': texts,
      if (old == null || old.dish.priceMinor != minor) 'price_minor': minor,
      if (old == null) 'is_available': available,
      if (old != null && old.dish.discountPercent != percent)
        'discount_percent': percent,
    };
    if (change.isEmpty) {
      widget.close();
      return;
    }
    setState(() => invalid = false);
    widget.save(change);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget field(
      String key,
      String label,
      TextEditingController controller, {
      bool numeric = false,
      String? hint,
    }) => TextField(
      key: ValueKey(key),
      controller: controller,
      enabled: !widget.busy,
      keyboardType: numeric
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        helperText: hint,
        helperMaxLines: 3,
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${widget.category.name} · ${widget.item == null ? l.newItem : l.editItem}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          field('menu-price', l.dishPrice, price, numeric: true),
          if (widget.item != null) ...[
            const SizedBox(height: 14),
            field(
              'menu-sale',
              l.salePercent,
              sale,
              numeric: true,
              hint: l.saleHint,
            ),
          ] else
            SwitchListTile(
              title: Text(available ? l.inStock : l.soldOut),
              value: available,
              onChanged: widget.busy
                  ? null
                  : (v) => setState(() => available = v),
            ),
          for (final code in locales) ...[
            const SizedBox(height: 14),
            field(
              'menu-name-$code',
              '${l.dishName} · ${code.toUpperCase()}${code == 'az' ? ' *' : ''}',
              names[code]!,
            ),
            const SizedBox(height: 12),
            field(
              'menu-description-$code',
              '${l.dishDescription} · ${code.toUpperCase()}',
              descriptions[code]!,
            ),
          ],
          if (invalid)
            Text(
              names['az']!.text.trim().isEmpty ? l.requiredAz : l.menuInvalid,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: [
              FilledButton(
                key: const ValueKey('menu-save'),
                onPressed: widget.busy ? null : submit,
                child: Text(l.saveItem),
              ),
              TextButton(
                onPressed: widget.busy ? null : widget.close,
                child: Text(l.menuCancel),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
