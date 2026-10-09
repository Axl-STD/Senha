import 'package:flutter/material.dart';

abstract final class AppTheme {
  // ─── Paleta negro → blanco ───────────────────────────────────────────────
  static const Color inkDeep    = Color(0xFF000000); // fondo base
  static const Color inkSurface = Color(0xFF111111); // cards / inputs
  static const Color inkBorder  = Color(0xFF222222); // bordes
  static const Color inkMid     = Color(0xFF666666); // secundario / iconos
  static const Color inkLight   = Color(0xFF999999); // hints / disabled

  static const Color scaffoldDark  = Color(0xFF000000);
  static const Color scaffoldLight = Color(0xFFFFFFFF);

  // ─── Acentos funcionales (se conservan) ──────────────────────────────────
  static const Color accentGreen = Color(0xFF00E5A0); // éxito / copiar
  static const Color accentRed   = Color(0xFFFF4757); // error
  // Blanco puro como acento principal 
  static const Color accentAmber = Color(0xFFFFFFFF);

  // ─── Tipografía ───────────────────────────────────────────────────────────
  static const String fontBrand   = 'Syne';  // SOLO nombres de la app (Senha / Vault)
  static const String fontDisplay = 'Inter'; // texto de interfaz
  static const String fontMono    = 'SpaceMono';

  // ─── ThemeData ────────────────────────────────────────────────────────────
  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      primaryColor:            inkDeep,
      scaffoldBackgroundColor: scaffoldDark,
      disabledColor:           inkLight,

      colorScheme: const ColorScheme.dark(
        primary:     scaffoldLight,
        secondary:   inkMid,
        surface:     inkSurface,
        error:       accentRed,
        onPrimary:   inkDeep,
        onSecondary: scaffoldLight,
        onSurface:   scaffoldLight,
        onError:     scaffoldLight,
        outline:     inkBorder,
      ),

      // ── Segmented button ──────────────────────────────────────────────────
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return scaffoldLight;
            return inkSurface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return inkDeep;
            return inkMid;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: inkBorder, width: 1),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(fontFamily: fontMono, fontSize: 12, letterSpacing: 0.5),
          ),
        ),
      ),

      // ── Input decoration ──────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled:         true,
        fillColor:      inkSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: inkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: inkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: scaffoldLight, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accentRed),
        ),
        hintStyle: const TextStyle(color: inkMid, fontFamily: fontMono, fontSize: 13),
        labelStyle: const TextStyle(color: inkMid, fontFamily: fontDisplay, fontSize: 14),
        floatingLabelStyle: const TextStyle(
            color: scaffoldLight, fontFamily: fontDisplay, fontSize: 12),
      ),

      // ── Elevated button ───────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scaffoldLight,
          foregroundColor: inkDeep,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(
            fontFamily: fontDisplay, fontSize: 15,
            fontWeight: FontWeight.w700, letterSpacing: 1.5,
          ),
          elevation: 0,
        ),
      ),

      // ── Tema del texto ────────────────────────────────────────────────────────
      textTheme: const TextTheme(
        displayLarge:  TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w800, letterSpacing: -1),
        displayMedium: TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w700),
        displaySmall:  TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w700),
        headlineMedium:TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w600),
        titleLarge:    TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w500),
        titleMedium:   TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w500, fontSize: 14),
        bodyLarge:     TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w400, fontSize: 16, height: 1.5),
        bodyMedium:    TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w400, fontSize: 14, height: 1.6),
        bodySmall:     TextStyle(fontFamily: fontMono,    fontSize: 12, letterSpacing: 0.3),
        labelLarge:    TextStyle(fontFamily: fontMono,    fontSize: 13, letterSpacing: 0.5),
        labelMedium:   TextStyle(fontFamily: fontMono,    fontSize: 11, letterSpacing: 0.8),
        labelSmall:    TextStyle(fontFamily: fontMono,    fontSize: 10, letterSpacing: 1.0),
      ).apply(bodyColor: scaffoldLight, displayColor: scaffoldLight),

      cardTheme: CardThemeData(
        color:     inkSurface,
        elevation: 0,
        margin:    EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: inkBorder),
        ),
      ),

      dividerColor: inkBorder,
      iconTheme: const IconThemeData(color: inkMid),
    );
  }
}