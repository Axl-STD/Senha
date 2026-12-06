import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/app_theme.dart';

/// Vibración ligera de confirmación (solo Android/iOS).
void kfLightHaptic() {
  if (kIsWeb) return;
  if (defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS) {
    HapticFeedback.lightImpact();
  }
}

// ─── KeyForge Secure Text Field ──────────────────────────────────────────────

class KfTextField extends StatefulWidget {
  const KfTextField({
    super.key,
    required this.label,
    this.hint,
    this.controller,
    this.focusNode,
    this.obscureText = false,
    this.keyboardType,
    this.onChanged,
    this.onBlur,
    this.readOnly = false,
    this.toggleVisibility = false,
    this.suffixIcons,
    this.maxLines = 1,
    this.style,
    this.inputFormatters,
  });

  final String label;
  final String? hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final bool obscureText;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onBlur;
  final bool readOnly;
  final bool toggleVisibility;
  final List<Widget>? suffixIcons;
  final int? maxLines;
  final TextStyle? style;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<KfTextField> createState() => _KfTextFieldState();
}

class _KfTextFieldState extends State<KfTextField> {
  late bool _obscured;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
    widget.focusNode?.addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(KfTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only sync obscured state if parent explicitly flips obscureText
    // AND this field doesn't own the toggle (i.e. readOnly output field)
    if (!widget.toggleVisibility && oldWidget.obscureText != widget.obscureText) {
      _obscured = widget.obscureText;
    }
  }

  void _onFocusChange() {
    if (!(widget.focusNode?.hasFocus ?? true)) widget.onBlur?.call();
  }

  @override
  void dispose() {
    widget.focusNode?.removeListener(_onFocusChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final suffixChildren = <Widget>[];

    if (widget.toggleVisibility) {
      suffixChildren.add(
        IconButton(
          icon: Icon(
            _obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
            size: 18,
            color: context.c.inkMid,
          ),
          visualDensity: VisualDensity.compact,
          onPressed: () => setState(() => _obscured = !_obscured),
        ),
      );
    }

    if (widget.suffixIcons != null) suffixChildren.addAll(widget.suffixIcons!);

    Widget? suffix;
    if (suffixChildren.isNotEmpty) {
      suffix = Row(mainAxisSize: MainAxisSize.min, children: suffixChildren);
    }

    return TextField(
      controller:   widget.controller,
      focusNode:    widget.focusNode,
      obscureText:  _obscured,
      keyboardType: widget.keyboardType,
      onChanged:    widget.onChanged,
      readOnly:     widget.readOnly,
      inputFormatters: widget.inputFormatters,
      maxLines:     _obscured ? 1 : widget.maxLines,
      style: widget.style ?? TextStyle(
        fontFamily:    AppTheme.fontMono,
        fontSize:      15,
        color:         context.c.ink,
        letterSpacing: 0.3,
        fontFeatures:  AppTheme.monoFeatures,
      ),
      decoration: InputDecoration(
        labelText: widget.label.isEmpty ? null : widget.label,
        hintText:  widget.hint,
        suffixIcon: suffix,
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────────────────────

class KfSectionLabel extends StatelessWidget {
  const KfSectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 0, 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily:    AppTheme.fontMono,
          fontSize:      11,
          fontWeight:    FontWeight.w500,
          letterSpacing: 1.4,
          color:         context.c.inkMid,
        ),
      ),
    );
  }
}

// ─── Witness badge ────────────────────────────────────────────────────────────

class KfWitnessBadge extends StatelessWidget {
  const KfWitnessBadge({super.key, required this.witnessId, required this.label});
  final String witnessId;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final ready = !witnessId.startsWith('[-'); // '[------]' = aún sin calcular
    final valueStyle = TextStyle(
      fontFamily:    AppTheme.fontMono,
      fontSize:      13,
      fontWeight:    FontWeight.w700,
      letterSpacing: 1.5,
      color:         c.ink,
      fontFeatures:  const [FontFeature.tabularFigures(), FontFeature('zero')],
    );
    // Pastilla: punto de estado · etiqueta · [valor]
    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color:        c.inkDeep,
        borderRadius: BorderRadius.circular(16),
        border:       Border.fromBorderSide(BorderSide(color: c.inkBorder)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(
              color: ready ? c.accentGreen : c.inkMid,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily:    AppTheme.fontMono,
                fontSize:      10.5,
                fontWeight:    FontWeight.w500,
                letterSpacing: 1.2,
                color:         c.inkMid,
              ),
            ),
          ),
          const SizedBox(width: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text.rich(
              key: ValueKey(witnessId),
              _bracketed(witnessId, c),
              style: valueStyle,
            ),
          ),
        ],
      ),
    );
  }

  // Corchetes en inkMid, contenido en ink
  static TextSpan _bracketed(String id, SenhaColors c) {
    final inner = id.startsWith('[') && id.endsWith(']') && id.length >= 2;
    if (!inner) return TextSpan(text: id);
    final bracket = TextStyle(color: c.inkMid);
    return TextSpan(children: [
      TextSpan(text: '[', style: bracket),
      TextSpan(text: id.substring(1, id.length - 1)),
      TextSpan(text: ']', style: bracket),
    ]);
  }
}

// ─── Card ─────────────────────────────────────────────────────────────────────

class KfCard extends StatelessWidget {
  const KfCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:     padding ?? const EdgeInsets.all(16),
      decoration:  BoxDecoration(
        color:        context.c.inkSurface,
        borderRadius: BorderRadius.circular(16),
        border:       Border.fromBorderSide(BorderSide(color: context.c.inkBorder)),
      ),
      child: child,
    );
  }
}

// ─── Language tile ────────────────────────────────────────────────────────────

class KfLanguageTile extends StatelessWidget {
  const KfLanguageTile({
    super.key,
    required this.emoji,
    required this.name,
    required this.code,
    required this.isSelected,
    required this.onTap,
  });

  final String emoji;
  final String name;
  final String code;
  final bool   isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return InkWell(
      onTap:        onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding:  const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          color: isSelected ? c.accentAmber.withAlpha(14) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.fromBorderSide(BorderSide(
            color: isSelected ? c.accentAmber : c.inkBorder,
            width: isSelected ? 1.5 : 1,
          )),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily:  AppTheme.fontDisplay,
                  fontSize:    15,
                  fontWeight:  isSelected ? FontWeight.w600 : FontWeight.w400,
                  color:       c.ink,
                ),
              ),
            ),
            if (isSelected)
              Icon(Icons.check_circle_rounded, color: c.accentAmber, size: 18)
            else
              Text(
                code.toUpperCase(),
                style: TextStyle(
                  fontFamily:    AppTheme.fontMono,
                  fontSize:      10.5,
                  fontWeight:    FontWeight.w500,
                  letterSpacing: 1.2,
                  color:         c.inkMid,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Fade+Slide entrance ──────────────────────────────────────────────────────

/// Animación de entrada: fade + slide en píxeles fijos desde abajo.
/// Imita el efecto "stagger card reveal" del video de referencia.
class KfEntrance extends StatefulWidget {
  const KfEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.dy = 48.0,   // píxeles a deslizar hacia arriba
  });
  final Widget   child;
  final Duration delay;
  final double   dy;

  @override
  State<KfEntrance> createState() => _KfEntranceState();
}

class _KfEntranceState extends State<KfEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<double> _slide;
  late final Animation<double> _scale;

  Animation<double>? _routeAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync:    this,
      duration: const Duration(milliseconds: 600),
    );

    _fade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve:  const Interval(0.0, 0.7, curve: Curves.easeOut),
      ),
    );

    _slide = Tween<double>(begin: widget.dy, end: 0.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve:  const Interval(0.0, 1.0, curve: Curves.easeOutBack),
      ),
    );

    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _ctrl,
        curve:  const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final anim = ModalRoute.of(context)?.animation;
    if (anim == null || anim == _routeAnim) return;
    _routeAnim = anim;

    if (anim.status == AnimationStatus.completed) {
      _schedulePlay();
    } else {
      void listener() {
        if (anim.status == AnimationStatus.completed) {
          anim.removeListener(listener);
          _schedulePlay();
        }
      }
      anim.addListener(listener);
    }
  }

  void _schedulePlay() {
    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: _fade.value,
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..translate(0.0, _slide.value)
            ..scale(_scale.value),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}