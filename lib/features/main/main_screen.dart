import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/crypto_engine.dart';
import '../../core/vault_models.dart';
import '../../shared/widgets.dart';
import '../../shared/site_field.dart';
import '../../shared/layout.dart';
import '../../shared/sheet.dart';
import 'main_controller.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  late final MainController _ctrl;
  late final AnimationController _generateCtrl;
  late final AnimationController _resultCtrl;

  // Se incrementa al volver de Vault para que Senha re-anime su entrada.
  int _entranceEpoch = 0;

  // La animación se cachea por color de tinta: así no se re-decodifica ni
  // re-anima en cada rebuild por tecla, pero sí sigue al tema.
  Color?  _idleInk;
  Widget? _idle;
  Widget _idleFor(Color ink) {
    if (ink != _idleInk) {
      _idleInk = ink;
      _idle = RepaintBoundary(
        child: Image.asset(
          'assets/animations/main_idle.webp',
          width: 90, height: 90,
          gaplessPlayback: true,
          filterQuality: FilterQuality.medium,
          // Tinte barato (color filter en el paint, sin capa): conserva los
          // dos tonos y en los temas claros el halo pasa a sombra suave
          color: ink, colorBlendMode: BlendMode.modulate,
          errorBuilder: (_, __, ___) => Icon(Icons.key_rounded, color: ink, size: 56),
        ),
      );
    }
    return _idle!;
  }

  @override
  void initState() {
    super.initState();
    _ctrl = MainController();
    _generateCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _resultCtrl   = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _ctrl.addListener(_onCtrl);
  }

  void _onCtrl() {
    setState(() {});
    if (_ctrl.state == GenerationState.done) _resultCtrl.forward(from: 0);
  }

  @override
  void dispose() {
    _generateCtrl.dispose();
    _resultCtrl.dispose();
    _ctrl.removeListener(_onCtrl);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.c.scaffold,
      appBar: _buildAppBar(),
      body: KeyedSubtree(
        key: ValueKey(_entranceEpoch),
        child: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: KfConstrainedPage(
          child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: kContentPadding, vertical: 12),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Animación idle (WebP animado)
              KfEntrance(
                delay: const Duration(milliseconds: 80), dy: 30,
                child: Center(child: _idleFor(context.c.ink)),
              ),

              const SizedBox(height: 12),

              // Block 1 — Credentials
              KfEntrance(
                delay: const Duration(milliseconds: 180), dy: 52,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KfSectionLabel('main.credentials'.tr()),
                    KfCard(
                      child: Column(children: [
                        KfTextField(
                          label:            'main.master_password'.tr(),
                          hint:             '••••••••••••',
                          controller:       _ctrl.masterCtrl,
                          focusNode:        _ctrl.masterFocus,
                          obscureText:      true,
                          toggleVisibility: true,
                          onChanged:        (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // flex:1 de 2 (mitad del ancho) en vez de un
                            // SizedBox(width: 200) fijo: se adapta tanto a
                            // pantallas muy angostas (antes podía forzar
                            // overflow) como a tablets/desktop (antes
                            // quedaba desproporcionadamente pequeño).
                            Expanded(
                              flex: 1,
                              child: KfTextField(
                                label:            'main.extension_pin'.tr(),
                                hint:             'main.pin_hint'.tr(),
                                controller:       _ctrl.pinCtrl,
                                focusNode:        _ctrl.pinFocus,
                                obscureText:      true,
                                keyboardType:     TextInputType.number,
                                toggleVisibility: true,
                                inputFormatters:  [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                                onChanged:        (_) => setState(() {}),
                              ),
                            ),
                            const Expanded(flex: 1, child: SizedBox.shrink()),
                          ],
                        ),
                      ]),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Block 2 — Context
              KfEntrance(
                delay: const Duration(milliseconds: 300), dy: 52,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KfSectionLabel('main.context'.tr()),
                    KfCard(
                      child: Column(children: [
                        KfSiteField(
                          label:      'main.site'.tr(),
                          controller: _ctrl.siteCtrl,
                          focusNode:  _ctrl.siteFocus,
                          onChanged:  (_) => setState(() {}),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: KfTextField(
                                label:       'main.email'.tr(),
                                hint:        'main.email_hint'.tr(),
                                controller:  _ctrl.emailCtrl,
                                focusNode:   _ctrl.emailFocus,
                                keyboardType: TextInputType.emailAddress,
                                onChanged:   (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 10),
                            // Ancho fijo: a 320 dp con flex la etiqueta se cortaba
                            SizedBox(
                              width: 88,
                              child: KfTextField(
                                label:       'main.version'.tr(),
                                controller:  _ctrl.versionCtrl,
                                focusNode:   _ctrl.versionFocus,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged:   (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                      ]),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Witness + Profile selector — stacked vertically to avoid overflow
              KfEntrance(
                delay: const Duration(milliseconds: 420), dy: 44,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KfWitnessBadge(
                      witnessId: _ctrl.witnessId,
                      label:     'main.unique_id'.tr(),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: _ProfileSelector(
                        selected:  _ctrl.selectedProfile,
                        onChanged: _ctrl.selectProfile,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Generate button
              KfEntrance(
                delay: const Duration(milliseconds: 520), dy: 36,
                child: _buildGenerateButton(),
              ),

              const SizedBox(height: 20),

              // Output
              AnimatedSwitcher(
                duration:      const Duration(milliseconds: 400),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.15),
                      end:   Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: _ctrl.state == GenerationState.done
                    ? _buildOutputCard(key: const ValueKey('output'))
                    : const SizedBox.shrink(key: ValueKey('empty')),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
        ),
      )),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final c = context.c;
    return AppBar(
      key: ValueKey('bar$_entranceEpoch'),
      toolbarHeight: 64, // headroom para el ícono de marca 40x40
      title: KfEntrance(dy: 12, child: Row(children: [
        Image.asset('assets/icons/senha.png', width: 40, height: 40,
            color: c.ink, // logo blanco teñido con la tinta del tema
            errorBuilder: (_, __, ___) =>
                Icon(Icons.key_rounded, color: c.ink, size: 40)),
        const SizedBox(width: 8),
        Text('main.app_title'.tr(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontFamily: AppTheme.fontBrand, fontWeight: FontWeight.w600,
              color: c.ink, fontSize: 20)),
      ])),
      actions: [
        KfEntrance(delay: const Duration(milliseconds: 60), dy: 12, child: IconButton(
          icon:    Image.asset('assets/icons/vault.png', width: 40, height: 40,
              color: c.ink,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.enhanced_encryption_outlined, color: c.ink, size: 40)),
          tooltip: 'vault.tooltip'.tr(),
          onPressed: _openVault,
        )),
        // Idioma + tema en un solo botón: deja aire al título a 360 dp
        KfEntrance(delay: const Duration(milliseconds: 120), dy: 12, child: IconButton(
          icon:    const Icon(Icons.settings_outlined, size: 20),
          color:   c.inkMid,
          tooltip: 'main.preferences_tooltip'.tr(),
          onPressed: () => showPreferencesSheet(context),
        )),
        KfEntrance(delay: const Duration(milliseconds: 180), dy: 12, child: IconButton(
          icon:    const Icon(Icons.info_outline_rounded, size: 20),
          color:   c.inkMid,
          tooltip: 'main.help_tooltip'.tr(),
          onPressed: () => Navigator.of(context).pushNamed(AppRoutes.help),
        )),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildGenerateButton() {
    final canGen  = _ctrl.canGenerate;
    final isGenning = _ctrl.state == GenerationState.generating;
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        // Mientras genera sigue "activo" (no gris) pero ignora pulsaciones
        onPressed: canGen
            ? (isGenning
                ? () {}
                : () {
                    kfLightHaptic();
                    _ctrl.generate();
                  })
            : null,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isGenning
              ? Row(
                  key: const ValueKey('loading'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: context.c.onAccent)),
                    const SizedBox(width: 10),
                    Text('main.generating'.tr()),
                  ],
                )
              : Text(key: const ValueKey('idle'), 'main.generate'.tr()),
        ),
      ),
    );
  }

  Widget _buildOutputCard({Key? key}) {
    final c = context.c;
    return KfCard(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
              child: Text(
                'main.generated_password'.tr().toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 11, fontWeight: FontWeight.w500,
                  letterSpacing: 1.4, color: c.inkMid,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Pastilla de perfil: neutra, no compite con la contraseña
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color:        c.inkDeep,
                borderRadius: BorderRadius.circular(999),
                border: Border.fromBorderSide(BorderSide(color: c.inkBorder)),
              ),
              child: Text(
                _profileLabel(_ctrl.selectedProfile),
                style: TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 10.5, fontWeight: FontWeight.w500,
                  color: c.inkLight, letterSpacing: 1.0,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 12),

          // Output field — manage visibility internally via StatefulBuilder
          _OutputField(
            controller: _ctrl.outputCtrl,
            onCopy:     _ctrl.copyToClipboard, // incluye el borrado a los 30 s
          ),
        ],
      ),
    );
  }

  String _profileLabel(OutputProfile p) => switch (p) {
    OutputProfile.standard   => '${'main.profile_standard'.tr().toUpperCase()} · 20',
    OutputProfile.complex    => '${'main.profile_complex'.tr().toUpperCase()} · 64',
    OutputProfile.legacy     => '${'main.profile_legacy'.tr().toUpperCase()} · 8',
  };

  /// Abre Vault (bienvenida o lista, según corresponda) y, si el usuario
  /// elige "usar" un contexto guardado, rellena site/email/versión — el
  /// witness/PIN se recalculan solos porque `MainController` ya escucha
  /// estos controllers (`_onContextChanged`).
  Future<void> _openVault() async {
    final result = await Navigator.of(context).pushNamed(AppRoutes.vault);
    if (!mounted) return;
    if (result is VaultContext) {
      _ctrl.siteCtrl.text    = result.site;
      _ctrl.emailCtrl.text   = result.email;
      _ctrl.versionCtrl.text = result.version.toString();
    }
    // El future termina al INICIAR el pop: Vault tarda ~300 ms en
    // desvanecerse; después Senha vuelve a animar su entrada.
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) setState(() => _entranceEpoch++);
  }
}

// ─── Output field with self-managed visibility ────────────────────────────────

class _OutputField extends StatefulWidget {
  const _OutputField({required this.controller, required this.onCopy});
  final TextEditingController controller;
  final Future<void> Function() onCopy;
  @override
  State<_OutputField> createState() => _OutputFieldState();
}

class _OutputFieldState extends State<_OutputField> {
  bool _visible = false;
  bool _copied  = false;
  Timer? _copyTimer;

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await widget.onCopy();
    if (!mounted) return;
    kfLightHaptic();
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final actionStyle = TextButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      textStyle: const TextStyle(
          fontFamily: AppTheme.fontDisplay, fontSize: 13, fontWeight: FontWeight.w500),
      iconSize: 16,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Un solo AnimatedSwitcher para todos los bloques (antes uno por bloque)
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
          // Alineado al inicio: el Stack por defecto centraba el Wrap
          layoutBuilder: (current, previous) => Stack(
            alignment: AlignmentDirectional.topStart,
            children: [...previous, if (current != null) current],
          ),
          child: PasswordBlocks(
            key: ValueKey(_visible),
            password: widget.controller.text,
            visible:  _visible,
          ),
        ),

        // ── Pie + acciones ─────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton.icon(
                style: actionStyle,
                onPressed: () => setState(() => _visible = !_visible),
                icon: Icon(_visible ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                label: Text(_visible ? 'main.hide'.tr() : 'main.show'.tr()),
              ),
              TextButton.icon(
                style: actionStyle.copyWith(
                  foregroundColor: _copied ? WidgetStatePropertyAll(c.accentGreen) : null,
                ),
                onPressed: _copy,
                icon: Icon(_copied ? Icons.check_rounded : Icons.copy_outlined),
                label: Text(_copied ? 'main.copied'.tr() : 'main.copy'.tr()),
              ),
            ]),
            // Aviso en su propia fila: junto a los botones no cabía a 320 dp
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(children: [
                Icon(Icons.timer_outlined, size: 14, color: c.inkMid),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'main.clipboard_clear'.tr(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTheme.fontDisplay, fontSize: 12,
                      letterSpacing: 0.1, height: 1.4, color: c.inkMid),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ],
    );
  }
}

// ─── Contraseña agrupada ──────────────────────────────────────────────────────

/// Grupos de 4 caracteres para mostrar la contraseña. Solo visual: la
/// contraseña real y lo que se copia nunca llevan espacios ni separadores.
List<String> passwordGroups(String password) => [
  for (var i = 0; i < password.length; i += 4)
    password.substring(i, (i + 4).clamp(0, password.length)),
];

/// Colorea por clase: letras en ink, dígitos en pwDigit, el resto en pwSymbol.
/// Separa de golpe O/0, l/1/I, S/5… sin depender del glifo.
TextSpan passwordSpan(String text, SenhaColors c) {
  final spans = <TextSpan>[];
  final buf = StringBuffer();
  Color? current;
  for (final ch in text.split('')) {
    final u = ch.codeUnitAt(0); // 0-9: 0x30-0x39, A-Z: 0x41-0x5a, a-z: 0x61-0x7a
    final color = (u >= 0x30 && u <= 0x39)
        ? c.pwDigit
        : ((u >= 0x41 && u <= 0x5a) || (u >= 0x61 && u <= 0x7a)) ? c.ink : c.pwSymbol;
    if (color != current && buf.isNotEmpty) {
      spans.add(TextSpan(text: buf.toString(), style: TextStyle(color: current)));
      buf.clear();
    }
    current = color;
    buf.write(ch);
  }
  if (buf.isNotEmpty) spans.add(TextSpan(text: buf.toString(), style: TextStyle(color: current)));
  return TextSpan(children: spans);
}

/// Bloques de 4 de la contraseña. El hueco entre bloques es espacio del
/// `Wrap`, no un carácter: no puede colarse al seleccionar o copiar.
class PasswordBlocks extends StatelessWidget {
  const PasswordBlocks({super.key, required this.password, required this.visible});
  final String password;
  final bool   visible;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final style = TextStyle(
      fontFamily:    AppTheme.fontMono,
      fontSize:      17,
      fontWeight:    FontWeight.w700,
      letterSpacing: 1.0,
      height:        1.2,
      color:         c.inkMid,
      fontFeatures:  AppTheme.monoFeatures,
    );
    return Wrap(
      spacing:    8,
      runSpacing: 8,
      children: [
        for (final g in passwordGroups(password))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color:        c.inkDeep,
              borderRadius: BorderRadius.circular(8),
            ),
            child: visible
                ? Text.rich(passwordSpan(g, c), style: style)
                : Text('•' * g.length, style: style),
          ),
      ],
    );
  }
}

// ─── Profile selector ─────────────────────────────────────────────────────────

class _ProfileSelector extends StatelessWidget {
  const _ProfileSelector({required this.selected, required this.onChanged});
  final OutputProfile selected;
  final void Function(OutputProfile) onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<OutputProfile>(
      segments: [
        ButtonSegment(value: OutputProfile.legacy,
            label: Text('main.profile_legacy'.tr())),
        ButtonSegment(value: OutputProfile.standard,
            label: Text('main.profile_standard'.tr())),
        ButtonSegment(value: OutputProfile.complex,
            label: Text('main.profile_complex'.tr())),
      ],
      selected:           {selected},
      onSelectionChanged: (s) => onChanged(s.first),
      showSelectedIcon:   false,
    );
  }
}

// ─── Preferencias: tema + idioma ──────────────────────────────────────────────

/// Sheet de preferencias. Elegir tema o idioma NO lo cierra: se ve el cambio
/// en vivo y se cierra con la manija o con atrás.
void showPreferencesSheet(BuildContext context) {
  showSenhaSheet<void>(
    context,
    initialSize: 0.75,
    builder: (ctx, scroll) => _PreferencesSheet(scroll: scroll),
  );
}

class _PreferencesSheet extends StatelessWidget {
  const _PreferencesSheet({required this.scroll});
  final ScrollController scroll;

  static const _langs = [
    (emoji: '🇪🇸', name: 'Español',   locale: Locale('es')),
    (emoji: '🇺🇸', name: 'English',   locale: Locale('en')),
    (emoji: '🇷🇺', name: 'Русский',   locale: Locale('ru')),
    (emoji: '🇧🇷', name: 'Português', locale: Locale('pt')),
    (emoji: '🇨🇳', name: '中文',        locale: Locale('zh')),
    (emoji: '🇮🇳', name: 'हिन्दी',      locale: Locale('hi')),
    (emoji: '🇫🇷', name: 'Français',   locale: Locale('fr')),
    (emoji: '🇸🇦', name: 'العربية',    locale: Locale('ar')),
    (emoji: '🇧🇩', name: 'বাংলা',       locale: Locale('bn')),
    (emoji: '🇯🇵', name: '日本語',      locale: Locale('ja')),
    (emoji: '🇰🇷', name: '한국어',      locale: Locale('ko')),
    (emoji: '🇩🇪', name: 'Deutsch',   locale: Locale('de')),
    (emoji: '🇮🇹', name: 'Italiano',  locale: Locale('it')),
    (emoji: '🇹🇷', name: 'Türkçe',    locale: Locale('tr')),
    (emoji: '🇮🇩', name: 'Bahasa Indonesia', locale: Locale('id')),
    (emoji: '🇻🇳', name: 'Tiếng Việt', locale: Locale('vi')),
    (emoji: '🇵🇱', name: 'Polski',    locale: Locale('pl')),
    (emoji: '🇺🇦', name: 'Українська', locale: Locale('uk')),
    (emoji: '🇳🇱', name: 'Nederlands', locale: Locale('nl')),
  ];

  @override
  Widget build(BuildContext context) {
    final current = context.locale; // dependencia: se reconstruye al cambiar idioma
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          children: [
            KfSectionLabel('theme.title'.tr()),
            ValueListenableBuilder<AppThemeId>(
              valueListenable: AppTheme.current,
              builder: (_, selected, __) => SizedBox(
                height: 128,
                child: Row(children: [
                  for (final id in AppThemeId.values) ...[
                    if (id != AppThemeId.values.first) const SizedBox(width: 8),
                    Expanded(child: _ThemeCard(id: id, selected: id == selected)),
                  ],
                ]),
              ),
            ),
            const SizedBox(height: 24),
            KfSectionLabel('intro.select_language'.tr()),
            for (final l in _langs)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: KfLanguageTile(
                  emoji: l.emoji, name: l.name,
                  code: l.locale.languageCode,
                  isSelected: current == l.locale,
                  onTap: () => context.setLocale(l.locale),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Muestra de un tema: el marco usa el tema activo (c) y la miniatura el
/// tema representado (t).
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({required this.id, required this.selected});
  final AppThemeId id;
  final bool       selected;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final t = id.palette.colors;
    final miniature = Container(
      padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
      decoration: BoxDecoration(
        color:        t.scaffold,
        borderRadius: BorderRadius.circular(9),
        border:       Border.all(color: t.inkBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Senha', style: TextStyle(
              fontFamily: AppTheme.fontBrand, fontWeight: FontWeight.w700,
              fontSize: 8.5, color: t.ink)),
          const SizedBox(height: 4),
          Container(
            height: 36,
            width: double.infinity,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color:        t.inkSurface,
              borderRadius: BorderRadius.circular(6),
              border:       Border.all(color: t.inkBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FractionallySizedBox(
                  widthFactor: 0.5,
                  child: Container(height: 4, decoration: BoxDecoration(
                      color: t.ink, borderRadius: BorderRadius.circular(2))),
                ),
                const SizedBox(height: 5),
                Text.rich(passwordSpan('k7#Q', t),
                    maxLines: 1, softWrap: false, overflow: TextOverflow.clip,
                    style: const TextStyle(
                    fontFamily: AppTheme.fontMono, fontWeight: FontWeight.w700,
                    fontSize: 8, height: 1)),
              ],
            ),
          ),
          const Spacer(),
          Container(
            height: 16,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color:        t.accentAmber,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Container(width: 20, height: 2, color: t.onAccent),
          ),
        ],
      ),
    );

    return Semantics(
      button: true, selected: selected, label: id.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          kfLightHaptic();
          AppTheme.select(id); // MaterialApp anima el cambio (SenhaColors.lerp)
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding:  const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color:        selected ? c.inkDeep : c.inkSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? c.accentAmber : c.inkBorder,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              // La miniatura ocupa el alto que deja el pie (~90 en la fila de
              // 128): con alto fijo, el borde de 2 del seleccionado desbordaba
              Expanded(child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  miniature,
                  if (selected)
                    Positioned(
                      top: -2, right: -2,
                      child: Container(
                        width: 18, height: 18,
                        decoration: BoxDecoration(
                          color: c.accentAmber,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.inkDeep, width: 2),
                        ),
                        child: Icon(Icons.check_rounded, size: 12, color: c.onAccent),
                      ),
                    ),
                ],
              )),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: Text(id.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: AppTheme.fontDisplay, fontSize: 13,
                          fontWeight: FontWeight.w600, color: c.ink)),
                ),
                Icon(id.palette.brightness == Brightness.dark
                        ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                    size: 12, color: c.inkMid),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}
