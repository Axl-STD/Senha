import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/app_router.dart';
import '../../core/app_theme.dart';
import '../../shared/widgets.dart';
import '../../shared/layout.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldDark,
      appBar: AppBar(
        backgroundColor: AppTheme.scaffoldDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: AppTheme.inkMid, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('help.title'.tr(),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 17)),
      ),
      body: KfConstrainedPage(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: kContentPadding, vertical: 8),
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KfEntrance(delay: const Duration(milliseconds: 80), dy: 50,
                child: _FormulaCard()),
              const SizedBox(height: 20),
              KfEntrance(delay: const Duration(milliseconds: 180), dy: 50,
                child: _HelpSection(
                  icon: Icons.auto_awesome_rounded, iconColor: AppTheme.accentAmber,
                  title: 'help.section_how'.tr(), body: 'help.body_how'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 260), dy: 50,
                child: _HelpSection(
                  icon: Icons.functions_rounded, iconColor: AppTheme.accentAmber,
                  title: 'help.section_formula'.tr(), body: 'help.body_formula'.tr(), mono: true)),
              KfEntrance(delay: const Duration(milliseconds: 340), dy: 50,
                child: _HelpSection(
                  icon: Icons.badge_outlined, iconColor: AppTheme.accentGreen,
                  title: 'help.section_witness'.tr(), body: 'help.body_witness'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 420), dy: 50,
                child: _HelpSection(
                  icon: Icons.tune_rounded, iconColor: AppTheme.accentAmber,
                  title: 'help.section_profiles'.tr(), body: 'help.body_profiles'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 500), dy: 50,
                child: _HelpSection(
                  icon: Icons.security_rounded, iconColor: AppTheme.accentGreen,
                  title: 'help.section_security'.tr(), body: 'help.body_security'.tr())),
              const SizedBox(height: 8),
              KfEntrance(delay: const Duration(milliseconds: 580), dy: 40,
                child: _DeterministicBadge()),
              const SizedBox(height: 20),
              KfEntrance(delay: const Duration(milliseconds: 640), dy: 40,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pushNamed(AppRoutes.tutorial),
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 18),
                  label: Text('help.watch_tutorial_again'.tr()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.inkLight,
                    side: const BorderSide(color: AppTheme.inkBorder),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: const TextStyle(
                      fontFamily: AppTheme.fontMono, fontSize: 12, letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormulaCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.inkDeep,
        borderRadius: BorderRadius.circular(14),
        border: const Border.fromBorderSide(BorderSide(color: AppTheme.accentAmber, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('help.formula_title'.tr(), style: const TextStyle(
            fontFamily: AppTheme.fontMono, fontSize: 10,
            letterSpacing: 2.5, color: AppTheme.accentAmber)),
          const SizedBox(height: 16),
          _Row('help.formula_hash'.tr(),        'help.formula_hash_value'.tr()),
          const SizedBox(height: 8),
          _Row('help.formula_secret'.tr(),     'help.formula_secret_value'.tr()),
          const SizedBox(height: 8),
          _Row('help.formula_salt'.tr(),         'help.formula_salt_value'.tr()),
          const SizedBox(height: 8),
          _Row('help.formula_iterations'.tr(), 'help.formula_iterations_value'.tr()),
          const SizedBox(height: 8),
          _Row('help.formula_output'.tr(),      'help.formula_output_value'.tr()),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.accentGreen.withAlpha(20),
              borderRadius: BorderRadius.circular(6),
              border: const Border.fromBorderSide(BorderSide(color: AppTheme.accentGreen)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 14, color: AppTheme.accentGreen),
                const SizedBox(width: 8),
                Text('help.formula_badge'.tr(), style: const TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 9,
                  letterSpacing: 1.5, color: AppTheme.accentGreen)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) {
    return Row(children: [
      SizedBox(width: 110, child: Text(label, style: const TextStyle(
        fontFamily: AppTheme.fontMono, fontSize: 11,
        letterSpacing: 0.8, color: AppTheme.inkMid))),
      const Text('→ ', style: TextStyle(color: AppTheme.accentAmber,
          fontFamily: AppTheme.fontMono, fontSize: 12)),
      Expanded(child: Text(value, style: const TextStyle(
        fontFamily: AppTheme.fontMono, fontSize: 12,
        letterSpacing: 0.5, color: AppTheme.scaffoldLight))),
    ]);
  }
}

class _HelpSection extends StatelessWidget {
  const _HelpSection({
    required this.icon, required this.iconColor,
    required this.title, required this.body, this.mono = false,
  });
  final IconData icon;
  final Color    iconColor;
  final String   title, body;
  final bool     mono;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: KfCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(width: 10),
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.scaffoldLight, fontWeight: FontWeight.w600, fontSize: 14)),
          ]),
          const SizedBox(height: 10),
          Text(body, style: TextStyle(
            fontFamily: mono ? AppTheme.fontMono : AppTheme.fontDisplay,
            fontSize: mono ? 12 : 14, color: AppTheme.inkLight,
            height: 1.65, letterSpacing: mono ? 0.3 : 0)),
        ]),
      ),
    );
  }
}

class _DeterministicBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: const Border.fromBorderSide(BorderSide(color: AppTheme.inkBorder)),
        color: AppTheme.inkSurface,
      ),
      child: Column(
        children: [
          const Icon(Icons.all_inclusive_rounded, color: AppTheme.accentAmber, size: 28),
          const SizedBox(height: 10),
          Text(
            'help.deterministic_badge_text'.tr(), // Carga la clave corregida del JSON
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.inkLight,
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }
}