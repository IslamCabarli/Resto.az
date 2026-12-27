import 'package:material_ui/material_ui.dart';

/// Resto's approved palette. The apricot accent is decorative, not text on white.
abstract final class AppTheme {
  static const forest = Color(0xFF125C45);
  static const cream = Color(0xFFF7F8F2);
  static const mint = Color(0xFFE4EEE6);
  static const ink = Color(0xFF18241F);
  static const apricot = Color(0xFFF3B46B);
  static const plate = Color(0xFFEFF3E8);
  static const herb = Color(0xFF91AE78);
  static const white = Colors.white;
  static const freshLane = Color(0xFF854615);
  static const preparingLane = Color(0xFF304F75);
  static const laneTitle = TextStyle(
    color: white,
    fontSize: 18,
    fontWeight: FontWeight.bold,
  );
  static const margin = 24.0;
  static const cardRadius = BorderRadius.all(Radius.circular(20));
  static const controlRadius = BorderRadius.all(Radius.circular(16));
  static const controlHeight = 54.0;
  static const iconSize = 24.0;
  static const scanIcon = Icons.qr_code_scanner;
  static const cartIcon = Icons.shopping_bag_outlined;
  static const doneIcon = Icons.check_circle;
  static const waitingIcon = Icons.radio_button_unchecked;
  static const alertIcon = Icons.notifications_active_outlined;

  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final night = brightness == Brightness.dark;
    final paper = night ? const Color(0xFF101B16) : cream;
    final card = night ? const Color(0xFF20312A) : white;
    final text = night ? cream : ink;
    final primary = night ? const Color(0xFF94E0BD) : forest;
    final container = night ? const Color(0xFF254837) : mint;
    final colors = ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: forest,
      primary: primary,
      onPrimary: night ? ink : white,
      primaryContainer: container,
      onPrimaryContainer: night ? cream : forest,
      secondaryContainer: container,
      onSecondaryContainer: night ? cream : forest,
      surface: paper,
      onSurface: text,
      surfaceContainerLow: card,
    );
    // Use the platform's system typeface, including Cyrillic and Azerbaijani.
    final base = ThemeData(colorScheme: colors);
    final type = base.textTheme.apply(bodyColor: text, displayColor: text);
    final shape = const RoundedRectangleBorder(borderRadius: controlRadius);
    return base.copyWith(
      textTheme: type.copyWith(
        headlineSmall: type.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
        ),
        titleLarge: type.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 21,
        ),
        titleMedium: type.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      scaffoldBackgroundColor: paper,
      appBarTheme: AppBarTheme(
        backgroundColor: paper,
        foregroundColor: text,
        iconTheme: IconThemeData(color: primary, size: iconSize),
        titleTextStyle: type.titleLarge?.copyWith(fontWeight: FontWeight.w600),
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: const OutlineInputBorder(borderRadius: controlRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: controlRadius,
          borderSide: BorderSide(color: colors.outlineVariant),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, controlHeight),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, controlHeight),
          shape: shape,
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: container,
        selectedColor: primary,
        secondarySelectedColor: primary,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        checkmarkColor: colors.onPrimary,
        labelStyle: TextStyle(
          fontWeight: FontWeight.w600,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? colors.onPrimary
                : colors.onPrimaryContainer,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: cardRadius),
      ),
    );
  }
}
