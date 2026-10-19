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
];

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});
  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  Locale _selected = const Locale('es');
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
      backgroundColor: AppTheme.scaffoldDark,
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
                  color: AppTheme.accentAmber,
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
                    ?.copyWith(color: AppTheme.inkLight),
              ),
              const SizedBox(height: 24),
              KfCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: AppTheme.accentAmber, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'intro.description'.tr(),
                        style: const TextStyle(
                          fontFamily: AppTheme.fontDisplay,
                          fontSize: 14,
                          color: AppTheme.inkLight,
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
                style: const TextStyle(
                  fontFamily: AppTheme.fontMono,
                  fontSize: 14,
                  color: AppTheme.scaffoldLight,
                ),
                decoration: InputDecoration(
                  hintText: 'intro.search_lang'.tr(),
                  prefixIcon:
                      const Icon(Icons.search, size: 18, color: AppTheme.inkMid),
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
          border: const Border.fromBorderSide(
            BorderSide(color: AppTheme.accentAmber, width: 1.5),
          ),
          color: _pressed
              ? AppTheme.accentAmber.withAlpha(60)
              : AppTheme.accentAmber.withAlpha(25),
        ),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: const TextStyle(
                  fontFamily: AppTheme.fontDisplay,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.accentAmber,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(width: 10),
              const Icon(Icons.arrow_forward_rounded,
                  color: AppTheme.accentAmber, size: 18),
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