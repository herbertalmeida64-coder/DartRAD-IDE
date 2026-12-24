// O bloco "tema" versionado do .radproj: o que vai além dos 6 campos do "theme" (que continuam onde
// estavam, e uma versão antiga do IDE lê-os na mesma): papéis por modo sobre a cor semente, raios,
// densidade, a letra dos títulos e as cores das barras (de topo e de navegação). Dart puro: o portão e os guiões leem projetos sem o Flutter.

/// Os papéis do ColorScheme que se podem substituir, por modo.
const kThemeRoles = [
  'primary', 'onPrimary', 'primaryContainer', 'onPrimaryContainer', //
  'secondary', 'onSecondary', 'secondaryContainer', 'onSecondaryContainer', //
  'tertiary', 'onTertiary', 'tertiaryContainer', 'onTertiaryContainer', //
  'error', 'onError', 'errorContainer', 'onErrorContainer', //
  'surface', 'onSurface', 'onSurfaceVariant', //
  'surfaceContainerLowest', 'surfaceContainerLow', 'surfaceContainer', 'surfaceContainerHigh',
  'surfaceContainerHighest', //
  'outline', 'outlineVariant', 'inverseSurface', 'onInverseSurface', 'inversePrimary',
  'primaryFixed', 'primaryFixedDim', 'onPrimaryFixed', 'onPrimaryFixedVariant',
  'secondaryFixed', 'secondaryFixedDim', 'onSecondaryFixed', 'onSecondaryFixedVariant',
  'tertiaryFixed', 'tertiaryFixedDim', 'onTertiaryFixed', 'onTertiaryFixedVariant',
  'surfaceDim', 'surfaceBright', 'shadow', 'scrim',
  'surfaceTint',
];

/// As densidades: a do .radproj e a do VisualDensity do Flutter.
const kThemeDensities = {'compacta': 'compact', 'padrao': 'standard', 'confortavel': 'comfortable'};

/// Os lugares das barras que se pintam com um papel do esquema: "barra.parte" no .radproj.
const kThemeBarSlots = ['topo.fundo', 'topo.texto', 'navegacao.fundo', 'navegacao.indicador'];

final _family = RegExp(r'^[A-Za-z0-9][A-Za-z0-9 _-]{0,63}$');

/// Um nome de família de letra que se pode escrever no código gerado (letras, algarismos, espaço, - e _).
bool isThemeFontFamily(Object? v) => v is String && _family.hasMatch(v) && v.trim() == v;

/// O maior raio que se aceita.
const kThemeMaxRadius = 64.0;

final _color = RegExp(r'^(#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?|cl[A-Za-z0-9]{1,40})$');

/// Uma cor como o .radproj a guarda: '#RRGGBB', '#AARRGGBB' ou um nome clXxx.
bool isThemeColor(Object? v) => v is String && _color.hasMatch(v);

/// O bloco "tema" de um projeto. Imutável: para mudar usa-se o [copyWith].
class ProjectTheme {
  ProjectTheme({
    Map<String, String> light = const {},
    Map<String, String> dark = const {},
    double? controlRadius,
    double? cardRadius,
    double? dialogRadius,
    String? density,
    String? titleFontFamily,
    Map<String, String> bars = const {},
  })  : light = Map.unmodifiable(_roles(light)),
        dark = Map.unmodifiable(_roles(dark)),
        controlRadius = _radius(controlRadius),
        cardRadius = _radius(cardRadius),
        dialogRadius = _radius(dialogRadius),
        density = kThemeDensities.containsKey(density) ? density : null,
        titleFontFamily = isThemeFontFamily(titleFontFamily) ? titleFontFamily : null,
        bars = Map.unmodifiable({
          for (final slot in kThemeBarSlots)
            if (kThemeRoles.contains(bars[slot])) slot: bars[slot]!,
        }),
        _newer = null;

  ProjectTheme._newerThanUs(Object newer)
      : light = const {},
        dark = const {},
        controlRadius = null,
        cardRadius = null,
        dialogRadius = null,
        density = null,
        titleFontFamily = null,
        bars = const {},
        _newer = newer;

  /// A versão mais nova do bloco que este IDE lê e escreve. Um bloco sem a letra dos títulos nem as
  /// barras escreve-se como versão 1 (igual ao de antes, e um IDE antigo continua a editá-lo); com elas,
  /// como versão 2 (um IDE antigo mostra-o sem o mudar e grava-o como veio).
  static const version = 2;

  /// Papel → cor, no modo claro e no escuro.
  final Map<String, String> light, dark;

  /// Os raios dos cantos (null = o do Material): botões e campos, cartões e diálogos.
  final double? controlRadius, cardRadius, dialogRadius;

  /// 'compacta', 'padrao' ou 'confortavel' (null = a de sempre).
  final String? density;

  /// A família da letra dos títulos (null = a do texto). Só uma família registada em assets/fonts
  /// serve; se faltar, os títulos ficam com a letra do texto.
  final String? titleFontFamily;

  /// Lugar da barra ([kThemeBarSlots]) → papel do esquema ([kThemeRoles]); o que falta fica o do Material.
  final Map<String, String> bars;

  /// Se tem a letra dos títulos ou as barras (o que pede a versão 2).
  bool get _hasV2 => titleFontFamily != null || bars.isNotEmpty;

  /// O bloco tal como veio, quando é de uma versão que não se conhece.
  final Object? _newer;

  /// Um bloco de uma versão mais nova: mostra-se, não se edita, e grava-se como veio, sem perder campos.
  bool get readOnly => _newer != null;

  /// Sem nada: o projeto gera o mesmo código que sem o bloco.
  bool get isEmpty =>
      !readOnly &&
      light.isEmpty &&
      dark.isEmpty &&
      controlRadius == null &&
      cardRadius == null &&
      dialogRadius == null &&
      density == null &&
      !_hasV2;

  /// O que está na chave "tema" do .radproj (texto não confiável: o que não se entende fica de fora).
  factory ProjectTheme.fromJson(Object? json) {
    if (json is! Map) return ProjectTheme._newerThanUs(json ?? const <String, Object?>{});
    final v = json['versao'];
    if (v is! int || v > version) return ProjectTheme._newerThanUs(json);
    final radii = json['raios'];
    double? radius(String k) => radii is Map && radii[k] is num ? (radii[k] as num).toDouble() : null;
    Map<String, String> colors(Object? m) => m is Map
        ? {
            for (final e in m.entries)
              if (e.key is String && e.value is String) e.key as String: e.value as String,
          }
        : const {};
    final barsJson = json['barras'];
    final bars = <String, String>{
      for (final slot in kThemeBarSlots)
        if (barsJson is Map)
          if (barsJson[slot.split('.').first] case final Map bar)
            if (bar[slot.split('.').last] case final String role) slot: role,
    };
    return ProjectTheme(
      light: colors(json['claro']),
      dark: colors(json['escuro']),
      controlRadius: radius('controlos'),
      cardRadius: radius('cartoes'),
      dialogRadius: radius('dialogos'),
      density: json['densidade'] is String ? json['densidade'] as String : null,
      titleFontFamily: json['fonteTitulos'] is String ? json['fonteTitulos'] as String : null,
      bars: bars,
    );
  }

  Object toJson() {
    if (_newer case final n?) return n;
    num n(double d) => d == d.roundToDouble() ? d.toInt() : d;
    return <String, Object?>{
      'versao': _hasV2 ? 2 : 1,
      if (light.isNotEmpty) 'claro': light,
      if (dark.isNotEmpty) 'escuro': dark,
      if (controlRadius != null || cardRadius != null || dialogRadius != null)
        'raios': {
          if (controlRadius case final r?) 'controlos': n(r),
          if (cardRadius case final r?) 'cartoes': n(r),
          if (dialogRadius case final r?) 'dialogos': n(r),
        },
      'densidade': ?density,
      'fonteTitulos': ?titleFontFamily,
      if (bars.isNotEmpty)
        'barras': {
          for (final bar in ['topo', 'navegacao'])
            if (bars.keys.any((k) => k.startsWith('$bar.')))
              bar: {
                for (final e in bars.entries)
                  if (e.key.startsWith('$bar.')) e.key.substring(bar.length + 1): e.value,
              },
        },
    };
  }

  /// Uma cópia com o que se der. Para voltar um raio, a densidade ou a letra dos títulos ao herdado
  /// usa-se o construtor.
  /// Um bloco [readOnly] não muda.
  ProjectTheme copyWith({
    Map<String, String>? light,
    Map<String, String>? dark,
    double? controlRadius,
    double? cardRadius,
    double? dialogRadius,
    String? density,
    String? titleFontFamily,
    Map<String, String>? bars,
  }) =>
      readOnly
          ? this
          : ProjectTheme(
              light: light ?? this.light,
              dark: dark ?? this.dark,
              controlRadius: controlRadius ?? this.controlRadius,
              cardRadius: cardRadius ?? this.cardRadius,
              dialogRadius: dialogRadius ?? this.dialogRadius,
              density: density ?? this.density,
              titleFontFamily: titleFontFamily ?? this.titleFontFamily,
              bars: bars ?? this.bars,
            );

  static Map<String, String> _roles(Map<String, String> m) => {
        for (final role in kThemeRoles)
          if (isThemeColor(m[role])) role: m[role]!,
      };

  static double? _radius(double? r) => r == null || !r.isFinite || r < 0 ? null : (r > kThemeMaxRadius ? kThemeMaxRadius : r);
}
