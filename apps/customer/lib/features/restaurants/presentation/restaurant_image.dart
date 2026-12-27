import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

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
      child: const CustomPaint(key: ValueKey('resto-plate'), painter: _Plate()),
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

/// Same geometric plate as docs/design/render.py; not a stock restaurant photo.
class _Plate extends CustomPainter {
  const _Plate();
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .36;
    final brush = Paint();
    canvas.drawCircle(center, radius, brush..color = AppTheme.white);
    canvas.drawCircle(center, radius * .78, brush..color = AppTheme.plate);
    for (var i = 0; i < 6; i++) {
      final point =
          center + Offset.fromDirection(i * math.pi / 3, radius * .42);
      final rect = Rect.fromCenter(
        center: point,
        width: radius * .44,
        height: radius * .32,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius * .12)),
        brush..color = i.isOdd ? AppTheme.forest : AppTheme.herb,
      );
    }
    canvas.drawCircle(center, radius * .15, brush..color = AppTheme.apricot);
  }

  @override
  bool shouldRepaint(_Plate oldDelegate) => false;
}
