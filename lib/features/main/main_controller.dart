import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/crypto_engine.dart';

enum GenerationState { idle, generating, done, error }

/// Entradas que determinan la contraseña (clave de la caché de derivación).
typedef _Inputs = (String master, String pin, String site, String email, int version, OutputProfile profile);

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

  // ── Pre-cálculo especulativo ──────────────────────────────────────────────
  // Cuando las entradas son válidas y quedan estables, se deriva en segundo
  // plano y se guarda el Future en memoria: al pulsar "generar" con las
  // mismas entradas el resultado es inmediato. Nada se muestra hasta pulsar.
  Timer? _precomputeDebounce;
  _Inputs? _cachedKey;
  Future<DerivedPassword>? _cached;
  bool _speculating       = false; // máximo 1 derivación especulativa en vuelo
  bool _speculationQueued = false; // solo se encola la última
  bool _disposed          = false;
  _Inputs? _shownKey;              // entradas de la contraseña visible

  MainController() {
    // Update witness ID whenever site, email or version changes
    siteCtrl.addListener(_onContextChanged);
    emailCtrl.addListener(_onContextChanged);
    versionCtrl.addListener(_onContextChanged);

    for (final c in [masterCtrl, pinCtrl, siteCtrl, emailCtrl, versionCtrl]) {
      c.addListener(_onInputsChanged);
    }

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
    if (_disposed) return;
    witnessId = id;
    notifyListeners();
  }

  // ─── Pre-cálculo ──────────────────────────────────────────────────────────

  _Inputs get _currentInputs => (
        masterCtrl.text,
        pinCtrl.text,
        siteCtrl.text.trim().toLowerCase(),
        emailCtrl.text.trim().toLowerCase(),
        currentVersion,
        selectedProfile,
      );

  void _onInputsChanged() {
    final current = _currentInputs;
    // La contraseña visible ya no corresponde a las entradas: se oculta
    if (_shownKey != null && _shownKey != current) {
      _shownKey     = null;
      outputCtrl.clear();
      outputVisible = false;
      state         = GenerationState.idle;
      notifyListeners();
    }
    // Resultado obsoleto: se descarta (no guardar contraseñas que ya no aplican)
    if (_cachedKey != null && _cachedKey != current) {
      _cachedKey = null;
      _cached    = null;
    }
    _precomputeDebounce?.cancel();
    _precomputeDebounce = Timer(const Duration(milliseconds: 400), _startPrecompute);
  }

  /// Hay una derivación terminada en caché para las entradas actuales.
  @visibleForTesting
  bool get isPrecomputeReady => !_speculating && _cached != null && _cachedKey == _currentInputs;

  void _startPrecompute() {
    if (_disposed || !canGenerate || _cachedKey == _currentInputs) return;
    if (_speculating) {
      _speculationQueued = true;
      return;
    }
    _speculating = true;
    _derivationFor(_currentInputs).then<void>((_) {}, onError: (_) {}).whenComplete(() {
      _speculating = false;
      if (_speculationQueued) {
        _speculationQueued = false;
        _startPrecompute();
      }
    });
  }

  /// Devuelve la derivación en caché para [key] o lanza una nueva.
  Future<DerivedPassword> _derivationFor(_Inputs key) {
    final cached = _cached;
    if (cached != null && _cachedKey == key) return cached;

    final f = CryptoEngine.derive(
      masterPassword: key.$1,
      pin:            key.$2,
      site:           key.$3,
      email:          key.$4,
      version:        key.$5,
      profile:        key.$6,
    );
    _cachedKey = key;
    _cached    = f;
    // Un fallo no se queda en caché: el siguiente intento vuelve a derivar
    f.then<void>((_) {}, onError: (_) {
      if (identical(_cached, f)) {
        _cachedKey = null;
        _cached    = null;
      }
    });
    return f;
  }

  void _clearPrecompute() {
    _precomputeDebounce?.cancel();
    _cachedKey         = null;
    _cached            = null;
    _speculationQueued = false;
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
    _shownKey       = null;

    // If there's already output, regenerate silently
    if (state == GenerationState.done) {
      outputCtrl.clear();
      outputVisible = false;
      state = GenerationState.idle;
    }
    _onInputsChanged();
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

    final key = _currentInputs;
    try {
      // Reutiliza el pre-cálculo si las entradas coinciden. Retardo mínimo
      // de 120 ms solo para que la animación no parpadee.
      final results = await Future.wait([
        _derivationFor(key),
        Future<void>.delayed(const Duration(milliseconds: 120)),
      ]);
      if (_disposed) return;
      // Las entradas cambiaron mientras se calculaba: no mostrar un resultado viejo
      if (key != _currentInputs) {
        state = GenerationState.idle;
        notifyListeners();
        return;
      }

      final derived  = results[0] as DerivedPassword;
      outputCtrl.text = derived.password;
      state           = GenerationState.done;
      _shownKey       = key;
    } catch (e) {
      if (_disposed) return;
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
    if (_disposed) return;
    showCopiedFeedback = true;
    notifyListeners();

    // Cancel any existing timer
    _clipboardTimer?.cancel();

    // Reset "copied" feedback after 2s
    Timer(const Duration(seconds: 2), () {
      if (_disposed) return;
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
    _shownKey     = null;
    _clipboardTimer?.cancel();
    _clearPrecompute();
    notifyListeners();
  }

  // ─── Dispose ─────────────────────────────────────────────────────────────

  @override
  void dispose() {
    _disposed = true;
    _clearPrecompute();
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