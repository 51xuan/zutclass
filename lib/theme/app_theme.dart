import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class PaletteSpec {
  const PaletteSpec({
    required this.seed,
    required this.paper,
    required this.paperAlt,
    required this.card,
    required this.accent,
    required this.ink,
    required this.muted,
    required this.glowA,
    required this.glowB,
  });

  final Color seed;
  final Color paper;
  final Color paperAlt;
  final Color card;
  final Color accent;
  final Color ink;
  final Color muted;
  final Color glowA;
  final Color glowB;
}

enum ZutPalette {
  longhuGreen(
    '龙湖清岚',
    '龙湖绿',
    PaletteSpec(
      seed: Color(0xFF0E7C56),
      paper: Color(0xFFF4F9F6),
      paperAlt: Color(0xFFEAF3EE),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF0E7C56),
      ink: Color(0xFF142921),
      muted: Color(0xFF5D746B),
      glowA: Color(0xFFD5EFE2),
      glowB: Color(0xFFE5F2FB),
    ),
    PaletteSpec(
      seed: Color(0xFF6AD5A6),
      paper: Color(0xFF0E1513),
      paperAlt: Color(0xFF15201C),
      card: Color(0xFF182420),
      accent: Color(0xFF7BE0B2),
      ink: Color(0xFFEBF7F2),
      muted: Color(0xFF93ACA2),
      glowA: Color(0xFF153629),
      glowB: Color(0xFF132634),
    ),
  ),
  zutCrimson(
    '中工红韵',
    '中工红',
    PaletteSpec(
      seed: Color(0xFFA6262C),
      paper: Color(0xFFFAF6F5),
      paperAlt: Color(0xFFF3EAE8),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFA6262C),
      ink: Color(0xFF2B181A),
      muted: Color(0xFF776062),
      glowA: Color(0xFFF6DCDD),
      glowB: Color(0xFFF8EAE0),
    ),
    PaletteSpec(
      seed: Color(0xFFEB8285),
      paper: Color(0xFF161011),
      paperAlt: Color(0xFF211719),
      card: Color(0xFF261A1D),
      accent: Color(0xFFF09194),
      ink: Color(0xFFFBEFEF),
      muted: Color(0xFFB89EA0),
      glowA: Color(0xFF3A1A1E),
      glowB: Color(0xFF2F201A),
    ),
  ),
  creamCat(
    '奶油暖纸',
    '奶油',
    PaletteSpec(
      seed: Color(0xFFC86D2A),
      paper: Color(0xFFFDFBF6),
      paperAlt: Color(0xFFF6F0E4),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFB8601E),
      ink: Color(0xFF332419),
      muted: Color(0xFF7C695B),
      glowA: Color(0xFFFCE8CD),
      glowB: Color(0xFFF4E6EE),
    ),
    PaletteSpec(
      seed: Color(0xFFF2AA6B),
      paper: Color(0xFF161310),
      paperAlt: Color(0xFF211C17),
      card: Color(0xFF26201B),
      accent: Color(0xFFF5B47A),
      ink: Color(0xFFFAF2E8),
      muted: Color(0xFFB5A596),
      glowA: Color(0xFF362516),
      glowB: Color(0xFF2B1F27),
    ),
  ),
  skyBlue(
    '晴空玻璃',
    '晴空',
    PaletteSpec(
      seed: Color(0xFF2563A6),
      paper: Color(0xFFF4F8FC),
      paperAlt: Color(0xFFE9F1F9),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF2563A6),
      ink: Color(0xFF16273B),
      muted: Color(0xFF5D7187),
      glowA: Color(0xFFD4E7FA),
      glowB: Color(0xFFE5E1FA),
    ),
    PaletteSpec(
      seed: Color(0xFF88C2FA),
      paper: Color(0xFF0E141B),
      paperAlt: Color(0xFF16202B),
      card: Color(0xFF1A2532),
      accent: Color(0xFF93CAFF),
      ink: Color(0xFFEAF3FC),
      muted: Color(0xFF95ACC2),
      glowA: Color(0xFF172C42),
      glowB: Color(0xFF221F3B),
    ),
  ),
  sakura(
    '樱粉柔雾',
    '樱花',
    PaletteSpec(
      seed: Color(0xFFB84774),
      paper: Color(0xFFFCF7F9),
      paperAlt: Color(0xFFF6EBF0),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFB84774),
      ink: Color(0xFF3A1E2B),
      muted: Color(0xFF7E5F6D),
      glowA: Color(0xFFFBDCE8),
      glowB: Color(0xFFEBE2FB),
    ),
    PaletteSpec(
      seed: Color(0xFFF6A3C3),
      paper: Color(0xFF181115),
      paperAlt: Color(0xFF241A20),
      card: Color(0xFF2A1E25),
      accent: Color(0xFFF9B0CC),
      ink: Color(0xFFFCEFF4),
      muted: Color(0xFFBA9BA8),
      glowA: Color(0xFF3A1E2B),
      glowB: Color(0xFF291F3A),
    ),
  ),
  lavender(
    '暮雾香芋',
    '香芋',
    PaletteSpec(
      seed: Color(0xFF6B4EA8),
      paper: Color(0xFFF8F6FC),
      paperAlt: Color(0xFFEEEAF7),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF6B4EA8),
      ink: Color(0xFF281F3D),
      muted: Color(0xFF6C6282),
      glowA: Color(0xFFE5DBFA),
      glowB: Color(0xFFDCEEFB),
    ),
    PaletteSpec(
      seed: Color(0xFFCBB1FA),
      paper: Color(0xFF13101B),
      paperAlt: Color(0xFF1E1929),
      card: Color(0xFF241F32),
      accent: Color(0xFFD4BEFF),
      ink: Color(0xFFF2EEFC),
      muted: Color(0xFFA89DC0),
      glowA: Color(0xFF2A1E45),
      glowB: Color(0xFF19293D),
    ),
  ),
  mono(
    '极简霜白',
    '极简',
    PaletteSpec(
      seed: Color(0xFF242629),
      paper: Color(0xFFF6F7F8),
      paperAlt: Color(0xFFECEEF0),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF1F2226),
      ink: Color(0xFF131517),
      muted: Color(0xFF666B73),
      glowA: Color(0xFFE4E7EC),
      glowB: Color(0xFFEDF0F4),
    ),
    PaletteSpec(
      seed: Color(0xFFE2E5EA),
      paper: Color(0xFF0E0F11),
      paperAlt: Color(0xFF17191C),
      card: Color(0xFF1C1E22),
      accent: Color(0xFFF2F4F7),
      ink: Color(0xFFF8F9FA),
      muted: Color(0xFF9AA0A8),
      glowA: Color(0xFF23262B),
      glowB: Color(0xFF191C22),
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
    return ZutPalette.longhuGreen;
  }
}

class CourseSwatch {
  const CourseSwatch({
    required this.fillLight,
    required this.fillDark,
    required this.accent,
    required this.inkLight,
    required this.inkDark,
  });

  final Color fillLight;
  final Color fillDark;
  final Color accent;
  final Color inkLight;
  final Color inkDark;

  Color fill(Brightness b) => b == Brightness.dark ? fillDark : fillLight;
  Color ink(Brightness b) => b == Brightness.dark ? inkDark : inkLight;
}

class ZutAppTheme {
  const ZutAppTheme._();

  /// 12 curated soft Morandi / Sleepy-inspired course swatches (harmonious & airy).
  static const List<CourseSwatch> morandiSwatches = [
    // Mist Blue
    CourseSwatch(
      fillLight: Color(0xFFE8F1FA),
      fillDark: Color(0xFF1D2E40),
      accent: Color(0xFF4A82B8),
      inkLight: Color(0xFF1D3B59),
      inkDark: Color(0xFFD6E9FC),
    ),
    // Sage Green
    CourseSwatch(
      fillLight: Color(0xFFE6F3EC),
      fillDark: Color(0xFF1B3126),
      accent: Color(0xFF3E946C),
      inkLight: Color(0xFF1A4331),
      inkDark: Color(0xFFD2F2E2),
    ),
    // Warm Apricot
    CourseSwatch(
      fillLight: Color(0xFFFDF0E4),
      fillDark: Color(0xFF3A2A1D),
      accent: Color(0xFFD48144),
      inkLight: Color(0xFF5A3316),
      inkDark: Color(0xFFFBE2CD),
    ),
    // Dusty Rose
    CourseSwatch(
      fillLight: Color(0xFFFAEAF0),
      fillDark: Color(0xFF3B212D),
      accent: Color(0xFFC5678B),
      inkLight: Color(0xFF59233A),
      inkDark: Color(0xFFF9DAE6),
    ),
    // Soft Lavender
    CourseSwatch(
      fillLight: Color(0xFFF0ECFA),
      fillDark: Color(0xFF2B2240),
      accent: Color(0xFF7D65B8),
      inkLight: Color(0xFF36255C),
      inkDark: Color(0xFFE6DDFB),
    ),
    // Seafoam Teal
    CourseSwatch(
      fillLight: Color(0xFFE5F4F4),
      fillDark: Color(0xFF1A3336),
      accent: Color(0xFF3B939A),
      inkLight: Color(0xFF1A4549),
      inkDark: Color(0xFFD0EFF2),
    ),
    // Butter Sand
    CourseSwatch(
      fillLight: Color(0xFFFBF6E3),
      fillDark: Color(0xFF38321C),
      accent: Color(0xFFC59B38),
      inkLight: Color(0xFF524014),
      inkDark: Color(0xFFF8ECCB),
    ),
    // Periwinkle
    CourseSwatch(
      fillLight: Color(0xFFEBEEFA),
      fillDark: Color(0xFF222742),
      accent: Color(0xFF5E70BF),
      inkLight: Color(0xFF243063),
      inkDark: Color(0xFFDDE3FA),
    ),
    // Terracotta Blush
    CourseSwatch(
      fillLight: Color(0xFFFAECE9),
      fillDark: Color(0xFF3C2320),
      accent: Color(0xFFC96A5B),
      inkLight: Color(0xFF5C2820),
      inkDark: Color(0xFFFADCD6),
    ),
    // Olive Moss
    CourseSwatch(
      fillLight: Color(0xFFF0F4E6),
      fillDark: Color(0xFF2A321D),
      accent: Color(0xFF7B9448),
      inkLight: Color(0xFF39471E),
      inkDark: Color(0xFFE4EED2),
    ),
    // Orchid Mist
    CourseSwatch(
      fillLight: Color(0xFFF5EBF8),
      fillDark: Color(0xFF34213B),
      accent: Color(0xFFA262B5),
      inkLight: Color(0xFF4A2257),
      inkDark: Color(0xFFF0DCF7),
    ),
    // Slate Ice
    CourseSwatch(
      fillLight: Color(0xFFECF1F4),
      fillDark: Color(0xFF222B32),
      accent: Color(0xFF607C8E),
      inkLight: Color(0xFF263844),
      inkDark: Color(0xFFDDE7EE),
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
      surface: spec.paper,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: spec.paper,
      cardTheme: CardThemeData(
        color: spec.card.withValues(alpha: isDark ? 0.78 : 0.84),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.09 : 0.06,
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
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: BorderSide(
          color: (isDark ? Colors.white : Colors.black).withValues(
            alpha: isDark ? 0.1 : 0.07,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(
              color: (isDark ? Colors.white : Colors.black).withValues(
                alpha: isDark ? 0.1 : 0.08,
              ),
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: spec.card.withValues(alpha: isDark ? 0.65 : 0.78),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.08 : 0.06,
            ),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.08 : 0.06,
            ),
          ),
        ),
      ),
    );
  }
}
