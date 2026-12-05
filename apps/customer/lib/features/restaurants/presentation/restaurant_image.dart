import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/generated/app_localizations.dart';

class RestaurantImage extends StatelessWidget {
  const RestaurantImage({super.key, required this.url, required this.height});
  final String? url;
  final double height;
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url ?? '');
    final l = AppLocalizations.of(context);
    Widget placeholder() => ColoredBox(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Center(
        child: Icon(
          Icons.restaurant_outlined,
          size: 48,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Semantics(
        label: l.restaurantPhoto,
        image: true,
        child: ExcludeSemantics(
          child:
              uri == null ||
                  !uri.hasAuthority ||
                  uri.userInfo.isNotEmpty ||
                  !['https', 'http'].contains(uri.scheme)
              ? placeholder()
              : Image.network(
                  uri.toString(),
                  fit: BoxFit.cover,
                  // Null progress can also mean 'not started': keep a visible
                  // placeholder until the first decoded frame is available.
                  frameBuilder: (_, child, frame, _) =>
                      frame == null ? placeholder() : child,
                  errorBuilder: (_, _, _) => placeholder(),
                  loadingBuilder: (_, child, progress) =>
                      progress == null ? child : placeholder(),
                ),
        ),
      ),
    );
  }
}
