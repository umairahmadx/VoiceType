import 'package:material_ui/material_ui.dart';

/// Cohesive industrial-design palette ("Studio Paper" & "Console Obsidian")
/// applied directly to predefined Material 3 widget themes so every button,
/// chip, card, segmented control, navigation bar, and input behaves natively.
@immutable
class StudioPalette extends ThemeExtension<StudioPalette> {
  const StudioPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.hairline,
    required this.ink,
    required this.muted,
    required this.vermilion,
    required this.vermilionSoft,
    required this.sage,
    required this.sageSoft,
    required this.scopeBg,
    required this.scopeGrid,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color hairline;
  final Color ink;
  final Color muted;
  final Color vermilion;
  final Color vermilionSoft;
  final Color sage;
  final Color sageSoft;
  final Color scopeBg;
  final Color scopeGrid;

  static const light = StudioPalette(
    canvas: Color(0xFFF6F5F1),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFEFEDE7),
    hairline: Color(0xFFE2DFD7),
    ink: Color(0xFF121210),
    muted: Color(0xFF6E6B63),
    vermilion: Color(0xFFE6482E),
    vermilionSoft: Color(0xFFFBECE9),
    sage: Color(0xFF1D7A5F),
    sageSoft: Color(0xFFE7F3EE),
    scopeBg: Color(0xFF111110),
    scopeGrid: Color(0xFF242420),
  );

  static const dark = StudioPalette(
    canvas: Color(0xFF0E0E0D),
    surface: Color(0xFF161614),
    surfaceSubtle: Color(0xFF1F1F1C),
    hairline: Color(0xFF2B2A25),
    ink: Color(0xFFF4F3EE),
    muted: Color(0xFF969288),
    vermilion: Color(0xFFFF5A3D),
    vermilionSoft: Color(0xFF2E1A16),
    sage: Color(0xFF34B88E),
    sageSoft: Color(0xFF142620),
    scopeBg: Color(0xFF070706),
    scopeGrid: Color(0xFF1D1D1A),
  );

  @override
  StudioPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? hairline,
    Color? ink,
    Color? muted,
    Color? vermilion,
    Color? vermilionSoft,
    Color? sage,
    Color? sageSoft,
    Color? scopeBg,
    Color? scopeGrid,
  }) {
    return StudioPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      hairline: hairline ?? this.hairline,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      vermilion: vermilion ?? this.vermilion,
      vermilionSoft: vermilionSoft ?? this.vermilionSoft,
      sage: sage ?? this.sage,
      sageSoft: sageSoft ?? this.sageSoft,
      scopeBg: scopeBg ?? this.scopeBg,
      scopeGrid: scopeGrid ?? this.scopeGrid,
    );
  }

  @override
  StudioPalette lerp(covariant ThemeExtension<StudioPalette>? other, double t) {
    if (other is! StudioPalette) return this;
    return StudioPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      vermilion: Color.lerp(vermilion, other.vermilion, t)!,
      vermilionSoft: Color.lerp(vermilionSoft, other.vermilionSoft, t)!,
      sage: Color.lerp(sage, other.sage, t)!,
      sageSoft: Color.lerp(sageSoft, other.sageSoft, t)!,
      scopeBg: Color.lerp(scopeBg, other.scopeBg, t)!,
      scopeGrid: Color.lerp(scopeGrid, other.scopeGrid, t)!,
    );
  }
}

extension StudioThemeContext on BuildContext {
  StudioPalette get studio =>
      Theme.of(this).extension<StudioPalette>() ?? StudioPalette.light;
}

class StudioTheme {
  StudioTheme._();

  static const TextStyle monoStyle = TextStyle(
    fontFamily: 'monospace',
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData light() => _build(StudioPalette.light, Brightness.light);
  static ThemeData dark() => _build(StudioPalette.dark, Brightness.dark);

  static ThemeData _build(StudioPalette p, Brightness brightness) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: p.ink,
      onPrimary: p.surface,
      primaryContainer: p.surfaceSubtle,
      onPrimaryContainer: p.ink,
      secondary: p.vermilion,
      onSecondary: Colors.white,
      secondaryContainer: p.vermilionSoft,
      onSecondaryContainer: p.vermilion,
      tertiary: p.sage,
      onTertiary: Colors.white,
      tertiaryContainer: p.sageSoft,
      onTertiaryContainer: p.sage,
      error: p.vermilion,
      onError: Colors.white,
      errorContainer: p.vermilionSoft,
      onErrorContainer: p.vermilion,
      surface: p.surface,
      onSurface: p.ink,
      onSurfaceVariant: p.muted,
      outline: p.hairline,
      outlineVariant: p.hairline,
      surfaceContainerLowest: p.surface,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surfaceSubtle,
      surfaceContainerHigh: p.surfaceSubtle,
      surfaceContainerHighest: p.surfaceSubtle,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      dividerColor: p.hairline,
      splashFactory: InkRipple.splashFactory,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.canvas,
        foregroundColor: p.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: p.hairline),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        elevation: 0,
        height: 68,
        indicatorColor: p.ink,
        surfaceTintColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            size: 21,
            color: states.contains(WidgetState.selected) ? p.surface : p.muted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            color: states.contains(WidgetState.selected) ? p.ink : p.muted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.canvas,
        indicatorColor: p.ink,
        selectedIconTheme: IconThemeData(color: p.surface),
        unselectedIconTheme: IconThemeData(color: p.muted),
        selectedLabelTextStyle: TextStyle(
          color: p.ink,
          fontWeight: FontWeight.w700,
          fontSize: 11.5,
        ),
        unselectedLabelTextStyle: TextStyle(
          color: p.muted,
          fontWeight: FontWeight.w600,
          fontSize: 11.5,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? p.ink
                : p.surfaceSubtle;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? p.surface : p.muted;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: p.hairline)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          textStyle: WidgetStatePropertyAll(
            monoStyle.copyWith(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
          visualDensity: VisualDensity.compact,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.surface,
        selectedColor: p.ink,
        secondarySelectedColor: p.ink,
        disabledColor: p.surfaceSubtle,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        side: BorderSide(color: p.hairline),
        shape: const StadiumBorder(),
        checkmarkColor: p.surface,
        labelStyle: monoStyle.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: p.ink,
        ),
        secondaryLabelStyle: monoStyle.copyWith(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: p.surface,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.ink,
          foregroundColor: p.surface,
          elevation: 0,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          side: BorderSide(color: p.hairline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: monoStyle.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(color: p.muted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.ink, width: 1.2),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.transparent
              : p.hairline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? p.vermilion
              : p.surfaceSubtle;
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? Colors.white
              : p.muted;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.ink,
        inactiveTrackColor: p.hairline,
        thumbColor: p.vermilion,
        overlayColor: p.vermilion.withValues(alpha: 0.14),
        trackHeight: 2.5,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.ink,
        contentTextStyle: TextStyle(color: p.surface, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      textTheme: TextTheme(
        headlineMedium: TextStyle(
          color: p.ink,
          fontSize: 30,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1,
          height: 1.05,
        ),
        headlineSmall: TextStyle(
          color: p.ink,
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
          height: 1.12,
        ),
        titleMedium: TextStyle(
          color: p.ink,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        titleSmall: TextStyle(
          color: p.ink,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.15,
        ),
        bodyLarge: TextStyle(color: p.ink, fontSize: 15, height: 1.44),
        bodyMedium: TextStyle(color: p.ink, fontSize: 14, height: 1.4),
        bodySmall: TextStyle(color: p.muted, fontSize: 12, height: 1.35),
        labelLarge: TextStyle(
          color: p.ink,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        labelMedium: TextStyle(
          color: p.muted,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: TextStyle(
          color: p.muted,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
