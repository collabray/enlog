import 'package:flutter/material.dart';

enum AppThemeId { blueprint, clean, forest, indigo, graphite }

class AppThemeDefinition {
  final AppThemeId id;
  final String name;
  final String note;
  final List<Color> swatches;
  final Color barColor;

  const AppThemeDefinition({
    required this.id,
    required this.name,
    required this.note,
    required this.swatches,
    required this.barColor,
  });

  String get key {
    switch (id) {
      case AppThemeId.blueprint: return 'blueprint';
      case AppThemeId.clean: return 'clean';
      case AppThemeId.forest: return 'forest';
      case AppThemeId.indigo: return 'indigo';
      case AppThemeId.graphite: return 'graphite';
    }
  }
}

class EngLogTheme {
  static const all = [_blueprint, _clean, _forest, _indigo, _graphite];

  static const _blueprint = AppThemeDefinition(
    id: AppThemeId.blueprint,
    name: 'Blueprint',
    note: 'Grid paper. Follows your device, light or dark.',
    swatches: [Color(0xFFF1F4EF), Color(0xFF1B4A99), Color(0xFFF5C400), Color(0xFF0F2747)],
    barColor: Color(0xFF0F2747),
  );

  static const _clean = AppThemeDefinition(
    id: AppThemeId.clean,
    name: 'Clean teal',
    note: 'Light, airy and simple.',
    swatches: [Color(0xFFE8EFF1), Color(0xFF0F766E), Color(0xFFF5A524), Color(0xFFFFFFFF)],
    barColor: Color(0xFF0F766E),
  );

  static const _forest = AppThemeDefinition(
    id: AppThemeId.forest,
    name: 'Forest',
    note: 'Calm green with a gold button.',
    swatches: [Color(0xFFE7EFE5), Color(0xFF1F6B3A), Color(0xFFF0C030), Color(0xFFFBFDFA)],
    barColor: Color(0xFF1F6B3A),
  );

  static const _indigo = AppThemeDefinition(
    id: AppThemeId.indigo,
    name: 'Indigo',
    note: 'Cool and modern.',
    swatches: [Color(0xFFECEDF9), Color(0xFF4338CA), Color(0xFFFBBF24), Color(0xFFFFFFFF)],
    barColor: Color(0xFF4338CA),
  );

  static const _graphite = AppThemeDefinition(
    id: AppThemeId.graphite,
    name: 'Graphite',
    note: 'Dark and easy on the eyes at night.',
    swatches: [Color(0xFF121418), Color(0xFF79BBFF), Color(0xFFFF9D42), Color(0xFF1B1F25)],
    barColor: Color(0xFF1B1F25),
  );

  static AppThemeDefinition fromKey(String key) {
    return all.firstWhere(
      (t) => t.key == key,
      orElse: () => _blueprint,
    );
  }

  static ThemeData lightTheme(AppThemeDefinition theme) {
    final primary = theme.id == AppThemeId.blueprint ? const Color(0xFF1B4A99) : theme.barColor;
    final accent = theme.id == AppThemeId.blueprint ? const Color(0xFFF5C400) : theme.swatches[2];

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: primary,
        onPrimary: Colors.white,
        secondary: accent,
        onSecondary: const Color(0xFF17202E),
        surface: theme.swatches.length > 3 ? theme.swatches[3] : Colors.white,
        onSurface: const Color(0xFF17202E),
      ),
      scaffoldBackgroundColor: theme.swatches[0],
      appBarTheme: AppBarTheme(
        backgroundColor: theme.barColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: theme.swatches.length > 3 ? theme.swatches[3] : Colors.white,
        indicatorColor: primary,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF17202E));
          }
          return const TextStyle(fontSize: 11, color: Color(0xFF566274));
        }),
      ),
      cardTheme: CardTheme(
        color: theme.swatches.length > 3 ? theme.swatches[3] : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: Color(0xFF17202E), width: 1.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: theme.swatches[0],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFFB9C4CF), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: const BorderSide(color: Color(0xFFB9C4CF), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(4),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: const Color(0xFF17202E),
          minimumSize: const Size(80, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: const BorderSide(color: Color(0xFF17202E), width: 1.5),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF17202E),
          minimumSize: const Size(80, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
          side: const BorderSide(color: Color(0xFF17202E), width: 1.5),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: theme.swatches[0],
        selectedColor: primary,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: Color(0xFFB9C4CF)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),
    );
  }

  static ThemeData darkTheme(AppThemeDefinition theme) {
    if (theme.id == AppThemeId.graphite) {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF79BBFF),
          onPrimary: Color(0xFF0A1522),
          secondary: Color(0xFFFF9D42),
          onSecondary: Color(0xFF1A1006),
          surface: Color(0xFF1B1F25),
          onSurface: Color(0xFFEDF0F4),
        ),
        scaffoldBackgroundColor: const Color(0xFF121418),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1B1F25),
          foregroundColor: Color(0xFFEDF0F4),
          elevation: 0,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Color(0xFF1B1F25),
          indicatorColor: Color(0xFF79BBFF),
        ),
        cardTheme: CardTheme(
          color: const Color(0xFF1B1F25),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: Color(0xFF363D47), width: 1.5),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF121418),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: Color(0xFF5D6876), width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: Color(0xFF5D6876), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(4),
            borderSide: const BorderSide(color: Color(0xFF79BBFF), width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        ),
      );
    }
    // Blueprint dark fallback
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFF9CC2FF),
        onPrimary: Color(0xFF0B1F3D),
        secondary: Color(0xFFF5C400),
        onSecondary: Color(0xFF17202E),
        surface: Color(0xFF12305A),
        onSurface: Color(0xFFEAF1FF),
      ),
      scaffoldBackgroundColor: const Color(0xFF0F2747),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F2747),
        foregroundColor: Color(0xFFEAF1FF),
        elevation: 0,
      ),
    );
  }
}
