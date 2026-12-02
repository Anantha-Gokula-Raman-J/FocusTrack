import 'package:flutter/material.dart';

/// "Day planner" colour tokens (docs/specs/ui.md), resolved from the theme so
/// every widget follows the Light / Dark / System default choice. Marigold is
/// a fill/marker colour only: text on it is [onMarigold], never marigold text
/// on a surface. Read it with `context.palette`.
@immutable
class FocusPalette extends ThemeExtension<FocusPalette> {
  const FocusPalette({
    required this.ink,
    required this.paper,
    required this.surface,
    required this.rule,
    required this.muted,
    required this.marigold,
    required this.errorRed,
    required this.onInk,
    required this.onMarigold,
    required this.heat,
    required this.softShadow,
    required this.popupShadow,
  });

  /// Text, icons and primary fills.
  final Color ink;

  /// Page background.
  final Color paper;

  /// Cards, panels, popup, dialogs.
  final Color surface;

  /// 1px borders and dividers.
  final Color rule;

  /// Secondary text and quiet icons.
  final Color muted;

  /// The "now" marker and attention fills (never text).
  final Color marigold;
  final Color errorRed;

  /// Text and icons on [ink] fills (snackbars, selected days, filled buttons).
  final Color onInk;

  /// Text on [marigold] fills (carried-task chips).
  final Color onMarigold;

  /// Month heatmap fills for heat levels 0..4 (paper to ink).
  final List<Color> heat;

  /// The single soft panel shadow level allowed by ui.md.
  final List<BoxShadow> softShadow;

  /// Shadow under the popup preview miniature.
  final Color popupShadow;

  static const light = FocusPalette(
    ink: Color(0xFF1E2A44),
    paper: Color(0xFFF3F5F8),
    surface: Color(0xFFFFFFFF),
    rule: Color(0xFFD5DBE5),
    muted: Color(0xFF5D6B82),
    marigold: Color(0xFFE8A317),
    errorRed: Color(0xFFB3261E),
    onInk: Color(0xFFFFFFFF),
    onMarigold: Color(0xFF1E2A44),
    heat: [
      Color(0xFFF3F5F8), // paper
      Color(0xFFD3D6DC), // ink 18% on white
      Color(0xFFA5AAB4), // ink 40%
      Color(0xFF626A7C), // ink 70%
      Color(0xFF1E2A44), // ink
    ],
    softShadow: [
      BoxShadow(color: Color(0x0F1E2A44), blurRadius: 14, offset: Offset(0, 3)),
      BoxShadow(color: Color(0x0A1E2A44), blurRadius: 2, offset: Offset(0, 1)),
    ],
    popupShadow: Color(0x261E2A44),
  );

  // Contrast (WCAG): ink on surface 13.6:1, on paper 15:1; muted on surface
  // 6.7:1; errorRed on surface 9.6:1; onInk on ink 15:1; onMarigold on
  // marigold 6.5:1; ink focus outline on surface 13.6:1; marigold focus
  // outline against the surrounding surface 7.6:1.
  static const dark = FocusPalette(
    ink: Color(0xFFE6EAF2),
    paper: Color(0xFF0F141C),
    surface: Color(0xFF18202B),
    rule: Color(0xFF2C3646),
    muted: Color(0xFF9AA6B8),
    marigold: Color(0xFFE8A317),
    errorRed: Color(0xFFF2B8B5),
    onInk: Color(0xFF0F141C),
    onMarigold: Color(0xFF1E2A44),
    heat: [
      Color(0xFF0F141C), // paper
      Color(0xFF3A3F47), // ink 20% on paper
      Color(0xFF61656D), // ink 38% (ink text 4.8:1)
      Color(0xFFAAAEB6), // ink 72% (onInk text 8.3:1)
      Color(0xFFE6EAF2), // ink
    ],
    softShadow: [
      BoxShadow(color: Color(0x4D000000), blurRadius: 14, offset: Offset(0, 3)),
      BoxShadow(color: Color(0x33000000), blurRadius: 2, offset: Offset(0, 1)),
    ],
    popupShadow: Color(0x66000000),
  );

  static FocusPalette of(BuildContext context) =>
      Theme.of(context).extension<FocusPalette>() ?? light;

  @override
  FocusPalette copyWith({
    Color? ink,
    Color? paper,
    Color? surface,
    Color? rule,
    Color? muted,
    Color? marigold,
    Color? errorRed,
    Color? onInk,
    Color? onMarigold,
    List<Color>? heat,
    List<BoxShadow>? softShadow,
    Color? popupShadow,
  }) => FocusPalette(
    ink: ink ?? this.ink,
    paper: paper ?? this.paper,
    surface: surface ?? this.surface,
    rule: rule ?? this.rule,
    muted: muted ?? this.muted,
    marigold: marigold ?? this.marigold,
    errorRed: errorRed ?? this.errorRed,
    onInk: onInk ?? this.onInk,
    onMarigold: onMarigold ?? this.onMarigold,
    heat: heat ?? this.heat,
    softShadow: softShadow ?? this.softShadow,
    popupShadow: popupShadow ?? this.popupShadow,
  );

  @override
  FocusPalette lerp(FocusPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return FocusPalette(
      ink: c(ink, other.ink),
      paper: c(paper, other.paper),
      surface: c(surface, other.surface),
      rule: c(rule, other.rule),
      muted: c(muted, other.muted),
      marigold: c(marigold, other.marigold),
      errorRed: c(errorRed, other.errorRed),
      onInk: c(onInk, other.onInk),
      onMarigold: c(onMarigold, other.onMarigold),
      heat: [for (var i = 0; i < heat.length; i++) c(heat[i], other.heat[i])],
      softShadow: BoxShadow.lerpList(softShadow, other.softShadow, t)!,
      popupShadow: c(popupShadow, other.popupShadow),
    );
  }
}

extension FocusPaletteContext on BuildContext {
  /// The active "Day planner" palette (light or dark).
  FocusPalette get palette => FocusPalette.of(this);
}

// Type roles. Bahnschrift and Segoe UI are Windows system fonts and are never
// shipped; Bahnschrift falls back to Segoe UI where it is missing.
const bodyFont = 'Segoe UI';
const displayFont = 'Bahnschrift';
const displayFallback = [bodyFont];
const _tabular = [FontFeature.tabularFigures()];

/// Display role (Bahnschrift): headings, the date, times, counts, countdown.
/// Without [color] the text inherits the ambient text colour (the palette's
/// ink on surfaces), so it follows the theme.
TextStyle display(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w600,
}) => TextStyle(
  fontFamily: displayFont,
  fontFamilyFallback: displayFallback,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.25,
  fontFeatures: _tabular,
);

/// Body role (Segoe UI) at the 16 / 14 / 12 steps of the scale. Without
/// [color] the text inherits the ambient text colour.
TextStyle body(
  double size, {
  Color? color,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: bodyFont,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: 1.45,
);

// Visible keyboard focus: a 2px ink outline on surfaces (ink on surface or
// paper is far above 3:1 in both themes; marigold on white is only ~2.2:1).
// Ink-filled buttons use marigold instead: in light it contrasts with the ink
// fill it borders (6.5:1), in dark with the surrounding surface (7.6:1).
WidgetStateProperty<BorderSide?> _focusSide(
  BorderSide? rest, {
  required Color color,
}) => WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.focused)
      ? BorderSide(color: color, width: 2)
      : rest,
);

final _controlShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(8),
);
const _controlPadding = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
const _controlText = TextStyle(
  fontFamily: bodyFont,
  fontSize: 14,
  fontWeight: FontWeight.w600,
);

/// Light (default) or dark "Day planner" theme. Light values are the
/// original tokens, unchanged.
ThemeData buildAppTheme([Brightness brightness = Brightness.light]) {
  final p = brightness == Brightness.dark
      ? FocusPalette.dark
      : FocusPalette.light;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: bodyFont,
    scaffoldBackgroundColor: p.paper,
    extensions: [p],
    // Desktop defaults to compact density, which shrinks buttons below the
    // 44px minimum; keep standard density so the targets hold on Windows.
    visualDensity: VisualDensity.standard,
    // Desktop also shrink-wraps checkboxes and chips (~40px / ~32px); padded
    // keeps their hit targets at 48px on Windows, as in the Android-hosted
    // tests.
    materialTapTargetSize: MaterialTapTargetSize.padded,
    focusColor: p.marigold.withValues(alpha: .28),
    hoverColor: p.ink.withValues(alpha: .05),
    splashFactory: InkRipple.splashFactory,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: p.ink,
      onPrimary: p.onInk,
      secondary: p.marigold,
      onSecondary: p.onMarigold,
      surface: p.surface,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      surfaceContainerHighest: p.paper,
      outline: p.rule,
      outlineVariant: p.rule,
      error: p.errorRed,
      onError: p.onInk,
    ),
    textTheme: TextTheme(
      headlineMedium: display(28, color: p.ink),
      titleLarge: display(20, color: p.ink),
      titleMedium: body(16, color: p.ink, weight: FontWeight.w600),
      bodyLarge: body(16, color: p.ink),
      bodyMedium: body(14, color: p.ink),
      bodySmall: body(12, color: p.muted),
      labelLarge: _controlText,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      hintStyle: body(14, color: p.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: p.rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: p.rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: p.ink, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: p.errorRed),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.ink,
        foregroundColor: p.onInk,
        disabledBackgroundColor: p.rule,
        disabledForegroundColor: p.muted,
        minimumSize: const Size(44, 44),
        padding: _controlPadding,
        textStyle: _controlText,
        shape: _controlShape,
      ).copyWith(side: _focusSide(null, color: p.marigold)),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style:
          OutlinedButton.styleFrom(
            foregroundColor: p.ink,
            minimumSize: const Size(44, 44),
            padding: _controlPadding,
            textStyle: _controlText,
            shape: _controlShape,
          ).copyWith(
            side: _focusSide(BorderSide(color: p.rule), color: p.ink),
          ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.ink,
        minimumSize: const Size(44, 44),
        padding: _controlPadding,
        textStyle: _controlText,
        shape: _controlShape,
      ).copyWith(side: _focusSide(null, color: p.ink)),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: p.muted,
        minimumSize: const Size(44, 44),
        shape: _controlShape,
      ).copyWith(side: _focusSide(null, color: p.ink)),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style:
          SegmentedButton.styleFrom(
            backgroundColor: p.surface,
            foregroundColor: p.ink,
            selectedBackgroundColor: p.ink,
            selectedForegroundColor: p.onInk,
            side: BorderSide(color: p.rule),
            // Segment height is fontSize + vertical padding: 14 + 30 = 44.
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            minimumSize: const Size(0, 44),
            textStyle: _controlText,
            shape: _controlShape,
          ).copyWith(
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(
                      color: states.contains(WidgetState.selected)
                          ? p.marigold
                          : p.ink,
                      width: 2,
                    )
                  : BorderSide(color: p.rule),
            ),
          ),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? p.ink : null,
      ),
      // Focused boxes get a heavier ink border on top of the focus overlay.
      side: WidgetStateBorderSide.resolveWith(
        (states) => states.contains(WidgetState.focused)
            ? BorderSide(color: p.ink, width: 2.5)
            : BorderSide(color: p.muted, width: 1.5),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? p.ink : p.paper,
      ),
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? p.onInk : p.muted,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? p.ink : p.muted,
      ),
    ),
    dividerTheme: DividerThemeData(color: p.rule, thickness: 1, space: 1),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.ink,
      contentTextStyle: body(14, color: p.onInk),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: display(20, color: p.ink),
      // Same as the M3 default (bodyMedium, ink), pinned so uncoloured
      // body() text in dialogs stays ink in both themes.
      contentTextStyle: body(14, color: p.ink),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: p.rule),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: p.ink,
        borderRadius: BorderRadius.circular(6),
      ),
      textStyle: body(12, color: p.onInk),
    ),
    expansionTileTheme: ExpansionTileThemeData(
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: p.ink,
      collapsedIconColor: p.muted,
    ),
  );
}
