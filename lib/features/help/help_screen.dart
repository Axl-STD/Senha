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
      backgroundColor: context.c.scaffold,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_rounded, color: context.c.inkMid, size: 18),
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
                child: _HelpSection(
                  icon: Icons.auto_awesome_rounded, iconColor: context.c.accentAmber,
                  title: 'help.section_how'.tr(), body: 'help.body_how'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 260), dy: 50,
                child: _HelpSection(
                  icon: Icons.functions_rounded, iconColor: context.c.accentAmber,
                  title: 'help.section_formula'.tr(), body: 'help.body_formula'.tr(), mono: true)),
              KfEntrance(delay: const Duration(milliseconds: 340), dy: 50,
                child: _HelpSection(
                  icon: Icons.badge_outlined, iconColor: context.c.accentGreen,
                  title: 'help.section_witness'.tr(), body: 'help.body_witness'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 420), dy: 50,
                child: _HelpSection(
                  icon: Icons.tune_rounded, iconColor: context.c.accentAmber,
                  title: 'help.section_profiles'.tr(), body: 'help.body_profiles'.tr())),
              KfEntrance(delay: const Duration(milliseconds: 500), dy: 50,
                child: _HelpSection(
                  icon: Icons.security_rounded, iconColor: context.c.accentGreen,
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
            // Título de tarjeta: titleMedium (G 15 w600) en ink
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          ]),
          const SizedBox(height: 10),
          Text(body, style: TextStyle(
            fontFamily: mono ? AppTheme.fontMono : AppTheme.fontDisplay,
            fontSize: mono ? 13 : 14, color: context.c.inkLight,
            height: 1.6, fontWeight: FontWeight.w400, letterSpacing: mono ? 0.2 : 0,
            fontFeatures: mono ? AppTheme.monoFeatures : null)),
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
        borderRadius: BorderRadius.circular(16),
        border: Border.fromBorderSide(BorderSide(color: context.c.inkBorder)),
        color: context.c.inkDeep,
      ),
      child: Column(
        children: [
          Icon(Icons.all_inclusive_rounded, color: context.c.accentAmber, size: 28),
          const SizedBox(height: 10),
          Text(
            'help.deterministic_badge_text'.tr(), // Carga la clave corregida del JSON
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: context.c.inkLight,
                  height: 1.5,
                ),
          ),
        ],
      ),
    );
  }
}