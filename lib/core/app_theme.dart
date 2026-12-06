import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Tokens de color ──────────────────────────────────────────────────────────
/// Colores de la app como extensión del tema: los widgets los leen con
/// `context.c.<token>` y cambian solos al cambiar de tema.
///
/// Regla: `ink` para todo lo que se lee; `accentAmber` solo para estado,
/// selección y la acción principal.
@immutable
class SenhaColors extends ThemeExtension<SenhaColors> {
  const SenhaColors({
    required this.inkDeep,
    required this.inkSurface,
    required this.inkBorder,
    required this.inkMid,
    required this.inkLight,
    required this.ink,
    required this.scaffold,
    required this.accentAmber,
    required this.accentGreen,
    required this.accentRed,
    required this.onAccent,
    required this.pwDigit,
    required this.pwSymbol,
  });

  final Color inkDeep;     // pozo hundido: fill de inputs, bloques, pastillas
  final Color inkSurface;  // cards / sheets / diálogos
  final Color inkBorder;   // bordes y divisores (nunca texto)
  final Color inkMid;      // texto terciario: etiquetas, hints, iconos
  final Color inkLight;    // texto secundario: descripciones
  final Color ink;         // texto principal
  final Color scaffold;    // fondo de pantalla
  final Color accentAmber; // acento: estado, selección, acción principal
  final Color accentGreen; // éxito / copiado
  final Color accentRed;   // error / borrar
  final Color onAccent;    // texto e iconos sobre accentAmber
  final Color pwDigit;     // dígitos de la contraseña
  final Color pwSymbol;    // símbolos de la contraseña

  @override
  SenhaColors copyWith({
    Color? inkDeep, Color? inkSurface, Color? inkBorder, Color? inkMid,
    Color? inkLight, Color? ink, Color? scaffold, Color? accentAmber,
    Color? accentGreen, Color? accentRed, Color? onAccent, Color? pwDigit,
    Color? pwSymbol,
  }) => SenhaColors(
    inkDeep:     inkDeep     ?? this.inkDeep,
    inkSurface:  inkSurface  ?? this.inkSurface,
    inkBorder:   inkBorder   ?? this.inkBorder,
    inkMid:      inkMid      ?? this.inkMid,
    inkLight:    inkLight    ?? this.inkLight,
    ink:         ink         ?? this.ink,
    scaffold:    scaffold    ?? this.scaffold,
    accentAmber: accentAmber ?? this.accentAmber,
    accentGreen: accentGreen ?? this.accentGreen,
    accentRed:   accentRed   ?? this.accentRed,
    onAccent:    onAccent    ?? this.onAccent,
    pwDigit:     pwDigit     ?? this.pwDigit,
    pwSymbol:    pwSymbol    ?? this.pwSymbol,
  );

  @override
  SenhaColors lerp(SenhaColors? other, double t) {
    if (other == null) return this;
    return SenhaColors(
      inkDeep:     Color.lerp(inkDeep,     other.inkDeep,     t)!,
      inkSurface:  Color.lerp(inkSurface,  other.inkSurface,  t)!,
      inkBorder:   Color.lerp(inkBorder,   other.inkBorder,   t)!,
      inkMid:      Color.lerp(inkMid,      other.inkMid,      t)!,
      inkLight:    Color.lerp(inkLight,    other.inkLight,    t)!,
      ink:         Color.lerp(ink,         other.ink,         t)!,
      scaffold:    Color.lerp(scaffold,    other.scaffold,    t)!,
      accentAmber: Color.lerp(accentAmber, other.accentAmber, t)!,
      accentGreen: Color.lerp(accentGreen, other.accentGreen, t)!,
      accentRed:   Color.lerp(accentRed,   other.accentRed,   t)!,
      onAccent:    Color.lerp(onAccent,    other.onAccent,    t)!,
      pwDigit:     Color.lerp(pwDigit,     other.pwDigit,     t)!,
      pwSymbol:    Color.lerp(pwSymbol,    other.pwSymbol,    t)!,
    );
  }
}

/// Acceso corto a los tokens: `context.c.inkMid`.
extension SenhaColorsContext on BuildContext {
  SenhaColors get c => Theme.of(this).extension<SenhaColors>()!;
}

/// Paleta completa de un tema: brillo + tokens.
@immutable
class SenhaPalette {
  const SenhaPalette(this.brightness, this.colors);
  final Brightness brightness;
  final SenhaColors colors;
}

// ─── Temas disponibles ────────────────────────────────────────────────────────
// Cuadrícula 2×2: temperatura × luminosidad. Hex de la spec visual v1.1; todo
// el texto (incluido inkMid) cumple AA sobre scaffold, inkSurface e inkDeep.
// Los nombres son propios y no se traducen, como "Senha" y "Vault".
enum AppThemeId {
  breu('Breu', SenhaPalette(Brightness.dark, SenhaColors(
    scaffold:    Color(0xFF0A0A0B),
    inkDeep:     Color(0xFF070708),
    inkSurface:  Color(0xFF141416),
    inkBorder:   Color(0xFF2D2D33),
    inkMid:      Color(0xFF86868F),
    inkLight:    Color(0xFFB4B4BC),
    ink:         Color(0xFFF4F4F5),
    accentAmber: Color(0xFFF4F4F5), // acento = texto (monocromo)
    onAccent:    Color(0xFF0A0A0B),
    accentGreen: Color(0xFF2EE6A6),
    accentRed:   Color(0xFFFF6B76),
    pwDigit:     Color(0xFF8CC8FF),
    pwSymbol:    Color(0xFFFFBE73),
  ))),
  brasa('Brasa', SenhaPalette(Brightness.dark, SenhaColors(
    scaffold:    Color(0xFF110F0D),
    inkDeep:     Color(0xFF0B0A08),
    inkSurface:  Color(0xFF1B1815),
    inkBorder:   Color(0xFF36302A),
    inkMid:      Color(0xFF958B7F),
    inkLight:    Color(0xFFBFB5A8),
    ink:         Color(0xFFF3ECE1),
    accentAmber: Color(0xFFF2A65A), // ascua: único tema con acento de color
    onAccent:    Color(0xFF110F0D),
    accentGreen: Color(0xFF6FD9A3),
    accentRed:   Color(0xFFFF7A6B),
    pwDigit:     Color(0xFF9CCDE6),
    pwSymbol:    Color(0xFFF2B36B),
  ))),
  papel('Papel', SenhaPalette(Brightness.light, SenhaColors(
    scaffold:    Color(0xFFF5F2EC),
    inkDeep:     Color(0xFFECE7DE),
    inkSurface:  Color(0xFFFDFCF9),
    inkBorder:   Color(0xFFDCD5C8),
    inkMid:      Color(0xFF6A6358),
    inkLight:    Color(0xFF4A443B),
    ink:         Color(0xFF1B1915),
    accentAmber: Color(0xFF1B1915), // acento = tinta
    onAccent:    Color(0xFFF5F2EC),
    accentGreen: Color(0xFF0B7650),
    accentRed:   Color(0xFFB8323A),
    pwDigit:     Color(0xFF1F5C9E),
    pwSymbol:    Color(0xFF9A4B00),
  ))),
  cal('Cal', SenhaPalette(Brightness.light, SenhaColors(
    scaffold:    Color(0xFFF3F4F6),
    inkDeep:     Color(0xFFE8EAEE),
    inkSurface:  Color(0xFFFFFFFF),
    inkBorder:   Color(0xFFD3D7DE),
    inkMid:      Color(0xFF5E6570),
    inkLight:    Color(0xFF40454E),
    ink:         Color(0xFF111317),
    accentAmber: Color(0xFF111317), // acento = tinta
    onAccent:    Color(0xFFFFFFFF),
    accentGreen: Color(0xFF087A50),
    accentRed:   Color(0xFFC0303C),
    pwDigit:     Color(0xFF1C5DA8),
    pwSymbol:    Color(0xFF9C4700),
  )));

  const AppThemeId(this.label, this.palette);
  final String label;
  final SenhaPalette palette;
}

abstract final class AppTheme {
  // ─── Tipografía ───────────────────────────────────────────────────────────
  static const String fontBrand   = 'Syne';  // SOLO nombres de la app (Senha / Vault)
  static const String fontDisplay = 'Geologica';     // texto de interfaz
  static const String fontMono    = 'SourceCodePro'; // contraseña / IDs / valores
  static const List<FontFeature> monoFeatures = [FontFeature('zero')]; // 0 tachado

  // ─── Tema elegido ─────────────────────────────────────────────────────────
  static const String _kThemeKey = 'app_theme_id';

  // Ids guardados antes del renombrado (spec v1.1) → tema nuevo equivalente
  static const Map<String, AppThemeId> _legacyIds = {
    'obsidian': AppThemeId.breu,
    'midnight': AppThemeId.brasa,
    'paper':    AppThemeId.papel,
    'frost':    AppThemeId.cal,
  };

  /// Tema activo. MaterialApp lo escucha con un ValueListenableBuilder.
  static final ValueNotifier<AppThemeId> current = ValueNotifier(AppThemeId.breu);

  /// Id guardado → tema (acepta los ids viejos; por defecto Breu).
  static AppThemeId parseId(String? name) =>
      AppThemeId.values.asNameMap()[name] ?? _legacyIds[name] ?? AppThemeId.breu;

  /// Se llama antes de runApp para arrancar ya con el tema guardado.
  static Future<void> load() async {
    try {
      current.value = parseId(
          (await SharedPreferences.getInstance()).getString(_kThemeKey));
    } catch (_) {
      // Sin preferencias legibles se arranca con el tema por defecto
    }
  }

  static Future<void> select(AppThemeId id) async {
    current.value = id;
    await (await SharedPreferences.getInstance()).setString(_kThemeKey, id.name);
  }

  /// Barras del sistema según el brillo del tema.
  static SystemUiOverlayStyle overlayStyle(SenhaPalette p) {
    final dark = p.brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor:                      Colors.transparent,
      statusBarIconBrightness:             dark ? Brightness.light : Brightness.dark,
      statusBarBrightness:                 p.brightness, // iOS: brillo del fondo
      systemNavigationBarColor:            p.colors.scaffold,
      systemNavigationBarIconBrightness:   dark ? Brightness.light : Brightness.dark,
      // Sin esto Android 10+ pinta un velo sobre la navegación de 3 botones
      systemNavigationBarDividerColor:     Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    );
  }

  // ─── ThemeData ────────────────────────────────────────────────────────────
  static ThemeData build(SenhaPalette p) {
    final c = p.colors;
    final dark = p.brightness == Brightness.dark;
    final inkDeep = c.inkDeep, inkSurface = c.inkSurface, inkBorder = c.inkBorder,
        inkMid = c.inkMid, inkLight = c.inkLight, ink = c.ink, accentRed = c.accentRed;
    final base = ThemeData(useMaterial3: true, brightness: p.brightness);
    OutlineInputBorder field(Color color, [double width = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );

    return base.copyWith(
      extensions: [c],
      primaryColor:            inkDeep,
      scaffoldBackgroundColor: c.scaffold,
      disabledColor:           inkLight,

      colorScheme: ColorScheme(
        brightness:  p.brightness,
        primary:     c.accentAmber,
        secondary:   inkMid,
        surface:     inkSurface,
        error:       accentRed,
        onPrimary:   c.onAccent,
        onSecondary: ink,
        onSurface:   ink,
        onError:     c.onAccent,
        outline:     inkBorder,
      ),

      appBarTheme: AppBarTheme(
        backgroundColor:        c.scaffold,
        surfaceTintColor:       Colors.transparent,
        scrolledUnderElevation: 0,
        elevation:              0,
        systemOverlayStyle:     overlayStyle(p),
      ),

      // Fondo, filo y forma comunes de los sheets (ver showSenhaSheet)
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor:   inkSurface,
        surfaceTintColor:  Colors.transparent,
        elevation:         0,
        modalElevation:    0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          side: BorderSide(color: inkBorder),
        ),
        clipBehavior:      Clip.antiAlias,
        dragHandleColor:   inkBorder,
        dragHandleSize:    const Size(36, 4),
        modalBarrierColor: dark ? const Color(0x99000000) : const Color(0x52000000),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor:  inkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: inkBorder),
        ),
        titleTextStyle: TextStyle(
            fontFamily: fontDisplay, fontSize: 18, fontWeight: FontWeight.w600, color: ink),
        contentTextStyle: TextStyle(
            fontFamily: fontDisplay, fontSize: 14, color: inkLight, height: 1.5),
      ),

      popupMenuTheme: PopupMenuThemeData(
        color:            inkSurface,
        surfaceTintColor: Colors.transparent,
        elevation:        0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: inkBorder),
        ),
        textStyle: TextStyle(fontFamily: fontDisplay, fontSize: 14, color: ink),
      ),

      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor:    c.accentAmber,
        foregroundColor:    c.onAccent,
        elevation:          0,
        highlightElevation: 0,
        focusElevation:     0,
        hoverElevation:     0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color:            c.accentAmber,
        linearTrackColor: inkBorder,
      ),

      snackBarTheme: SnackBarThemeData(
        behavior:         SnackBarBehavior.floating,
        backgroundColor:  ink, // invertido: se lee en los 4 temas
        contentTextStyle: TextStyle(
            fontFamily: fontDisplay, fontSize: 14, fontWeight: FontWeight.w500,
            color: c.scaffold, height: 1.4),
        actionTextColor:  c.scaffold,
        elevation:        0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        insetPadding:     const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),

      // ── Segmented button ──────────────────────────────────────────────────
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
          shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return c.accentAmber;
            return inkSurface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) return c.onAccent;
            return inkLight;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.pressed) ? ink.withAlpha(12) : null),
          side: WidgetStatePropertyAll(BorderSide(color: inkBorder, width: 1)),
          textStyle: const WidgetStatePropertyAll(TextStyle(
              fontFamily: fontDisplay, fontSize: 13.5,
              fontWeight: FontWeight.w500, letterSpacing: 0)),
          splashFactory: NoSplash.splashFactory,
        ),
      ),

      // ── Input decoration ──────────────────────────────────────────────────
      // Input = pozo hundido (inkDeep) dentro de la card
      inputDecorationTheme: InputDecorationTheme(
        filled:             true,
        fillColor:          inkDeep,
        contentPadding:     const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border:             field(inkBorder),
        enabledBorder:      field(inkBorder),
        focusedBorder:      field(c.accentAmber, 1.5),
        errorBorder:        field(accentRed),
        focusedErrorBorder: field(accentRed, 1.5),
        disabledBorder:     field(inkBorder.withAlpha(120)),
        hintStyle:  TextStyle(color: inkMid, fontFamily: fontMono, fontSize: 14, letterSpacing: 0.2),
        labelStyle: TextStyle(color: inkMid, fontFamily: fontDisplay, fontSize: 14, fontWeight: FontWeight.w400),
        // Solo la etiqueta con foco destaca; el resto en inkLight
        floatingLabelStyle: WidgetStateTextStyle.resolveWith((s) => TextStyle(
          fontFamily: fontDisplay, fontSize: 12, fontWeight: FontWeight.w500,
          color: s.contains(WidgetState.focused) ? c.accentAmber : inkLight,
        )),
        errorStyle: TextStyle(fontFamily: fontDisplay, fontSize: 12, color: accentRed),
      ),

      // ── Elevated button ───────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor:         c.accentAmber,
          foregroundColor:         c.onAccent,
          disabledBackgroundColor: inkBorder,
          disabledForegroundColor: inkMid,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: fontDisplay, fontSize: 15,
            fontWeight: FontWeight.w600, letterSpacing: 0,
          ),
          elevation: 0,
        ).copyWith(
          // Pressed sutil (oscurece un poco) en vez del ripple de Material
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.pressed)) return c.onAccent.withAlpha(36);
            if (states.contains(WidgetState.focused)) return c.onAccent.withAlpha(24); // teclado
            if (states.contains(WidgetState.hovered)) return c.onAccent.withAlpha(14);
            return null;
          }),
        ),
      ),

      // ── Outlined button ───────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: inkBorder),
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
              fontFamily: fontDisplay, fontSize: 14, fontWeight: FontWeight.w500),
        ).copyWith(
          splashFactory: NoSplash.splashFactory,
          overlayColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.pressed) ? ink.withAlpha(14) : null),
        ),
      ),

      // ── Text button ───────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: inkLight,
          splashFactory: NoSplash.splashFactory,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontFamily: fontDisplay, fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),

      // ── Tema del texto ────────────────────────────────────────────────────────
      textTheme: const TextTheme(
        // displayLarge → titleLarge: solo cambia fontFamily. Los títulos Syne
        // heredan de aquí con copyWith: no tocar weight/letterSpacing/height
        displayLarge:  TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w700, letterSpacing: -1),
        displayMedium: TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        displaySmall:  TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        headlineLarge: TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w700, letterSpacing: -0.4),
        headlineMedium:TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w600, letterSpacing: -0.3),
        titleLarge:    TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w600, letterSpacing: -0.2),
        titleMedium:   TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w600, fontSize: 15, letterSpacing: -0.1, height: 1.35),
        bodyLarge:     TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w400, fontSize: 16, height: 1.5),
        bodyMedium:    TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w400, fontSize: 14, height: 1.55),
        bodySmall:     TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w400, fontSize: 12, letterSpacing: 0.1, height: 1.4),
        labelLarge:    TextStyle(fontFamily: fontDisplay, fontWeight: FontWeight.w500, fontSize: 14),
        labelMedium:   TextStyle(fontFamily: fontMono,    fontWeight: FontWeight.w500, fontSize: 11, letterSpacing: 1.4),
        labelSmall:    TextStyle(fontFamily: fontMono,    fontWeight: FontWeight.w500, fontSize: 10.5, letterSpacing: 1.2),
      ).apply(bodyColor: ink, displayColor: ink),

      cardTheme: CardThemeData(
        color:     inkSurface,
        elevation: 0,
        margin:    EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: inkBorder),
        ),
      ),

      dividerColor: inkBorder,
      iconTheme: IconThemeData(color: inkMid),
    );
  }
}
