import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:resto_core/resto_core.dart';

double contrast(Color a, Color b) {
  final values = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (values.last + .05) / (values.first + .05);
}

void main() {
  for (final theme in [AppTheme.light, AppTheme.dark]) {
    test(
      '${theme.brightness} readable surfaces, buttons, chips and lane headers',
      () {
        final c = theme.colorScheme;
        final chip = theme.chipTheme.labelStyle!.color! as WidgetStateColor;
        for (final (ink, background) in [
          (c.onSurface, c.surface),
          (c.onSurface, theme.cardTheme.color!),
          (c.primary, c.surface),
          (c.primary, c.primaryContainer),
          (c.onPrimary, c.primary),
          (c.onPrimaryContainer, c.primaryContainer),
          (c.onSurface, c.tertiaryContainer),
          (
            chip.resolve({WidgetState.selected}),
            theme.chipTheme.selectedColor!,
          ),
          (chip.resolve({}), theme.chipTheme.backgroundColor!),
          for (final lane in [
            AppTheme.freshLane,
            AppTheme.preparingLane,
            AppTheme.forest,
          ])
            (AppTheme.white, lane),
        ]) {
          expect(
            contrast(ink, background),
            greaterThanOrEqualTo(4.5),
            reason: '$ink / $background',
          );
        }
        expect(
          theme.filledButtonTheme.style!.minimumSize!.resolve({})!.height,
          54,
        );
      },
    );
  }
}
