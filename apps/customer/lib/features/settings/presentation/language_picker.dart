import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/error_message.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/l10n/generated/app_localizations.dart';

class LanguagePicker extends ConsumerStatefulWidget {
  const LanguagePicker({super.key, this.saveToProfile});
  final Future<void> Function(String)? saveToProfile;
  @override
  ConsumerState<LanguagePicker> createState() => _LanguagePickerState();
}

class _LanguagePickerState extends ConsumerState<LanguagePicker> {
  bool _saving = false;
  int _reset = 0;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      isExpanded: true,
      key: ValueKey(
        _reset == 0
            ? ref.watch(localeProvider).languageCode
            : '${ref.watch(localeProvider).languageCode}-$_reset',
      ),
      initialValue: ref.watch(localeProvider).languageCode,
      decoration: InputDecoration(labelText: l10n.language),
      items: [
        DropdownMenuItem(value: 'az', child: Text(l10n.languageAz)),
        DropdownMenuItem(value: 'en', child: Text(l10n.languageEn)),
        DropdownMenuItem(value: 'ru', child: Text(l10n.languageRu)),
      ],
      onChanged: _saving
          ? null
          : (value) async {
              if (value == null) return;
              setState(() => _saving = true);
              try {
                final save = widget.saveToProfile;
                if (save != null) {
                  try {
                    await save(value);
                  } catch (error) {
                    _reset++;
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(errorMessage(l10n, error))),
                      );
                    }
                    return;
                  }
                }
                if (mounted) {
                  await ref.read(localeProvider.notifier).select(value);
                }
              } catch (_) {
                _reset++;
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(l10n.errorStorage)));
                }
              } finally {
                if (mounted) setState(() => _saving = false);
              }
            },
    );
  }
}
