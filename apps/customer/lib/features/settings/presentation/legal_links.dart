import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../restaurants/data/restaurant_links.dart' show linkLauncherProvider;

enum _Page { privacy, terms }

class LegalLinks extends ConsumerStatefulWidget {
  const LegalLinks({super.key, required this.enabled});
  final bool enabled;

  @override
  ConsumerState<LegalLinks> createState() => _LegalLinksState();
}

class _LegalLinksState extends ConsumerState<LegalLinks> {
  bool opening = false;

  Future<void> open(_Page page) async {
    if (opening || !widget.enabled) return;
    setState(() => opening = true);
    var launched = false;
    try {
      // Only the configured API origin. Never forward session headers, input,
      // the API path, discovery override, table links or return destinations.
      final api = Uri.parse(ref.read(configProvider).apiBaseUrl);
      if (api.scheme == 'https') {
        final uri = api.replace(
          path: '/${page.name}',
          fragment: Localizations.localeOf(context).languageCode,
        );
        launched = await ref
            .read(linkLauncherProvider)
            .launch(uri, LaunchMode.externalApplication);
      }
    } catch (_) {
      // Neither platform errors nor URL details belong in diagnostics or UI.
    } finally {
      if (mounted) setState(() => opening = false);
    }
    if (!mounted || launched || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).linkUnavailable)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (final page in _Page.values)
          TextButton(
            key: ValueKey('legal-${page.name}'),
            onPressed: widget.enabled && !opening ? () => open(page) : null,
            child: Text(
              page == _Page.privacy ? l.privacyPolicy : l.termsOfUse,
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }
}
