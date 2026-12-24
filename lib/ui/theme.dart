// Tema do IDE: tokens (cores, medidas), tema Material e os pequenos
// componentes partilhados (painel encaixado, separador, botão de ícone…).
//
// Regra: nenhum ficheiro de lib/ui escreve cores "à mão". Tudo vem de
// [IdeColors] (via `IdeColors.of(context)`) e de [IdeDims].
import 'dart:io';

import 'package:flutter/material.dart';

// -----------------------------------------------------------------------------
// Tokens
// -----------------------------------------------------------------------------

/// Cores do IDE. Há dois conjuntos por estilo: [light] e [darkColors] no Clássico,
/// [modernLight] e [modernDark] no Moderno (ver [ideStyle]).
@immutable
class IdeColors extends ThemeExtension<IdeColors> {
  const IdeColors({
    required this.dark,
    required this.chrome,
    required this.header,
    required this.surface,
    required this.surfaceAlt,
    required this.raised,
    required this.workspace,
    required this.border,
    required this.borderStrong,
    required this.line,
    required this.text,
    required this.textMuted,
    required this.textFaint,
    required this.icon,
    required this.accent,
    required this.onAccent,
    required this.selection,
    required this.hover,
    required this.changed,
    required this.success,
    required this.warning,
    required this.error,
    required this.command,
    required this.star,
    required this.readOnlyBg,
    required this.tooltipBg,
    required this.shadow,
  });

  final bool dark;

  /// Fundo da "moldura" do IDE: menus, barra de ferramentas, barra de estado.
  final Color chrome;

  /// Cabeçalhos dos painéis e faixas de separadores.
  final Color header;

  /// Fundo do conteúdo dos painéis (listas, editor).
  final Color surface;

  /// Fundo secundário: coluna dos nomes no inspetor, margem do editor.
  final Color surfaceAlt;

  /// Menus, listas pendentes e diálogos.
  final Color raised;

  /// Fundo da área do designer (à volta do formulário).
  final Color workspace;

  final Color border;

  /// Contorno de caixas de texto e botões (precisa de mais contraste).
  final Color borderStrong;

  /// Linhas finas entre linhas de uma lista.
  final Color line;

  final Color text;
  final Color textMuted;

  /// Texto desativado ou meramente decorativo.
  final Color textFaint;
  final Color icon;

  final Color accent;
  final Color onAccent;

  /// Fundo do item selecionado.
  final Color selection;

  /// Fundo do item debaixo do rato.
  final Color hover;

  /// Propriedades com valor alterado (negrito, como no Delphi).
  final Color changed;

  final Color success;
  final Color warning;
  final Color error;

  /// Linhas de comando no painel de mensagens.
  final Color command;

  /// Estrela do formulário principal.
  final Color star;

  /// Fundo do código gerado (só de leitura).
  final Color readOnlyBg;
  final Color tooltipBg;
  final Color shadow;

  static const light = IdeColors(
    dark: false,
    chrome: Color(0xFFEEF1F5),
    header: Color(0xFFE2E6EC),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF4F6F8),
    raised: Color(0xFFFFFFFF),
    workspace: Color(0xFFC9CFD8),
    border: Color(0xFFC5CBD3),
    borderStrong: Color(0xFF8E98A4),
    line: Color(0xFFE6E9ED),
    text: Color(0xFF1B2530),
    textMuted: Color(0xFF596573),
    textFaint: Color(0xFFA3ACB7),
    icon: Color(0xFF3A4756),
    accent: Color(0xFF0B5CAD),
    onAccent: Color(0xFFFFFFFF),
    selection: Color(0xFFCFE2F7),
    hover: Color(0xFFE4EAF1),
    changed: Color(0xFF0A3F8F),
    success: Color(0xFF1B7F3A),
    warning: Color(0xFF8A5D00),
    error: Color(0xFFC62828),
    command: Color(0xFF0B5CAD),
    star: Color(0xFFB8860B),
    readOnlyBg: Color(0xFFF8F7F1),
    tooltipBg: Color(0xFF2A3340),
    shadow: Color(0x33101820),
  );

  static const darkColors = IdeColors(
    dark: true,
    chrome: Color(0xFF2B2D31),
    header: Color(0xFF34373C),
    surface: Color(0xFF1F2023),
    surfaceAlt: Color(0xFF26282C),
    raised: Color(0xFF2F3237),
    workspace: Color(0xFF17181A),
    border: Color(0xFF43474E),
    borderStrong: Color(0xFF6C737D),
    line: Color(0xFF303338),
    text: Color(0xFFE4E7EB),
    textMuted: Color(0xFFA9B0BA),
    textFaint: Color(0xFF6A717B),
    icon: Color(0xFFC5CBD3),
    accent: Color(0xFF5BA3F0),
    onAccent: Color(0xFF0B1B2D),
    selection: Color(0xFF20446D),
    hover: Color(0xFF3A3E44),
    changed: Color(0xFF8EC2FF),
    success: Color(0xFF5FC47E),
    warning: Color(0xFFE2B044),
    error: Color(0xFFF37C7C),
    command: Color(0xFF7DB8F5),
    star: Color(0xFFE2B044),
    readOnlyBg: Color(0xFF232323),
    tooltipBg: Color(0xFF4A4F57),
    shadow: Color(0x80000000),
  );

  /// Moderno, claro (ESPECIFICACAO.md do Marketing, 05/12/2026). O que a especificação não muda
  /// fica como no Clássico.
  static const modernLight = IdeColors(
    dark: false,
    chrome: Color(0xFFF3F5F8),
    header: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFF7F9FB),
    raised: Color(0xFFFFFFFF),
    workspace: Color(0xFFE9EDF2),
    border: Color(0xFFE1E6EC),
    borderStrong: Color(0xFFC9D1DB),
    line: Color(0xFFEEF1F4),
    text: Color(0xFF1B2530),
    textMuted: Color(0xFF5E6B7A),
    textFaint: Color(0xFF9AA5B2),
    icon: Color(0xFF3A4756),
    accent: Color(0xFF0B5CAD),
    onAccent: Color(0xFFFFFFFF),
    selection: Color(0xFFDCE9F8),
    hover: Color(0xFFEEF2F6),
    changed: Color(0xFF0A3F8F),
    success: Color(0xFF1B7F3A),
    warning: Color(0xFF8A5D00),
    error: Color(0xFFC62828),
    command: Color(0xFF0B5CAD),
    star: Color(0xFFB8860B),
    readOnlyBg: Color(0xFFF8F7F1),
    tooltipBg: Color(0xFF2A3340),
    shadow: Color(0x0F101820),
  );

  /// Moderno, escuro.
  static const modernDark = IdeColors(
    dark: true,
    chrome: Color(0xFF111215),
    header: Color(0xFF1A1C20),
    surface: Color(0xFF1A1C20),
    surfaceAlt: Color(0xFF202328),
    raised: Color(0xFF25282E),
    workspace: Color(0xFF15171A),
    border: Color(0xFF2B2F35),
    borderStrong: Color(0xFF3B4048),
    line: Color(0xFF25282D),
    text: Color(0xFFE4E7EB),
    textMuted: Color(0xFFA2AAB5),
    textFaint: Color(0xFF6A717B),
    icon: Color(0xFFC5CBD3),
    accent: Color(0xFF5BA3F0),
    onAccent: Color(0xFF0B1B2D),
    selection: Color(0xFF20446D),
    hover: Color(0xFF262A30),
    changed: Color(0xFF8EC2FF),
    success: Color(0xFF5FC47E),
    warning: Color(0xFFE2B044),
    error: Color(0xFFF37C7C),
    command: Color(0xFF7DB8F5),
    star: Color(0xFFE2B044),
    readOnlyBg: Color(0xFF232323),
    tooltipBg: Color(0xFF4A4F57),
    shadow: Color(0x59000000),
  );

  /// As cores do estilo [style] ('classic' ou 'modern') e do tema.
  static IdeColors forStyle(String style, {required bool dark}) => style == 'modern'
      ? (dark ? modernDark : modernLight)
      : (dark ? darkColors : light);

  static IdeColors of(BuildContext context) =>
      Theme.of(context).extension<IdeColors>() ?? light;

  @override
  IdeColors copyWith() => this;

  @override
  IdeColors lerp(ThemeExtension<IdeColors>? other, double t) =>
      other is IdeColors && t >= 0.5 ? other : this;
}

/// As cores que só o Moderno tem (o Clássico não as usa).
@immutable
class IdeModernColors extends ThemeExtension<IdeModernColors> {
  const IdeModernColors({required this.accentSoft, required this.gridDot, required this.floatShadow});

  /// Fundo do item ativo e anel de foco.
  final Color accentSoft;

  /// Pontos da grelha do designer.
  final Color gridDot;

  /// Sombra dos elementos que flutuam (barra Desenho/Código/Gerado, menus, Code Insight).
  final List<BoxShadow> floatShadow;

  static const light = IdeModernColors(
    accentSoft: Color(0xFFE4EEFA),
    gridDot: Color(0xFFCDD4DD),
    floatShadow: [
      BoxShadow(color: Color(0x0F101820), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x0F101820), blurRadius: 14, offset: Offset(0, 4)),
    ],
  );

  static const dark = IdeModernColors(
    accentSoft: Color(0xFF1D3550),
    gridDot: Color(0xFF2C3036),
    floatShadow: [
      BoxShadow(color: Color(0x66000000), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x59000000), blurRadius: 18, offset: Offset(0, 6)),
    ],
  );

  static IdeModernColors of(BuildContext context) =>
      Theme.of(context).extension<IdeModernColors>() ?? (IdeColors.of(context).dark ? dark : light);

  @override
  IdeModernColors copyWith() => this;

  @override
  IdeModernColors lerp(ThemeExtension<IdeModernColors>? other, double t) =>
      other is IdeModernColors && t >= 0.5 ? other : this;
}

/// Medidas do IDE: letra, alturas, ícones, raios e espaços. As que mudam com o estilo
/// ([ideStyle]) leem-no; os espaços são os mesmos nos dois.
abstract final class IdeDims {
  static bool get _m => ideStyle.modern;

  // Letra (Segoe UI no Clássico; Segoe UI Variable Text no Moderno, se o Windows a tiver). Três
  // tamanhos chegam para tudo.
  static double get fontSmall => _m ? 12.0 : 11.0;
  static double get font => _m ? 13.0 : 12.0;
  static double get fontLarge => _m ? 14.0 : 13.0;

  static String get uiFont => _m && IdeFonts.variable ? 'Segoe UI Variable Text' : 'Segoe UI';
  static String get monoFont => _m && IdeFonts.cascadia ? 'Cascadia Mono' : 'Consolas';

  /// Tamanho da letra do editor de código.
  static double get monoSize => _m ? 13.5 : 13.0;

  // Alturas
  static double get row => _m ? 34.0 : 24.0;
  static double get treeRow => _m ? 30.0 : 22.0;
  static double get header => _m ? 44.0 : 26.0;
  static double get tabs => _m ? 34.0 : 28.0;
  static double get statusBar => _m ? 26.0 : 24.0;
  static double get toolButton => _m ? 32.0 : 28.0;

  // Ícones
  static double get iconSmall => _m ? 16.0 : 14.0;
  static double get icon => _m ? 18.0 : 16.0;
  static double get iconTool => _m ? 20.0 : 18.0;
  static double get iconLarge => _m ? 22.0 : 20.0;

  // Raios
  static double get radius => _m ? 8.0 : 4.0;
  static double get radiusLarge => _m ? 12.0 : 8.0;

  // Espaços (múltiplos de 4; 2 só para acertos)
  static const gap2 = 2.0;
  static const gap4 = 4.0;
  static const gap8 = 8.0;
  static const gap12 = 12.0;
  static const gap16 = 16.0;
  static const gap24 = 24.0;
}

// -----------------------------------------------------------------------------
// Tema claro/escuro
// -----------------------------------------------------------------------------

/// Tema do IDE. `value` diz se o escuro está em uso agora; `mode` é a escolha
/// ('light', 'dark' ou 'system' = seguir o Windows). A escolha fica nas
/// definições do IDE (settings.json): main.dart chama [init] e liga [onSaved].
/// `--theme` nos argumentos e a variável `DARTRAD_THEME` mandam só nessa
/// sessão (úteis para capturas de ecrã).
class IdeThemeMode extends ValueNotifier<bool> {
  IdeThemeMode() : super(false);

  static const modes = ['light', 'dark', 'system'];

  String _mode = 'light';
  String get mode => _mode;

  /// Chamado quando o utilizador muda o tema (para gravar).
  void Function(String mode)? onSaved;

  static String? _normalize(String? m) => switch (m?.toLowerCase()) {
        'dark' || 'escuro' => 'dark',
        'light' || 'claro' => 'light',
        'system' || 'sistema' || 'windows' => 'system',
        _ => null,
      };

  /// Tema guardado, com a variável DARTRAD_THEME e [override] por cima.
  void init(String saved, {String? override}) {
    _mode = _normalize(override) ??
        _normalize(Platform.environment['DARTRAD_THEME']) ??
        _normalize(saved) ??
        'light';
    refresh();
  }

  bool get _systemDark =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;

  /// Recalcula (ex.: o Windows mudou entre claro e escuro).
  void refresh() => value = _mode == 'dark' || (_mode == 'system' && _systemDark);

  void setMode(String m) {
    final n = _normalize(m) ?? 'light';
    _mode = n;
    refresh();
    notifyListeners();
    onSaved?.call(n);
  }

  /// O botão lua/sol: alterna entre claro e escuro (sai de "seguir o Windows").
  void toggle() => setMode(value ? 'light' : 'dark');
}

final ideDarkMode = IdeThemeMode();

/// Estilo do IDE: 'classic' (a arrumação do Delphi, a de sempre) ou 'modern' (painéis
/// arredondados, componentes e estrutura à esquerda, inspetor à direita). Fica nas definições
/// (settings.json, chave `ideStyle`): main.dart chama [init] e liga [onSaved]. Mudar aplica-se
/// logo: a janela reconstrói-se com a outra arrumação e o projeto aberto fica.
/// `--style` nos argumentos e a variável `DARTRAD_STYLE` mandam só nessa sessão.
class IdeStyle extends ValueNotifier<String> {
  IdeStyle() : super('classic');

  static const styles = ['classic', 'modern'];

  bool get modern => value == 'modern';

  /// Chamado quando o utilizador muda o estilo (para gravar).
  void Function(String style)? onSaved;

  static String? normalize(String? s) => switch (s?.toLowerCase()) {
        'modern' || 'moderno' => 'modern',
        'classic' || 'classico' || 'clássico' => 'classic',
        _ => null,
      };

  /// Estilo guardado, com a variável DARTRAD_STYLE e [override] por cima.
  void init(String saved, {String? override}) {
    value = normalize(override) ?? normalize(Platform.environment['DARTRAD_STYLE']) ?? normalize(saved) ?? 'classic';
  }

  void setStyle(String s) {
    final n = normalize(s) ?? 'classic';
    if (n == value) return;
    value = n;
    onSaved?.call(n);
  }
}

final ideStyle = IdeStyle();

/// As letras do Moderno que o Windows pode não ter (a Segoe UI Variable só vem no Windows 11).
abstract final class IdeFonts {
  static bool? _variable, _cascadia;
  static String get _dir => '${Platform.environment['WINDIR'] ?? r'C:\Windows'}\\Fonts';
  static bool _has(String file) {
    try {
      return Platform.isWindows && File('$_dir\\$file').existsSync();
    } catch (_) {
      return false;
    }
  }

  static bool get variable => _variable ??= _has('SegUIVar.ttf');
  static bool get cascadia => _cascadia ??= _has('CascadiaMono.ttf');
}

final _themes = <String, ThemeData>{};

/// Tema Material do IDE, no estilo em uso. Fica em cache: a janela principal pede-o em cada
/// reconstrução e tem de receber sempre o mesmo objeto.
/// [style]: as cores de outro estilo (o ecrã da escolha mostra-se sempre com as do Moderno).
ThemeData ideTheme({bool dark = false, String? style}) {
  final s = style ?? ideStyle.value;
  return _themes['$s/$dark'] ??= _buildTheme(dark, s);
}

ThemeData _buildTheme(bool dark, String style) {
  final c = IdeColors.forStyle(style, dark: dark);
  final modern = style == 'modern';
  final scheme = ColorScheme.fromSeed(
    seedColor: c.accent,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(
    primary: c.accent,
    onPrimary: c.onAccent,
    secondaryContainer: c.selection,
    onSecondaryContainer: c.text,
    surface: c.surface,
    onSurface: c.text,
    onSurfaceVariant: c.textMuted,
    surfaceContainerLowest: c.surface,
    surfaceContainerLow: c.raised,
    surfaceContainer: c.raised,
    surfaceContainerHigh: c.raised,
    surfaceContainerHighest: c.surfaceAlt,
    surfaceTint: Colors.transparent,
    outline: c.borderStrong,
    outlineVariant: c.border,
    error: c.error,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    visualDensity: VisualDensity.compact,
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    fontFamily: IdeDims.uiFont,
    scaffoldBackgroundColor: c.chrome,
    canvasColor: c.raised,
    dividerColor: c.border,
    // Aplicação de secretária: sem a "onda" dos toques do telemóvel.
    splashFactory: NoSplash.splashFactory,
    hoverColor: c.hover,
    highlightColor: Colors.transparent,
    focusColor: c.accent.withValues(alpha: 0.14),
    extensions: [c, if (modern) dark ? IdeModernColors.dark : IdeModernColors.light],
  );
  final tt = base.textTheme;
  TextStyle size(TextStyle? s, double fs) =>
      (s ?? const TextStyle()).copyWith(fontSize: fs, letterSpacing: 0, color: c.text);
  final menuShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(modern ? 10 : 6),
    side: BorderSide(color: c.border),
  );
  final buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(IdeDims.radius));
  final buttonText = TextStyle(
      fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600);
  const buttonSize = Size(80, 30);
  const buttonPad = EdgeInsets.symmetric(horizontal: 16);

  return base.copyWith(
    textTheme: tt.copyWith(
      bodyLarge: size(tt.bodyLarge, IdeDims.fontLarge),
      bodyMedium: size(tt.bodyMedium, IdeDims.fontLarge),
      bodySmall: size(tt.bodySmall, IdeDims.font),
      titleMedium: size(tt.titleMedium, IdeDims.fontLarge),
      titleSmall: size(tt.titleSmall, IdeDims.fontLarge),
      labelLarge: size(tt.labelLarge, IdeDims.fontLarge),
      labelMedium: size(tt.labelMedium, IdeDims.font),
    ),
    iconTheme: IconThemeData(color: c.icon, size: IdeDims.iconTool),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    tooltipTheme: TooltipThemeData(
      waitDuration: const Duration(milliseconds: 450),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      verticalOffset: 18,
      constraints: const BoxConstraints(minHeight: 24),
      decoration: BoxDecoration(
        color: c.tooltipBg,
        borderRadius: BorderRadius.circular(IdeDims.radius),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 8, offset: const Offset(0, 2))],
      ),
      textStyle: TextStyle(
          fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, height: 1.35, color: Colors.white),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: const WidgetStatePropertyAll(8),
      radius: const Radius.circular(4),
      crossAxisMargin: 2,
      mainAxisMargin: 2,
      thumbColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.dragged)) return c.textMuted;
        if (s.contains(WidgetState.hovered)) return c.borderStrong;
        return c.borderStrong.withValues(alpha: 0.55);
      }),
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.text,
      selectionColor: c.accent.withValues(alpha: dark ? 0.45 : 0.28),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.raised),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shadowColor: WidgetStatePropertyAll(c.shadow),
        elevation: const WidgetStatePropertyAll(8),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 4)),
        shape: WidgetStatePropertyAll(menuShape),
      ),
    ),
    menuBarTheme: MenuBarThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(c.chrome),
        elevation: const WidgetStatePropertyAll(0),
        padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: ButtonStyle(
        textStyle: WidgetStatePropertyAll(
            TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12)),
        minimumSize: const WidgetStatePropertyAll(Size(0, 28)),
        visualDensity: VisualDensity.standard,
        foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textFaint : c.text),
        iconColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? c.textFaint : c.icon),
        overlayColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.pressed)) return c.selection;
          if (s.contains(WidgetState.hovered) || s.contains(WidgetState.focused)) {
            return c.hover;
          }
          return null;
        }),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: c.raised,
      surfaceTintColor: Colors.transparent,
      shadowColor: c.shadow,
      elevation: 8,
      shape: menuShape,
      menuPadding: const EdgeInsets.symmetric(vertical: 4),
      textStyle: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge, color: c.text),
      labelTextStyle: WidgetStatePropertyAll(
          TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge, color: c.text)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: c.raised,
      surfaceTintColor: Colors.transparent,
      shadowColor: c.shadow,
      elevation: 16,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(IdeDims.radiusLarge),
        side: BorderSide(color: c.border),
      ),
      titleTextStyle: TextStyle(
          fontFamily: IdeDims.uiFont, fontSize: 16, fontWeight: FontWeight.w600, color: c.text),
      contentTextStyle: TextStyle(
          fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge, height: 1.4, color: c.text),
      actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      isDense: true,
      // Só "border": o inspetor e o editor de código tiram-no com InputBorder.none.
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(IdeDims.radius)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      labelStyle: TextStyle(fontSize: IdeDims.fontLarge, color: c.textMuted),
      helperStyle: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted),
      hintStyle: TextStyle(fontSize: IdeDims.fontLarge, color: c.textFaint),
      errorStyle: TextStyle(fontSize: IdeDims.fontSmall, color: c.error),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        minimumSize: buttonSize,
        padding: buttonPad,
        shape: buttonShape,
        textStyle: buttonText,
        visualDensity: VisualDensity.standard,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.text,
        side: BorderSide(color: c.borderStrong),
        minimumSize: buttonSize,
        padding: buttonPad,
        shape: buttonShape,
        textStyle: buttonText,
        visualDensity: VisualDensity.standard,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.text,
        minimumSize: buttonSize,
        padding: buttonPad,
        shape: buttonShape,
        textStyle: buttonText,
        visualDensity: VisualDensity.standard,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        shape: buttonShape,
        side: BorderSide(color: c.borderStrong),
        foregroundColor: c.text,
        selectedForegroundColor: c.text,
        selectedBackgroundColor: c.selection,
        textStyle: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.fontLarge),
        visualDensity: VisualDensity.standard,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(3)),
      side: BorderSide(color: c.borderStrong, width: 1.5),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
  );
}

/// Abre um diálogo com o tema atual do IDE (claro ou escuro).
///
/// [owned]: os controladores que quem chama criou para o diálogo (de texto, de foco, de
/// deslocamento). São libertados quando o diálogo sai da árvore, isto é, depois da animação
/// de fecho; libertá-los logo a seguir ao `await` rebentava com os campos ainda no ecrã.
Future<T?> showIdeDialog<T>(BuildContext context, WidgetBuilder builder,
        {List<ChangeNotifier> owned = const []}) =>
    showDialog<T>(
      context: context,
      barrierColor: const Color(0x66101820),
      builder: (_) => Theme(
        data: ideTheme(dark: ideDarkMode.value),
        child: owned.isEmpty ? Builder(builder: builder) : _IdeOwned(owned: owned, child: Builder(builder: builder)),
      ),
    );

/// Liberta [owned] quando sai da árvore.
class _IdeOwned extends StatefulWidget {
  const _IdeOwned({required this.owned, required this.child});
  final List<ChangeNotifier> owned;
  final Widget child;

  @override
  State<_IdeOwned> createState() => _IdeOwnedState();
}

class _IdeOwnedState extends State<_IdeOwned> {
  @override
  void dispose() {
    for (final o in widget.owned) {
      o.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// -----------------------------------------------------------------------------
// Componentes partilhados
// -----------------------------------------------------------------------------

/// Reconstrói o filho quando o rato entra ou sai (para o estado "hover").
class IdeHover extends StatefulWidget {
  const IdeHover({
    super.key,
    required this.builder,
    this.enabled = true,
    this.cursor = MouseCursor.defer,
  });
  final Widget Function(BuildContext context, bool hovered) builder;
  final bool enabled;
  final MouseCursor cursor;

  @override
  State<IdeHover> createState() => _IdeHoverState();
}

class _IdeHoverState extends State<IdeHover> {
  bool _over = false;

  void _set(bool v) {
    if (mounted && _over != v) setState(() => _over = v);
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: widget.cursor,
        onEnter: (_) => _set(true),
        onExit: (_) => _set(false),
        child: widget.builder(context, _over && widget.enabled),
      );
}

/// Painel com título, ao estilo das janelas encaixadas do Delphi.
class IdePanel extends StatelessWidget {
  const IdePanel({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.trailing,
    this.actions = const [],
  });
  final String title;
  final Widget child;
  final IconData? icon;

  /// Informação curta a seguir ao título (contagens, estado).
  final Widget? trailing;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Container(
      decoration: BoxDecoration(color: c.surface, border: Border.all(color: c.border)),
      child: Column(children: [
        Container(
          height: IdeDims.header,
          decoration: BoxDecoration(
            color: c.header,
            border: Border(bottom: BorderSide(color: c.border)),
          ),
          padding: const EdgeInsets.only(left: IdeDims.gap8, right: IdeDims.gap2),
          child: Row(children: [
            if (icon != null) ...[
              Icon(icon, size: IdeDims.iconSmall, color: c.textMuted),
              const SizedBox(width: 6),
            ],
            Text(title,
                style: TextStyle(
                    fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: c.text)),
            if (trailing != null) ...[
              const SizedBox(width: IdeDims.gap12),
              trailing!,
            ],
            const Spacer(),
            ...actions,
          ]),
        ),
        Expanded(child: child),
      ]),
    );
  }
}

/// Botão só com ícone (barras de ferramentas e cabeçalhos de painel).
class SmallIconButton extends StatelessWidget {
  const SmallIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.color,
    double? size,
    this.extent,
    this.selected = false,
  }) : _size = size; // ignore: prefer_initializing_formals
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// Cor própria (executar a verde, parar a vermelho…).
  final Color? color;
  final double? _size;

  /// O tamanho do ícone (por omissão, o das barras de ferramentas do estilo em uso).
  double get size => _size ?? IdeDims.iconTool;

  /// Lado do quadrado do botão; por omissão, o ícone mais 10.
  final double? extent;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final side = extent ?? size + 10;
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: IdeHover(
        enabled: enabled,
        builder: (context, hovered) => InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(IdeDims.radius),
          hoverColor: Colors.transparent,
          child: Container(
            width: side,
            height: side,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.selection : (hovered ? c.hover : null),
              border: Border.all(color: selected ? c.accent : Colors.transparent),
              borderRadius: BorderRadius.circular(IdeDims.radius),
            ),
            child: Icon(icon, size: size, color: enabled ? (color ?? c.icon) : c.textFaint),
          ),
        ),
      ),
    );
  }
}

/// Separador (aba) usado nas unidades, nas vistas, na paleta e no inspetor.
class IdeTab extends StatelessWidget {
  const IdeTab({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.leading,
    this.trailing,
    this.tooltip,
    this.accentBottom = false,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? leading;
  final Widget? trailing;
  final String? tooltip;

  /// A linha de destaque fica em baixo (separadores por baixo do conteúdo).
  final bool accentBottom;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final accent = BorderSide(color: selected ? c.accent : Colors.transparent, width: 2);
    final side = BorderSide(color: selected ? c.border : Colors.transparent);
    Widget w = IdeHover(
      builder: (context, hovered) {
        final fg = selected || hovered ? c.text : c.textMuted;
        return InkWell(
          onTap: onTap,
          hoverColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap12),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.surface : (hovered ? c.hover : null),
              border: Border(
                top: accentBottom ? BorderSide.none : accent,
                bottom: accentBottom ? accent : BorderSide.none,
                left: side,
                right: side,
              ),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (leading != null) ...[leading!, const SizedBox(width: IdeDims.gap4)],
              if (icon != null) ...[
                Icon(icon, size: IdeDims.iconSmall, color: selected ? c.accent : fg),
                const SizedBox(width: 6),
              ],
              // Sem negrito no selecionado: a largura não muda ao trocar de separador.
              Text(label, style: TextStyle(fontSize: IdeDims.font, color: fg)),
              if (trailing != null) ...[const SizedBox(width: 6), trailing!],
            ]),
          ),
        );
      },
    );
    if (tooltip != null) w = Tooltip(message: tooltip, child: w);
    return w;
  }
}

/// Divisória arrastável entre painéis. [axis] é a direção do arrasto.
class IdeSplitter extends StatelessWidget {
  const IdeSplitter({super.key, required this.axis, required this.onDrag});
  final Axis axis;
  final ValueChanged<double> onDrag;

  static const thickness = 5.0;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final h = axis == Axis.horizontal;
    return IdeHover(
      cursor: h ? SystemMouseCursors.resizeColumn : SystemMouseCursors.resizeRow,
      builder: (context, hovered) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: h ? (d) => onDrag(d.delta.dx) : null,
        onVerticalDragUpdate: h ? null : (d) => onDrag(d.delta.dy),
        child: SizedBox(
          width: h ? thickness : null,
          height: h ? null : thickness,
          child: Center(
            child: Container(
              width: h ? 3 : null,
              height: h ? null : 3,
              decoration: BoxDecoration(
                color: hovered ? c.accent.withValues(alpha: 0.55) : null,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Traço vertical entre grupos de botões de uma barra de ferramentas.
class IdeToolSeparator extends StatelessWidget {
  const IdeToolSeparator({super.key, this.height = 18});
  final double height;

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: height,
        color: IdeColors.of(context).border,
        margin: const EdgeInsets.symmetric(horizontal: IdeDims.gap4),
      );
}

/// Fila horizontal que desliza quando não cabe (janela estreita), em vez de
/// transbordar. Sem barra de deslocamento: usa-se Shift+roda do rato.
class IdeOverflowRow extends StatelessWidget {
  const IdeOverflowRow({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(mainAxisSize: MainAxisSize.min, children: children),
        ),
      );
}

/// Texto de ajuda discreto (rodapés, estados vazios).
class IdeHint extends StatelessWidget {
  const IdeHint(this.text, {super.key, this.padding = const EdgeInsets.all(IdeDims.gap12)});
  final String text;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Text(text,
            style: TextStyle(
                fontSize: IdeDims.font, height: 1.35, color: IdeColors.of(context).textMuted)),
      );
}

// -----------------------------------------------------------------------------
// Peças dos diálogos (as mesmas em todos, para ficarem iguais)
// -----------------------------------------------------------------------------

/// Título de secção dentro de um diálogo.
class IdeSectionLabel extends StatelessWidget {
  const IdeSectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: TextStyle(
                fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: IdeColors.of(context).textMuted)),
      );
}

/// Nota de ajuda por baixo dos campos de um diálogo. Com [warning], o ícone
/// vem na cor de aviso (o texto fica igual: lê-se como uma nota, não como um erro).
class IdeNote extends StatelessWidget {
  const IdeNote(this.text, {super.key, this.icon = Icons.info_outline, this.warning = false});
  final String text;
  final IconData icon;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Icon(icon, size: IdeDims.iconSmall, color: warning ? c.warning : c.textMuted),
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Text(text, style: TextStyle(fontSize: IdeDims.font, height: 1.35, color: c.textMuted)),
      ),
    ]);
  }
}

/// Mensagem de validação de um diálogo: ícone e texto, a vermelho (erro) ou na
/// cor de aviso. O ícone conta: a cor sozinha não chega para quem é daltónico.
class IdeErrorText extends StatelessWidget {
  const IdeErrorText(this.text,
      {super.key, this.warning = false, this.padding = const EdgeInsets.only(top: IdeDims.gap12)});
  final String text;
  final bool warning;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final color = warning ? c.warning : c.error;
    return Padding(
      padding: padding,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(warning ? Icons.warning_amber_outlined : Icons.error_outline, size: IdeDims.icon, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              style: TextStyle(fontSize: IdeDims.font, height: 1.35, fontWeight: FontWeight.w600, color: color)),
        ),
      ]),
    );
  }
}

/// Caixa de texto de um caminho, com o botão de escolher (pasta ou ficheiro)
/// dentro da caixa, para ficar da altura dos outros campos.
class IdePathField extends StatelessWidget {
  const IdePathField({
    super.key,
    required this.controller,
    required this.label,
    required this.browseTooltip,
    required this.onBrowse,
    this.errorText,
    this.onChanged,
    this.onSubmitted,
  });
  final TextEditingController controller;
  final String label;
  final String browseTooltip;
  final VoidCallback onBrowse;
  final String? errorText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          errorMaxLines: 2,
          suffixIconConstraints: const BoxConstraints(minWidth: 34, maxHeight: 28),
          suffixIcon: IconButton(
            icon: Icon(Icons.folder_open_outlined, size: IdeDims.iconTool),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            tooltip: browseTooltip,
            onPressed: onBrowse,
          ),
        ),
        onChanged: onChanged,
        onSubmitted: onSubmitted,
      );
}

/// Caixa com texto em letra de código, só de leitura e selecionável (o código
/// gerado, o resumo de um formulário, a resposta de um assistente).
class IdeCodeBox extends StatelessWidget {
  const IdeCodeBox({
    super.key,
    this.text,
    this.span,
    this.reverse = false,
    this.padding = const EdgeInsets.all(IdeDims.gap8),
  }) : assert(text != null || span != null);
  final String? text;

  /// Texto já com cores (realce de sintaxe).
  final TextSpan? span;

  /// Mostra o fim (para texto que vai chegando).
  final bool reverse;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final style = TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, height: 1.35, color: c.text);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.readOnlyBg,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(IdeDims.radius),
      ),
      child: IdeAlwaysScrollbar(
        child: SingleChildScrollView(
          reverse: reverse,
          primary: false,
          padding: padding,
          child: SizedBox(
            width: double.infinity,
            child: span != null ? SelectableText.rich(span!, style: style) : SelectableText(text!, style: style),
          ),
        ),
      ),
    );
  }
}

/// Estado vazio de um painel: ícone, uma frase e, se fizer sentido, o que fazer.
class IdeEmptyState extends StatelessWidget {
  const IdeEmptyState({super.key, required this.icon, required this.title, this.text});
  final IconData icon;
  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Padding(
      padding: const EdgeInsets.all(IdeDims.gap16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 28, color: c.textFaint),
        const SizedBox(height: IdeDims.gap8),
        Text(title,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: c.textMuted)),
        if (text != null) ...[
          const SizedBox(height: IdeDims.gap4),
          Text(text!,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: IdeDims.font, height: 1.35, color: c.textMuted)),
        ],
      ]),
    );
  }
}

/// Mostra sempre a barra de deslocamento das listas do filho (quando há por
/// onde deslocar), para se perceber que há mais linhas.
class IdeAlwaysScrollbar extends StatelessWidget {
  const IdeAlwaysScrollbar({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ScrollbarTheme(
        data: ScrollbarTheme.of(context)
            .copyWith(thumbVisibility: const WidgetStatePropertyAll(true)),
        child: child,
      );
}
