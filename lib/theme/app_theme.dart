import 'package:flutter/material.dart';

enum AppThemeId { blueprint, slate, copper, midnight, forest }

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
      case AppThemeId.slate:     return 'slate';
      case AppThemeId.copper:    return 'copper';
      case AppThemeId.midnight:  return 'midnight';
      case AppThemeId.forest:    return 'forest';
    }
  }
}

class EngLogTheme {
  static const all = [_blueprint, _slate, _copper, _midnight, _forest];

  // ── Blueprint: crisp navy + amber accent, light background ────────────────
  static const _blueprint = AppThemeDefinition(
    id: AppThemeId.blueprint,
    name: 'Blueprint',
    note: 'Crisp navy and amber. The classic engineer\'s palette.',
    swatches: [
      Color(0xFFF4F6FB), // scaffold
      Color(0xFF1A3A6B), // primary
      Color(0xFFF5A623), // accent / secondary
      Color(0xFFFFFFFF), // surface / card
    ],
    barColor: Color(0xFF1A3A6B),
  );

  // ── Slate: sophisticated cool-grey + electric teal ─────────────────────────
  static const _slate = AppThemeDefinition(
    id: AppThemeId.slate,
    name: 'Slate',
    note: 'Cool grey with electric teal. Modern and professional.',
    swatches: [
      Color(0xFFF0F2F5), // scaffold
      Color(0xFF0E7490), // primary (teal-700)
      Color(0xFF06B6D4), // accent  (cyan-500)
      Color(0xFFFFFFFF), // surface
    ],
    barColor: Color(0xFF0E7490),
  );

  // ── Copper: warm stone + copper accent ────────────────────────────────────
  static const _copper = AppThemeDefinition(
    id: AppThemeId.copper,
    name: 'Copper',
    note: 'Warm stone and copper. Earthy and distinctive.',
    swatches: [
      Color(0xFFF6F1EC), // scaffold
      Color(0xFF7C3A1A), // primary (copper-brown)
      Color(0xFFBF6422), // accent  (copper)
      Color(0xFFFFFCF9), // surface
    ],
    barColor: Color(0xFF7C3A1A),
  );

  // ── Midnight: dark charcoal + electric blue accent (dark theme) ────────────
  static const _midnight = AppThemeDefinition(
    id: AppThemeId.midnight,
    name: 'Midnight',
    note: 'Dark charcoal with electric blue. Easy on the eyes at night.',
    swatches: [
      Color(0xFF0D1117), // scaffold
      Color(0xFF58A6FF), // primary
      Color(0xFFFF7A45), // accent
      Color(0xFF161B22), // surface / card
    ],
    barColor: Color(0xFF161B22),
  );

  // ── Forest: deep green + gold ─────────────────────────────────────────────
  static const _forest = AppThemeDefinition(
    id: AppThemeId.forest,
    name: 'Forest',
    note: 'Deep forest green with a golden accent. Calm and focused.',
    swatches: [
      Color(0xFFEDF3EE), // scaffold
      Color(0xFF1A5C38), // primary (forest green)
      Color(0xFFCB9C1A), // accent  (gold)
      Color(0xFFFBFEFC), // surface
    ],
    barColor: Color(0xFF1A5C38),
  );

  static AppThemeDefinition fromKey(String key) {
    return all.firstWhere(
      (t) => t.key == key,
      orElse: () => _blueprint,
    );
  }

  // ── Light theme ───────────────────────────────────────────────────────────

  static ThemeData lightTheme(AppThemeDefinition theme) {
    final primary = theme.barColor;
    final accent  = theme.swatches[2];
    final scaffold = theme.swatches[0];
    final surface  = theme.swatches.length > 3 ? theme.swatches[3] : Colors.white;

    // Readable on-secondary: dark text on bright accents (blueprint, slate, forest)
    // white text on dark accents (copper has medium accent)
    final onAccent = _needsDarkText(accent) ? const Color(0xFF17202E) : Colors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary:            primary,
        onPrimary:          Colors.white,
        primaryContainer:   primary.withOpacity(0.12),
        onPrimaryContainer: primary,
        secondary:          accent,
        onSecondary:        onAccent,
        secondaryContainer: accent.withOpacity(0.15),
        onSecondaryContainer: const Color(0xFF17202E),
        surface:            surface,
        onSurface:          const Color(0xFF17202E),
        surfaceContainerHighest: scaffold,
        outline:            const Color(0xFFB0BAC6),
        outlineVariant:     const Color(0xFFD6DCE4),
        error:              const Color(0xFFC0392B),
        onError:            Colors.white,
        errorContainer:     const Color(0xFFFFEDEC),
        onErrorContainer:   const Color(0xFF7B1A14),
      ),
      scaffoldBackgroundColor: scaffold,

      // ── AppBar ──────────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),

      // ── Navigation bar ──────────────────────────────────────────────────────
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: primary,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Colors.white);
          }
          return const IconThemeData(color: Color(0xFF566274));
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: primary,
            );
          }
          return const TextStyle(fontSize: 11, color: Color(0xFF566274));
        }),
        elevation: 2,
        height: 64,
      ),

      // ── Card ────────────────────────────────────────────────────────────────
      cardTheme: CardTheme(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: primary.withOpacity(0.18), width: 1),
        ),
      ),

      // ── Input ───────────────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scaffold,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFB0BAC6), width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFB0BAC6), width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFC0392B), width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Color(0xFFC0392B), width: 2),
        ),
        labelStyle: const TextStyle(color: Color(0xFF566274)),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith((states) {
          if (states.contains(WidgetState.focused)) return TextStyle(color: primary);
          return const TextStyle(color: Color(0xFF566274));
        }),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),

      // ── Elevated button (accent coloured) ───────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          minimumSize: const Size(80, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),

      // ── Filled button (primary) ─────────────────────────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(80, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),

      // ── Outlined button ─────────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(80, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: BorderSide(color: primary, width: 1.5),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),

      // ── Text button ─────────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
      ),

      // ── Chip ────────────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: scaffold,
        selectedColor: primary.withOpacity(0.15),
        checkmarkColor: primary,
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: Color(0xFFB0BAC6)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),

      // ── Divider ─────────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: Color(0xFFE2E8F0),
        thickness: 1,
        space: 1,
      ),

      // ── Typography ──────────────────────────────────────────────────────────
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.3),
        titleLarge:    TextStyle(fontWeight: FontWeight.w600),
        titleMedium:   TextStyle(fontWeight: FontWeight.w600),
        titleSmall:    TextStyle(fontWeight: FontWeight.w600),
        labelLarge:    TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  // ── Dark theme (Midnight only; others fall back gracefully) ───────────────

  static ThemeData darkTheme(AppThemeDefinition theme) {
    if (theme.id == AppThemeId.midnight) {
      const primary  = Color(0xFF58A6FF);
      const accent   = Color(0xFFFF7A45);
      const scaffold = Color(0xFF0D1117);
      const surface  = Color(0xFF161B22);

      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary:              primary,
          onPrimary:            Color(0xFF050D1A),
          primaryContainer:     Color(0xFF1A2D47),
          onPrimaryContainer:   primary,
          secondary:            accent,
          onSecondary:          Color(0xFF1A0A00),
          secondaryContainer:   Color(0xFF3D1E0C),
          onSecondaryContainer: Color(0xFFFFBFA0),
          surface:              surface,
          onSurface:            Color(0xFFE6EDF3),
          surfaceContainerHighest: Color(0xFF21262D),
          outline:              Color(0xFF30363D),
          outlineVariant:       Color(0xFF21262D),
          error:                Color(0xFFF85149),
          onError:              Color(0xFF1A0000),
          errorContainer:       Color(0xFF3D0000),
          onErrorContainer:     Color(0xFFFFB3AE),
        ),
        scaffoldBackgroundColor: scaffold,
        appBarTheme: const AppBarTheme(
          backgroundColor: surface,
          foregroundColor: Color(0xFFE6EDF3),
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          indicatorColor: primary,
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: Color(0xFF050D1A));
            }
            return const IconThemeData(color: Color(0xFF8B949E));
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                fontSize: 11, fontWeight: FontWeight.w700, color: primary);
            }
            return const TextStyle(fontSize: 11, color: Color(0xFF8B949E));
          }),
          elevation: 2,
          height: 64,
        ),
        cardTheme: CardTheme(
          color: surface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Color(0xFF30363D), width: 1),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: scaffold,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF30363D), width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Color(0xFF30363D), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: primary, width: 2),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: const Color(0xFF1A0A00),
            minimumSize: const Size(80, 46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            elevation: 0,
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: const Color(0xFF050D1A),
            minimumSize: const Size(80, 46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primary,
            minimumSize: const Size(80, 46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            side: const BorderSide(color: primary, width: 1.5),
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: primary,
            textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
        chipTheme: ChipThemeData(
          backgroundColor: const Color(0xFF21262D),
          selectedColor: const Color(0xFF1A2D47),
          checkmarkColor: primary,
          labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
            side: const BorderSide(color: Color(0xFF30363D)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFF21262D),
          thickness: 1,
          space: 1,
        ),
        textTheme: const TextTheme(
          headlineSmall: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.3),
          titleLarge:    TextStyle(fontWeight: FontWeight.w600),
          titleMedium:   TextStyle(fontWeight: FontWeight.w600),
          titleSmall:    TextStyle(fontWeight: FontWeight.w600),
          labelLarge:    TextStyle(fontWeight: FontWeight.w600),
        ),
      );
    }

    // All other themes: use their light palette in dark mode as a sensible fallback
    // (only Midnight is a true dark theme)
    return lightTheme(theme);
  }

  /// Returns true when the given background colour needs dark (near-black) text.
  static bool _needsDarkText(Color bg) {
    final luminance = bg.computeLuminance();
    return luminance > 0.35;
  }
}
