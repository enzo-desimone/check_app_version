import 'package:flutter/material.dart';

const _green = Color(0xFF2ED47A);
const _ink = Color(0xFF06362A);
const _night = Color(0xFF04231B);
const _hall = Color(0xFF0B4737);
const _paper = Color(0xFFFFFDF8);
const _coral = Color(0xFFFF5A3C);

/// A station with green walls: dark ink by day, and green light by night.
///
/// - `tertiaryContainer`: tickets, gates, and everything made of paper.
/// - `inverseSurface`: the hall behind the gate.
/// - `errorContainer`: the flaps, and the tickets that are refused.
ThemeData gateTheme(Brightness brightness) {
  final colors = switch (brightness) {
    Brightness.light => const ColorScheme.light(
      surface: _green,
      onSurface: _ink,
      onSurfaceVariant: _ink,
      surfaceContainerHigh: _paper,
      primary: _ink,
      onPrimary: _paper,
      primaryContainer: _paper,
      onPrimaryContainer: _ink,
      tertiaryContainer: _paper,
      onTertiaryContainer: _ink,
      inverseSurface: _ink,
      error: Color(0xFF8A1200),
      errorContainer: _coral,
      onErrorContainer: Color(0xFF2B0503),
    ),
    Brightness.dark => const ColorScheme.dark(
      surface: _night,
      onSurface: Color(0xFF86EDB4),
      onSurfaceVariant: Color(0xFF86EDB4),
      surfaceContainerHigh: _hall,
      primary: _green,
      onPrimary: _night,
      primaryContainer: _hall,
      onPrimaryContainer: Color(0xFF86EDB4),
      tertiaryContainer: _green,
      onTertiaryContainer: _night,
      inverseSurface: _hall,
      error: Color(0xFFFFA08E),
      errorContainer: _coral,
      onErrorContainer: Color(0xFF2B0503),
    ),
  };
  final base = ThemeData(
    colorScheme: colors,
    fontFamily: 'Libre Franklin',
    splashFactory: NoSplash.splashFactory,
  );
  final text = base.textTheme.apply(
    bodyColor: colors.onSurface,
    displayColor: colors.onSurface,
  );
  TextStyle? title(TextStyle? style) => style?.copyWith(
    fontFeatures: noLigatures,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );
  TextStyle? body(TextStyle? style, double size) => style?.copyWith(
    fontFeatures: noLigatures,
    fontSize: size,
    height: 1.4,
    letterSpacing: 0,
    fontWeight: FontWeight.w500,
  );
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(8)),
  );

  // The same outline marks the focused button everywhere.
  WidgetStateProperty<BorderSide?> focusOutline(Color color) =>
      WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: color, width: 3)
            : null,
      );

  return base.copyWith(
    textTheme: text.copyWith(
      headlineMedium: title(text.headlineMedium),
      headlineSmall: title(text.headlineSmall),
      titleLarge: title(text.titleLarge),
      titleMedium: title(text.titleMedium)?.copyWith(letterSpacing: -0.2),
      bodyLarge: body(text.bodyLarge, 17),
      bodyMedium: body(text.bodyMedium, 15),
      labelLarge: text.labelLarge?.copyWith(
        fontFeatures: noLigatures,
        fontSize: 15,
        letterSpacing: 0,
        fontWeight: FontWeight.w800,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.surfaceContainerHigh,
      shape: shape,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.surfaceContainerHigh,
    ),
    textSelectionTheme: TextSelectionThemeData(
      selectionColor: colors.primary.withValues(alpha: 0.35),
      selectionHandleColor: colors.primary,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: WidgetStatePropertyAll(
        colors.onSurface.withValues(alpha: 0.7),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(48, 48),
        disabledBackgroundColor: colors.primary.withValues(alpha: 0.14),
        disabledForegroundColor: colors.onSurface.withValues(alpha: 0.8),
      ).copyWith(side: focusOutline(colors.surface)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: shape,
        foregroundColor: colors.onSurface,
        minimumSize: const Size(48, 48),
      ).copyWith(side: focusOutline(colors.onSurface)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        shape: const WidgetStatePropertyAll(shape),
        side: WidgetStatePropertyAll(
          BorderSide(color: colors.onSurface, width: 2),
        ),
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 6),
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.onPrimary
              : colors.onSurface,
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? colors.primary
              : Colors.transparent,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.onPrimary
            : colors.onSurface,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.primary
            : Colors.transparent,
      ),
      trackOutlineColor: WidgetStatePropertyAll(colors.onSurface),
    ),
  );
}

/// The typeface of versions and code.
const monospace = 'JetBrains Mono';

/// Keeps the characters apart: "fi" loses its dot, and "://" its spacing.
const noLigatures = [FontFeature.disable('liga'), FontFeature.disable('calt')];
