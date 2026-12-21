import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Built-in aesthetic wallpaper presets so the app looks luminous and crafted
/// out of the box without requiring the user to hunt for background photos.
enum ZutBackdropPreset {
  purePearl('纯净霜白'),
  auroraBlue('极光晴蓝'),
  sunsetPeach('晚霞蜜桃'),
  mintMist('薄荷晨雾'),
  creamGrid('手账方格'),
  midnightMesh('静谧深空');

  const ZutBackdropPreset(this.label);
  final String label;

  static ZutBackdropPreset fromName(String? name) {
    for (final p in values) {
      if (p.name == name) return p;
    }
    return ZutBackdropPreset.auroraBlue;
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
      seed: Color(0xFF74A2FF),
      paper: Color(0xFF0C1018),
      card: Color(0xFF161C28),
      accent: Color(0xFF7BA7FF),
      ink: Color(0xFFF2F5FA),
      muted: Color(0xFF8F9BB0),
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
      seed: Color(0xFF5AD6A5),
      paper: Color(0xFF0C1311),
      card: Color(0xFF15201C),
      accent: Color(0xFF64DCA9),
      ink: Color(0xFFEDF8F3),
      muted: Color(0xFF8CA69C),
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
      seed: Color(0xFFF07B80),
      paper: Color(0xFF140E0F),
      card: Color(0xFF211719),
      accent: Color(0xFFF28589),
      ink: Color(0xFFFBF0F0),
      muted: Color(0xFFB3999C),
    ),
  ),
  creamCat(
    '奶油焦糖',
    '奶油',
    PaletteSpec(
      seed: Color(0xFFD97228),
      paper: Color(0xFFFDFBF7),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFD1681F),
      ink: Color(0xFF2E2118),
      muted: Color(0xFF7F6D5F),
    ),
    PaletteSpec(
      seed: Color(0xFFF5A962),
      paper: Color(0xFF14110E),
      card: Color(0xFF211C17),
      accent: Color(0xFFF7B270),
      ink: Color(0xFFFAF3EB),
      muted: Color(0xFFB3A293),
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
      seed: Color(0xFFFA9BC0),
      paper: Color(0xFF150F13),
      card: Color(0xFF231920),
      accent: Color(0xFFFCABC9),
      ink: Color(0xFFFCEFF5),
      muted: Color(0xFFB698A6),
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
      seed: Color(0xFFC0A9FF),
      paper: Color(0xFF100E18),
      card: Color(0xFF1C1829),
      accent: Color(0xFFCBB6FF),
      ink: Color(0xFFF2EFFC),
      muted: Color(0xFFA098BA),
    ),
  ),
  mono(
    '极简霜白',
    '极简',
    PaletteSpec(
      seed: Color(0xFF1C1F24),
      paper: Color(0xFFF7F8FA),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF1C1F24),
      ink: Color(0xFF111317),
      muted: Color(0xFF686E78),
    ),
    PaletteSpec(
      seed: Color(0xFFE6E9EF),
      paper: Color(0xFF0B0C0E),
      card: Color(0xFF16181C),
      accent: Color(0xFFF4F6FA),
      ink: Color(0xFFF9FAFC),
      muted: Color(0xFF939AA6),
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
    return ZutPalette.skyBlue;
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

  /// 12 crisp 2-tone Sleepy/iOS pastel course gradients.
  static const List<CourseSwatch> morandiSwatches = [
    CourseSwatch(
      fillLight: Color(0xFFE5F0FF),
      fillLightEnd: Color(0xFFD4E6FF),
      fillDark: Color(0xFF1C304D),
      fillDarkEnd: Color(0xFF16263E),
      accent: Color(0xFF3B7BFF),
      inkLight: Color(0xFF173A7A),
      inkDark: Color(0xFFDCEBFF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFE3F7EE),
      fillLightEnd: Color(0xFFCEEFE0),
      fillDark: Color(0xFF17382B),
      fillDarkEnd: Color(0xFF122C22),
      accent: Color(0xFF1EA870),
      inkLight: Color(0xFF104A32),
      inkDark: Color(0xFFD6F7E8),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFEFE0),
      fillLightEnd: Color(0xFFFFE1C7),
      fillDark: Color(0xFF422C19),
      fillDarkEnd: Color(0xFF352212),
      accent: Color(0xFFEC7E2C),
      inkLight: Color(0xFF6B340E),
      inkDark: Color(0xFFFFE7D1),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFE8F1),
      fillLightEnd: Color(0xFFFFD6E6),
      fillDark: Color(0xFF442031),
      fillDarkEnd: Color(0xFF361826),
      accent: Color(0xFFE05288),
      inkLight: Color(0xFF6B1E3D),
      inkDark: Color(0xFFFFDCEB),
    ),
    CourseSwatch(
      fillLight: Color(0xFFEEEAFF),
      fillLightEnd: Color(0xFFE0D7FF),
      fillDark: Color(0xFF2D224C),
      fillDarkEnd: Color(0xFF231A3D),
      accent: Color(0xFF7B5BF2),
      inkLight: Color(0xFF352078),
      inkDark: Color(0xFFE8E1FF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFE0F6F8),
      fillLightEnd: Color(0xFFCAEDF1),
      fillDark: Color(0xFF15373C),
      fillDarkEnd: Color(0xFF102B2F),
      accent: Color(0xFF1D9DA8),
      inkLight: Color(0xFF104A52),
      inkDark: Color(0xFFD3F4F7),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFF7DC),
      fillLightEnd: Color(0xFFFFEDC0),
      fillDark: Color(0xFF3F3518),
      fillDarkEnd: Color(0xFF322911),
      accent: Color(0xFFD99E1E),
      inkLight: Color(0xFF61450B),
      inkDark: Color(0xFFFFF1C7),
    ),
    CourseSwatch(
      fillLight: Color(0xFFE8EDFF),
      fillLightEnd: Color(0xFFD7E0FF),
      fillDark: Color(0xFF21294D),
      fillDarkEnd: Color(0xFF19203E),
      accent: Color(0xFF536DF0),
      inkLight: Color(0xFF1E2D78),
      inkDark: Color(0xFFE0E6FF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFFFEBE8),
      fillLightEnd: Color(0xFFFFDAD4),
      fillDark: Color(0xFF44221F),
      fillDarkEnd: Color(0xFF361A17),
      accent: Color(0xFFE05F4F),
      inkLight: Color(0xFF6B231A),
      inkDark: Color(0xFFFFDFDA),
    ),
    CourseSwatch(
      fillLight: Color(0xFFEDF6E2),
      fillLightEnd: Color(0xFFDDECC9),
      fillDark: Color(0xFF29371B),
      fillDarkEnd: Color(0xFF202B14),
      accent: Color(0xFF6EA332),
      inkLight: Color(0xFF334F13),
      inkDark: Color(0xFFE5F2D5),
    ),
    CourseSwatch(
      fillLight: Color(0xFFF6E9FF),
      fillLightEnd: Color(0xFFECD5FF),
      fillDark: Color(0xFF382047),
      fillDarkEnd: Color(0xFF2C1838),
      accent: Color(0xFFA754E0),
      inkLight: Color(0xFF4F1D73),
      inkDark: Color(0xFFF1DDFF),
    ),
    CourseSwatch(
      fillLight: Color(0xFFEBF2F7),
      fillLightEnd: Color(0xFFDCE7F0),
      fillDark: Color(0xFF212D38),
      fillDarkEnd: Color(0xFF19232C),
      accent: Color(0xFF5A7F9E),
      inkLight: Color(0xFF223C52),
      inkDark: Color(0xFFE0ECF5),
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
        color: spec.card.withValues(alpha: isDark ? 0.86 : 0.92),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: (isDark ? Colors.white : Colors.black).withValues(
              alpha: isDark ? 0.08 : 0.045,
            ),
            width: 0.8,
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
            alpha: isDark ? 0.10 : 0.06,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: spec.card.withValues(alpha: isDark ? 0.72 : 0.88),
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
