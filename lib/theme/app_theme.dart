import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Built-in aesthetic wallpaper presets.
/// Defaults to `obsidianMatrix` — deep black precision dot-matrix canvas with
/// subtle emerald subsurface glow inspired by dark luxury liquid glass UI.
enum ZutBackdropPreset {
  obsidianMatrix('精密点阵'),
  midnightMesh('星云渐变'),
  auroraBlue('极光晴蓝'),
  mintMist('薄荷晨雾'),
  sunsetPeach('晚霞蜜桃'),
  creamGrid('手账方格'),
  purePearl('纯净霜白');

  const ZutBackdropPreset(this.label);
  final String label;

  static ZutBackdropPreset fromName(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return ZutBackdropPreset.obsidianMatrix;
  }
}

class PaletteSpec {
  const PaletteSpec({
    required this.seed,
    required this.paper,
    required this.card,
    required this.accent,
    required this.ink,
    required this.muted,
  });

  final Color seed;
  final Color paper;
  final Color card;
  final Color accent;
  final Color ink;
  final Color muted;
}

enum ZutPalette {
  obsidianEmerald(
    '翡翠玻璃档案',
    '翡翠黑',
    PaletteSpec(
      seed: Color(0xFF149E5A),
      paper: Color(0xFFF4F8F6),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF149E5A),
      ink: Color(0xFF101D17),
      muted: Color(0xFF5D7267),
    ),
    PaletteSpec(
      seed: Color(0xFF1FE074),
      paper: Color(0xFF050706),
      card: Color(0xFF101412),
      accent: Color(0xFF22E57A),
      ink: Color(0xFFF3F8F5),
      muted: Color(0xFF7F8E86),
    ),
  ),
  skyBlue(
    '晴空蔚蓝',
    '晴空蓝',
    PaletteSpec(
      seed: Color(0xFF2F6BFF),
      paper: Color(0xFFF6F8FC),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF2F6BFF),
      ink: Color(0xFF141B29),
      muted: Color(0xFF6B768A),
    ),
    PaletteSpec(
      seed: Color(0xFF68A0FF),
      paper: Color(0xFF06090F),
      card: Color(0xFF101622),
      accent: Color(0xFF6DA4FF),
      ink: Color(0xFFF2F5FA),
      muted: Color(0xFF8492A8),
    ),
  ),
  longhuGreen(
    '龙湖清翠',
    '龙湖绿',
    PaletteSpec(
      seed: Color(0xFF108A60),
      paper: Color(0xFFF6FAF8),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF108A60),
      ink: Color(0xFF13261F),
      muted: Color(0xFF627870),
    ),
    PaletteSpec(
      seed: Color(0xFF4AD99D),
      paper: Color(0xFF060A08),
      card: Color(0xFF101815),
      accent: Color(0xFF4AD99D),
      ink: Color(0xFFEDF8F3),
      muted: Color(0xFF839B91),
    ),
  ),
  zutCrimson(
    '中工红韵',
    '中工红',
    PaletteSpec(
      seed: Color(0xFFB52B32),
      paper: Color(0xFFFAF7F7),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFB52B32),
      ink: Color(0xFF261617),
      muted: Color(0xFF7A6365),
    ),
    PaletteSpec(
      seed: Color(0xFFF26C73),
      paper: Color(0xFF0B0607),
      card: Color(0xFF171011),
      accent: Color(0xFFF26C73),
      ink: Color(0xFFFBF0F0),
      muted: Color(0xFFA88D90),
    ),
  ),
  creamCat(
    '琥珀曜金',
    '曜金',
    PaletteSpec(
      seed: Color(0xFFD97228),
      paper: Color(0xFFFDFBF7),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFD1681F),
      ink: Color(0xFF2E2118),
      muted: Color(0xFF7F6D5F),
    ),
    PaletteSpec(
      seed: Color(0xFFF4B15B),
      paper: Color(0xFF0A0806),
      card: Color(0xFF17130E),
      accent: Color(0xFFF4B15B),
      ink: Color(0xFFFAF3EB),
      muted: Color(0xFFA89786),
    ),
  ),
  sakura(
    '樱粉柔雾',
    '樱花',
    PaletteSpec(
      seed: Color(0xFFD44D80),
      paper: Color(0xFFFCF7F9),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFD44D80),
      ink: Color(0xFF331C27),
      muted: Color(0xFF836472),
    ),
    PaletteSpec(
      seed: Color(0xFFFA8CB8),
      paper: Color(0xFF0C070A),
      card: Color(0xFF191116),
      accent: Color(0xFFFA8CB8),
      ink: Color(0xFFFCEFF5),
      muted: Color(0xFFAC8F9D),
    ),
  ),
  lavender(
    '暮雾香芋',
    '香芋',
    PaletteSpec(
      seed: Color(0xFF7252D6),
      paper: Color(0xFFF8F7FC),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF7252D6),
      ink: Color(0xFF211B36),
      muted: Color(0xFF6D6687),
    ),
    PaletteSpec(
      seed: Color(0xFFB59CFF),
      paper: Color(0xFF08060E),
      card: Color(0xFF13101D),
      accent: Color(0xFFB59CFF),
      ink: Color(0xFFF2EFFC),
      muted: Color(0xFF968EB2),
    ),
  ),
  mono(
    '极简钛银',
    '钛银',
    PaletteSpec(
      seed: Color(0xFF1C1F24),
      paper: Color(0xFFF7F8FA),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF1C1F24),
      ink: Color(0xFF111317),
      muted: Color(0xFF686E78),
    ),
    PaletteSpec(
      seed: Color(0xFFE6ECE9),
      paper: Color(0xFF050606),
      card: Color(0xFF111314),
      accent: Color(0xFFEAF0ED),
      ink: Color(0xFFF7FAF8),
      muted: Color(0xFF8B9390),
    ),
  );

  const ZutPalette(this.label, this.shortLabel, this.light, this.dark);

  final String label;
  final String shortLabel;
  final PaletteSpec light;
  final PaletteSpec dark;

  PaletteSpec resolve(Brightness brightness) =>
      brightness == Brightness.dark ? dark : light;

  static ZutPalette fromName(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return ZutPalette.obsidianEmerald;
  }
}

class CourseSwatch {
  const CourseSwatch({
    required this.fillLight,
    required this.fillLightEnd,
    required this.fillDark,
    required this.fillDarkEnd,
    required this.accent,
    required this.inkLight,
    required this.inkDark,
  });

  final Color fillLight;
  final Color fillLightEnd;
  final Color fillDark;
  final Color fillDarkEnd;
  final Color accent;
  final Color inkLight;
  final Color inkDark;

  Color fill(Brightness b) => b == Brightness.dark ? fillDark : fillLight;
  Color fillEnd(Brightness b) =>
      b == Brightness.dark ? fillDarkEnd : fillLightEnd;
  Color ink(Brightness b) => b == Brightness.dark ? inkDark : inkLight;
}

class ZutAppTheme {
  const ZutAppTheme._();

  /// 12 liquid-glass course swatches: jewel-smoked dark glass in dark mode,
  /// crisp 2-tone pastel gradients in light mode.
  static const List<CourseSwatch> morandiSwatches = [
    CourseSwatch(
      fillLight: Color(0xFFE3F7EE),
      fillLightEnd: Color(0xFFCEEFE0),
      fillDark: Color(0xFF0E2A1C),
      fillDarkEnd: Color(0xFF091D13),
      accent: Color(0xFF22E57A),
      inkLight: Color(0xFF104A32),
      inkDark: Color(0xFFE3FFF0),
    ),
    CourseSwatch(
      fillLight: Color(0xFFE5F0FF),
      fillLightEnd: Color(0xFFD4E6FF),
      fillDark: Color(0xFF112138),
      fillDarkEnd: Color(0xFF0B1626),
      accent: Color(0xFF4F94FF),
      inkLight: Color(0xFF173A7A),
      inkDark: Color(0xFFE2EEFF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFE0F6F8),
      fillLightEnd: Color(0xFFCAEDF1),
      fillDark: Color(0xFF0D282C),
      fillDarkEnd: Color(0xFF081B1F),
      accent: Color(0xFF29D4DF),
      inkLight: Color(0xFF104A52),
      inkDark: Color(0xFFDCF9FC),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFEFE0),
      fillLightEnd: Color(0xFFFFE1C7),
      fillDark: Color(0xFF2D1E10),
      fillDarkEnd: Color(0xFF1F140A),
      accent: Color(0xFFF59E42),
      inkLight: Color(0xFF6B340E),
      inkDark: Color(0xFFFFECD6),
    ),
    CourseSwatch(
      fillLight: Color(0xFFEEEAFF),
      fillLightEnd: Color(0xFFE0D7FF),
      fillDark: Color(0xFF1E1734),
      fillDarkEnd: Color(0xFF140F24),
      accent: Color(0xFF9C7DFF),
      inkLight: Color(0xFF352078),
      inkDark: Color(0xFFEDE7FF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFE8F1),
      fillLightEnd: Color(0xFFFFD6E6),
      fillDark: Color(0xFF301522),
      fillDarkEnd: Color(0xFF210E17),
      accent: Color(0xFFF46B9F),
      inkLight: Color(0xFF6B1E3D),
      inkDark: Color(0xFFFFE3EE),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFF7DC),
      fillLightEnd: Color(0xFFFFEDC0),
      fillDark: Color(0xFF2C2510),
      fillDarkEnd: Color(0xFF1E190A),
      accent: Color(0xFFEBC142),
      inkLight: Color(0xFF61450B),
      inkDark: Color(0xFFFFF4CE),
    ),
    CourseSwatch(
      fillLight: Color(0xFFE8EDFF),
      fillLightEnd: Color(0xFFD7E0FF),
      fillDark: Color(0xFF161C38),
      fillDarkEnd: Color(0xFF0E1326),
      accent: Color(0xFF6D86FF),
      inkLight: Color(0xFF1E2D78),
      inkDark: Color(0xFFE4E9FF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFEBE8),
      fillLightEnd: Color(0xFFFFDAD4),
      fillDark: Color(0xFF301715),
      fillDarkEnd: Color(0xFF210F0E),
      accent: Color(0xFFF07365),
      inkLight: Color(0xFF6B231A),
      inkDark: Color(0xFFFFE5E1),
    ),
    CourseSwatch(
      fillLight: Color(0xFFEDF6E2),
      fillLightEnd: Color(0xFFDDECC9),
      fillDark: Color(0xFF1A2811),
      fillDarkEnd: Color(0xFF111B0B),
      accent: Color(0xFF8CD448),
      inkLight: Color(0xFF334F13),
      inkDark: Color(0xFFE9F8DA),
    ),
    CourseSwatch(
      fillLight: Color(0xFFF6E9FF),
      fillLightEnd: Color(0xFFECD5FF),
      fillDark: Color(0xFF271633),
      fillDarkEnd: Color(0xFF1B0E24),
      accent: Color(0xFFC273F5),
      inkLight: Color(0xFF4F1D73),
      inkDark: Color(0xFFF4E4FF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFEBF2F7),
      fillLightEnd: Color(0xFFDCE7F0),
      fillDark: Color(0xFF172026),
      fillDarkEnd: Color(0xFF10161B),
      accent: Color(0xFF8AA8BF),
      inkLight: Color(0xFF223C52),
      inkDark: Color(0xFFE5EFF7),
    ),
  ];

  static CourseSwatch swatchOf(int index) =>
      morandiSwatches[index.abs() % morandiSwatches.length];

  static Color courseFill(int index, Brightness brightness) =>
      swatchOf(index).fill(brightness);

  static Color courseBar(int index) => swatchOf(index).accent;

  static Color courseInk(int index, Brightness brightness) =>
      swatchOf(index).ink(brightness);

  static ThemeData build(ZutPalette palette, Brightness brightness) {
    final spec = palette.resolve(brightness);
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: spec.seed,
      brightness: brightness,
      primary: spec.accent,
      onPrimary: isDark ? const Color(0xFF04140B) : Colors.white,
      surface: spec.paper,
      surfaceContainerLowest: isDark ? const Color(0xFF050706) : Colors.white,
      surfaceContainerLow: isDark
          ? const Color(0xFF0D110F)
          : const Color(0xFFF6F8F7),
      surfaceContainer: isDark
          ? const Color(0xFF131815)
          : const Color(0xFFF0F4F2),
      surfaceContainerHigh: isDark
          ? const Color(0xFF1A201D)
          : const Color(0xFFE8EEEC),
      onSurface: spec.ink,
      onSurfaceVariant: spec.muted,
      outlineVariant: isDark
          ? Colors.white.withValues(alpha: 0.12)
          : Colors.black.withValues(alpha: 0.08),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: spec.paper,
      cardTheme: CardThemeData(
        color: spec.card.withValues(alpha: isDark ? 0.82 : 0.92),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.10 : 0.05,
            ),
            width: 0.9,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: spec.ink,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: spec.ink,
          fontSize: 19,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? const Color(0xFF111614) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.0),
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? const Color(0xFF0E1310) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: isDark ? const Color(0xFF131916) : Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: Colors.white.withValues(alpha: isDark ? 0.12 : 0.06),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? const Color(0xFF121714)
            : Colors.white.withValues(alpha: 0.85),
        selectedColor: spec.accent.withValues(alpha: isDark ? 0.22 : 0.14),
        checkmarkColor: spec.accent,
        labelStyle: TextStyle(
          color: spec.ink,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        side: BorderSide(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.12 : 0.06,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          side: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.16 : 0.12,
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark
            ? const Color(0xFF131815)
            : spec.card.withValues(alpha: 0.88),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.12 : 0.06,
            ),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.12 : 0.06,
            ),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF141C18) : const Color(0xFF18221D),
        contentTextStyle: const TextStyle(color: Color(0xFFF1F7F4)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: spec.accent.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}
