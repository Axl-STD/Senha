import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import 'sheet.dart';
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

  // ── Bottom sheet — mismo helper (showSenhaSheet) que el selector de idioma ─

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
                    child: Center(
                      child: Icon(Icons.language_outlined,
                          size: 16, color: context.c.inkMid),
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
                  style: TextStyle(
                    fontFamily: AppTheme.fontMono, fontSize: 15,
                    color: context.c.ink, letterSpacing: 0.3,
                    fontFeatures: AppTheme.monoFeatures,
                  ),
                  decoration: InputDecoration(
                    labelText: widget.label,
                    hintText:  'main.site_hint'.tr(),
                    suffixIcon: widget.controller.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.close,
                                size: 14, color: context.c.inkMid),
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
              style: TextStyle(
                fontFamily: AppTheme.fontDisplay, fontSize: 12,
                color: context.c.inkMid, letterSpacing: 0.1, height: 1.4,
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
  showSenhaSheet<void>(
    context,
    builder: (ctx, scroll) => _SiteBrowserSheet(
      scroll: scroll,
      onSelect: (site) {
        Navigator.pop(ctx);
        onSelect(site);
      },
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
              color:        context.c.inkSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: context.c.inkBorder),
              boxShadow: [BoxShadow(
                // fijo: sombra negra; más suave en los temas claros
                color: Colors.black.withAlpha(
                    Theme.of(context).brightness == Brightness.dark ? 120 : 28),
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

// ─── Bottom sheet con búsqueda (el buscador hace de cabecera) ────────────────

/// Catálogo sin duplicados y en orden alfabético (se calcula una sola vez).
final List<String> _kAllSites = kKnownSites.toSet().toList()..sort();

const _kPopular = [
  'google', 'github', 'instagram', 'facebook', 'x', 'tiktok', 'whatsapp',
  'netflix', 'spotify', 'amazon', 'microsoft', 'apple', 'discord', 'paypal',
  'chatgpt', 'steam',
];

class _SiteBrowserSheet extends StatefulWidget {
  const _SiteBrowserSheet({required this.scroll, required this.onSelect});
  final ScrollController     scroll;
  final ValueChanged<String> onSelect;

  @override
  State<_SiteBrowserSheet> createState() => _SiteBrowserSheetState();
}

class _SiteBrowserSheetState extends State<_SiteBrowserSheet> {
  String _query = '';

  List<String> get _results {
    final q = normalizeSite(_query);
    if (q.isEmpty) return const [];
    final starts   = _kAllSites.where((s) => s.startsWith(q));
    final contains = _kAllSites.where((s) => !s.startsWith(q) && s.contains(q));
    return [...starts, ...contains];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final q = normalizeSite(_query);
    final results = _results;
    // Ofrecer el texto tal cual solo si ningún sitio conocido empieza así
    final showTyped = q.isNotEmpty && !results.any((s) => s.startsWith(q));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (q.isNotEmpty) widget.onSelect(results.isEmpty ? q : results.first);
                },
                style: TextStyle(
                  fontFamily: AppTheme.fontMono, fontSize: 15,
                  color: c.ink, letterSpacing: 0.3,
                  fontFeatures: AppTheme.monoFeatures,
                ),
                decoration: InputDecoration(
                  hintText:   'main.site_search_hint'.tr(),
                  prefixIcon: Icon(Icons.search_rounded, size: 18, color: c.inkMid),
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: c.inkBorder),
            Expanded(
              child: CustomScrollView(
                controller: widget.scroll,
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: q.isEmpty
                    ? [
                        _label(context, 'main.site_popular'.tr()),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                          sliver: SliverToBoxAdapter(
                            child: Wrap(
                              spacing: 8, runSpacing: 8,
                              children: [
                                for (final s in _kPopular)
                                  _PopularChip(site: s, onSelect: widget.onSelect),
                              ],
                            ),
                          ),
                        ),
                        _label(context, 'main.site_all'.tr(),
                            count: _kAllSites.length),
                        _list(_kAllSites, ''),
                      ]
                    : [
                        if (showTyped)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                            sliver: SliverToBoxAdapter(
                              child: _SiteTile(
                                site: q,
                                label: 'main.site_use_typed'.tr(args: [q]),
                                icon: Icons.add_rounded,
                                onSelect: widget.onSelect,
                              ),
                            ),
                          ),
                        _list(results, q),
                      ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(BuildContext context, String text, {int? count}) {
    final c = context.c;
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
      sliver: SliverToBoxAdapter(
        child: Row(children: [
          Text(text.toUpperCase(),
            style: TextStyle(
              fontFamily: AppTheme.fontMono, fontSize: 11, fontWeight: FontWeight.w600,
              color: c.inkMid, letterSpacing: 1.6,
              fontFeatures: AppTheme.monoFeatures,
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Text('$count',
              style: TextStyle(
                fontFamily: AppTheme.fontMono, fontSize: 11,
                color: c.inkMid.withAlpha(150),
                fontFeatures: AppTheme.monoFeatures,
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _list(List<String> sites, String q) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    sliver: SliverList.builder(
      itemCount: sites.length,
      itemBuilder: (_, i) => _SiteTile(
        site: sites[i], query: q, onSelect: widget.onSelect,
      ),
    ),
  );
}

class _PopularChip extends StatelessWidget {
  const _PopularChip({required this.site, required this.onSelect});
  final String               site;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.inkSurface,
      shape: StadiumBorder(side: BorderSide(color: c.inkBorder)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => onSelect(site),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(site,
            style: TextStyle(
              fontFamily: AppTheme.fontMono, fontSize: 13,
              color: c.ink, letterSpacing: 0.2,
              fontFeatures: AppTheme.monoFeatures,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Tile compartido (sheet + autocompletado) ─────────────────────────────────

class _SiteTile extends StatelessWidget {
  const _SiteTile({
    required this.site,
    required this.onSelect,
    this.query = '',
    this.label,
    this.icon = Icons.language_rounded,
  });
  final String               site;
  final ValueChanged<String> onSelect;
  final String               query; // parte a resaltar
  final String?              label; // texto alternativo (p. ej. "Usar «x»")
  final IconData             icon;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final base = TextStyle(
      fontFamily: AppTheme.fontMono, fontSize: 14,
      color: c.ink, letterSpacing: 0.3,
      fontFeatures: AppTheme.monoFeatures,
    );
    final text = label ?? site;
    final at = query.isEmpty ? -1 : text.indexOf(query);
    return InkWell(
      onTap:        () => onSelect(site),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(
              color: c.inkSurface,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: c.inkBorder),
            ),
            child: Icon(icon, size: 15, color: c.inkMid),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              at < 0
                  ? TextSpan(text: text, style: base.copyWith(
                      color: query.isEmpty ? c.ink : c.inkMid))
                  : TextSpan(style: base.copyWith(color: c.inkMid), children: [
                      TextSpan(text: text.substring(0, at)),
                      TextSpan(text: query,
                          style: TextStyle(color: c.ink, fontWeight: FontWeight.w600)),
                      TextSpan(text: text.substring(at + query.length)),
                    ]),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(Icons.north_west_rounded, size: 14, color: c.inkMid.withAlpha(160)),
        ]),
      ),
    );
  }
}
