import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../shared/widgets.dart';
import '../../shared/layout.dart';

const _kLanguages = [
  _LangOption(emoji: '🇪🇸', name: 'Español',   locale: Locale('es')),
  _LangOption(emoji: '🇺🇸', name: 'English',   locale: Locale('en')),
  _LangOption(emoji: '🇷🇺', name: 'Русский',   locale: Locale('ru')),
  _LangOption(emoji: '🇧🇷', name: 'Português', locale: Locale('pt')),
  _LangOption(emoji: '🇨🇳', name: '中文',        locale: Locale('zh')),
  _LangOption(emoji: '🇮🇳', name: 'हिन्दी',      locale: Locale('hi')),
  _LangOption(emoji: '🇫🇷', name: 'Français',   locale: Locale('fr')),
  _LangOption(emoji: '🇸🇦', name: 'العربية',    locale: Locale('ar')),
  _LangOption(emoji: '🇧🇩', name: 'বাংলা',       locale: Locale('bn')),
  _LangOption(emoji: '🇯🇵', name: '日本語',      locale: Locale('ja')),
  _LangOption(emoji: '🇰🇷', name: '한국어',      locale: Locale('ko')),
  _LangOption(emoji: '🇩🇪', name: 'Deutsch',   locale: Locale('de')),
  _LangOption(emoji: '🇮🇹', name: 'Italiano',  locale: Locale('it')),
  _LangOption(emoji: '🇹🇷', name: 'Türkçe',    locale: Locale('tr')),
  _LangOption(emoji: '🇮🇩', name: 'Bahasa Indonesia', locale: Locale('id')),
  _LangOption(emoji: '🇻🇳', name: 'Tiếng Việt', locale: Locale('vi')),
  _LangOption(emoji: '🇵🇱', name: 'Polski',    locale: Locale('pl')),
  _LangOption(emoji: '🇺🇦', name: 'Українська', locale: Locale('uk')),
  _LangOption(emoji: '🇳🇱', name: 'Nederlands', locale: Locale('nl')),
];

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  // Arranca con el idioma activo (el del dispositivo si está soportado)
  late Locale _selected = context.locale;
  String _searchQuery = '';
  late final AnimationController _btnCtrl;
  late final Animation<double> _btnPulse;

  @override
  void initState() {
    super.initState();
    _btnCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _btnPulse = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _btnCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _btnCtrl.dispose();
    super.dispose();
  }

  List<_LangOption> get _filtered {
    if (_searchQuery.isEmpty) return _kLanguages;
    final q = _searchQuery.toLowerCase();
    return _kLanguages.where((l) => l.name.toLowerCase().contains(q)).toList();
  }

  Future<void> _selectLocale(Locale locale) async {
    setState(() => _selected = locale);
    await context.setLocale(locale);
  }

  Future<void> _onContinue() async {
    await context.setLocale(_selected);
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(AppRoutes.tutorial);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.c.scaffold,
      body: KfConstrainedPage(
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kContentPadding, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              Text(
                'Senha',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontFamily: AppTheme.fontBrand,
                  color: context.c.ink,
                  fontSize: 32,
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'intro.title'.tr(),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: context.c.inkLight),
              ),
              const SizedBox(height: 24),
              KfCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: context.c.inkMid, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'intro.description'.tr(),
                        style: TextStyle(
                          fontFamily: AppTheme.fontDisplay,
                          fontSize: 14,
                          color: context.c.inkLight,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              KfSectionLabel('intro.select_language'.tr()),
              TextField(
                onChanged: (v) => setState(() => _searchQuery = v),
                style: TextStyle(
                  fontFamily: AppTheme.fontMono,
                  fontSize: 15,
                  color: context.c.ink,
                  letterSpacing: 0.3,
                  fontFeatures: AppTheme.monoFeatures,
                ),
                decoration: InputDecoration(
                  hintText: 'intro.search_lang'.tr(),
                  prefixIcon:
                      Icon(Icons.search_rounded, size: 18, color: context.c.inkMid),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: _filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final lang = _filtered[i];
                    return KfLanguageTile(
                      emoji: lang.emoji,
                      name: lang.name,
                      code: lang.locale.languageCode,
                      isSelected: _selected == lang.locale,
                      onTap: () => _selectLocale(lang.locale),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              ScaleTransition(
                scale: _btnPulse,
                child: _TranslucentButton(
                  label: 'intro.next'.tr(),
                  onPressed: _onContinue,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _TranslucentButton extends StatefulWidget {
  const _TranslucentButton({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  @override
  State<_TranslucentButton> createState() => _TranslucentButtonState();
}

class _TranslucentButtonState extends State<_TranslucentButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onPressed,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.fromBorderSide(
            BorderSide(color: context.c.accentAmber, width: 1.5),
          ),
          color: _pressed
              ? context.c.accentAmber.withAlpha(60)
              : context.c.accentAmber.withAlpha(25),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(
                  fontFamily: AppTheme.fontDisplay,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: context.c.ink, // texto en ink; borde e icono en acento
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.arrow_forward_rounded,
                  color: context.c.accentAmber, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

class _LangOption {
  const _LangOption(
      {required this.emoji, required this.name, required this.locale});
  final String emoji;
  final String name;
  final Locale locale;
}