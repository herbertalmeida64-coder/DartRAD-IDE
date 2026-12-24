// Projeto ▸ Tema (m5-ide-1-2-13): as cores do tema do projeto com duas amostras ao mesmo tempo (Claro e Escuro),
// o valor herdado à vista, Repor por campo e os avisos de contraste WCAG por modo e par. Além das quatro cores do
// "theme", edita o bloco "tema" versionado (ProjectTheme do Produto): papéis por modo, raios, densidade, a letra dos
// títulos (só as famílias de assets/fonts) e as barras de topo e de navegação (só papéis do esquema).
import 'package:flutter/material.dart';

import '../core/project_theme.dart';
import '../core/tema_contraste.dart';
import '../ide/registry_ui.dart';
import '../ide/theme_extras.dart';
import '../ide/theme_roles.dart';
import '../l10n/ide_l10n.dart';
import '../runtime/dartrad.dart' show TThemeColor, clHighlight, radNamedColors;

/// As quatro cores do tema, como ficam no .radproj ('' = a do DartRAD).
typedef ProjectThemeColors = ({String seed, String secondary, String tertiary, String error});

/// O que o diálogo devolve: as quatro cores e o bloco "tema" (null = sem bloco no .radproj).
typedef ProjectThemeResult = ({ProjectThemeColors colors, ProjectTheme? block});

/// '#RRGGBB', '#AARRGGBB' (o '#' é opcional) ou um nome clXxx; o colorFromJson sozinho aceitaria 'abc'.
final _hexColor = RegExp(r'^#?([0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})$');

Color? _parse(String s) {
  final t = s.trim();
  if (t.isEmpty || !(_hexColor.hasMatch(t) || radNamedColors.containsKey(t))) return null;
  final c = colorFromJson(t);
  return c is TThemeColor ? null : c;
}

/// Os esquemas Claro e Escuro do projeto, pela mesma receita do runtime (`radTheme`), com os papéis do bloco.
({ColorScheme light, ColorScheme dark}) projectSchemes({
  String seed = '',
  String secondary = '',
  String tertiary = '',
  String error = '',
  Map<String, String> lightRoles = const {},
  Map<String, String> darkRoles = const {},
}) {
  ColorScheme of(Brightness b) => ColorScheme.fromSeed(
    seedColor: _parse(seed) ?? clHighlight,
    secondary: _parse(secondary),
    tertiary: _parse(tertiary),
    error: _parse(error),
    brightness: b,
  );
  return (
    light: withThemeRoles(of(Brightness.light), lightRoles),
    dark: withThemeRoles(of(Brightness.dark), darkRoles),
  );
}

/// Os pares de papéis que se veem (texto, fundo e o nome do fundo), para os avisos.
List<(String, Color, String, Color)> _pairs(ColorScheme s) => [
  ('onPrimary', s.onPrimary, 'primary', s.primary),
  ('onPrimaryContainer', s.onPrimaryContainer, 'primaryContainer', s.primaryContainer),
  ('onSecondary', s.onSecondary, 'secondary', s.secondary),
  ('onSecondaryContainer', s.onSecondaryContainer, 'secondaryContainer', s.secondaryContainer),
  ('onTertiary', s.onTertiary, 'tertiary', s.tertiary),
  ('onError', s.onError, 'error', s.error),
  ('onErrorContainer', s.onErrorContainer, 'errorContainer', s.errorContainer),
  ('onSurface', s.onSurface, 'surface', s.surface),
  ('onSurfaceVariant', s.onSurfaceVariant, 'surfaceContainerHighest', s.surfaceContainerHighest),
];

/// Os pares das barras pintadas por [bars] (texto e fundo, como o Material 3 os desenha): o título sobre
/// a barra de topo e as etiquetas sobre a barra de navegação. Só os das barras que o bloco muda.
List<(String, Color, String, Color)> _barPairs(ColorScheme s, Map<String, String> bars) {
  Color role(String slot, Color fallback) => switch (bars[slot]) {
        final r? => themeRoleColor(s, r) ?? fallback,
        null => fallback,
      };
  String name(String slot, String fallback) => bars[slot] ?? fallback;
  return [
    if (bars.keys.any((k) => k.startsWith('topo.')))
      (name('topo.texto', 'onSurface'), role('topo.texto', s.onSurface), name('topo.fundo', 'surface'),
          role('topo.fundo', s.surface)),
    if (bars.containsKey('navegacao.fundo'))
      ('onSurfaceVariant', s.onSurfaceVariant, bars['navegacao.fundo']!, role('navegacao.fundo', s.surfaceContainer)),
  ];
}

/// Os avisos de contraste (texto normal, 4,5:1) dos dois modos, com os das barras de [bars]; vazio quando
/// tudo passa.
List<String> themeContrastWarnings(({ColorScheme light, ColorScheme dark}) s, {Map<String, String> bars = const {}}) {
  final english = ideLanguage.value == 'en';
  final out = <String>[];
  for (final (mode, scheme) in [(tr('Claro'), s.light), (tr('Escuro'), s.dark)]) {
    for (final (on, fg, back, bg) in [..._pairs(scheme), ..._barPairs(scheme, bars)]) {
      final w = ContrastReading(
        mode: mode,
        pair: trf('{0} sobre {1}', [on, back]),
        ratio: contrastRatio(fg.toARGB32(), bg.toARGB32()),
      ).warning(english: english);
      if (w != null) out.add(w);
    }
  }
  return out;
}

/// Abre o diálogo; devolve as cores e o bloco escolhidos, ou null se se cancelar.
Future<ProjectThemeResult?> showProjectThemeDialog(
  BuildContext context, {
  String seed = '',
  String secondary = '',
  String tertiary = '',
  String error = '',
  ProjectTheme? block,
  List<String> fonts = const [],
  String textFamily = '',
}) => showDialog<ProjectThemeResult>(
  context: context,
  builder: (_) => _ThemeDialog(
    initial: (seed: seed, secondary: secondary, tertiary: tertiary, error: error),
    block: block,
    fonts: fonts,
    textFamily: textFamily,
  ),
);

/// Os lugares das barras no diálogo e o rótulo de cada um.
List<(String, String)> get _barLabels => [
  ('topo.fundo', tr('Topo: fundo')),
  ('topo.texto', tr('Topo: texto')),
  ('navegacao.fundo', tr('Navegação: fundo')),
  ('navegacao.indicador', tr('Navegação: indicador')),
];

/// As chaves dos raios no diálogo, pela ordem do .radproj.
const _radii = ['controlos', 'cartoes', 'dialogos'];

class _ThemeDialog extends StatefulWidget {
  const _ThemeDialog({required this.initial, this.block, this.fonts = const [], this.textFamily = ''});
  final ProjectThemeColors initial;
  final ProjectTheme? block;

  /// As famílias de assets/fonts (as que a letra dos títulos aceita) e a letra do texto.
  final List<String> fonts;
  final String textFamily;

  @override
  State<_ThemeDialog> createState() => _ThemeDialogState();
}

class _ThemeDialogState extends State<_ThemeDialog> {
  late final _c = {
    'seed': TextEditingController(text: widget.initial.seed),
    'secondary': TextEditingController(text: widget.initial.secondary),
    'tertiary': TextEditingController(text: widget.initial.tertiary),
    'error': TextEditingController(text: widget.initial.error),
  };

  bool get _readOnly => widget.block?.readOnly ?? false;

  static String _fmt(double? r) => r == null ? '' : (r == r.roundToDouble() ? '${r.toInt()}' : '$r');

  late final _r = {
    'controlos': TextEditingController(text: _fmt(widget.block?.controlRadius)),
    'cartoes': TextEditingController(text: _fmt(widget.block?.cardRadius)),
    'dialogos': TextEditingController(text: _fmt(widget.block?.dialogRadius)),
  };

  late String? _density = widget.block?.density;

  late String? _titleFont = widget.block?.titleFontFamily;

  /// Lugar da barra → papel (null = o do Material).
  late final Map<String, String?> _bars = {for (final s in kThemeBarSlots) s: widget.block?.bars[s]};

  /// Se a letra dos títulos escolhida falta em assets/fonts (os títulos caem na letra do texto).
  bool get _titleFontMissing => _titleFont != null && !widget.fonts.contains(_titleFont);

  /// Papel → controlador, por modo ('claro', 'escuro').
  late final _roles = {
    'claro': {for (final e in (widget.block?.light ?? const {}).entries) e.key: TextEditingController(text: e.value)},
    'escuro': {for (final e in (widget.block?.dark ?? const {}).entries) e.key: TextEditingController(text: e.value)},
  };

  @override
  void dispose() {
    for (final c in [..._c.values, ..._r.values, for (final m in _roles.values) ...m.values]) {
      c.dispose();
    }
    super.dispose();
  }

  String _text(String key) => _c[key]!.text.trim();

  /// Vazio (herdada) ou uma cor que se lê; um nome de cor do tema (clPrimary…) não serve de cor do tema.
  bool _valid(String key) => _text(key).isEmpty || _parse(_text(key)) != null;

  double? _radius(String k) => double.tryParse(_r[k]!.text.trim().replaceAll(',', '.'));

  bool _radiusValid(String k) {
    if (_r[k]!.text.trim().isEmpty) return true;
    final v = _radius(k);
    return v != null && v.isFinite && v >= 0 && v <= kThemeMaxRadius;
  }

  /// No bloco a cor leva o '#' (ou é um nome clXxx que é uma cor fixa).
  bool _roleValid(String v) => isThemeColor(v.trim()) && _parse(v) != null;

  Map<String, String> _roleMap(String mode) => {
    for (final e in _roles[mode]!.entries)
      if (_roleValid(e.value.text)) e.key: e.value.text.trim(),
  };

  bool get _allValid =>
      _c.keys.every(_valid) &&
      (_readOnly ||
          (_radii.every(_radiusValid) && _roles.values.every((m) => m.values.every((c) => _roleValid(c.text)))));

  ProjectTheme? _block() {
    if (_readOnly) return widget.block;
    final b = ProjectTheme(
      light: _roleMap('claro'),
      dark: _roleMap('escuro'),
      controlRadius: _radiusValid('controlos') ? _radius('controlos') : null,
      cardRadius: _radiusValid('cartoes') ? _radius('cartoes') : null,
      dialogRadius: _radiusValid('dialogos') ? _radius('dialogos') : null,
      density: _density,
      titleFontFamily: _titleFont,
      bars: {
        for (final e in _bars.entries) e.key: ?e.value,
      },
    );
    return b.isEmpty ? null : b;
  }

  String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  Widget _resetButton(String key, VoidCallback onPressed) =>
      IconButton(key: ValueKey(key), tooltip: tr('Repor'), icon: const Icon(Icons.restart_alt), onPressed: onPressed);

  Widget _field(String key, String label, Color inherited) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            key: ValueKey('cor-$key'),
            controller: _c[key],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: label,
              helperText: _text(key).isEmpty ? trf('herdado: {0}', [_hex(inherited)]) : null,
              errorText: _valid(key) ? null : tr('Cor inválida: #RRGGBB ou um nome clXxx'),
              hintText: '#RRGGBB',
              isDense: true,
            ),
          ),
        ),
        _resetButton('repor-$key', () => setState(() => _c[key]!.clear())),
      ],
    ),
  );

  Widget _radiusField(String k, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            key: ValueKey('raio-$k'),
            controller: _r[k],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: label,
              helperText: _r[k]!.text.trim().isEmpty ? tr('herdado: o do Material') : null,
              errorText: _radiusValid(k) ? null : tr('Raio inválido: de 0 a 64'),
              isDense: true,
            ),
          ),
        ),
        _resetButton('repor-raio-$k', () => setState(() => _r[k]!.clear())),
      ],
    ),
  );

  Widget _densityField() => Row(
    children: [
      Text(tr('Densidade')),
      const SizedBox(width: 12),
      Expanded(
        child: DropdownButton<String?>(
        isExpanded: true,
        key: const ValueKey('densidade'),
        value: _density,
        items: [
          DropdownMenuItem(value: null, child: Text(tr('Herdada'))),
          DropdownMenuItem(value: 'compacta', child: Text(tr('Compacta'))),
          DropdownMenuItem(value: 'padrao', child: Text(tr('Padrão'))),
          DropdownMenuItem(value: 'confortavel', child: Text(tr('Confortável'))),
        ],
        onChanged: (v) => setState(() => _density = v),
      ),
      ),
    ],
  );

  Widget _titleFontField() {
    final current = _titleFont;
    final families = [...widget.fonts, if (current != null && !widget.fonts.contains(current)) current];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(tr('Letra dos títulos')),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButton<String?>(
                isExpanded: true,
                key: const ValueKey('fonte-titulos'),
                value: current,
                items: [
                  DropdownMenuItem(value: null, child: Text(tr('A do texto'))),
                  for (final f in families) DropdownMenuItem(value: f, child: Text(f)),
                ],
                onChanged: (v) => setState(() => _titleFont = v),
              ),
            ),
          ],
        ),
        if (_titleFontMissing)
          Row(
            key: const ValueKey('fonte-titulos-falta'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.warning_amber, size: 16),
              const SizedBox(width: 4),
              Expanded(
                child: Text(trf('A fonte {0} não está em assets/fonts: até a juntares, os títulos usam a letra do texto.',
                    [current!])),
              ),
            ],
          ),
      ],
    );
  }

  Widget _barField(String slot, String label) => Row(
    children: [
      Expanded(child: Text(label)),
      const SizedBox(width: 12),
      Expanded(
        child: DropdownButton<String?>(
          isExpanded: true,
          key: ValueKey('barra-$slot'),
          value: _bars[slot],
          items: [
            DropdownMenuItem(value: null, child: Text(tr('Herdada'))),
            for (final r in kThemeRoles) DropdownMenuItem(value: r, child: Text(r)),
          ],
          onChanged: (v) => setState(() => _bars[slot] = v),
        ),
      ),
    ],
  );

  Widget _roleRow(String mode, String role, TextEditingController c) => Row(
    children: [
      Expanded(
        child: TextField(
          key: ValueKey('papel-$mode-$role'),
          controller: c,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: role,
            hintText: '#RRGGBB',
            errorText: _roleValid(c.text) ? null : tr('Cor inválida: #RRGGBB ou um nome clXxx'),
            isDense: true,
          ),
        ),
      ),
      IconButton(
        key: ValueKey('tirar-$mode-$role'),
        tooltip: tr('Tirar'),
        icon: const Icon(Icons.close),
        onPressed: () => setState(() => _roles[mode]!.remove(role)?.dispose()),
      ),
    ],
  );

  Widget _rolesOf(String mode, String title) {
    final m = _roles[mode]!;
    final free = [for (final r in kThemeRoles) if (!m.containsKey(r)) r];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleSmall)),
            PopupMenuButton<String>(
              key: ValueKey('juntar-$mode'),
              tooltip: tr('Juntar papel'),
              icon: const Icon(Icons.add),
              itemBuilder: (_) => [for (final r in free) PopupMenuItem(value: r, child: Text(r))],
              onSelected: (r) => setState(() => m[r] = TextEditingController()),
            ),
          ],
        ),
        for (final role in kThemeRoles)
          if (m[role] case final c?) _roleRow(mode, role, c),
      ],
    );
  }

  Widget _blockSection() {
    if (_readOnly) {
      return Text(
        tr('Este tema vem de uma versão mais nova do DartRAD IDE: vê-se, mas não se muda aqui.'),
        key: const ValueKey('bloco-so-leitura'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _radiusField('controlos', tr('Raio dos botões e campos')),
        _radiusField('cartoes', tr('Raio dos cartões')),
        _radiusField('dialogos', tr('Raio dos diálogos')),
        _densityField(),
        const SizedBox(height: 8),
        _titleFontField(),
        const SizedBox(height: 8),
        Text(tr('Barras'), style: Theme.of(context).textTheme.titleSmall),
        for (final (slot, label) in _barLabels) _barField(slot, label),
        if (_titleFont != null || _bars.values.any((r) => r != null))
          Padding(
            key: const ValueKey('nota-arranque'),
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              tr('Na app, a letra dos títulos e as barras ficam calculadas no arranque: se o código mudar depois a cor principal ou outra parte do tema, chama de novo o aplicarTema().'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 8),
        _rolesOf('claro', tr('Papéis no modo claro')),
        const SizedBox(height: 8),
        _rolesOf('escuro', tr('Papéis no modo escuro')),
      ],
    );
  }

  ThemeData _sampleTheme(ColorScheme scheme, ProjectTheme? b) {
    RoundedRectangleBorder? shape(double? r) =>
        r == null ? null : RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
    final control = shape(b?.controlRadius);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: switch (b?.density) {
        'compacta' => VisualDensity.compact,
        'confortavel' => VisualDensity.comfortable,
        _ => VisualDensity.standard,
      },
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: control)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: control)),
      inputDecorationTheme: switch (b?.controlRadius) {
        final r? => InputDecorationTheme(border: OutlineInputBorder(borderRadius: BorderRadius.circular(r))),
        null => null,
      },
      cardTheme: CardThemeData(shape: shape(b?.cardRadius)),
    );
  }

  Widget _sample(String mode, ColorScheme scheme, ProjectTheme? b) => Expanded(
    key: ValueKey('amostra-$mode'),
    child: Theme(
      data: withThemeExtras(_sampleTheme(scheme, b), b, textFamily: widget.textFamily),
      child: Builder(
        key: ValueKey('dentro-$mode'),
        builder: (c) => Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mode, style: Theme.of(c).textTheme.titleSmall),
                const SizedBox(height: 8),
                AppBar(
                  key: ValueKey('amostra-topo-$mode'),
                  primary: false,
                  automaticallyImplyLeading: false,
                  toolbarHeight: 40,
                  title: Text(tr('Barra de topo')),
                ),
                const SizedBox(height: 8),
                Text(tr('Título'), key: ValueKey('amostra-titulo-$mode'), style: Theme.of(c).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(onPressed: () {}, child: Text(tr('Guardar'))),
                    OutlinedButton(onPressed: () {}, child: Text(tr('Cancelar'))),
                    FilledButton(onPressed: null, child: Text(tr('Desativado'))),
                    Chip(label: Text(tr('Etiqueta'))),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(decoration: InputDecoration(labelText: tr('Nome'), isDense: true)),
                const SizedBox(height: 8),
                TextField(
                  decoration: InputDecoration(labelText: 'Email', errorText: tr('Obrigatório'), isDense: true),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(dense: true, title: Text(tr('Cartão')), subtitle: Text(tr('Texto secundário'))),
                ),
                NavigationBar(
                  height: 56,
                  selectedIndex: 0,
                  destinations: [
                    NavigationDestination(icon: const Icon(Icons.home_outlined), label: tr('Início')),
                    NavigationDestination(icon: const Icon(Icons.settings_outlined), label: tr('Opções')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final block = _readOnly ? null : _block();
    final s = projectSchemes(
      seed: _text('seed'),
      secondary: _text('secondary'),
      tertiary: _text('tertiary'),
      error: _text('error'),
      lightRoles: block?.light ?? const {},
      darkRoles: block?.dark ?? const {},
    );
    final base = projectSchemes();
    final warnings = themeContrastWarnings(s, bars: block?.bars ?? const {});
    return AlertDialog(
      title: Text(tr('Tema do projeto')),
      content: SizedBox(
        width: 1100,
        child: SingleChildScrollView(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 300,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field('seed', tr('Cor principal (semente)'), clHighlight),
                    _field('secondary', tr('Secundária'), base.light.secondary),
                    _field('tertiary', tr('Terciária'), base.light.tertiary),
                    _field('error', tr('Erro'), base.light.error),
                    const SizedBox(height: 8),
                    _blockSection(),
                    const SizedBox(height: 8),
                    if (warnings.isEmpty)
                      Text(tr('Contraste: todos os pares passam (4,5:1).'))
                    else
                      for (final w in warnings)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber, size: 16),
                            const SizedBox(width: 4),
                            Expanded(child: Text(w)),
                          ],
                        ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              _sample(tr('Claro'), s.light, block),
              const SizedBox(width: 12),
              _sample(tr('Escuro'), s.dark, block),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancelar'))),
        FilledButton(
          onPressed: !_allValid
              ? null
              : () => Navigator.pop<ProjectThemeResult>(context, (
                  colors: (
                    seed: _text('seed'),
                    secondary: _text('secondary'),
                    tertiary: _text('tertiary'),
                    error: _text('error'),
                  ),
                  block: _block(),
                )),
          child: const Text('OK'),
        ),
      ],
    );
  }
}
