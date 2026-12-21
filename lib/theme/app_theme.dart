import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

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
  zutCrimson(
    '中工红韵',
    '中工红',
    PaletteSpec(
      seed: Color(0xFF9B1D20),
      paper: Color(0xFFFFF8F7),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF9B1D20),
      ink: Color(0xFF2B1516),
      muted: Color(0xFF74585A),
    ),
    PaletteSpec(
      seed: Color(0xFFE57373),
      paper: Color(0xFF1D1213),
      card: Color(0xFF2B1C1E),
      accent: Color(0xFFFF8A80),
      ink: Color(0xFFFFEDED),
      muted: Color(0xFFCBB1B3),
    ),
  ),
  longhuGreen(
    '龙湖翠绿',
    '龙湖绿',
    PaletteSpec(
      seed: Color(0xFF006F3E),
      paper: Color(0xFFF2FBF6),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF006F3E),
      ink: Color(0xFF123326),
      muted: Color(0xFF4B6B5D),
    ),
    PaletteSpec(
      seed: Color(0xFF66D19E),
      paper: Color(0xFF11211A),
      card: Color(0xFF1A3026),
      accent: Color(0xFF7BE0B0),
      ink: Color(0xFFE6FFF3),
      muted: Color(0xFFA8C9BA),
    ),
  ),
  creamCat(
    '奶油橘猫',
    '奶油',
    PaletteSpec(
      seed: Color(0xFFD97724),
      paper: Color(0xFFFFFCF3),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFB35412),
      ink: Color(0xFF3E291C),
      muted: Color(0xFF785E4B),
    ),
    PaletteSpec(
      seed: Color(0xFFFFB067),
      paper: Color(0xFF251E17),
      card: Color(0xFF33291F),
      accent: Color(0xFFFFB067),
      ink: Color(0xFFFFF3E0),
      muted: Color(0xFFD1BFA8),
    ),
  ),
  skyBlue(
    '晴空蓝',
    '晴空',
    PaletteSpec(
      seed: Color(0xFF185D99),
      paper: Color(0xFFF3F9FF),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF185D99),
      ink: Color(0xFF15314B),
      muted: Color(0xFF4C6882),
    ),
    PaletteSpec(
      seed: Color(0xFF8CC8FF),
      paper: Color(0xFF121E2B),
      card: Color(0xFF1C2D3F),
      accent: Color(0xFF8CC8FF),
      ink: Color(0xFFE4F2FF),
      muted: Color(0xFFB0C8DE),
    ),
  ),
  sakura(
    '樱花校园',
    '樱花',
    PaletteSpec(
      seed: Color(0xFFB33868),
      paper: Color(0xFFFFF6F9),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFFB33868),
      ink: Color(0xFF472030),
      muted: Color(0xFF7A5362),
    ),
    PaletteSpec(
      seed: Color(0xFFFFA5C7),
      paper: Color(0xFF26171F),
      card: Color(0xFF36212C),
      accent: Color(0xFFFFA5C7),
      ink: Color(0xFFFFECF3),
      muted: Color(0xFFD9B5C4),
    ),
  ),
  lavender(
    '香芋紫',
    '香芋',
    PaletteSpec(
      seed: Color(0xFF6941A5),
      paper: Color(0xFFFAF7FF),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF6941A5),
      ink: Color(0xFF302247),
      muted: Color(0xFF64557A),
    ),
    PaletteSpec(
      seed: Color(0xFFD0AEFF),
      paper: Color(0xFF1E182B),
      card: Color(0xFF2B233D),
      accent: Color(0xFFD0AEFF),
      ink: Color(0xFFF2EBFF),
      muted: Color(0xFFC5B8DC),
    ),
  ),
  mono(
    '极简黑白',
    '黑白',
    PaletteSpec(
      seed: Color(0xFF222222),
      paper: Color(0xFFF8F8F8),
      card: Color(0xFFFFFFFF),
      accent: Color(0xFF1F1F1F),
      ink: Color(0xFF121212),
      muted: Color(0xFF616161),
    ),
    PaletteSpec(
      seed: Color(0xFFE0E0E0),
      paper: Color(0xFF121212),
      card: Color(0xFF1E1E1E),
      accent: Color(0xFFF2F2F2),
      ink: Color(0xFFFFFFFF),
      muted: Color(0xFFB8B8B8),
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

class ZutAppTheme {
  const ZutAppTheme._();

  static const List<Color> courseSwatchesLight = [
    Color(0xFFE3F2FD),
    Color(0xFFE8F5E9),
    Color(0xFFFFF3E0),
    Color(0xFFF3E5F5),
    Color(0xFFFCE4EC),
    Color(0xFFE0F7FA),
    Color(0xFFFFFDE7),
    Color(0xFFEDE7F6),
  ];

  static const List<Color> courseSwatchesDark = [
    Color(0xFF1E354D),
    Color(0xFF1E3A2B),
    Color(0xFF42301B),
    Color(0xFF392347),
    Color(0xFF472031),
    Color(0xFF183A40),
    Color(0xFF3D381B),
    Color(0xFF2D2547),
  ];

  static const List<Color> courseAccentBars = [
    Color(0xFF1976D2),
    Color(0xFF2E7D32),
    Color(0xFFEF6C00),
    Color(0xFF8E24AA),
    Color(0xFFD81B60),
    Color(0xFF00838F),
    Color(0xFFF9A825),
    Color(0xFF5E35B1),
  ];

  static Color courseFill(int index, Brightness brightness) {
    final list = brightness == Brightness.dark
        ? courseSwatchesDark
        : courseSwatchesLight;
    return list[index.abs() % list.length];
  }

  static Color courseBar(int index) =>
      courseAccentBars[index.abs() % courseAccentBars.length];

  static ThemeData build(ZutPalette palette, Brightness brightness) {
    final spec = palette.resolve(brightness);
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
        color: spec.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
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
        systemOverlayStyle: brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
