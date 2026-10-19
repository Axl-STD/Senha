import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../core/crypto_engine.dart';
import '../../core/vault_models.dart';
import '../../shared/widgets.dart';
import '../../shared/site_field.dart';
import '../../shared/layout.dart';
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
  Timer? _clipboardSnackTimer;

  // Se incrementa al volver de Vault para que Senha re-anime su entrada.
  int _entranceEpoch = 0;

  // Widget estático (no depende del estado del controller): se construye
  // una sola vez para evitar que Lottie se re-decodifique/re-anime en cada
  // rebuild disparado por cada tecla presionada en los campos de texto.
  late final Widget _idleAnimation = RepaintBoundary(
    child: Lottie.asset(
      'assets/animations/main_idle.json',
      width: 90, height: 90,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.key_rounded, color: AppTheme.accentAmber, size: 56),
    ),
  );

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
    _clipboardSnackTimer?.cancel();
    _generateCtrl.dispose();
    _resultCtrl.dispose();
    _ctrl.removeListener(_onCtrl);
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> copy() async {
    await _ctrl.copyToClipboard();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle_outline_rounded, color: AppTheme.accentGreen, size: 18),
          const SizedBox(width: 10),
          Text('main.copied'.tr(), style: const TextStyle(fontFamily: AppTheme.fontMono)),
        ]),
        backgroundColor: AppTheme.inkSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AppTheme.accentGreen),
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ));
    _clipboardSnackTimer?.cancel();
    _clipboardSnackTimer = Timer(const Duration(seconds: 30), () {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Row(children: [
          const Icon(Icons.timer_outlined, color: AppTheme.accentAmber, size: 16),
          const SizedBox(width: 10),
          Text('main.clipboard_clear'.tr(),
              style: const TextStyle(fontFamily: AppTheme.fontMono, fontSize: 12)),
        ]),
        backgroundColor: AppTheme.inkSurface,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldDark,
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
              // Lottie animation — untouched
              KfEntrance(
                delay: const Duration(milliseconds: 80), dy: 30,
                child: Center(child: _idleAnimation),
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

              const SizedBox(height: 16),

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
                              flex: 3,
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
                            Expanded(
                              flex: 1,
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

              const SizedBox(height: 14),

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
                    const SizedBox(height: 10),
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

              const SizedBox(height: 16),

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
    return AppBar(
      key: ValueKey('bar$_entranceEpoch'),
      toolbarHeight: 64, // headroom para el ícono de marca 40x40
      backgroundColor: AppTheme.scaffoldDark,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      title: KfEntrance(dy: 12, child: Row(children: [
        Image.asset('assets/icons/senha.png', width: 40, height: 40,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.key_rounded, color: AppTheme.accentAmber, size: 40)),
        const SizedBox(width: 8),
        Text('main.app_title'.tr(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontFamily: AppTheme.fontBrand, fontWeight: FontWeight.w600,
              color: AppTheme.accentAmber, fontSize: 20)),
      ])),
      actions: [
        KfEntrance(delay: const Duration(milliseconds: 60), dy: 12, child: IconButton(
          icon:    Image.asset('assets/icons/vault.png', width: 40, height: 40,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.enhanced_encryption_outlined, size: 40)),
          tooltip: 'vault.tooltip'.tr(),
          onPressed: _openVault,
        )),
        KfEntrance(delay: const Duration(milliseconds: 120), dy: 12, child: IconButton(
          icon:    const Icon(Icons.language_rounded, size: 20),
          color:   AppTheme.inkMid,
          tooltip: 'main.language_tooltip'.tr(),
          onPressed: _showLanguageSheet,
        )),
        KfEntrance(delay: const Duration(milliseconds: 180), dy: 12, child: IconButton(
          icon:    const Icon(Icons.info_outline_rounded, size: 20),
          color:   AppTheme.inkMid,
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
        onPressed: canGen && !isGenning ? _ctrl.generate : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: canGen ? AppTheme.accentAmber : AppTheme.inkBorder,
          foregroundColor: canGen ? AppTheme.inkDeep    : AppTheme.inkLight,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isGenning
              ? Row(
                  key: const ValueKey('loading'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(width: 16, height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.inkDeep)),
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
                style: const TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 10,
                  letterSpacing: 2, color: AppTheme.inkMid,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color:        AppTheme.accentAmber.withAlpha(25),
                borderRadius: BorderRadius.circular(6),
                border: const Border.fromBorderSide(
                    BorderSide(color: AppTheme.accentAmber)),
              ),
              child: Text(
                _profileLabel(_ctrl.selectedProfile),
                style: const TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 10,
                  color: AppTheme.accentAmber, letterSpacing: 1,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),

          // Output field — manage visibility internally via StatefulBuilder
          _OutputField(
            controller: _ctrl.outputCtrl,
          ),

          const SizedBox(height: 8),
          Row(children: [
            const Icon(Icons.timer_outlined, size: 12, color: AppTheme.inkLight),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'main.clipboard_clear'.tr(),
                style: const TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 10, color: AppTheme.inkLight),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  String _profileLabel(OutputProfile p) => switch (p) {
    OutputProfile.standard   => 'ESTÁNDAR · 20',
    OutputProfile.complex    => 'COMPLEJO · 64',
    OutputProfile.legacy     => 'LEGACY · 8',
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

  void _showLanguageSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppTheme.inkSurface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _LanguageSheet(
        current:  context.locale,
        onSelect: (locale) async {
          await context.setLocale(locale);
          if (mounted) Navigator.pop(context);
        },
      ),
    );
  }
}

// ─── Output field with self-managed visibility ────────────────────────────────

class _OutputField extends StatefulWidget {
  const _OutputField({required this.controller});
  final TextEditingController controller;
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
    await Clipboard.setData(ClipboardData(text: widget.controller.text));
    setState(() => _copied = true);
    _copyTimer?.cancel();
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  /// Divide la contraseña en bloques de 4 caracteres separados por espacio.
  /// Oculta cada caracter con • si no es visible.
  List<String> _buildBlocks(String password) {
    final blocks = <String>[];
    for (int i = 0; i < password.length; i += 4) {
      final end = (i + 4).clamp(0, password.length);
      blocks.add(password.substring(i, end));
    }
    return blocks;
  }

  @override
  Widget build(BuildContext context) {
    final password = widget.controller.text;
    final blocks   = _buildBlocks(password);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:        AppTheme.inkSurface,
        borderRadius: BorderRadius.circular(10),
        border: const Border.fromBorderSide(BorderSide(color: AppTheme.inkBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Bloques de contraseña ──────────────────────────────────────
          Wrap(
            spacing:     10,
            runSpacing:  8,
            children: blocks.asMap().entries.map((e) {
              final text = _visible ? e.value : '•' * e.value.length;
              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim, child: child),
                child: Container(
                  key: ValueKey('${e.key}_$_visible'),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color:        AppTheme.inkDeep,
                    borderRadius: BorderRadius.circular(6),
                    border: const Border.fromBorderSide(
                        BorderSide(color: AppTheme.inkBorder)),
                  ),
                  child: Text(
                    text,
                    style: const TextStyle(
                      fontFamily:    AppTheme.fontMono,
                      fontSize:      15,
                      color:         AppTheme.scaffoldLight,
                      letterSpacing: 2.0,
                      fontWeight:    FontWeight.w700,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 10),

          // ── Acciones ─────────────────────────────────────────────────
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 16,
            runSpacing: 6,
            children: [
              // Mostrar / ocultar
              GestureDetector(
                onTap: () => setState(() => _visible = !_visible),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _visible ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 15, color: AppTheme.inkMid,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _visible ? 'main.hide'.tr() : 'main.show'.tr(),
                      style: const TextStyle(
                        fontFamily: AppTheme.fontMono, fontSize: 11,
                        color: AppTheme.inkMid, letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),

              // Copiar
              GestureDetector(
                onTap: _copy,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Row(
                    key: ValueKey(_copied),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _copied ? Icons.check_rounded : Icons.copy_outlined,
                        size: 15,
                        color: _copied ? AppTheme.accentGreen : AppTheme.inkMid,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _copied ? 'main.copied'.tr() : 'main.copy'.tr(),
                        style: TextStyle(
                          fontFamily: AppTheme.fontMono, fontSize: 11,
                          color: _copied ? AppTheme.accentGreen : AppTheme.inkMid,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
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

// ─── Language sheet ───────────────────────────────────────────────────────────

class _LanguageSheet extends StatelessWidget {
  const _LanguageSheet({required this.current, required this.onSelect});
  final Locale current;
  final void Function(Locale) onSelect;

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
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Center(
      child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
      child: SingleChildScrollView(child: Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppTheme.inkBorder,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('intro.select_language'.tr(),
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          ..._langs.map((l) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: KfLanguageTile(
              emoji: l.emoji, name: l.name,
              code: l.locale.languageCode,
              isSelected: current == l.locale,
              onTap: () => onSelect(l.locale),
            ),
          )),
          const SizedBox(height: 4),
        ],
      ),
      )),
      ),
    );
  }
}