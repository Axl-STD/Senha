// Capturas 1170×2532 de la app real para el video tutorial.
// Uso: flutter test test_capture/capture_test.dart
// Fuera de test/ para que `flutter test` normal no lo ejecute.
// Es un test, pero fuera de test/: el analizador no lo reconoce como tal.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:senha/core/app_router.dart';
import 'package:senha/core/app_theme.dart';
import 'package:senha/core/crypto_engine.dart';
import 'package:senha/core/vault_export_service.dart';
import 'package:senha/core/vault_models.dart';
import 'package:senha/core/vault_storage.dart';
import 'package:senha/features/main/main_screen.dart';
import 'package:senha/features/splash/splash_screen.dart';
import 'package:senha/features/vault/vault_main_screen.dart';
import 'package:senha/features/vault/vault_welcome_screen.dart';
import 'package:senha/shared/site_field.dart';
import 'package:senha/shared/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _out   = '/home/axl_std/motion-architect/studio/public/senha';
const _scale = 3.0;
const _screen = Rect.fromLTWH(0, 0, 390, 844);
// Respaldo del sistema para banderas y nombres de idioma (zh/ja/ko, hi/bn/ar):
// el motor de test no tiene fuentes del sistema.
const _fallbackFonts = {
  'NotoColorEmoji': '/usr/share/fonts/noto/NotoColorEmoji.ttf',
  'NotoSansCJK':    '/usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc',
  'FreeSans':       '/usr/share/fonts/gnu-free/FreeSans.otf',
};

const _master = 'Qwerty#12345';
const _pin    = '012345';
const _site   = 'github';
const _email  = 'usr-0123@mail.com';

final _shotKey = GlobalKey();
final _rects   = <String, Map<String, Object>>{};

// ─── Datos ────────────────────────────────────────────────────────────────────

class _MemStore implements VaultKeyStore {
  final _data = <String, String>{};
  @override
  Future<String?> read(String key) async => _data[key];
  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

class _FakePicker extends FilePicker {
  _FakePicker(this.files);
  final List<PlatformFile> files;
  @override
  Future<FilePickerResult?> pickFiles({
    String? dialogTitle, String? initialDirectory, FileType type = FileType.any,
    List<String>? allowedExtensions, Function(FilePickerStatus)? onFileLoading,
    bool allowCompression = true, int compressionQuality = 30, bool allowMultiple = false,
    bool withData = false, bool withReadStream = false, bool lockParentWindow = false,
    bool readSequential = false,
  }) async => FilePickerResult(files);
}

VaultContext _ctx(String name, String site, String email, int version, int age) {
  // age: horas atrás. La lista se ordena por updatedAt descendente.
  final t = DateTime(2026, 11, 20, 12).subtract(Duration(hours: age));
  return VaultContext(id: 'id-$site', site: site, email: email, version: version,
      name: name, createdAt: t, updatedAt: t);
}

final _seed = [
  _ctx('GitHub',    'github',    _email,      1, 0),
  _ctx('Gmail',     'gmail',     _email,      1, 1),
  _ctx('Instagram', 'instagram', 'usr.0123',  2, 2),
  _ctx('Netflix',   'netflix',   _email,      1, 3),
  _ctx('Spotify',   'spotify',   _email,      3, 4),
];

/// Dos backups: 3 nuevos, Spotify más reciente (actualizado), 4 iguales.
Future<List<PlatformFile>> _backups() async {
  final spotifyNew = _seed[4].copyWith(name: 'Spotify Family',
      updatedAt: DateTime(2026, 11, 25, 9));
  final a = [_seed[0], _seed[1],
    _ctx('Dropbox', 'dropbox', _email, 1, 30), _ctx('Reddit', 'reddit', 'usr_0123', 1, 31)];
  final b = [_seed[2], _seed[3], spotifyNew, _ctx('Twitch', 'twitch', 'usr0123', 1, 32)];
  Future<PlatformFile> file(String name, List<VaultContext> list) async {
    final bytes = await VaultExportService.encrypt(
        jsonEncode({'contexts': list.map((e) => e.toJson()).toList()}));
    return PlatformFile(name: name, size: bytes.length, bytes: bytes);
  }
  return [await file('senha-phone.senhavault', a), await file('senha-laptop.senhavault', b)];
}

// ─── Utilidades ───────────────────────────────────────────────────────────────

/// Fuentes reales (Syne, Geologica, Source Code Pro, MaterialIcons) desde el
/// FontManifest, más las de respaldo del sistema (_fallbackFonts).
Future<void> _loadFonts() async {
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final f in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(f['family'] as String);
    for (final a in (f['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(a['asset'] as String));
    }
    await loader.load();
  }
  for (final MapEntry(key: family, value: path) in _fallbackFonts.entries) {
    if (!File(path).existsSync()) continue;
    await (FontLoader(family)
          ..addFont(File(path).readAsBytes().then(ByteData.sublistView)))
        .load();
  }
}

/// Avanza tiempo real (isolates, decodificación) y falso hasta que [ready].
Future<void> _until(WidgetTester t, bool Function() ready, {int max = 600}) async {
  for (var i = 0; i < max && !ready(); i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 16));
  }
  expect(ready(), isTrue);
}

/// Espera a que las imágenes visibles estén decodificadas. El ImageStream
/// vive en la zona FakeAsync: precacheImage dentro de runAsync no termina
/// nunca, así que se alterna tiempo real y pump hasta que haya imagen.
Future<void> _decodeImages(WidgetTester t) async {
  bool ready() => find.byType(RawImage).evaluate()
      .every((e) => (e.widget as RawImage).image != null);
  await _until(t, ready, max: 400);
}

Future<void> _settle(WidgetTester t, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _unfocus(WidgetTester t) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pump(const Duration(milliseconds: 400)); // debounce del witness (300 ms)
  await t.pump(const Duration(milliseconds: 200));
}

Future<void> _type(WidgetTester t, Finder f, String text) async {
  await t.enterText(f, text);
  await t.pump();
  await _unfocus(t);
}

Future<void> _tap(WidgetTester t, Finder f, [int ms = 600]) async {
  await t.tap(f, warnIfMissed: false);
  await t.pump();
  await _settle(t, ms);
}

Future<void> _closeSheet(WidgetTester t) async {
  await t.tapAt(const Offset(195, 30)); // barrera del modal
  await _settle(t, 700);
}

Future<void> _scrollMain(WidgetTester t, {required bool toEnd}) async {
  final s = t.state<ScrollableState>(find.ancestor(
      of: find.descendant(of: find.byType(MainScreen), matching: find.byType(KfCard)).first,
      matching: find.byType(Scrollable)).first);
  s.position.jumpTo(toEnd ? s.position.maxScrollExtent : 0);
  await t.pump();
}

// ─── Rectángulos ──────────────────────────────────────────────────────────────

Finder _in(Type scope, Finder f) => find.descendant(of: find.byType(scope), matching: f);
Finder _named(String name) => find.byWidgetPredicate((w) => w.runtimeType.toString() == name);
Finder _btn(Finder child) => find.ancestor(of: child,
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton)).first;
Finder _sheet(Finder f) => find.descendant(of: find.byType(BottomSheet), matching: f);

/// Rect visible (lógico) de un elemento: recortado a la pantalla y a su
/// scroll; null si no se ve o si está bajo otra ruta (sheet, menú).
Rect? _visible(WidgetTester t, Element e) {
  if (!(ModalRoute.of(e)?.isCurrent ?? true)) return null;
  final ro = e.renderObject;
  if (ro is! RenderBox || !ro.hasSize || !ro.attached) return null;
  var r = t.getRect(find.byElementPredicate((x) => identical(x, e))).intersect(_screen);
  final scroll = e.findAncestorStateOfType<ScrollableState>();
  final sro = scroll?.context.findRenderObject();
  if (sro is RenderBox && sro.attached) {
    r = r.intersect(t.getRect(find.byElementPredicate((x) => identical(x, scroll!.context))));
  }
  return (r.width < 1 || r.height < 1) ? null : r;
}

Map<String, Finder> _targets() {
  final out = find.byKey(const ValueKey('output'));
  final tiles = _in(VaultMainScreen, _named('_VaultTile'));
  return {
    // Senha
    'vault_button':      _in(MainScreen, find.byTooltip('vault.tooltip'.tr())),
    'prefs_button':      _in(MainScreen, find.byTooltip('main.preferences_tooltip'.tr())),
    'help_button':       _in(MainScreen, find.byTooltip('main.help_tooltip'.tr())),
    'credentials_card':  _in(MainScreen, find.byType(KfCard)).at(0),
    'master_field':      _in(MainScreen, find.byType(KfTextField)).at(0),
    'pin_field':         _in(MainScreen, find.byType(KfTextField)).at(1),
    'context_card':      _in(MainScreen, find.byType(KfCard)).at(1),
    'site_field':        _in(MainScreen, find.descendant(of: find.byType(KfSiteField), matching: find.byType(TextField))),
    'email_field':       _in(MainScreen, find.byType(KfTextField)).at(2),
    'version_field':     _in(MainScreen, find.byType(KfTextField)).at(3),
    'witness_badge':     _in(MainScreen, find.byType(KfWitnessBadge)),
    'profile_selector':  _in(MainScreen, find.byType(SegmentedButton<OutputProfile>)),
    'profile_legacy':    _btn(_in(MainScreen, find.text('main.profile_legacy'.tr()))),
    'profile_standard':  _btn(_in(MainScreen, find.text('main.profile_standard'.tr()))),
    'profile_complex':   _btn(_in(MainScreen, find.text('main.profile_complex'.tr()))),
    'generate_button':   _in(MainScreen, find.byType(ElevatedButton)),
    'output_card':       out,
    'password_blocks':   find.descendant(of: out, matching: find.byType(PasswordBlocks)),
    'visibility_button': find.descendant(of: out, matching: find.byType(TextButton)).at(0),
    'copy_button':       find.descendant(of: out, matching: find.byType(TextButton)).at(1),
    'clipboard_note':    find.descendant(of: out, matching: find.text('main.clipboard_clear'.tr())),
    // Vault
    'vault_back_to_senha': _in(VaultMainScreen, find.byTooltip('vault.back_to_senha'.tr())),
    'vault_menu_button':  _in(VaultMainScreen, find.byWidgetPredicate((w) => w is PopupMenuButton)),
    'vault_help_button':  _in(VaultMainScreen, find.byTooltip('vault.help_tooltip'.tr())),
    'vault_search':      _in(VaultMainScreen, find.byType(TextField)),
    'vault_filter_button':_in(VaultMainScreen, find.byTooltip('vault.filter_tooltip'.tr())),
    'vault_list':        tiles, // unión de las tarjetas visibles
    for (final c in _seed)
      'vault_card_${c.site}': find.ancestor(of: find.text(c.name), matching: tiles),
    'vault_add_button':   _in(VaultMainScreen, find.byType(FloatingActionButton)),
    // Bienvenida de Vault
    'welcome_art':       _in(VaultWelcomeScreen, find.byType(Image)),
    'welcome_title':     _in(VaultWelcomeScreen, find.text('vault.title'.tr())),
    'welcome_note':      _in(VaultWelcomeScreen, find.byType(KfCard)),
    'welcome_continue':  _in(VaultWelcomeScreen, find.byType(ElevatedButton)),
    // Menú de Vault
    'vault_menu':        find.byWidgetPredicate((w) => w is PopupMenuItem),
    'menu_export':       find.ancestor(of: find.text('vault.export'.tr()), matching: find.byWidgetPredicate((w) => w is PopupMenuItem)),
    'menu_import':       find.ancestor(of: find.text('vault.import'.tr()), matching: find.byWidgetPredicate((w) => w is PopupMenuItem)),
    // Sheets
    'sheet':            find.byType(BottomSheet),
    'sheet_site_field':   _sheet(find.descendant(of: find.byType(KfSiteField), matching: find.byType(TextField))),
    'sheet_email_field':  _sheet(find.byType(KfTextField)).at(0),
    'sheet_version_field':_sheet(find.byType(KfTextField)).at(1),
    'sheet_name_field':   _sheet(find.byType(KfTextField)).at(2),
    'sheet_witness':     _sheet(find.byType(KfWitnessBadge)),
    'sheet_delete_button':_sheet(find.byTooltip('vault.delete'.tr())),
    'sheet_edit_button':  _sheet(find.byTooltip('vault.edit'.tr())),
    'use_button':        _btn(_sheet(find.text('vault.use'.tr()))),
    'import_summary':    _sheet(_named('_Stat')),
    'import_stat_files':  _sheet(_named('_Stat')).at(0),
    'import_stat_new':    _sheet(_named('_Stat')).at(1),
    'import_stat_updated':_sheet(_named('_Stat')).at(2),
    'import_stat_unchanged': _sheet(_named('_Stat')).at(3),
    'merge_button':      _btn(_sheet(find.text('vault.import_merge'.tr()))),
    'replace_button':    _btn(_sheet(find.text('vault.import_replace'.tr()))),
    'cancel_button':     _btn(_sheet(find.text('vault.cancel'.tr()))),
    'theme_samples':     _sheet(_named('_ThemeCard')),
    for (final id in AppThemeId.values)
      'theme_${id.name}': find.ancestor(of: _sheet(find.text(id.label)), matching: _named('_ThemeCard')),
    'language_list':     _sheet(find.byType(KfLanguageTile)),
    'language_english':  find.ancestor(of: _sheet(find.text('English')), matching: find.byType(KfLanguageTile)),
    // Splash
    'splash_logo':       _in(SplashScreen, find.byType(Image)),
    'splash_title':      _in(SplashScreen, find.text('Senha')),
    'splash_tagline':    _in(SplashScreen, find.text('splash.tagline'.tr())),
    'splash_progress':   _in(SplashScreen, find.byType(LinearProgressIndicator)),
  };
}

/// Nombres cuyo rect es la unión de todas las coincidencias visibles.
const _unions = {'vault_list', 'vault_menu', 'import_summary', 'theme_samples', 'language_list'};

Map<String, Object> _collect(WidgetTester t) {
  Map<String, int> px(Rect r) => {
    'x': (r.left * _scale).round(), 'y': (r.top * _scale).round(),
    'w': (r.width * _scale).round(), 'h': (r.height * _scale).round(),
  };
  final res = <String, Object>{};
  void add(String name, Iterable<Element> els) {
    final rects = els.map((e) => _visible(t, e)).whereType<Rect>().toList();
    if (rects.isEmpty) return;
    res[name] = px(rects.reduce((a, b) => a.expandToInclude(b)));
  }
  for (final MapEntry(key: name, value: f) in _targets().entries) {
    final List<Element> els;
    try {
      els = f.evaluate().toList(); // .at(i) fuera de rango lanza
    } catch (_) {
      continue;
    }
    if (els.isEmpty) continue;
    add(name, _unions.contains(name) ? els : [els.first]);
    // Campos de texto: x donde empieza el texto (borde del EditableText)
    if (name.endsWith('_field') || name == 'vault_search') {
      final edit = find.descendant(
          of: find.byElementPredicate((x) => identical(x, els.first)),
          matching: find.byType(EditableText)).evaluate();
      final r = edit.isEmpty ? null : _visible(t, edit.first);
      if (r != null) res['${name}_text_x'] = (r.left * _scale).round();
    }
  }
  // Bloques de la contraseña, uno por uno
  final blocks = find.descendant(
      of: find.descendant(of: find.byKey(const ValueKey('output')), matching: find.byType(PasswordBlocks)),
      matching: find.byType(Container)).evaluate().toList();
  for (var i = 0; i < blocks.length; i++) {
    add('password_block_$i', [blocks[i]]);
  }
  return res;
}

Future<void> _capture(WidgetTester t, String name) async {
  _log('capture $name');
  final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img  = await boundary.toImage(pixelRatio: _scale);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    await File('$_out/$name').writeAsBytes(data!.buffer.asUint8List());
  });
  expect(t.takeException(), isNull, reason: name); // ni overflow ni errores
  _rects[name] = _collect(t);
}

void _log(String m) => stderr.writeln('[cap ${DateTime.now().toIso8601String().substring(11,19)}] $m');

// ─── App ──────────────────────────────────────────────────────────────────────

/// Igual que KeyForgeApp (lib/main.dart) salvo las fuentes de respaldo en el
/// tema: el motor de test no tiene fuentes del sistema para las banderas.
Widget _app() => RepaintBoundary(
      key: _shotKey,
      child: EasyLocalization(
        supportedLocales: const [Locale('en')],
        path:             'assets/translations',
        fallbackLocale:   const Locale('en'),
        startLocale:      const Locale('en'),
        saveLocale:       false,
        child: Builder(builder: (context) => ValueListenableBuilder<AppThemeId>(
          valueListenable: AppTheme.current,
          builder: (context, id, _) {
            final theme = AppTheme.build(id.palette);
            return MaterialApp(
              title:                      'Senha',
              debugShowCheckedModeBanner: false,
              theme: theme.copyWith(
                  textTheme: theme.textTheme.apply(fontFamilyFallback: _fallbackFonts.keys.toList())),
              localizationsDelegates: context.localizationDelegates,
              supportedLocales:       context.supportedLocales,
              locale:                 context.locale,
              initialRoute:           AppRoutes.splash,
              onGenerateRoute:        AppRouter.onGenerateRoute,
            );
          },
        )),
      ),
    );

// ─── Flujo ────────────────────────────────────────────────────────────────────

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'has_seen_onboarding': true});
    await EasyLocalization.ensureInitialized();
    Directory(_out).createSync(recursive: true);
  });

  testWidgets('capturas del tutorial', (t) async {
    debugDisableShadows = false; // sombras reales (el binding de test las quita)
    addTearDown(() => debugDisableShadows = true);
    EditableText.debugDeterministicCursor = true;
    addTearDown(() => EditableText.debugDeterministicCursor = false);
    t.view.physicalSize     = const Size(390 * _scale, 844 * _scale);
    t.view.devicePixelRatio = _scale;
    addTearDown(t.view.reset);
    // Portapapeles y hápticos: sin plataforma
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);

    late List<PlatformFile> backups;
    late DerivedPassword expected;
    await t.runAsync(() async {
      await _loadFonts();
      VaultStorage.debugKeyStore = _MemStore();
      await VaultStorage.saveAll(_seed);
      backups = await _backups();
      expected = await CryptoEngine.derive(masterPassword: _master, pin: _pin,
          site: _site, email: _email, profile: OutputProfile.standard);
      for (final f in ['senha.png', 'vault.png']) {
        await File('assets/icons/$f').copy('$_out/$f');
      }
    });
    FilePicker.platform = _FakePicker(backups);

    // 27 — Splash al final de su entrada (1.2 s)
    await t.pumpWidget(_app());
    await _until(t, () => find.byType(SplashScreen).evaluate().isNotEmpty);
    await _decodeImages(t);
    final splashOpacities = find.descendant(of: find.byType(SplashScreen), matching: find.byType(Opacity));
    for (var i = 0; i < 100 &&
        !splashOpacities.evaluate().every((e) => (e.widget as Opacity).opacity == 1.0); i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await _capture(t, '27_splash.png');

    // Senha
    await _settle(t, 2500);
    expect(find.byType(MainScreen), findsOneWidget);
    await _decodeImages(t);
    await _settle(t, 300);

    final master  = find.byType(KfTextField).at(0);
    final pin     = find.byType(KfTextField).at(1);
    final site    = find.descendant(of: find.byType(KfSiteField), matching: find.byType(TextField));
    final email   = find.byType(KfTextField).at(2);
    final version = find.byType(KfTextField).at(3);
    final generate = find.byType(ElevatedButton);
    final output  = find.byKey(const ValueKey('output'));
    String witness() => t.widget<KfWitnessBadge>(find.byType(KfWitnessBadge)).witnessId;
    Finder profile(String key) => find.text('main.$key'.tr());
    Finder outBtn(int i) => find.descendant(of: output, matching: find.byType(TextButton)).at(i);

    Future<void> generateAndWait() async {
      // La tarjeta anterior sigue en el árbol mientras se desvanece
      await _until(t, () => output.evaluate().isEmpty);
      await t.tap(generate);
      await t.pump();
      await _until(t, () => output.evaluate().isNotEmpty);
      await _settle(t, 800);
    }

    await _capture(t, '01_main_empty.png');
    await _type(t, master, _master);
    await _capture(t, '02_main_master_typed.png');
    await _type(t, pin, _pin);
    await _capture(t, '03_main_creds.png');
    await _type(t, site, _site);
    await _capture(t, '04_main_site.png');
    await _type(t, email, _email);
    final w1 = witness();
    expect(w1, isNot('[------]'));
    await _capture(t, '05_main_context.png');
    await _type(t, version, '2');
    expect(witness(), isNot(w1));
    await _capture(t, '06_main_context_v2.png');
    await _type(t, version, '1');
    expect(witness(), w1);

    await _tap(t, profile('profile_legacy'), 400);
    await _capture(t, '07_profile_legacy.png');
    await _tap(t, profile('profile_standard'), 400);
    await _capture(t, '08_profile_standard.png');
    await _tap(t, profile('profile_complex'), 400);
    await _capture(t, '09_profile_complex.png');

    // 10 — Standard y Generar al instante: la derivación (isolates) solo
    // avanza en tiempo real, así que el estado "calculando" se mantiene.
    await t.tap(profile('profile_standard'));
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(generate);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('main.generating'.tr()), findsOneWidget);
    await _capture(t, '10_generating.png');

    await _until(t, () => output.evaluate().isNotEmpty);
    await _settle(t, 800);
    expect(t.widget<PasswordBlocks>(find.byType(PasswordBlocks)).password, expected.password);
    await _scrollMain(t, toEnd: true);
    await _capture(t, '11_result_hidden.png');
    await _tap(t, outBtn(0), 400); // Mostrar
    await _capture(t, '12_result_visible.png');
    await t.tap(outBtn(1)); // Copiar
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('main.copied'.tr()), findsOneWidget);
    await _capture(t, '13_result_copied.png');
    await _settle(t, 2200); // vuelve "Copy"

    await _scrollMain(t, toEnd: false);
    await _tap(t, profile('profile_complex'), 400);
    await generateAndWait();
    await _scrollMain(t, toEnd: true); // antes de pulsar: Show puede quedar fuera
    await _tap(t, outBtn(0), 400);
    expect(find.text('main.hide'.tr()), findsOneWidget);
    await _capture(t, '14_result_complex_visible.png');

    // Vuelve al estado de la 12 para preferencias y temas
    await _scrollMain(t, toEnd: false);
    await _tap(t, profile('profile_standard'), 400);
    await generateAndWait();
    await _scrollMain(t, toEnd: true); // antes de pulsar: Show puede quedar fuera
    await _tap(t, outBtn(0), 400);
    expect(find.text('main.hide'.tr()), findsOneWidget);

    await _tap(t, find.byTooltip('main.preferences_tooltip'.tr()), 800);
    await _capture(t, '22_prefs_sheet.png');
    await _closeSheet(t);
    await _capture(t, '23_theme_breu.png');
    for (final (id, name) in [
      (AppThemeId.brasa, '24_theme_brasa.png'),
      (AppThemeId.papel, '25_theme_papel.png'),
      (AppThemeId.cal,   '26_theme_cal.png'),
      (AppThemeId.breu,  null),
    ]) {
      await _tap(t, find.byTooltip('main.preferences_tooltip'.tr()), 800);
      await _tap(t, find.text(id.label), 400);
      await _closeSheet(t);
      expect(AppTheme.current.value, id);
      if (name != null) await _capture(t, name);
    }

    // Vault: se vacía el contexto para rellenarlo luego desde Vault
    await _scrollMain(t, toEnd: false);
    await _type(t, site, '');
    await _type(t, email, '');
    await _tap(t, find.byTooltip('vault.tooltip'.tr()), 300);
    await _until(t, () => find.byType(VaultWelcomeScreen).evaluate().isNotEmpty);
    await _decodeImages(t);
    await _settle(t, 1500);
    await _capture(t, '15_vault_welcome.png');

    await _tap(t, find.text('vault.continue'.tr()), 100);
    await _until(t, () => find.text('Spotify').evaluate().isNotEmpty);
    await _decodeImages(t);
    await _settle(t, 1500);
    await _capture(t, '16_vault_list.png');

    final search = find.descendant(of: find.byType(VaultMainScreen), matching: find.byType(TextField));
    await t.enterText(search, 'git');
    await _settle(t, 400);
    expect(find.text('Gmail'), findsNothing);
    await _capture(t, '17_vault_search.png');
    await _type(t, search, '');
    await _settle(t, 800);

    await _tap(t, find.text('GitHub'), 800);
    await _capture(t, '18_vault_context_sheet.png');
    await _closeSheet(t);

    await _tap(t, find.byWidgetPredicate((w) => w is PopupMenuButton), 500);
    await _capture(t, '19_vault_menu.png');
    await t.tap(find.text('vault.import'.tr()));
    await t.pump();
    await _until(t, () => find.text('vault.import_merge'.tr()).evaluate().isNotEmpty);
    await _settle(t, 800);
    await _capture(t, '20_vault_import_sheet.png');
    await _tap(t, find.text('vault.cancel'.tr()), 700);

    await _tap(t, find.text('GitHub'), 800);
    await _tap(t, find.text('vault.use'.tr()), 300);
    await _until(t, () => find.byType(VaultMainScreen).evaluate().isEmpty);
    await _settle(t, 2500);
    await _decodeImages(t);
    await _settle(t, 300);
    expect(witness(), w1);
    await _capture(t, '21_main_filled_from_vault.png');

    File('$_out/rects.json').writeAsStringSync( // E/S async no avanza en FakeAsync
        const JsonEncoder.withIndent('  ').convert(_rects));

    // Que terminen los isolates del pre-cálculo antes de desmontar
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 3)));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 31)); // timers del portapapeles
    imageCache.clear();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
