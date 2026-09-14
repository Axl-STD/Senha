import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/crypto_engine.dart';

enum GenerationState { idle, generating, done, error }

/// Business logic for the Main screen.
/// Kept separate from the UI widget.
class MainController extends ChangeNotifier {
  // ── Text controllers ──────────────────────────────────────────────────────
  final TextEditingController masterCtrl  = TextEditingController();
  final TextEditingController pinCtrl     = TextEditingController();
  final TextEditingController siteCtrl    = TextEditingController();
  final TextEditingController emailCtrl   = TextEditingController();
  final TextEditingController versionCtrl = TextEditingController(text: '1');
  final TextEditingController outputCtrl  = TextEditingController();

  // ── Focus nodes ───────────────────────────────────────────────────────────
  final FocusNode masterFocus  = FocusNode();
  final FocusNode pinFocus     = FocusNode();
  final FocusNode siteFocus    = FocusNode();
  final FocusNode emailFocus   = FocusNode();
  final FocusNode versionFocus = FocusNode();

  // ── State ─────────────────────────────────────────────────────────────────
  OutputProfile selectedProfile = OutputProfile.standard;
  GenerationState state         = GenerationState.idle;
  bool outputVisible            = false;
  bool showCopiedFeedback       = false;
  String witnessId              = '[------]';
  String? errorMessage;

  Timer? _clipboardTimer;
  Timer? _witnessDebounce;

  MainController() {
    // Update witness ID whenever site, email or version changes
    siteCtrl.addListener(_onContextChanged);
    emailCtrl.addListener(_onContextChanged);
    versionCtrl.addListener(_onContextChanged);

    // Normalize on blur
    siteFocus.addListener(_onSiteFocusChange);
    emailFocus.addListener(_onEmailFocusChange);
    versionFocus.addListener(_onVersionFocusChange);
  }

  // ─── Witness ──────────────────────────────────────────────────────────────

  void _onContextChanged() {
    _witnessDebounce?.cancel();
    _witnessDebounce = Timer(const Duration(milliseconds: 300), _updateWitness);
  }

  /// Versión actual de contraseña (mínimo 1, fallback seguro ante input vacío/inválido).
  int get currentVersion {
    final v = int.tryParse(versionCtrl.text.trim());
    return (v == null || v < 1) ? 1 : v;
  }

  Future<void> _updateWitness() async {
    final id = await CryptoEngine.computeWitnessId(
      siteCtrl.text,
      emailCtrl.text,
      currentVersion,
    );
    witnessId = id;
    notifyListeners();
  }

  // ─── Blur normalization ───────────────────────────────────────────────────

  void _onSiteFocusChange() {
    if (!siteFocus.hasFocus) {
      final normalized = siteCtrl.text.trim().toLowerCase();
      if (normalized != siteCtrl.text) {
        siteCtrl.text = normalized;
        siteCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: normalized.length),
        );
      }
    }
  }

  void _onEmailFocusChange() {
    if (!emailFocus.hasFocus) {
      final normalized = emailCtrl.text.trim().toLowerCase();
      if (normalized != emailCtrl.text) {
        emailCtrl.text = normalized;
        emailCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: normalized.length),
        );
      }
    }
  }

  void _onVersionFocusChange() {
    if (!versionFocus.hasFocus) {
      // Forzar entero válido >= 1 al perder foco; vacío o inválido vuelve a "1"
      final normalized = currentVersion.toString();
      if (normalized != versionCtrl.text) {
        versionCtrl.text = normalized;
        versionCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: normalized.length),
        );
      }
    }
  }

  // ─── Profile selection ────────────────────────────────────────────────────

  void selectProfile(OutputProfile profile) {
    if (selectedProfile == profile) return;
    selectedProfile = profile;

    // If there's already output, regenerate silently
    if (state == GenerationState.done) {
      outputCtrl.clear();
      outputVisible = false;
      state = GenerationState.idle;
    }
    notifyListeners();
  }

  // ─── Validation ───────────────────────────────────────────────────────────

  bool get canGenerate =>
      masterCtrl.text.isNotEmpty &&
      siteCtrl.text.isNotEmpty   &&
      emailCtrl.text.isNotEmpty  &&
      pinCtrl.text.length >= 4;

  // ─── Generate ─────────────────────────────────────────────────────────────

  Future<void> generate() async {
    if (!canGenerate) {
      errorMessage = null; // Will be shown via UI hint
      notifyListeners();
      return;
    }

    errorMessage = null;
    state        = GenerationState.generating;
    outputVisible = false;
    notifyListeners();

    try {
      // Minimum visual delay so the animation feels meaningful (300ms)
      final results = await Future.wait([
        CryptoEngine.derive(
          masterPassword: masterCtrl.text,
          pin:            pinCtrl.text,
          site:           siteCtrl.text.trim().toLowerCase(),
          email:          emailCtrl.text.trim().toLowerCase(),
          profile:        selectedProfile,
          version:        currentVersion,
        ),
        Future<void>.delayed(const Duration(milliseconds: 300)),
      ]);

      final derived  = results[0] as DerivedPassword;
      outputCtrl.text = derived.password;
      state           = GenerationState.done;
    } catch (e) {
      errorMessage = 'Error: ${e.toString()}';
      state        = GenerationState.error;
    }

    notifyListeners();
  }

  // ─── Output visibility ────────────────────────────────────────────────────

  void toggleOutputVisibility() {
    outputVisible = !outputVisible;
    notifyListeners();
  }

  // ─── Clipboard ───────────────────────────────────────────────────────────

  Future<void> copyToClipboard() async {
    if (outputCtrl.text.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: outputCtrl.text));
    showCopiedFeedback = true;
    notifyListeners();

    // Cancel any existing timer
    _clipboardTimer?.cancel();

    // Reset "copied" feedback after 2s
    Timer(const Duration(seconds: 2), () {
      showCopiedFeedback = false;
      notifyListeners();
    });

    // Clear clipboard after 30 seconds (security requirement)
    _clipboardTimer = Timer(const Duration(seconds: 30), () async {
      await Clipboard.setData(const ClipboardData(text: ''));
      // Optionally notify user via snackbar — handled at UI layer
    });
  }

  // ─── Clear / reset ────────────────────────────────────────────────────────

  void clearAll() {
    masterCtrl.clear();
    pinCtrl.clear();
    siteCtrl.clear();
    emailCtrl.clear();
    versionCtrl.text = '1';
    outputCtrl.clear();
    outputVisible = false;
    state         = GenerationState.idle;
    witnessId     = '[------]';
    errorMessage  = null;
    _clipboardTimer?.cancel();
    notifyListeners();
  }

  // ─── Dispose ─────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _clipboardTimer?.cancel();
    _witnessDebounce?.cancel();
    masterCtrl.dispose();
    pinCtrl.dispose();
    siteCtrl.dispose();
    emailCtrl.dispose();
    versionCtrl.dispose();
    outputCtrl.dispose();
    masterFocus.dispose();
    pinFocus.dispose();
    siteFocus.dispose();
    emailFocus.dispose();
    versionFocus.dispose();
    super.dispose();
  }
}