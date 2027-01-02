import 'package:material_ui/material_ui.dart';

/// Shared surfaces and action colors for both device themes.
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
    canvas: Color(0xFFF5F5F7),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFEAEAEE),
    hairline: Color(0xFFE2E2E7),
    ink: Color(0xFF18181C),
    muted: Color(0xFF64646E),
    vermilion: Color(0xFFC33C25),
    vermilionSoft: Color(0xFFFCE5DF),
    sage: Color(0xFF126E59),
    sageSoft: Color(0xFFDEF3EA),
    scopeBg: Color(0xFF111110),
    scopeGrid: Color(0xFF242420),
  );

  static const dark = StudioPalette(
    canvas: Color(0xFF101113),
    surface: Color(0xFF1C1D21),
    surfaceSubtle: Color(0xFF292B30),
    hairline: Color(0xFF333439),
    ink: Color(0xFFF6F6F7),
    muted: Color(0xFFA6A8B0),
    vermilion: Color(0xFFFF795E),
    vermilionSoft: Color(0xFF412923),
    sage: Color(0xFF74D8AE),
    sageSoft: Color(0xFF1C3631),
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
      fontFamily: 'DM Sans',
      fontFamilyFallback: const [
        'Noto Sans Devanagari',
        'Noto Sans Arabic',
        'Noto Sans Telugu',
        'Noto Sans',
      ],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.canvas,
      dividerColor: p.hairline,
      dividerTheme: DividerThemeData(
        color: p.hairline,
        thickness: 0.7,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.muted.withValues(alpha: 0.5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.canvas,
        elevation: 0,
        height: 72,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            size: 25,
            color: states.contains(WidgetState.selected)
                ? p.vermilion
                : p.muted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final on = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: 'DM Sans',
            fontSize: 12.5,
            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
            color: on ? p.vermilion : p.muted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: p.canvas,
        indicatorColor: p.vermilionSoft,
        selectedIconTheme: IconThemeData(color: p.vermilion),
        unselectedIconTheme: IconThemeData(color: p.muted),
        selectedLabelTextStyle: TextStyle(
          color: p.vermilion,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: TextStyle(color: p.muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.vermilion,
          foregroundColor: brightness == Brightness.dark
              ? p.canvas
              : Colors.white,
          minimumSize: const Size(48, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontFamily: 'DM Sans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          side: BorderSide(color: p.hairline),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(
            fontFamily: 'DM Sans',
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: p.surface,
        hintStyle: TextStyle(
          color: p.muted,
          fontSize: 16,
          fontWeight: FontWeight.w400,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: p.vermilion, width: 1.4),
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
          return states.contains(WidgetState.selected) ? Colors.white : p.muted;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: p.vermilion,
        inactiveTrackColor: p.hairline,
        thumbColor: p.vermilion,
        showValueIndicator: ShowValueIndicator.never,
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
        bodyLarge: TextStyle(color: p.ink, fontSize: 16, height: 1.45),
        bodyMedium: TextStyle(color: p.ink, fontSize: 15, height: 1.4),
        bodySmall: TextStyle(color: p.muted, fontSize: 13.5, height: 1.35),
        labelLarge: TextStyle(
          color: p.ink,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        labelMedium: TextStyle(
          color: p.muted,
          fontSize: 13,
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
