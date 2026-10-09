import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import 'sites_data.dart';

class KfSiteField extends StatefulWidget {
  const KfSiteField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode             focusNode;
  final String                label;
  final ValueChanged<String>  onChanged;

  @override
  State<KfSiteField> createState() => _KfSiteFieldState();
}

class _KfSiteFieldState extends State<KfSiteField> {
  List<String> _suggestions = [];
  OverlayEntry? _suggestOverlay;
  final LayerLink _layerLink = LayerLink();

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    _hideSuggestions();
    super.dispose();
  }

  void _onFocus() {
    if (!widget.focusNode.hasFocus) {
      _hideSuggestions();
      final n = normalizeSite(widget.controller.text);
      if (n != widget.controller.text) {
        widget.controller.text = n;
        widget.controller.selection = TextSelection.collapsed(offset: n.length);
        widget.onChanged(n);
      }
    }
  }

  void _onChanged(String raw) {
    final n = normalizeSite(raw);
    final sugg = suggestSites(n.isEmpty ? raw.toLowerCase() : n);
    setState(() => _suggestions = sugg);
    sugg.isNotEmpty && widget.focusNode.hasFocus
        ? _showSuggestions()
        : _hideSuggestions();
    widget.onChanged(n.isEmpty ? raw : n);
  }

  void _selectSite(String site) {
    widget.controller.text = site;
    widget.controller.selection = TextSelection.collapsed(offset: site.length);
    widget.onChanged(site);
    _hideSuggestions();
    widget.focusNode.unfocus();
  }

  // ── Autocomplete overlay (igual que antes, funciona bien) ─────────────────

  void _showSuggestions() {
    _hideSuggestions();
    _suggestOverlay = OverlayEntry(builder: (_) => _SuggestOverlay(
      layerLink:   _layerLink,
      suggestions: _suggestions,
      onSelect:    _selectSite,
    ));
    Overlay.of(context).insert(_suggestOverlay!);
  }

  void _hideSuggestions() {
    _suggestOverlay?.remove();
    _suggestOverlay = null;
  }

  // ── Bottom sheet — mismo patrón que _showLanguageSheet en main_screen ─────

  void _openBrowser() {
    widget.focusNode.unfocus();
    _hideSuggestions();
    showSiteBrowserSheet(context, onSelect: _selectSite);
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _layerLink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Botón web fuera del TextField
              SizedBox(
                width: 36, height: 48,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _openBrowser,
                    child: const Center(
                      child: Icon(Icons.language_outlined,
                          size: 16, color: AppTheme.inkMid),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller:   widget.controller,
                  focusNode:    widget.focusNode,
                  onChanged:    _onChanged,
                  keyboardType: TextInputType.text,
                  autocorrect:  false,
                  style: const TextStyle(
                    fontFamily: AppTheme.fontMono, fontSize: 14,
                    color: AppTheme.scaffoldLight, letterSpacing: 0.5,
                  ),
                  decoration: InputDecoration(
                    labelText: widget.label,
                    hintText:  'main.site_hint'.tr(),
                    suffixIcon: widget.controller.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close,
                                size: 14, color: AppTheme.inkMid),
                            onPressed: () {
                              widget.controller.clear();
                              widget.onChanged('');
                              _hideSuggestions();
                            },
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 44),
            child: Text(
              'main.site_no_url'.tr(),
              style: const TextStyle(
                fontFamily: AppTheme.fontMono, fontSize: 9,
                color: AppTheme.inkLight, letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Bottom sheet de sitios — reutilizable fuera de KfSiteField ────────────
/// Usado por `KfSiteField` (botón de idioma/mundo junto al campo "sitio") y
/// por el botón "filtrar" de Vault (mismo patrón visual, mismo buscador de
/// sitios conocidos, distinto propósito al seleccionar).
void showSiteBrowserSheet(BuildContext context, {required ValueChanged<String> onSelect}) {
  showModalBottomSheet(
    context:            context,
    backgroundColor:    AppTheme.inkSurface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => Padding(
      padding: MediaQuery.viewInsetsOf(ctx),
      child: SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.5,
        child: _SiteBrowserSheet(
          onSelect: (site) {
            Navigator.pop(ctx);
            onSelect(site);
          },
        ),
      ),
    ),
  );
}

// ─── Autocomplete overlay ─────────────────────────────────────────────────────

class _SuggestOverlay extends StatelessWidget {
  const _SuggestOverlay({
    required this.layerLink,
    required this.suggestions,
    required this.onSelect,
  });
  final LayerLink            layerLink;
  final List<String>         suggestions;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      width: 0, height: 0,
      child: CompositedTransformFollower(
        link:             layerLink,
        showWhenUnlinked: false,
        offset:           const Offset(0, 62),
        child: Material(
          color: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color:        AppTheme.inkSurface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppTheme.inkBorder),
              boxShadow: [BoxShadow(
                color: Colors.black.withAlpha(120),
                blurRadius: 16, offset: const Offset(0, 6),
              )],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: suggestions
                  .map((s) => _SiteTile(site: s, onSelect: onSelect))
                  .toList(),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Bottom sheet con búsqueda (igual a _LanguageSheet) ──────────────────────

class _SiteBrowserSheet extends StatefulWidget {
  const _SiteBrowserSheet({required this.onSelect});
  final ValueChanged<String> onSelect;

  @override
  State<_SiteBrowserSheet> createState() => _SiteBrowserSheetState();
}

class _SiteBrowserSheetState extends State<_SiteBrowserSheet> {
  String _query = '';

  List<String> get _filtered {
    if (_query.isEmpty) return kKnownSites.take(20).toList();
    final q = _query.toLowerCase();
    final starts   = kKnownSites.where((s) => s.startsWith(q));
    final contains = kKnownSites.where((s) => !s.startsWith(q) && s.contains(q));
    return {...starts, ...contains}.take(20).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.inkBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              // Búsqueda
              TextField(
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 14,
                  color: AppTheme.scaffoldLight,
                ),
                decoration: InputDecoration(
                  hintText:   'main.site_search_hint'.tr(),
                  prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.inkMid),
                ),
              ),
              const SizedBox(height: 10),
              // Lista scrolleable que ocupa el espacio restante
              Expanded(
                child: ListView.separated(
                  itemCount:        _filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 4),
                  itemBuilder: (_, i) => _SiteTile(
                    site:     _filtered[i],
                    onSelect: widget.onSelect,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Hint footer
              Row(children: [
                const Icon(Icons.search, size: 12, color: AppTheme.inkLight),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'main.site_search_footer'.tr(),
                    style: const TextStyle(
                      fontFamily: AppTheme.fontMono, fontSize: 10,
                      color: AppTheme.inkLight, letterSpacing: 0.2,
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Tile compartido ──────────────────────────────────────────────────────────

class _SiteTile extends StatelessWidget {
  const _SiteTile({required this.site, required this.onSelect});
  final String               site;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap:        () => onSelect(site),
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(children: [
        const Icon(Icons.bolt_rounded, size: 14, color: AppTheme.inkMid),
        const SizedBox(width: 10),
        Expanded(
          child: Text(site,
            style: const TextStyle(
              fontFamily: AppTheme.fontMono, fontSize: 13,
              color: AppTheme.scaffoldLight, letterSpacing: 0.5,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text('.${_tld(site)}',
          style: const TextStyle(
            fontFamily: AppTheme.fontMono, fontSize: 11,
            color: AppTheme.inkLight,
          ),
        ),
      ]),
    ),
  );

  String _tld(String s) {
    const tlds = {
      'github': 'com', 'gitlab': 'com', 'google': 'com', 'gmail': 'com',
      'youtube': 'com', 'amazon': 'com', 'microsoft': 'com', 'apple': 'com',
      'wikipedia': 'org', 'wikimedia': 'org', 'wiktionary': 'org',
      'archive': 'org', 'lichess': 'org', 'chess': 'com',
      'bi': 'com.gt', 'banrural': 'com.gt', 'gandt': 'com.gt', 'gyt': 'com.gt',
      'bam': 'com.gt', 'promerica': 'com.gt', 'bac': 'credomatic.com',
      'bancolombia': 'com', 'interbanco': 'com', 'nequi': 'com.co', 'davivienda': 'com',
      'unlurk': 'io', 'jwt': 'io', 'cyberchef': 'io', 'pub': 'dev', 'flutter': 'dev',
    };
    return tlds[s] ?? 'com';
  }
}