// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
//  DartRAD Runtime 0.2
//  Componentes ao estilo VCL/Delphi construídos sobre widgets Flutter.
//
//  O DartRAD IDE copia este ficheiro para lib/rad/dartrad.dart em cada
//  projeto (é refeito sempre que o projeto é gravado). Só depende do Flutter.
//
//  A ideia: cada componente é um objeto com propriedades, como no Delphi.
//  Mudar uma propriedade em código, por exemplo
//
//      label1.caption = 'Olá';
//
//  redesenha o componente sozinho, sem setState.
// =============================================================================
// O ficheiro tem de compilar também em projetos adotados com Dart < 3.7, onde `_` repetido
// não é curinga: por isso usa-se (_, __, ___).
// ignore_for_file: constant_identifier_names, unnecessary_underscores

import 'dart:async';
import 'dart:convert' show JsonEncoder, base64Encode, jsonDecode, jsonEncode, utf8;
import 'dart:io' as io;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind, PointerScrollEvent, kTouchSlop;
import 'package:flutter/cupertino.dart'
    show CupertinoButton, CupertinoColors, CupertinoSegmentedControl, CupertinoSlidingSegmentedControl, CupertinoSwitch, CupertinoFormSection, CupertinoListSection, CupertinoListTile, CupertinoListTileChevron, CupertinoNavigationBar, CupertinoPageScaffold, CupertinoTheme;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart' show Ticker, TickerCallback;
import 'package:flutter/services.dart';

// -----------------------------------------------------------------------------
// Cores com os nomes do Delphi
// -----------------------------------------------------------------------------

const Color? clDefault = null;
const Color clBtnFace = Color(0xFFF0F0F0);
const Color clWindow = Color(0xFFFFFFFF);
const Color clWindowText = Color(0xFF000000);
const Color clHighlight = Color(0xFF0078D7);
const Color clBlack = Color(0xFF000000);
const Color clMaroon = Color(0xFF800000);
const Color clGreen = Color(0xFF008000);
const Color clOlive = Color(0xFF808000);
const Color clNavy = Color(0xFF000080);
const Color clPurple = Color(0xFF800080);
const Color clTeal = Color(0xFF008080);
const Color clGray = Color(0xFF808080);
const Color clSilver = Color(0xFFC0C0C0);
const Color clRed = Color(0xFFFF0000);
const Color clLime = Color(0xFF00FF00);
const Color clYellow = Color(0xFFFFFF00);
const Color clBlue = Color(0xFF0000FF);
const Color clFuchsia = Color(0xFFFF00FF);
const Color clAqua = Color(0xFF00FFFF);
const Color clWhite = Color(0xFFFFFFFF);
const Color clSkyBlue = Color(0xFFA6CAF0);
const Color clMoneyGreen = Color(0xFFC0DCC0);
const Color clCream = Color(0xFFFFFBF0);

// Cores do TEMA: não são uma cor fixa, seguem o tema da aplicação (a cor
// principal do projeto e o modo claro/escuro). Usa-as em vez de cores fixas
// para os ecrãs ficarem certos no modo escuro.

/// Uma cor do tema (o papel no ColorScheme do Material 3).
class TThemeColor extends Color {
  const TThemeColor(this.role) : alphaOverride = null, super(0x00000000);
  const TThemeColor._withAlpha(this.role, this.alphaOverride) : super(0x00000000);
  final String role;
  final int? alphaOverride;

  // Mantém o papel até ao desenho, mesmo quando se substitui o alfa.
  @override
  TThemeColor withAlpha(int a) => TThemeColor._withAlpha(role, a);

  /// A cor real no esquema [s].
  Color resolve(ColorScheme s) {
    final color = _baseColor(s);
    final alpha = alphaOverride;
    return alpha == null ? color : color.withAlpha(alpha);
  }

  Color _baseColor(ColorScheme s) => switch (role) {
    'primary' => s.primary,
    'onPrimary' => s.onPrimary,
    'primaryContainer' => s.primaryContainer,
    'onPrimaryContainer' => s.onPrimaryContainer,
    'secondary' => s.secondary,
    'onSecondary' => s.onSecondary,
    'secondaryContainer' => s.secondaryContainer,
    'onSecondaryContainer' => s.onSecondaryContainer,
    'surface' => s.surface,
    'onSurface' => s.onSurface,
    'onSurfaceVariant' => s.onSurfaceVariant,
    'surfaceContainer' => s.surfaceContainer,
    'surfaceContainerHigh' => s.surfaceContainerHigh,
    'surfaceContainerHighest' => s.surfaceContainerHighest,
    'surfaceContainerLow' => s.surfaceContainerLow,
    'surfaceContainerLowest' => s.surfaceContainerLowest,
    'outline' => s.outline,
    'outlineVariant' => s.outlineVariant,
    'tertiary' => s.tertiary,
    'onTertiary' => s.onTertiary,
    'tertiaryContainer' => s.tertiaryContainer,
    'onTertiaryContainer' => s.onTertiaryContainer,
    'errorContainer' => s.errorContainer,
    'onErrorContainer' => s.onErrorContainer,
    'primaryFixed' => s.primaryFixed,
    'primaryFixedDim' => s.primaryFixedDim,
    'onPrimaryFixed' => s.onPrimaryFixed,
    'onPrimaryFixedVariant' => s.onPrimaryFixedVariant,
    'secondaryFixed' => s.secondaryFixed,
    'secondaryFixedDim' => s.secondaryFixedDim,
    'onSecondaryFixed' => s.onSecondaryFixed,
    'onSecondaryFixedVariant' => s.onSecondaryFixedVariant,
    'tertiaryFixed' => s.tertiaryFixed,
    'tertiaryFixedDim' => s.tertiaryFixedDim,
    'onTertiaryFixed' => s.onTertiaryFixed,
    'onTertiaryFixedVariant' => s.onTertiaryFixedVariant,
    'onError' => s.onError,
    'surfaceDim' => s.surfaceDim,
    'surfaceBright' => s.surfaceBright,
    'shadow' => s.shadow,
    'scrim' => s.scrim,
    'inverseSurface' => s.inverseSurface,
    'onInverseSurface' => s.onInverseSurface,
    'inversePrimary' => s.inversePrimary,
    'surfaceTint' => s.surfaceTint,
    _ => s.error,
  };

  @override
  bool operator ==(Object other) =>
      other is TThemeColor && other.role == role && other.alphaOverride == alphaOverride;

  @override
  int get hashCode => Object.hash(role, alphaOverride);
}

const Color clPrimary = TThemeColor('primary');
const Color clOnPrimary = TThemeColor('onPrimary');
const Color clPrimaryContainer = TThemeColor('primaryContainer');
const Color clOnPrimaryContainer = TThemeColor('onPrimaryContainer');
const Color clSecondary = TThemeColor('secondary');
const Color clOnSecondary = TThemeColor('onSecondary');
const Color clSecondaryContainer = TThemeColor('secondaryContainer');
const Color clOnSecondaryContainer = TThemeColor('onSecondaryContainer');
const Color clSurface = TThemeColor('surface');
const Color clOnSurface = TThemeColor('onSurface');
const Color clOnSurfaceVariant = TThemeColor('onSurfaceVariant');
const Color clSurfaceContainer = TThemeColor('surfaceContainer');
const Color clSurfaceContainerHigh = TThemeColor('surfaceContainerHigh');
const Color clSurfaceContainerHighest = TThemeColor('surfaceContainerHighest');
const Color clSurfaceContainerLow = TThemeColor('surfaceContainerLow');
const Color clSurfaceContainerLowest = TThemeColor('surfaceContainerLowest');
const Color clOutline = TThemeColor('outline');
const Color clOutlineVariant = TThemeColor('outlineVariant');
const Color clError = TThemeColor('error');
const Color clTertiary = TThemeColor('tertiary');
const Color clOnTertiary = TThemeColor('onTertiary');
const Color clTertiaryContainer = TThemeColor('tertiaryContainer');
const Color clOnTertiaryContainer = TThemeColor('onTertiaryContainer');
const Color clErrorContainer = TThemeColor('errorContainer');
const Color clOnErrorContainer = TThemeColor('onErrorContainer');
const Color clPrimaryFixed = TThemeColor('primaryFixed');
const Color clPrimaryFixedDim = TThemeColor('primaryFixedDim');
const Color clOnPrimaryFixed = TThemeColor('onPrimaryFixed');
const Color clOnPrimaryFixedVariant = TThemeColor('onPrimaryFixedVariant');
const Color clSecondaryFixed = TThemeColor('secondaryFixed');
const Color clSecondaryFixedDim = TThemeColor('secondaryFixedDim');
const Color clOnSecondaryFixed = TThemeColor('onSecondaryFixed');
const Color clOnSecondaryFixedVariant = TThemeColor('onSecondaryFixedVariant');
const Color clTertiaryFixed = TThemeColor('tertiaryFixed');
const Color clTertiaryFixedDim = TThemeColor('tertiaryFixedDim');
const Color clOnTertiaryFixed = TThemeColor('onTertiaryFixed');
const Color clOnTertiaryFixedVariant = TThemeColor('onTertiaryFixedVariant');
const Color clOnError = TThemeColor('onError');
const Color clSurfaceDim = TThemeColor('surfaceDim');
const Color clSurfaceBright = TThemeColor('surfaceBright');
const Color clShadow = TThemeColor('shadow');
const Color clScrim = TThemeColor('scrim');
const Color clInverseSurface = TThemeColor('inverseSurface');
const Color clOnInverseSurface = TThemeColor('onInverseSurface');
const Color clInversePrimary = TThemeColor('inversePrimary');
const Color clSurfaceTint = TThemeColor('surfaceTint');

/// O esquema de cores do tema que se está a desenhar (atualizado em cada
/// componente que se desenha; antes do primeiro, o do tema claro).
ColorScheme? _radScheme;

/// A família de letra do tema que se está a desenhar (para os textos dos
/// componentes a usarem também em menus e listas, onde o Flutter não a herda).
String? _radFontFamily;

/// Uma cor pronta a pintar: as cores do tema passam a cor real do tema atual.
Color? radResolveColor(Color? c) {
  if (c is! TThemeColor) return c;
  return c.resolve(_radScheme ?? radTheme().colorScheme);
}

/// Todas as cores com nome (usado pelo designer).
const Map<String, Color?> radNamedColors = {
  'clDefault': clDefault,
  'clBtnFace': clBtnFace,
  'clWindow': clWindow,
  'clWindowText': clWindowText,
  'clHighlight': clHighlight,
  'clBlack': clBlack,
  'clMaroon': clMaroon,
  'clGreen': clGreen,
  'clOlive': clOlive,
  'clNavy': clNavy,
  'clPurple': clPurple,
  'clTeal': clTeal,
  'clGray': clGray,
  'clSilver': clSilver,
  'clRed': clRed,
  'clLime': clLime,
  'clYellow': clYellow,
  'clBlue': clBlue,
  'clFuchsia': clFuchsia,
  'clAqua': clAqua,
  'clWhite': clWhite,
  'clSkyBlue': clSkyBlue,
  'clMoneyGreen': clMoneyGreen,
  'clCream': clCream,
  'clPrimary': clPrimary,
  'clOnPrimary': clOnPrimary,
  'clPrimaryContainer': clPrimaryContainer,
  'clOnPrimaryContainer': clOnPrimaryContainer,
  'clSecondary': clSecondary,
  'clOnSecondary': clOnSecondary,
  'clSecondaryContainer': clSecondaryContainer,
  'clOnSecondaryContainer': clOnSecondaryContainer,
  'clSurface': clSurface,
  'clOnSurface': clOnSurface,
  'clOnSurfaceVariant': clOnSurfaceVariant,
  'clSurfaceContainer': clSurfaceContainer,
  'clSurfaceContainerHigh': clSurfaceContainerHigh,
  'clSurfaceContainerHighest': clSurfaceContainerHighest,
  'clSurfaceContainerLow': clSurfaceContainerLow,
  'clSurfaceContainerLowest': clSurfaceContainerLowest,
  'clOutline': clOutline,
  'clOutlineVariant': clOutlineVariant,
  'clError': clError,
  'clTertiary': clTertiary,
  'clOnTertiary': clOnTertiary,
  'clTertiaryContainer': clTertiaryContainer,
  'clOnTertiaryContainer': clOnTertiaryContainer,
  'clErrorContainer': clErrorContainer,
  'clOnErrorContainer': clOnErrorContainer,
  'clPrimaryFixed': clPrimaryFixed,
  'clPrimaryFixedDim': clPrimaryFixedDim,
  'clOnPrimaryFixed': clOnPrimaryFixed,
  'clOnPrimaryFixedVariant': clOnPrimaryFixedVariant,
  'clSecondaryFixed': clSecondaryFixed,
  'clSecondaryFixedDim': clSecondaryFixedDim,
  'clOnSecondaryFixed': clOnSecondaryFixed,
  'clOnSecondaryFixedVariant': clOnSecondaryFixedVariant,
  'clTertiaryFixed': clTertiaryFixed,
  'clTertiaryFixedDim': clTertiaryFixedDim,
  'clOnTertiaryFixed': clOnTertiaryFixed,
  'clOnTertiaryFixedVariant': clOnTertiaryFixedVariant,
  'clOnError': clOnError,
  'clSurfaceDim': clSurfaceDim,
  'clSurfaceBright': clSurfaceBright,
  'clShadow': clShadow,
  'clScrim': clScrim,
  'clInverseSurface': clInverseSurface,
  'clOnInverseSurface': clOnInverseSurface,
  'clInversePrimary': clInversePrimary,
  'clSurfaceTint': clSurfaceTint,
};

// -----------------------------------------------------------------------------
// Tipos enumerados
// -----------------------------------------------------------------------------

enum TAlign { alNone, alTop, alBottom, alLeft, alRight, alClient }

enum TAnchorKind { akLeft, akTop, akRight, akBottom }

enum TAlignment { taLeftJustify, taCenter, taRightJustify }

enum TTextLayout { tlTop, tlCenter, tlBottom }

enum TBevelCut { bvNone, bvLowered, bvRaised }

/// bsFab, bsFabSmall e bsFabLarge: o botão flutuante do Material 3 (FloatingActionButton, com o
/// tamanho, a cor primaryContainer e os cantos dele; bsFab com texto é o .extended).
/// bsCupertino e bsCupertinoFilled: o botão do iOS (CupertinoButton e o .filled), com as medidas, a
/// letra e o esbater ao tocar dele; o Color, se houver, é o fundo do bsCupertino.
enum TButtonStyle {
  bsElevated,
  bsFilled,
  bsOutlined,
  bsText,
  bsFab,
  bsFabSmall,
  bsFabLarge,
  bsCupertino,
  bsCupertinoFilled,
}

/// Como se desenha um TNavigationBar: nbBar, a barra de baixo (o NavigationBar do Material 3); nbRail,
/// a faixa do lado (o NavigationRail); nbDrawer, a lista da gaveta (o NavigationDrawer).
enum TNavBarStyle { nbBar, nbRail, nbDrawer }

enum TRailLabelType { rlNone, rlSelected, rlAll }

enum TRailGroupAlignment { gaTop, gaCenter, gaBottom }

/// Lado da gaveta segundo o sentido de leitura da página.
enum TDrawerSide { dsStart, dsEnd }

/// O FloatingActionButton do Flutter para os estilos flutuantes: com [label] (só bsFab), o
/// .extended. Sem heroTag: dois no mesmo ecrã não chocam na transição de página. O [hint] é a
/// dica (e o nome para os leitores de ecrã de um botão só com ícone).
Widget _radFab(
  TButtonStyle style,
  VoidCallback? onPressed,
  IconData? icon,
  String label,
  Color? bg,
  Color? fg, {
  String hint = '',
  String badge = '',
  double? elevation,
}) {
  final ic = icon == null ? null : _withIconBadge(Icon(icon), badge);
  final tip = hint.isEmpty ? null : hint;
  return switch (style) {
    TButtonStyle.bsFabSmall => FloatingActionButton.small(
      heroTag: null,
      elevation: elevation,
      tooltip: tip,
      onPressed: onPressed,
      backgroundColor: bg,
      foregroundColor: fg,
      child: ic,
    ),
    TButtonStyle.bsFabLarge => FloatingActionButton.large(
      heroTag: null,
      elevation: elevation,
      tooltip: tip,
      onPressed: onPressed,
      backgroundColor: bg,
      foregroundColor: fg,
      child: ic,
    ),
    _ when label.isNotEmpty => FloatingActionButton.extended(
      heroTag: null,
      elevation: elevation,
      tooltip: tip,
      onPressed: onPressed,
      backgroundColor: bg,
      foregroundColor: fg,
      icon: ic,
      label: Text(label),
    ),
    _ => FloatingActionButton(
      heroTag: null,
      elevation: elevation,
      tooltip: tip,
      onPressed: onPressed,
      backgroundColor: bg,
      foregroundColor: fg,
      child: ic,
    ),
  };
}

bool _radIsFab(TButtonStyle s) =>
    s == TButtonStyle.bsFab || s == TButtonStyle.bsFabSmall || s == TButtonStyle.bsFabLarge;

double _fabExtent(TButtonStyle style) =>
    style == TButtonStyle.bsFabSmall ? 40 : (style == TButtonStyle.bsFabLarge ? 96 : 56);

/// Teclado do TEdit no telemóvel.
enum TKeyboardType { ktText, ktNumber, ktDecimal, ktEmail, ktUrl, ktPhone }

/// Barra de progresso: com valor (pbNormal) ou sem valor, a correr ("a trabalhar…").
enum TProgressStyle { pbNormal, pbMarquee }

/// Onde fica o ícone de um TButton em relação ao texto.
enum TIconPosition { ipLeft, ipRight, ipTop }

const Set<TAnchorKind> akDefault = {TAnchorKind.akLeft, TAnchorKind.akTop};

/// Assinatura de todos os eventos: procedure X(Sender: TObject).
typedef TNotifyEvent = void Function(TComponent sender);

// -----------------------------------------------------------------------------
// Estilo visual: Material (Flutter) ou Windows clássico (relevos 3D)
// -----------------------------------------------------------------------------

enum TRadStyle { rsMaterial, rsClassic }

/// Estilo de toda a aplicação (definido em Application.run).
TRadStyle radStyle = TRadStyle.rsMaterial;
bool get radClassic => radStyle == TRadStyle.rsClassic;

const Color clClassicFace = Color(0xFFD4D0C8);
const Color clClassicHighlight = Color(0xFF0A246A);
const Color _cl3DLight = Color(0xFFFFFFFF);
const Color _cl3DShadow = Color(0xFF808080);
const Color _cl3DDkShadow = Color(0xFF404040);

/// Fundo por omissão dos formulários (Color = clDefault): no tema clássico o cinzento do
/// Windows; num tema Material, a cor de fundo do tema (a do Scaffold do Flutter), como os
/// estilos da VCL fazem ao clBtnFace.
Color radFace() {
  if (radClassic) return clClassicFace;
  return radFormBackground(radTheme(brightness: _radScheme?.brightness ?? Brightness.light));
}

/// O fundo de um formulário com a cor por omissão no tema [theme]: o cinzento clássico no tema
/// clássico, senão o scaffoldBackgroundColor do tema (no Material 3, o surface).
Color radFormBackground(ThemeData theme) => radClassic ? clClassicFace : theme.scaffoldBackgroundColor;

void _bevelFrame(Canvas c, Rect r, Color tl, Color br) {
  final p = Paint()
    ..strokeWidth = 1
    ..style = PaintingStyle.stroke;
  p.color = tl;
  c.drawLine(Offset(r.left + .5, r.bottom - 1), Offset(r.left + .5, r.top + .5), p);
  c.drawLine(Offset(r.left + .5, r.top + .5), Offset(r.right - 1, r.top + .5), p);
  p.color = br;
  c.drawLine(Offset(r.left, r.bottom - .5), Offset(r.right - .5, r.bottom - .5), p);
  c.drawLine(Offset(r.right - .5, r.bottom - .5), Offset(r.right - .5, r.top), p);
}

class _BevelPainter extends CustomPainter {
  const _BevelPainter({this.sunken = false, this.thin = false});
  final bool sunken, thin;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    if (thin) {
      sunken ? _bevelFrame(canvas, r, _cl3DShadow, _cl3DLight) : _bevelFrame(canvas, r, _cl3DLight, _cl3DShadow);
      return;
    }
    if (sunken) {
      _bevelFrame(canvas, r, _cl3DShadow, _cl3DLight);
      _bevelFrame(canvas, r.deflate(1), _cl3DDkShadow, clClassicFace);
    } else {
      _bevelFrame(canvas, r, _cl3DLight, _cl3DDkShadow);
      _bevelFrame(canvas, r.deflate(1), const Color(0xFFEDEBE6), _cl3DShadow);
    }
  }

  @override
  bool shouldRepaint(_BevelPainter old) => old.sunken != sunken || old.thin != thin;
}

/// Moldura 3D do Windows clássico.
Widget radBevel({required Widget child, bool sunken = false, bool thin = false, Color? color}) => CustomPaint(
  foregroundPainter: _BevelPainter(sunken: sunken, thin: thin),
  child: Container(color: color, padding: EdgeInsets.all(thin ? 1 : 2), child: child),
);

Widget _checkMark(bool checked, bool enabled) => radClassic
    ? SizedBox(
        width: 13,
        height: 13,
        child: radBevel(
          sunken: true,
          color: enabled ? clWindow : clClassicFace,
          child: checked ? const FittedBox(child: Icon(Icons.check, color: clBlack)) : const SizedBox.expand(),
        ),
      )
    : Builder(
        builder: (context) => Icon(
          checked ? Icons.check_box : Icons.check_box_outline_blank,
          size: 20,
          color: Theme.of(context).colorScheme.primary,
        ),
      );

Widget _radioMark(bool checked) => radClassic
    ? Container(
        width: 13,
        height: 13,
        decoration: BoxDecoration(
          color: clWindow,
          shape: BoxShape.circle,
          border: Border.all(color: _cl3DShadow),
        ),
        alignment: Alignment.center,
        child: checked
            ? Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(color: clBlack, shape: BoxShape.circle),
              )
            : null,
      )
    : Builder(
        builder: (context) => Icon(
          checked ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          size: 20,
          color: Theme.of(context).colorScheme.primary,
        ),
      );

// -----------------------------------------------------------------------------
// TStrings — lista de textos (Items, Lines)
// -----------------------------------------------------------------------------

class TStrings {
  TStrings([this._onChange]);

  final List<String> _items = [];
  final VoidCallback? _onChange;
  int _lock = 0;

  int get count => _items.length;
  bool get isEmpty => _items.isEmpty;
  String operator [](int i) => _items[i];
  void operator []=(int i, String v) {
    _items[i] = v;
    _changed();
  }

  List<String> get items => List.unmodifiable(_items);

  String get text => _items.join('\n');
  set text(String v) {
    _items
      ..clear()
      ..addAll(v.isEmpty ? const [] : v.split('\n'));
    _changed();
  }

  int add(String s) {
    _items.add(s);
    _changed();
    return _items.length - 1;
  }

  void insert(int index, String s) {
    _items.insert(index, s);
    _changed();
  }

  void delete(int index) {
    _items.removeAt(index);
    _changed();
  }

  void clear() {
    if (_items.isEmpty) return;
    _items.clear();
    _changed();
  }

  int indexOf(String s) => _items.indexOf(s);

  void assign(Iterable<String> source) {
    _items
      ..clear()
      ..addAll(source);
    _changed();
  }

  void beginUpdate() => _lock++;
  void endUpdate() {
    if (_lock > 0) _lock--;
    _changed();
  }

  void _setSilently(List<String> l) {
    _items
      ..clear()
      ..addAll(l);
  }

  void _changed() {
    if (_lock == 0) _onChange?.call();
  }

  @override
  String toString() => text;
}

// -----------------------------------------------------------------------------
// TComponent / TControl
// -----------------------------------------------------------------------------

abstract class TComponent extends ChangeNotifier {
  final Map<String, Object?> _p = {};
  TComponent? _owner;

  /// Contentor onde o componente está (formulário, painel…).
  TComponent? get parent => _owner;

  /// Nome da classe, como no Delphi (TButton, TLabel…).
  String get className;

  String get name => _p['name'] as String? ?? '';
  set name(String v) => _set('name', v);

  /// Valor livre para o programador (como o Tag do Delphi).
  Object? tag;

  /// Chave de tradução do Caption (ex.: 'homeTitle'). Com ela e com
  /// [Application.translate] definido, o Caption mostrado é o texto traduzido
  /// para a língua atual; o Caption escrito no inspetor fica como reserva.
  String get captionKey => _get('captionKey', '');
  set captionKey(String v) => _set('captionKey', v);

  /// Atribuir o Caption em código ganha à tradução (como no Delphi): a
  /// CaptionKey é limpa e o texto fica tal como o puseste.
  void _setCaption(String v) {
    _p.remove('captionKey');
    _set('caption', v);
  }

  /// O texto do Caption (ou de [prop]) na língua atual: a CaptionKey com o [Application.translate]
  /// primeiro (como antes); depois a versão dessa língua posta com [translate]; senão [raw].
  String _tr(String raw, [String prop = 'caption']) {
    final k = captionKey;
    if (k.isNotEmpty) {
      final t = Application.translate?.call(k);
      if (t != null) return t;
    }
    return _tx(prop, raw);
  }

  /// As versões por língua dos textos (propriedade → língua → texto), do .rform ("Caption@en").
  final Map<String, Map<String, String>> _langs = {};

  /// A versão do texto [prop] (caption, hint, textHint…) na língua [lang] (o código: 'en', 'pt'):
  /// mostra-se quando o [Application.locale] for dessa língua. O codegen põe uma por "Caption@en"
  /// do inspetor. Mudar o texto em código ganha às versões (como à CaptionKey).
  void translate(String prop, String lang, String text) {
    (_langs[prop] ??= {})[lang.toLowerCase()] = text;
  }

  /// [raw] na língua do [Application.locale], se houver versão dela; sem língua escolhida, o do desenho.
  String _tx(String prop, String raw) {
    if (_langs.isEmpty) return raw;
    final code = Application.locale?.languageCode.toLowerCase();
    if (code == null) return raw;
    return _langs[prop]?[code] ?? raw;
  }

  T _get<T>(String k, T def) {
    final v = _p[k];
    return v is T ? v : def;
  }

  double _num(String k, double def) => (_p[k] as num?)?.toDouble() ?? def;
  int _int(String k, int def) => (_p[k] as num?)?.toInt() ?? def;

  void _set(String k, Object? v) {
    // Pôr o texto em código ganha às versões por língua dele (ver translate).
    if (_langs.isNotEmpty) _langs.remove(k);
    if (_p[k] == v) return;
    _p[k] = v;
    _changed();
  }

  /// Se o componente já foi descartado (dispose): não avisa mais ninguém (um Listenable que o formulário
  /// ouvia pode avisar depois, e o notifyListeners de um descartado é um erro).
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (_disposed) return;
    _trackedChanges?.add(this);
    final held = _heldChanges;
    if (held != null) {
      held.add(this);
      return;
    }
    notifyListeners();
  }

  /// Enquanto não é null, os avisos dos componentes guardam-se aqui em vez de se darem (o primeiro
  /// OnLayout de um TLayoutBox corre a meio do layout, onde não se pode pedir um redesenho).
  static Set<TComponent>? _heldChanges;

  /// Enquanto não é null, os componentes que avisam juntam-se aqui (sem deixarem de avisar): o OnLayout
  /// sabe assim o que o handler mudou.
  static Set<TComponent>? _trackedChanges;

  /// Corre [body] com os avisos guardados; no fim do frame, dá-os (os componentes desenham-se com os
  /// valores novos; os que ainda não estavam desenhados já os apanharam ao construir-se).
  static void _holdChanges(void Function() body) {
    if (_heldChanges != null) return body();
    final held = _heldChanges = <TComponent>{};
    try {
      body();
    } finally {
      _heldChanges = null;
      if (held.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          for (final c in held) {
            try {
              c.notifyListeners();
            } on FlutterError {
              // Um componente descartado entretanto (o formulário fechou): já não há quem avisar.
            }
          }
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    }
  }

  TStrings _strings(String k) => (_p[k] ??= TStrings(_changed)) as TStrings;

  /// Usado pelo designer do DartRAD IDE: muda uma propriedade pelo nome
  /// Dart (left, caption, items…). No teu código usa as propriedades normais.
  void setProperty(String prop, Object? value) {
    final cur = _p[prop];
    if (cur is TStrings) {
      cur.assign((value as List?)?.cast<String>() ?? const []);
      return;
    }
    if (value is List<String>) {
      _strings(prop).assign(value);
      return;
    }
    _set(prop, value);
  }

  // ---- Para as unidades opcionais (dartrad_audio.dart…), que estão noutro
  // ficheiro e não veem os membros privados. No teu código usa as propriedades.

  @protected
  T getProp<T>(String key, T def) => _get(key, def);

  /// O nome do componente ligado pela propriedade [prop] (por ex. 'dataSource'). No designer
  /// as ligações não se fazem, e o IDE deixa só o nome em `<prop>Name`.
  String _designLinkName(String prop, TComponent? linked) => linked?.name ?? _get('${prop}Name', '');
  @protected
  double getNum(String key, double def) => _num(key, def);
  @protected
  int getInt(String key, int def) => _int(key, def);
  @protected
  void putProp(String key, Object? value) => _set(key, value);
  @protected
  TStrings getStrings(String key) => _strings(key);
  @protected
  void changed() => _changed();
  @protected
  String translated(String raw) => _tr(raw);

  /// Onde o componente está na árvore do Flutter: é o registo nome → posição no ecrã da
  /// automação (--dartrad-drive). Numa build de release não se guarda.
  BuildContext? _place;

  /// Onde o controlo foi desenhado da última vez: é por aqui que um menu se ancora a ele
  /// ([TPopupMenu.popupAt], DropDownMenu).
  BuildContext? _anchor;

  /// Chamado quando o formulário aparece.
  void loaded() {}

  /// Chamado quando o formulário fecha.
  void destroying() {}

  /// Chamado quando a língua muda com o formulário aberto, a seguir ao OnLocaleChange dele.
  void localeChanged() {}
}

abstract class TControl extends TComponent {
  double get left => _num('left', 0);
  set left(num v) => _set('left', v.toDouble());
  double get top => _num('top', 0);
  set top(num v) => _set('top', v.toDouble());
  double get width => _num('width', 75);
  set width(num v) => _set('width', v.toDouble());
  double get height => _num('height', 25);
  set height(num v) => _set('height', v.toDouble());

  TAlign get align => _get('align', TAlign.alNone);
  set align(TAlign v) => _set('align', v);

  /// Dentro de uma linha ou coluna (TFlowPanel, TScrollBox), o alinhamento deste controlo no
  /// outro sentido, à parte do AlignItems do contentor (o alignSelf do CSS). asAuto = o do contentor.
  TAlignSelf get alignSelf => _get('alignSelf', TAlignSelf.asAuto);
  set alignSelf(TAlignSelf v) => _set('alignSelf', v);

  /// Numa linha, ou numa coluna com altura, a parte do espaço que sobra que este controlo leva
  /// (o flex do Flexible e do Expanded do Flutter): 1 e 2 dividem o resto em terços. 0 = nenhuma.
  int get flex => _int('flex', 0);
  set flex(int v) => _set('flex', v);

  /// Com [flex]: ffTight enche a parte (o Expanded); ffLoose fica com o tamanho dele, até à parte
  /// (o Flexible, o fit solto).
  TFlexFit get flexFit => _get('flexFit', TFlexFit.ffTight);
  set flexFit(TFlexFit v) => _set('flexFit', v);

  /// Num contentor que flui, a largura como parte da que o contentor dá (o widthFactor do
  /// FractionallySizedBox): 0.5 = metade. 0 = a Width. Num sentido sem limite não conta.
  double get widthFactor => _num('widthFactor', 0);
  set widthFactor(num v) => _set('widthFactor', v.toDouble());

  /// Como [widthFactor], para a altura (o heightFactor do FractionallySizedBox). Numa coluna, a
  /// altura só tem limite com [flex].
  double get heightFactor => _num('heightFactor', 0);
  set heightFactor(num v) => _set('heightFactor', v.toDouble());

  /// Dentro de um TWidgetHost estruturado: o argumento do widget de fora que este controlo
  /// preenche (o ramo: 'title', 'leading'…; acabado em [] é uma lista, 'actions[]'). '' = vai no
  /// child/children do host, como sempre.
  String get slot => _get('slot', '');
  set slot(String v) => _set('slot', v);

  /// Num filho direto de um TLayerPanel, a posição da camada (o Positioned do Flutter): a distância
  /// à esquerda, em cima, à direita e em baixo, e a largura e a altura. -1 = sem valor. Com alguma
  /// diferente de -1 a camada é posicionada ([layerPositioned]); com todas a -1 fica no Alignment do
  /// painel. Fora de um TLayerPanel não contam.
  double get layerLeft => _num('layerLeft', -1);
  set layerLeft(num v) => _set('layerLeft', v.toDouble());
  double get layerTop => _num('layerTop', -1);
  set layerTop(num v) => _set('layerTop', v.toDouble());
  double get layerRight => _num('layerRight', -1);
  set layerRight(num v) => _set('layerRight', v.toDouble());
  double get layerBottom => _num('layerBottom', -1);
  set layerBottom(num v) => _set('layerBottom', v.toDouble());
  double get layerWidth => _num('layerWidth', -1);
  set layerWidth(num v) => _set('layerWidth', v.toDouble());
  double get layerHeight => _num('layerHeight', -1);
  set layerHeight(num v) => _set('layerHeight', v.toDouble());

  /// Numa camada não posicionada, o Align à volta dela; laInherit = sem Align (vale o Alignment do
  /// TLayerPanel). Numa camada posicionada não conta.
  TLayerAlign get layerAlign => _get('layerAlign', TLayerAlign.laInherit);
  set layerAlign(TLayerAlign v) => _set('layerAlign', v);

  /// Se alguma das posições da camada tem valor (o filho é um Positioned dentro do TLayerPanel). Só o -1
  /// exato é "sem valor": os outros negativos valem (uma camada que sai pela aresta, como um selo).
  /// Um tamanho negativo (de um .rform de fora) também não conta.
  bool get layerPositioned =>
      [layerLeft, layerTop, layerRight, layerBottom].any((v) => v != -1) || layerWidth >= 0 || layerHeight >= 0;

  Set<TAnchorKind> get anchors => _get('anchors', akDefault);
  set anchors(Set<TAnchorKind> v) => _set('anchors', v);

  bool get visible => _get('visible', true);
  set visible(bool v) => _set('visible', v);
  bool get enabled => _get('enabled', true);
  set enabled(bool v) => _set('enabled', v);

  /// Só aparece com a janela a partir desta largura, em píxeis (0 = sem limite). Com o
  /// [visibleUntilWidth] de outro painel no mesmo valor, um substitui o outro (largo e estreito).
  double get visibleFromWidth => _num('visibleFromWidth', 0);
  set visibleFromWidth(num v) => _set('visibleFromWidth', v.toDouble());

  /// Só aparece com a janela abaixo desta largura, em píxeis (0 = sem limite).
  double get visibleUntilWidth => _num('visibleUntilWidth', 0);
  set visibleUntilWidth(num v) => _set('visibleUntilWidth', v.toDouble());

  /// Se a largura da janela deixa o controlo aparecer ([visibleFromWidth] e [visibleUntilWidth]).
  /// Só lê a janela (e só se redesenha com ela) quando há um limite.
  bool _fitsWidth(BuildContext context) {
    final from = visibleFromWidth;
    final until = visibleUntilWidth;
    if (from <= 0 && until <= 0) return true;
    // Filho direto de um TLayoutBox: a régua é a largura da caixa (o LayoutBuilder); senão, a janela.
    final box = parent;
    final w = box is TLayoutBox && box._boxWidth != null ? box._boxWidth! : MediaQuery.sizeOf(context).width;
    return (from <= 0 || w >= from) && (until <= 0 || w < until);
  }

  /// Se o controlo ocupa lugar na aplicação a correr, nesta janela ([_shown] e a largura).
  bool _showsIn(BuildContext context) => !_inRail && _visibleHere(context);
  bool _visibleHere(BuildContext context) => _shown && _fitsWidth(context);

  // A ligação muda o lugar de desenho, sem mover o controlo na árvore do formulário.
  TNavigationRail? _railOwner;
  bool get _inRail => _railOwner?._ownsSlot(this) ?? false;

  bool get _useM3Metrics => !radClassic && (_containingForm?.m3Metrics ?? false);

  /// Se o controlo segue as medidas Material 3: a opção do projeto (m3Metrics do formulário), fora do estilo clássico.
  bool get usesM3Metrics => _useM3Metrics;

  /// Sem legenda nem largura explícita, o próprio seletor mede o alvo de toque no tema.
  bool get usesOptionWidth => false;

  TForm? get _containingForm {
    for (TComponent? c = parent; c != null; c = c.parent) {
      if (c is TForm) return c;
    }
    return null;
  }

  Color? get color => radResolveColor(_get<Color?>('color', null));
  set color(Color? v) => _set('color', v);
  String get hint => _tx('hint', _get('hint', ''));
  set hint(String v) => _set('hint', v);

  /// Opacidade: 1 = normal, 0 = invisível (mas ocupa o lugar); 0,7 esmaece.
  double get opacity => _num('opacity', 1);
  set opacity(num v) => _set('opacity', v.toDouble());

  /// Duração, em milissegundos, das mudanças que se animam (o duration dos widgets Animated… do
  /// Flutter): a Opacity (como o AnimatedOpacity) e, nos painéis, a cor, os cantos, o contorno, a
  /// sombra e a margem (como o AnimatedContainer). 0 = mudam de uma vez. No designer não se anima.
  /// Dá-se no desenho: mudar entre 0 e outro valor com a aplicação a correr troca o widget de fora
  /// (Opacity/AnimatedOpacity) e refaz o controlo. O AnimatedOpacity fica sempre (também a 1, para
  /// guardar o valor de partida), e é uma camada de desenho por controlo.
  int get animationDuration => _int('animationDuration', 0);
  set animationDuration(int v) => _set('animationDuration', v);

  /// A curva dessas animações (o curve dos widgets Animated…; acLinear por omissão, como lá).
  TAnimationCurve get animationCurve => _get('animationCurve', TAnimationCurve.acLinear);
  set animationCurve(TAnimationCurve v) => _set('animationCurve', v);

  /// A duração das animações implícitas aqui, ou null se não se anima (sem [animationDuration], ou
  /// no designer, onde uma propriedade mudada aparece já).
  Duration? _animationIn(BuildContext context) =>
      animationDuration <= 0 || RadDesign.maybeOf(context) != null
      ? null
      : Duration(milliseconds: animationDuration);

  /// O que os leitores de ecrã dizem deste componente ('' = o que ele mostra).
  /// Usa em imagens, ícones e cartões que só têm desenho.
  String get semanticLabel => _get('semanticLabel', '');
  set semanticLabel(String v) => _set('semanticLabel', v);

  /// Esconde o componente dos leitores de ecrã (o que é só decoração: fundos, ícones
  /// repetidos, separadores).
  bool get excludeSemantics => _get('excludeSemantics', false);
  set excludeSemantics(bool v) => _set('excludeSemantics', v);

  /// O menu de contexto do controlo (como no Delphi): abre com o clique direito do rato ou
  /// com um toque longo. null = nenhum.
  TPopupMenu? get popupMenu => _get<TPopupMenu?>('popupMenu', null);
  set popupMenu(TPopupMenu? v) => _set('popupMenu', v);

  double get fontSize => _num('fontSize', 14);
  set fontSize(num v) => _set('fontSize', v.toDouble());
  Color? get fontColor => radResolveColor(_get<Color?>('fontColor', null));
  set fontColor(Color? v) => _set('fontColor', v);
  bool get fontBold => _get('fontBold', false);
  set fontBold(bool v) => _set('fontBold', v);

  /// Peso da letra, de 100 a 900 (500 = o médio dos titleMedium, titleSmall e label* do Material
  /// 3; 600 = semi-negrito). 0 (a omissão): manda o [fontBold]. Ganha ao [fontBold].
  int get fontWeight => _int('fontWeight', 0);
  set fontWeight(int v) => _set('fontWeight', v);

  /// O FontWeight do Flutter para [fontWeight], ou null se for 0.
  FontWeight? get _weight => fontWeight <= 0 ? null : FontWeight.values[(fontWeight.clamp(100, 900) ~/ 100) - 1];

  /// Altura de cada linha de texto, em píxeis (por ex. 24 numa letra de 16, como o titleMedium do
  /// Material 3), com o espaço a mais repartido por cima e por baixo, como nos estilos do tema.
  /// 0 (a omissão): a altura natural da letra.
  double get fontLineHeight => _num('fontLineHeight', 0);
  set fontLineHeight(num v) => _set('fontLineHeight', v.toDouble());

  /// Espaço a mais entre as letras, em píxeis (o letterSpacing do Flutter: o bodyLarge do Material 3
  /// tem 0,5). 0 (a omissão): o da letra.
  double get fontLetterSpacing => _num('fontLetterSpacing', 0);
  set fontLetterSpacing(num v) => _set('fontLetterSpacing', v.toDouble());

  /// Letra em itálico.
  bool get fontItalic => _get('fontItalic', false);
  set fontItalic(bool v) => _set('fontItalic', v);

  /// Família da letra ('' = a do tema), por ex. 'Fraunces' nos títulos. Tem de
  /// estar registada no pubspec (as de assets/fonts ficam sozinhas).
  String get fontName => _get('fontName', '');
  set fontName(String v) => _set('fontName', v);

  TNotifyEvent? onClick;

  /// Se o controlo ocupa lugar na aplicação a correr: visível e, numa TImage com
  /// HideWhenEmpty, com imagem para mostrar.
  bool get _shown => visible && !hideInApp;

  /// Um contentor que só se vê no designer e na caixa ou folha que abre (o TDialog e o TBottomSheet, das unidades
  /// opcionais): na aplicação a correr não ocupa lugar no corpo do formulário.
  @protected
  bool get hideInApp => false;

  /// Se o controlo vai para a barra de título do formulário (um TIconButton com InTitleBar):
  /// não entra no layout do corpo, nem no designer.
  bool get _inBar => false;

  /// Simula um clique (como Button1.Click no Delphi).
  void click() => onClick?.call(this);

  /// O toque num botão com DropDownMenu: corre o OnClick e abre o menu por baixo dele.
  void _clickAndDrop(TPopupMenu? menu) {
    click();
    if (menu != null) menu.popupAt(this);
  }

  void setBounds(num aLeft, num aTop, num aWidth, num aHeight) {
    _p['left'] = aLeft.toDouble();
    _p['top'] = aTop.toDouble();
    _p['width'] = aWidth.toDouble();
    _p['height'] = aHeight.toDouble();
    _changed();
  }

  void show() => visible = true;
  void hide() => visible = false;

  TextStyle get textStyle => TextStyle(
    fontSize: fontSize,
    color: fontColor,
    fontWeight: _weight ?? (fontBold ? FontWeight.bold : FontWeight.normal),
    fontStyle: fontItalic ? FontStyle.italic : null,
    fontFamily: fontName.isEmpty ? _radFontFamily : fontName,
    height: fontLineHeight > 0 && fontSize > 0 ? fontLineHeight / fontSize : null,
    leadingDistribution: fontLineHeight > 0 ? TextLeadingDistribution.even : null,
    letterSpacing: fontLetterSpacing != 0 ? fontLetterSpacing : null,
  );

  /// A letra com ParentFont (o TLabel): só as partes escritas, as que diferem da omissão; o resto
  /// vem do DefaultTextStyle à volta (o Text junta-as), como o ParentFont da VCL. A altura da linha
  /// calcula-se com o tamanho que fica (o escrito, ou o herdado).
  /// "Escrita" é diferente da omissão, e não "presente": o espelho do designer recebe todas as
  /// propriedades, também as por omissão, e tem de desenhar o mesmo que a app. Por isso, com
  /// ParentFont, não se força o tamanho 14, nem o peso normal, nem tirar o itálico do pai.
  TextStyle _ownTextStyle(BuildContext context) {
    final own = fontSize != 14;
    final size = own ? fontSize : (DefaultTextStyle.of(context).style.fontSize ?? 14);
    return TextStyle(
      fontSize: own ? fontSize : null,
      color: fontColor,
      fontWeight: _weight ?? (fontBold ? FontWeight.bold : null),
      fontStyle: fontItalic ? FontStyle.italic : null,
      fontFamily: fontName.isEmpty ? null : fontName,
      height: fontLineHeight > 0 && size > 0 ? fontLineHeight / size : null,
      leadingDistribution: fontLineHeight > 0 ? TextLeadingDistribution.even : null,
      letterSpacing: fontLetterSpacing != 0 ? fontLetterSpacing : null,
    );
  }

  bool get isContainer => false;

  /// Se o widget já se desenha desativado sozinho (o CupertinoButton esbate-se): sem o Enabled não
  /// leva a meia opacidade por cima, que o deixava esbatido duas vezes.
  bool get _drawsOwnDisabled => false;

  /// O widget Flutter que desenha o componente.
  @protected
  Widget createWidget(BuildContext context);

  Widget build(BuildContext context) => _buildControl(context);

  // Durante a saída, o AnimatedSwitcher conserva o filho que já deixou de estar visível.
  Widget _buildControl(BuildContext context, {bool switching = false}) => ListenableBuilder(
    listenable: this,
    builder: (context, _) {
      if (radDriveAvailable) _place = context;
      _anchor = context;
      final design = RadDesign.maybeOf(context);
      final theme = Theme.of(context);
      _radScheme = theme.colorScheme; // para as cores do tema (clPrimary…)
      _radFontFamily = theme.textTheme.bodyMedium?.fontFamily;
      Widget w = createWidget(context);
      final anim = this is TAnimatedPanel ? null : _animationIn(context);
      if (anim != null) {
        // (sempre, também a 1: é ele que guarda o valor de onde a próxima mudança parte)
        w = AnimatedOpacity(
          opacity: opacity.clamp(0.0, 1.0),
          duration: anim,
          curve: radCurve(animationCurve),
          child: w,
        );
      } else if (opacity < 1 && this is! TAnimatedPanel) {
        w = Opacity(opacity: opacity.clamp(0.0, 1.0), child: w);
      }
      if (design != null) {
        if (!isContainer) w = IgnorePointer(child: w);
        if (!visible) w = Opacity(opacity: 0.45, child: w);
        return design.wrap(this, w);
      }
      if (!switching && !_visibleHere(context)) return const SizedBox.shrink();
      final menu = popupMenu;
      if (menu != null) {
        w = GestureDetector(
          onSecondaryTapUp: (d) => menu._popupFor(this, context, d.globalPosition),
          onLongPressStart: (d) => menu._popupFor(this, context, d.globalPosition),
          child: w,
        );
      }
      if (!enabled) {
        w = IgnorePointer(child: _drawsOwnDisabled ? w : Opacity(opacity: 0.5, child: w));
      }
      if (hint.isNotEmpty) w = Tooltip(message: hint, child: w);
      if (semanticLabel.isNotEmpty) w = Semantics(container: true, label: semanticLabel, child: w);
      if (excludeSemantics) w = ExcludeSemantics(child: w);
      return w;
    },
  );
}

// -----------------------------------------------------------------------------
// Contentores
// -----------------------------------------------------------------------------

mixin TContainer on TComponent {
  final List<TComponent> components = [];

  List<TControl> get controls => [
    for (final c in components)
      if (c is TControl) c,
  ];

  /// Largura e altura de desenho, usadas para as âncoras.
  double get designWidth;
  double get designHeight;

  T add<T extends TComponent>(T c) {
    final old = c._owner;
    if (old is TContainer) old.remove(c);
    c._owner = this;
    components.add(c);
    _changed();
    _titleBarMayChange(c);
    return c;
  }

  /// Como [add], mas na posição [index] (conta nos contentores que fluem,
  /// onde a ordem é a ordem no ecrã).
  T insert<T extends TComponent>(int index, T c) {
    final old = c._owner;
    if (old is TContainer) old.remove(c);
    c._owner = this;
    components.insert(index.clamp(0, components.length), c);
    _changed();
    _titleBarMayChange(c);
    return c;
  }

  void remove(TComponent c) {
    if (components.remove(c)) {
      if (c is TNavigationRail) c._clearSlots();
      if (c is TControl) c._railOwner?._detachSlot(c);
      c._owner = null;
      _changed();
      _titleBarMayChange(c);
    }
  }

  /// Se [c] (ou algo dentro dele, por ex. uma moldura) é um botão com InTitleBar, a barra de título do
  /// formulário muda: avisa-o (o formulário só ouve os seus filhos diretos).
  void _titleBarMayChange(TComponent c) {
    bool inBar(TComponent x) => x is TTitleBarAction && x.inTitleBar;
    if (!inBar(c) && !(c is TContainer && c.allComponents.any(inBar))) return;
    for (TComponent? o = this; o != null; o = o.parent) {
      if (o is TForm) {
        if (!identical(o, this)) o._changed();
        return;
      }
    }
  }

  void bringToFront(TComponent c) {
    if (components.remove(c)) {
      components.add(c);
      _changed();
    }
  }

  void sendToBack(TComponent c) {
    if (components.remove(c)) {
      components.insert(0, c);
      _changed();
    }
  }

  Iterable<TComponent> get allComponents sync* {
    for (final c in components) {
      yield c;
      if (c is TContainer) yield* c.allComponents;
    }
  }

  TComponent? findComponent(String name) {
    for (final c in allComponents) {
      if (c.name.toLowerCase() == name.toLowerCase()) return c;
    }
    return null;
  }
}

abstract class TWinControl extends TControl with TContainer {
  @override
  bool get isContainer => true;
  @override
  double get designWidth => width;
  @override
  double get designHeight => height;
}

/// Calcula a posição de cada controlo dentro de um contentor, com as regras
/// do Delphi: primeiro Align (alTop, alBottom, alLeft, alRight, alClient),
/// depois Anchors para os restantes.
Map<TControl, Rect> radComputeLayout(List<TControl> ctrls, Size size, Size design) =>
    _computeLayout(ctrls, size, design, null);

// O tamanho intermédio do painel também determina o espaço que sobra para os irmãos.
Map<TControl, Rect> _computeLayout(
  List<TControl> ctrls,
  Size size,
  Size design,
  Size Function(TControl, BoxConstraints)? measure,
) {
  final out = <TControl, Rect>{};
  var cl = 0.0, ct = 0.0, cr = size.width, cb = size.height;
  List<TControl> by(TAlign a) => [
    for (final c in ctrls)
      if (c.align == a) c,
  ];
  double room(double a, double b) => math.max(0.0, b - a);
  double dockHeight(TControl c) {
    final w = room(cl, cr), h = room(ct, cb);
    if (measure == null || (c is! TAnimatedPanel && !(c is TEdit && c._measureInLayout))) {
      return math.min(c.height, h);
    }
    return measure(c, BoxConstraints(minWidth: w, maxWidth: w, maxHeight: h)).height;
  }

  double dockWidth(TControl c) {
    final w = room(cl, cr), h = room(ct, cb);
    if (measure == null || c is! TAnimatedPanel) return math.min(c.width, w);
    return measure(c, BoxConstraints(minHeight: h, maxHeight: h, maxWidth: w)).width;
  }

  for (final c in by(TAlign.alTop)..sort((a, b) => a.top.compareTo(b.top))) {
    final h = dockHeight(c);
    out[c] = Rect.fromLTWH(cl, ct, room(cl, cr), h);
    ct += h;
  }
  for (final c in by(TAlign.alBottom)..sort((a, b) => b.top.compareTo(a.top))) {
    final h = dockHeight(c);
    out[c] = Rect.fromLTWH(cl, cb - h, room(cl, cr), h);
    cb -= h;
  }
  for (final c in by(TAlign.alLeft)..sort((a, b) => a.left.compareTo(b.left))) {
    final w = dockWidth(c);
    out[c] = Rect.fromLTWH(cl, ct, w, room(ct, cb));
    cl += w;
  }
  for (final c in by(TAlign.alRight)..sort((a, b) => b.left.compareTo(a.left))) {
    final w = dockWidth(c);
    out[c] = Rect.fromLTWH(cr - w, ct, w, room(ct, cb));
    cr -= w;
  }
  for (final c in by(TAlign.alClient)) {
    out[c] = Rect.fromLTWH(cl, ct, room(cl, cr), room(ct, cb));
  }

  final dx = size.width - design.width;
  final dy = size.height - design.height;
  for (final c in ctrls) {
    if (c.align != TAlign.alNone) continue;
    final a = c.anchors;
    var l = c.left, t = c.top, w = c.width, h = c.height;
    final aL = a.contains(TAnchorKind.akLeft),
        aR = a.contains(TAnchorKind.akRight),
        aT = a.contains(TAnchorKind.akTop),
        aB = a.contains(TAnchorKind.akBottom);
    if (aL && aR) {
      w += dx;
    } else if (aR) {
      l += dx;
    } else if (!aL) {
      l += dx / 2;
    }
    if (aT && aB) {
      h += dy;
    } else if (aB) {
      t += dy;
    } else if (!aT) {
      t += dy / 2;
    }
    // O TextField conhece a densidade, a decoração do tema e as linhas de ajuda ou erro.
    if (measure != null && c is TEdit && c._measureInLayout) {
      h = measure(c, BoxConstraints.tightFor(width: math.max(0, w))).height;
    }
    out[c] = Rect.fromLTWH(l, t, math.max(0, w), math.max(0, h));
  }
  return out;
}

/// Widget que dispõe os controlos de um contentor (formulário ou painel).
class RadLayout extends StatefulWidget {
  const RadLayout({super.key, required this.container}) : _footer = null;
  const RadLayout._body(this.container, this._footer);
  final TContainer container;
  final TFlowPanel? _footer;

  @override
  State<RadLayout> createState() => _RadLayoutState();
}

/// Redesenha quando o contentor muda (filhos que entram ou saem) ou quando um filho muda (a posição, o
/// tamanho, as camadas). O RadLayout e o RadLayers.
mixin _RadWatchesChildren<W extends StatefulWidget> on State<W> {
  TContainer get watchedContainer;
  List<TControl> _watched = const [];
  TContainer? _watching;

  @override
  void initState() {
    super.initState();
    _rewatch();
  }

  @override
  void didUpdateWidget(W old) {
    super.didUpdateWidget(old);
    if (!identical(_watching, watchedContainer)) _rewatch();
  }

  void _rewatch() {
    _watching?.removeListener(_containerChanged);
    _watching = watchedContainer..addListener(_containerChanged);
    _watch();
  }

  void _watch() {
    for (final c in _watched) {
      c.removeListener(_childChanged);
    }
    _watched = watchedContainer.controls;
    for (final c in _watched) {
      c.addListener(_childChanged);
    }
  }

  void _containerChanged() {
    _watch();
    if (mounted) setState(() {});
  }

  void _childChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _watching?.removeListener(_containerChanged);
    for (final c in _watched) {
      c.removeListener(_childChanged);
    }
    super.dispose();
  }
}

class _RadLayoutState extends State<RadLayout> with _RadWatchesChildren<RadLayout> {
  @override
  TContainer get watchedContainer => widget.container;

  // Só os filhos que saem precisam da sua posição anterior. Não voltam a
  // descontar espaço ao alClient nem se duplicam os irmãos que ficam.
  Map<TControl, Rect>? _lastRects;

  @override
  Widget build(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    final ctrls = [
      for (final c in widget.container.controls)
        if (c != widget._footer && ((design && !c._inBar && !c._inRail) || c._showsIn(context))) c,
    ];
    final panel = widget.container;
    final size = Size(panel.designWidth, panel.designHeight);
    if (!design && panel is TAnimatedPanel && panel.duration > 0) {
      final last = _lastRects ??= {};
      final visible = ctrls.toSet();
      final all = panel.controls;
      last.removeWhere((c, _) => !all.contains(c));
      for (final c in all) {
        if (c is! TAnimatedPanel) last[c] ??= Rect.zero;
      }
      return CustomMultiChildLayout(
        delegate: _RadLayoutDelegate(ctrls, size, last: last),
        children: [
          for (final c in all)
            if (c is! TAnimatedPanel)
              LayoutId(
                id: c,
                child: AnimatedSwitcher(
                  duration: panel._duration,
                  switchInCurve: panel._curve,
                  switchOutCurve: panel._curve,
                  layoutBuilder: (current, previous) => IgnorePointer(
                    ignoring: current == null,
                    child: ExcludeSemantics(
                      excluding: current == null,
                      child: current ?? (previous.isEmpty ? const SizedBox.shrink() : previous.last),
                    ),
                  ),
                  child: visible.contains(c) ? c._buildControl(context, switching: true) : null,
                ),
              )
            else if (visible.contains(c))
              LayoutId(id: c, child: c.build(context)),
        ],
      );
    }
    _lastRects = null;
    return CustomMultiChildLayout(
      delegate: _RadLayoutDelegate(ctrls, size),
      children: [for (final c in ctrls) LayoutId(id: c, child: c.build(context))],
    );
  }
}

/// O IntrinsicWidth do diálogo com DialogContentWidth: a largura que o conteúdo pede, dentro das
/// restrições de fora. Os controlos que se adaptam à largura (com LayoutBuilder: TMemo, TCheckBox,
/// TRadioGroup…) não sabem a largura que pedem: contam 0, em debug como em release, em vez de
/// rebentar com "LayoutBuilder does not support returning intrinsic dimensions" (a largura vem dos
/// textos, dos botões e dos campos).
class _RadContentWidth extends SingleChildRenderObjectWidget {
  const _RadContentWidth({this.width = true, this.height = false, this.fallback = false, required Widget super.child});

  /// Uma medida que dá 0 (um conteúdo que não sabe o tamanho: LayoutBuilder, listas) não aperta esse eixo:
  /// fica com o que o pai dá, em vez de 0 (as camadas do TLayerPanel; o diálogo fica como era).
  final bool fallback;

  /// A largura que o conteúdo pede (o diálogo; uma camada do TLayerPanel sem largura dada).
  final bool width;

  /// Também a altura que o conteúdo pede para essa largura (uma camada do TLayerPanel sem altura dada).
  final bool height;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRadContentWidth(width, height, fallback);

  @override
  void updateRenderObject(BuildContext context, _RenderRadContentWidth renderObject) {
    renderObject
      ..width = width
      ..height = height
      ..fallback = fallback;
  }
}

class _RenderRadContentWidth extends RenderProxyBox {
  _RenderRadContentWidth(this._width, this._height, this._fallback);

  bool _width, _height, _fallback;
  set fallback(bool v) {
    if (v == _fallback) return;
    _fallback = v;
    markNeedsLayout();
  }

  set width(bool v) {
    if (v == _width) return;
    _width = v;
    markNeedsLayout();
  }

  set height(bool v) {
    if (v == _height) return;
    _height = v;
    markNeedsLayout();
  }

  /// [measure] com a bandeira com que o próprio Flutter pede as medidas sem as validar: com ela, o
  /// LayoutBuilder devolve 0 (o que já devolve em release) em vez de lançar o erro do debug.
  double _intrinsic(double Function() measure) {
    final before = RenderObject.debugCheckingIntrinsics;
    RenderObject.debugCheckingIntrinsics = true;
    try {
      return measure();
    } finally {
      RenderObject.debugCheckingIntrinsics = before;
    }
  }

  BoxConstraints _inner(RenderBox c, BoxConstraints constraints) {
    var inner = constraints;
    // (sem limite, a largura mede-se sempre: uma linha com um alClient que não mede a dela, a camada do
    // RadLayers, recebia largura infinita e o Row com o Expanded lançava; LOW da revisão)
    if (_width || !inner.hasBoundedWidth) {
      final w = _intrinsic(() => c.getMaxIntrinsicWidth(double.infinity));
      if (!(_fallback && w <= 0)) inner = inner.tighten(width: inner.constrainWidth(w));
    }
    if (_height) {
      final w = inner.hasBoundedWidth ? inner.maxWidth : double.infinity;
      final h = _intrinsic(() => c.getMaxIntrinsicHeight(w));
      if (!(_fallback && h <= 0)) inner = inner.tighten(height: inner.constrainHeight(h));
    }
    return inner;
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final c = child;
    if (c == null) return constraints.smallest;
    return c.getDryLayout(_inner(c, constraints));
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    c.layout(_inner(c, constraints), parentUsesSize: true);
    size = c.size;
  }
}

/// A caixa de um painel com AnimationDuration (TBoxStyle.boxed): a margem, a decoração e o corte dos
/// cantos animam-se juntos, como num AnimatedContainer, mas desenhada como a caixa de sempre. A
/// decoração fica por baixo do filho (um DecoratedBox, que não lhe tira o contorno: o Container
/// tirava), e o ClipRRect está sempre lá (sem cantos, com Clip.none), para o filho não ser refeito
/// quando o raio passa por 0; o corte segue o raio a animar.
class _RadBox extends ImplicitlyAnimatedWidget {
  const _RadBox({
    required super.duration,
    super.curve,
    required this.margin,
    required this.decoration,
    required this.bevel,
    required this.child,
  });

  final EdgeInsets margin;
  final BoxDecoration decoration;

  /// O relevo do Delphi, por cima (null = nenhum).
  final Border? bevel;
  final Widget child;

  @override
  AnimatedWidgetBaseState<_RadBox> createState() => _RadBoxState();
}

class _RadBoxState extends AnimatedWidgetBaseState<_RadBox> {
  EdgeInsetsTween? _margin;
  DecorationTween? _decoration;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _margin = visitor(_margin, widget.margin, (v) => EdgeInsetsTween(begin: v as EdgeInsets)) as EdgeInsetsTween?;
    _decoration =
        visitor(_decoration, widget.decoration, (v) => DecorationTween(begin: v as Decoration)) as DecorationTween?;
  }

  @override
  Widget build(BuildContext context) {
    final d = _decoration!.evaluate(animation) as BoxDecoration;
    final r = d.borderRadius?.resolve(Directionality.maybeOf(context)) ?? BorderRadius.zero;
    Widget w = ClipRRect(
      borderRadius: r,
      clipBehavior: r == BorderRadius.zero ? Clip.none : Clip.antiAlias,
      child: widget.child,
    );
    final bevel = widget.bevel;
    if (bevel != null) {
      w = DecoratedBox(decoration: BoxDecoration(border: bevel), position: DecorationPosition.foreground, child: w);
    }
    return Padding(
      padding: _margin!.evaluate(animation),
      child: DecoratedBox(decoration: d, position: DecorationPosition.background, child: w),
    );
  }
}

BoxConstraints _animatedPanelConstraints(TAnimatedPanel panel, Rect rect) {
  final a = panel.anchors;
  return BoxConstraints.tightFor(
    width: a.contains(TAnchorKind.akLeft) && a.contains(TAnchorKind.akRight) ? rect.width : null,
    height: a.contains(TAnchorKind.akTop) && a.contains(TAnchorKind.akBottom) ? rect.height : null,
  );
}

class _RadLayoutDelegate extends MultiChildLayoutDelegate {
  _RadLayoutDelegate(this.ctrls, this.design, {this.last});
  final List<TControl> ctrls;
  final Size design;
  final Map<TControl, Rect>? last;

  @override
  Size getSize(BoxConstraints c) => c.constrain(
    Size(c.hasBoundedWidth ? c.maxWidth : design.width, c.hasBoundedHeight ? c.maxHeight : design.height),
  );

  @override
  void performLayout(Size size) {
    final rects = _computeLayout(ctrls, size, design, layoutChild);
    final previous = last;
    if (previous != null) {
      for (final entry in previous.entries) {
        if (rects.containsKey(entry.key)) continue;
        layoutChild(entry.key, BoxConstraints.tight(entry.value.size));
        positionChild(entry.key, entry.value.topLeft);
      }
      previous.updateAll((c, r) => rects[c] ?? r);
    }
    for (final c in ctrls) {
      final r = rects[c]!;
      // Os campos medidos em _computeLayout já tiveram a sua única passagem de layout.
      if (c is TEdit && c._measureInLayout) {
        positionChild(c, r.topLeft);
        continue;
      }
      if (c is TAnimatedPanel && c.align == TAlign.alNone) {
        layoutChild(c, _animatedPanelConstraints(c, r));
      } else if (c is! TAnimatedPanel || c.align == TAlign.alClient) {
        // Os painéis encostados a uma das quatro bordas já foram medidos em _computeLayout.
        layoutChild(c, BoxConstraints.tight(r.size));
      }
      positionChild(c, r.topLeft);
    }
  }

  @override
  bool shouldRelayout(covariant _RadLayoutDelegate oldDelegate) => true;
}

/// O diálogo de altura automática precisa do fundo real dos campos, incluindo
/// a ajuda ou o erro. Reutiliza a medição do delegado, sem criar outro TextField.
class _DialogFields extends CustomMultiChildLayout {
  const _DialogFields({required super.delegate, required super.children});

  @override
  RenderCustomMultiChildLayoutBox createRenderObject(BuildContext context) => _RenderDialogFields(delegate: delegate);
}

class _RenderDialogFields extends RenderCustomMultiChildLayoutBox {
  _RenderDialogFields({required super.delegate});

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final layout = delegate as _RadLayoutDelegate;
    final initial = super.computeDryLayout(constraints);
    final children = <TControl, RenderBox>{};
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = child.parentData! as MultiChildLayoutParentData;
      children[data.id! as TControl] = child;
    }
    // O mesmo cálculo de âncoras e larguras, sem posicionar nem alterar os filhos.
    final rects = _computeLayout(layout.ctrls, initial, layout.design, (c, limits) => children[c]!.getDryLayout(limits));
    var bottom = 0.0;
    for (final c in layout.ctrls) {
      final rect = rects[c]!;
      final height = c is TAnimatedPanel && c.align == TAlign.alNone
          ? children[c]!.getDryLayout(_animatedPanelConstraints(c, rect)).height
          : rect.height;
      bottom = math.max(bottom, rect.top + height);
    }
    return constraints.constrain(Size(initial.width, bottom));
  }

  @override
  void performLayout() {
    super.performLayout();
    var bottom = 0.0;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final data = child.parentData! as MultiChildLayoutParentData;
      bottom = math.max(bottom, data.offset.dy + child.size.height);
    }
    size = constraints.constrain(Size(size.width, bottom));
  }
}

// -----------------------------------------------------------------------------
// Ligação ao designer (só usada pelo DartRAD IDE)
// -----------------------------------------------------------------------------

abstract class RadDesignDelegate {
  Widget wrap(TComponent component, Widget child);
  ImageProvider? resolveImage(String path);

  /// O que o designer mostra no lugar de uma imagem da internet ([url] começa por http): o designer
  /// não vai à rede (o pedido diria a quem preparou o projeto que ele foi aberto). A app vai.
  Widget webImagePlaceholder(String url);

  /// O utilizador mudou uma propriedade no próprio componente, no designer
  /// (ex.: clicou num separador de um TPageControl).
  void userChanged(TComponent component, String prop);

  /// O utilizador clicou num componente que não tem moldura de desenho
  /// (ex.: um item de menu).
  void select(TComponent component);

  /// Um componente novo da classe [className] (TLabel…), para as cópias de desenho de um modelo
  /// (as do TItemList); null se a classe não for conhecida.
  TComponent? createComponent(String className);

  /// Os problemas de [component] que o designer mostra como aviso (por ex. os ramos de um
  /// TWidgetHost estruturado que o código gerado recusa). Vazio quando está tudo bem.
  List<String> problemsOf(TComponent component);
}

class RadDesign extends InheritedWidget {
  const RadDesign({super.key, required this.delegate, required super.child});
  final RadDesignDelegate delegate;

  static RadDesignDelegate? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RadDesign>()?.delegate;

  @override
  bool updateShouldNotify(RadDesign oldWidget) => oldWidget.delegate != delegate;
}

// -----------------------------------------------------------------------------
// Página "Standard"
// -----------------------------------------------------------------------------

/// Informação breve no rodapé, como texto simples ou dividida em painéis.
class TStatusBar extends TControl {
  @override
  String get className => 'TStatusBar';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  TStrings get panels => _strings('panels');
  int _last = -1;
  int get itemIndex => _last < panels.count ? _last : -1;
  TNotifyEvent? onPanelClick;

  @override
  Widget createWidget(BuildContext context) {
    final theme = Theme.of(context);
    Widget message(String text) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(text, style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
    return Container(
      color: color ?? theme.colorScheme.surfaceContainer,
      child: panels.isEmpty ? message(caption) : LayoutBuilder(
        builder: (context, bounds) => SizedBox(
          width: bounds.hasBoundedWidth ? bounds.maxWidth : width,
          child: Row(children: [
            for (var i = 0; i < panels.count; i++)
              Expanded(child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: !enabled ? null : () {
                  _last = i;
                  onPanelClick?.call(this);
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(border: i == 0 ? null : BorderDirectional(start: BorderSide(color: theme.dividerColor))),
                  child: message(_tr(panels[i])),
                ),
              )),
          ]),
        ),
      ),
    );
  }
}

class TLabel extends TControl with TAutoHeight {
  @override
  String get className => 'TLabel';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  TAlignment get alignment => _get('alignment', TAlignment.taLeftJustify);
  set alignment(TAlignment v) => _set('alignment', v);
  TTextLayout get layout => _get('layout', TTextLayout.tlTop);
  set layout(TTextLayout v) => _set('layout', v);

  /// Como o ParentFont da VCL: a letra do DefaultTextStyle à volta (o que um widget do Flutter passa ao
  /// texto de dentro, como o ListTile ou o AppBar). As partes da letra escritas no rótulo (com um valor
  /// diferente da omissão) continuam a mandar. False (a omissão): a letra dele, como sempre.
  bool get parentFont => _get('parentFont', false);
  set parentFont(bool v) => _set('parentFont', v);
  /// Uma escala entre 0 (exclusivo) e 10 substitui a do ambiente. Sem valor, herda a do MediaQuery.
  double? get textScaleFactor {
    final factor = _p['textScaleFactor'];
    return factor is num && factor > 0 && factor <= 10 ? factor.toDouble() : null;
  }
  set textScaleFactor(double? v) => _set('textScaleFactor', v);
  bool get wordWrap => _get('wordWrap', false);
  set wordWrap(bool v) => _set('wordWrap', v);

  /// O texto pode ser selecionado e copiado (códigos, chaves, JSON).
  bool get selectable => _get('selectable', false);
  set selectable(bool v) => _set('selectable', v);

  /// No máximo estas linhas, com reticências no fim quando o texto não cabe (o maxLines do Flutter).
  /// Com mais de uma, o texto muda de linha mesmo sem WordWrap. 0 (a omissão): sem limite.
  int get maxLines => _int('maxLines', 0);
  set maxLines(int v) => _set('maxLines', v);

  /// Como mostrar um texto que seja uma data (2026-12-10, com ou sem hora): um padrão do [formatDateTime]
  /// ou um dos nomes de [TDateFormats] (dateLong, dateWithWeekday e dateShort). Vazio (a omissão): o texto como está. O
  /// Caption não muda, só o que se mostra; um texto que não seja uma data também fica como está.
  String get dateFormat => _get('dateFormat', '');
  set dateFormat(String v) => _set('dateFormat', v);

  static final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2}))?)?');

  /// A data escrita no texto (AAAA-MM-DD, com hora opcional), tal como está escrita: um fuso (Z, -03:00)
  /// não muda o dia. null se não for uma data que exista (2026-02-30, mês 13, hora 25).
  static DateTime? _writtenDate(String text) {
    final m = _isoDate.firstMatch(text.trim());
    if (m == null) return null;
    int n(int g) => int.parse(m[g] ?? '0');
    final d = DateTime(n(1), n(2), n(3), n(4), n(5), n(6));
    final ok = d.month == n(2) && d.day == n(3) && d.hour == n(4) && d.minute == n(5) && d.second == n(6);
    return ok ? d : null;
  }

  String get _shownCaption {
    final c = caption;
    final f = dateFormat;
    if (f.isEmpty) return c;
    final d = _writtenDate(c);
    if (d == null) return c;
    return formatDateTime(d, f);
  }

  @override
  Widget createWidget(BuildContext context) {
    final ax = switch (alignment) {
      TAlignment.taLeftJustify => -1.0,
      TAlignment.taCenter => 0.0,
      TAlignment.taRightJustify => 1.0,
    };
    final ay = switch (layout) {
      TTextLayout.tlTop => -1.0,
      TTextLayout.tlCenter => 0.0,
      TTextLayout.tlBottom => 1.0,
    };
    final factor = textScaleFactor;
    // Align com widthFactor 1: com largura livre (numa linha) o rótulo mede o
    // texto; com largura fixa enche-a e alinha como sempre. Com AutoSize, também a altura é a
    // do texto (heightFactor 1): numa linha com altura, a linha (ou a faixa do AlignSelf) é que o
    // põe ao centro, como um Text numa Row; numa caixa de altura fixa enche-a como sempre.
    Widget w = Container(
      color: color,
      child: Align(
        alignment: Alignment(ax, ay),
        widthFactor: 1,
        // (sem AutoSize mas sem altura dada, também: a largura é a dada e a altura a do texto, ver
        // radFlowHeight)
        heightFactor: autoSize || !_p.containsKey('height') ? 1 : null,
        child: Text(
          _shownCaption,
          style: parentFont ? _ownTextStyle(context) : textStyle,
          textScaler: factor == null ? null : TextScaler.linear(factor),
          softWrap: wordWrap || maxLines > 1,
          maxLines: maxLines > 0 ? maxLines : null,
          overflow: maxLines > 0 ? TextOverflow.ellipsis : TextOverflow.visible,
          textAlign: switch (alignment) {
            TAlignment.taLeftJustify => TextAlign.left,
            TAlignment.taCenter => TextAlign.center,
            TAlignment.taRightJustify => TextAlign.right,
          },
        ),
      ),
    );
    if (selectable && RadDesign.maybeOf(context) == null) w = SelectionArea(child: w);
    if (onClick != null) {
      w = GestureDetector(behavior: HitTestBehavior.opaque, onTap: click, child: w);
    }
    return w;
  }
}

/// Botões que podem ir para a barra de título do formulário (TIconButton e TButton com InTitleBar).
mixin TTitleBarAction on TControl {
  /// O botão vai para a barra de título do formulário, à direita (as actions da AppBar), pela ordem
  /// da árvore, e não ocupa lugar no corpo. Com TitleBar = False fica onde está.
  bool get inTitleBar => _get('inTitleBar', false);
  set inTitleBar(bool v) {
    _set('inTitleBar', v);
    _ownerForm?._changed();
  }

  /// Com InTitleBar: à direita, nas ações (tsActions, o habitual), ou à esquerda, no lugar do botão
  /// de voltar (tsLeading; só um, o primeiro da árvore: os outros ficam nas ações). Vale para o
  /// TIconButton e para o TButton (o "Cancelar" de texto da barra do iOS, por exemplo).
  TTitleBarSide get titleBarSide => _get('titleBarSide', TTitleBarSide.tsActions);
  set titleBarSide(TTitleBarSide v) {
    _set('titleBarSide', v);
    _ownerForm?._changed();
  }

  /// O formulário a que o botão pertence (null se ainda não está num).
  TForm? get _ownerForm {
    for (TComponent? c = parent; c != null; c = c.parent) {
      if (c is TForm) return c;
    }
    return null;
  }

  @override
  bool get _inBar => inTitleBar && (_ownerForm?.titleBar ?? false);

  @override
  bool get _shown => visible && !_inBar;

  /// O botão como ação da barra de título (acompanha as mudanças do botão).
  Widget _barAction() => ListenableBuilder(
    listenable: this,
    builder: (context, _) {
      if (!visible || !_fitsWidth(context)) return const SizedBox.shrink();
      _anchor = context;
      return _barWidget(context);
    },
  );

  /// O que vai para a barra (por omissão, o próprio botão).
  Widget _barWidget(BuildContext context) => createWidget(context);
}

class TButton extends TControl with TTitleBarAction {
  /// Se o botão está a ser desenhado para a barra de título (InTitleBar).
  bool _barBuild = false;

  @override
  bool get _drawsOwnDisabled => style == TButtonStyle.bsCupertino || style == TButtonStyle.bsCupertinoFilled;

  /// O conteúdo do botão do iOS (bsCupertino): o [text] e o ícone sem tamanho nem cor próprios, que
  /// herdam os do CupertinoButton (como num `CupertinoButton(child: Text(…))` do Flutter).
  Widget _cupertinoChild(Text text) {
    final ic = icon;
    if (ic == null) return text;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [Icon(ic), if (caption.isNotEmpty) Flexible(child: text)],
    );
  }

  @override
  Widget _barWidget(BuildContext context) {
    _barBuild = true;
    try {
      return createWidget(context);
    } finally {
      _barBuild = false;
    }
  }

  @override
  String get className => 'TButton';

  @override
  double get width => _radIsFab(style) && _useM3Metrics && (style != TButtonStyle.bsFab || caption.isEmpty)
      ? _num('width', _fabExtent(style))
      : super.width;

  @override
  double get height => _radIsFab(style) && _useM3Metrics ? _num('height', _fabExtent(style)) : super.height;

  /// As medidas dos botões do Flutter (Material 3), com a densidade e a área de toque que o
  /// Flutter dá por omissão na plataforma (no telemóvel, 40 px com toque de 48; no computador,
  /// compactas): margens de 12 (texto) ou 24 px, largura mínima de 64, cantos redondos.
  /// Desligado (o habitual), o botão é mais compacto e enche a caixa do componente.
  bool get flutterMetrics => _get('flutterMetrics', false);
  set flutterMetrics(bool v) => _set('flutterMetrics', v);

  /// Com FlutterMetrics, a altura mínima do botão à vista, em píxeis (o minimumSize do Flutter, por ex.
  /// Size.fromHeight(48)). 0 (a omissão): a do Material 3 (40 no telemóvel).
  double get minHeight => _num('minHeight', 0);
  set minHeight(num v) => _set('minHeight', v.toDouble());

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  TButtonStyle get style => _get('style', TButtonStyle.bsElevated);
  set style(TButtonStyle v) => _set('style', v);

  /// Elevação em repouso do botão flutuante. -1 conserva o tema.
  double get elevation => _num('elevation', -1);
  set elevation(num v) => _set('elevation', v.toDouble());

  /// Ícone Material ao lado do texto (null = sem ícone), por ex. Icons.call.
  IconData? get icon => _get<IconData?>('icon', null);
  set icon(IconData? v) => _set('icon', v);
  TIconPosition get iconPosition => _get('iconPosition', TIconPosition.ipLeft);
  set iconPosition(TIconPosition v) => _set('iconPosition', v);

  /// Num contentor que flui, a largura é a do texto e do ícone (o Width não conta).
  bool get autoSize => _get('autoSize', false);
  set autoSize(bool v) => _set('autoSize', v);

  /// O menu que abre por baixo do botão quando se toca nele (como o DropDownMenu do Delphi).
  /// O OnClick corre antes. null = nenhum.
  TPopupMenu? get dropDownMenu => _get<TPopupMenu?>('dropDownMenu', null);
  set dropDownMenu(TPopupMenu? v) => _set('dropDownMenu', v);

  @override
  Widget createWidget(BuildContext context) {
    if (radClassic) {
      return _ClassicButton(
        caption: caption,
        enabled: enabled,
        face: color ?? clClassicFace,
        style: textStyle.copyWith(color: fontColor ?? clBlack),
        onPressed: () => _clickAndDrop(dropDownMenu),
      );
    }
    // O botão flutuante tem o tamanho dele (56, 40 ou 96; o .extended, o do conteúdo): no canto de
    // baixo à direita da caixa do componente, onde o importador o põe (o sítio do Flutter); num
    // contentor que flui, ou na barra de título, o tamanho do conteúdo.
    if (_radIsFab(style)) {
      final rail = _inRail ? _railOwner : null;
      final compact = rail != null && !rail.extended;
      final heightAtRest = elevation;
      final fab = _radFab(
        rail != null && !compact && caption.isNotEmpty ? TButtonStyle.bsFab : style,
        enabled ? () => _clickAndDrop(dropDownMenu) : null,
        icon,
        compact ? '' : caption,
        color,
        fontColor,
        hint: compact && hint.isEmpty ? caption : hint,
        elevation: heightAtRest.isFinite && heightAtRest >= 0 ? heightAtRest : null,
      );
      if (rail != null) {
        return AnimatedSwitcher(
          duration: kThemeAnimationDuration,
          child: KeyedSubtree(key: ValueKey(rail.extended), child: fab),
        );
      }
      if (_barBuild) return Center(widthFactor: 1, child: fab);
      return Align(alignment: Alignment.bottomRight, widthFactor: 1, heightFactor: 1, child: fab);
    }
    final fm = flutterMetrics;
    // Com FlutterMetrics ficam as medidas do Material 3 (margens, altura mínima de 40, área de
    // toque de 48, cantos redondos, letra labelLarge); só as cores e a letra mudada passam.
    final platform = Theme.of(context).platform;
    // Com ícone ao lado do texto, as margens dos .icon do Material 3 (TextButton.icon 12 do lado do
    // ícone e 16 do outro; os outros, 16 e 24) e 8 px entre o ícone e o texto.
    final sideIcon = fm && icon != null && caption.isNotEmpty && iconPosition != TIconPosition.ipTop;
    final (near, far, vert) = style == TButtonStyle.bsText ? (12.0, 16.0, 8.0) : (16.0, 24.0, 0.0);
    final st = fm
        ? ButtonStyle(
            visualDensity: VisualDensity.defaultDensityForPlatform(platform),
            tapTargetSize: _radFlutterTapTarget(platform),
            // O MinHeight é a altura mínima do botão (o minimumSize do Flutter, por ex.
            // Size.fromHeight(48)), com a densidade da plataforma por cima, como no Flutter.
            minimumSize: minHeight > 0 ? WidgetStatePropertyAll(Size(64, minHeight)) : null,
            // As margens dos .icon do Flutter não trocam com o iconAlignment: com o ícone no fim
            // (ipRight = IconAlignment.end) ficam as mesmas do início.
            padding: sideIcon ? WidgetStatePropertyAll(EdgeInsetsDirectional.fromSTEB(near, vert, far, vert)) : null,
            backgroundColor: color != null ? WidgetStatePropertyAll(color) : null,
            foregroundColor: fontColor != null ? WidgetStatePropertyAll(fontColor) : null,
            textStyle: _p.containsKey('fontSize') || fontBold || fontWeight > 0
                ? WidgetStatePropertyAll(
                    TextStyle(
                      fontSize: fontSize,
                      fontWeight: _weight ?? (fontBold ? FontWeight.bold : FontWeight.w500),
                    ),
                  )
                : null,
          )
        : ButtonStyle(
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 6)),
            minimumSize: const WidgetStatePropertyAll(Size.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(_radCorner))),
            backgroundColor: color != null ? WidgetStatePropertyAll(color) : null,
            foregroundColor: fontColor != null ? WidgetStatePropertyAll(fontColor) : null,
            textStyle: WidgetStatePropertyAll(
              TextStyle(fontSize: fontSize, fontWeight: _weight ?? (fontBold ? FontWeight.bold : FontWeight.w500)),
            ),
          );
    final ic = icon;
    // O Scaffold mede a largura mínima antes de reservar a altura do rodapé.
    // Com maxLines: 1, mede a frase inteira em vez da palavra mais larga.
    final footerText = fm && autoSize && ic == null &&
        context.dependOnInheritedWidgetOfExactType<_RadFooterButton>() != null;
    // O CupertinoButton parte o texto em várias linhas (m5-ide-1-3-77): com as Medidas fiéis, os estilos do iOS também.
    final wrapsLikeFlutter = _useM3Metrics && (style == TButtonStyle.bsCupertino || style == TButtonStyle.bsCupertinoFilled);
    final text = footerText || wrapsLikeFlutter ? Text(caption) : Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis);
    final Widget child = ic == null
        ? text
        : switch (iconPosition) {
            TIconPosition.ipTop => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(ic, size: fontSize + 6),
                if (caption.isNotEmpty) Flexible(child: text),
              ],
            ),
            TIconPosition.ipRight => Row(
              mainAxisSize: MainAxisSize.min,
              spacing: fm ? 8 : 6,
              children: [
                if (caption.isNotEmpty) Flexible(child: text),
                Icon(ic, size: fontSize + 4),
              ],
            ),
            TIconPosition.ipLeft => Row(
              mainAxisSize: MainAxisSize.min,
              spacing: fm ? 8 : 6,
              children: [
                Icon(ic, size: fontSize + 4),
                if (caption.isNotEmpty) Flexible(child: text),
              ],
            ),
          };
    final VoidCallback? onPressed = enabled ? () => _clickAndDrop(dropDownMenu) : null;
    final b = switch (style) {
      TButtonStyle.bsFilled => FilledButton(onPressed: onPressed, style: st, child: child),
      TButtonStyle.bsOutlined => OutlinedButton(onPressed: onPressed, style: st, child: child),
      TButtonStyle.bsText => TextButton(onPressed: onPressed, style: st, child: child),
      // (o do iOS: o texto e o ícone herdam a letra e o tamanho que o CupertinoButton lhes dá)
      TButtonStyle.bsCupertino => CupertinoButton(onPressed: onPressed, color: color, child: _cupertinoChild(text)),
      TButtonStyle.bsCupertinoFilled => CupertinoButton.filled(onPressed: onPressed, child: _cupertinoChild(text)),
      TButtonStyle.bsElevated ||
      TButtonStyle.bsFab ||
      TButtonStyle.bsFabSmall ||
      TButtonStyle.bsFabLarge => ElevatedButton(onPressed: onPressed, style: st, child: child),
    };
    // Com AutoSize o botão mede o conteúdo; senão enche a caixa do componente (com
    // FlutterMetrics, só a largura: a altura é a do Flutter, ao centro da caixa).
    // Na barra de título não há caixa: o tamanho do conteúdo, ao centro da altura da barra.
    if (_barBuild) return Center(widthFactor: 1, child: b);
    if (autoSize) return fm ? Center(widthFactor: 1, heightFactor: 1, child: b) : b;
    if (fm) {
      // Com «Medidas fiéis ao Flutter», sem limite vertical o Center mede o botão com a área de toque; com uma
      // altura dada continua a centrá-lo na caixa inteira. Sem a opção fica como estava (SizedBox.expand).
      final centered = Center(child: SizedBox(width: double.infinity, child: b));
      return _useM3Metrics ? centered : SizedBox.expand(child: centered);
    }
    return SizedBox.expand(child: b);
  }
}

Widget _withIconBadge(Widget icon, String text) =>
    text.isEmpty ? icon : Badge(label: Text(text), child: icon);

// Conta os algarismos significativos sem depender do limite de int na web.
final _above999 = RegExp(r'^0*[1-9][0-9]{3,}$');

/// Um ícone Material (Icons.church, Icons.menu_book…). Com OnClick reage ao toque.
class TIcon extends TControl {
  @override
  String get className => 'TIcon';

  /// Texto do distintivo no canto do ícone. Vazio mantém o ícone simples.
  String get badge => _get('badge', '');
  set badge(String v) => _set('badge', v);

  IconData? get icon => _p.containsKey('icon') ? _p['icon'] as IconData? : Icons.star_outline;
  set icon(IconData? v) => _set('icon', v);
  double get iconSize => _num('iconSize', 24);
  set iconSize(num v) => _set('iconSize', v.toDouble());

  /// Cor do ícone (null = a do texto no tema).
  Color? get iconColor => radResolveColor(_get<Color?>('iconColor', null));
  set iconColor(Color? v) => _set('iconColor', v);

  /// Como o ParentFont da VCL: o tamanho e a cor do IconTheme à volta (o que um widget do Flutter passa
  /// aos ícones de dentro, como o ListTile ou o AppBar). O tamanho escrito (diferente de 24) e a cor
  /// escrita continuam a mandar. False (a omissão): o tamanho dele, como sempre.
  bool get parentFont => _get('parentFont', false);
  set parentFont(bool v) => _set('parentFont', v);

  @override
  Widget createWidget(BuildContext context) {
    final size = parentFont && iconSize == 24 ? null : iconSize;
    Widget w = Container(
      color: color,
      alignment: Alignment.center,
      child: _withIconBadge(Icon(icon, size: size, color: iconColor, semanticLabel: hint.isEmpty ? null : hint), badge),
    );
    if (onClick != null) {
      w = GestureDetector(behavior: HitTestBehavior.opaque, onTap: click, child: w);
    }
    return w;
  }
}

/// Botão só com ícone (como o IconButton do Material). O Hint é a dica e o nome
/// lido pelos leitores de ecrã: põe sempre um.
class TIconButton extends TControl with TTitleBarAction {
  @override
  String get className => 'TIconButton';

  bool get _materialIcon => !radClassic && !_inBar &&
      (style == TButtonStyle.bsText || style == TButtonStyle.bsFilled ||
          style == TButtonStyle.bsElevated || style == TButtonStyle.bsOutlined);

  @override
  double get width => _radIsFab(style) && _useM3Metrics
      ? _num('width', _fabExtent(style))
      : _materialIcon ? _num('width', kMinInteractiveDimension) : super.width;

  @override
  double get height => _radIsFab(style) && _useM3Metrics
      ? _num('height', _fabExtent(style))
      : _materialIcon ? _num('height', kMinInteractiveDimension) : super.height;

  /// Texto do distintivo. A contagem completa fica guardada mesmo quando se vê 999+.
  String get badge => _get('badge', '');
  set badge(String v) => _set('badge', v);

  /// Margem interior dos botões de ícone Material. -1 mantém a margem automática.
  double get padding => _num('padding', -1);
  set padding(num v) => _set('padding', v.toDouble());

  @override
  bool get _drawsOwnDisabled => style == TButtonStyle.bsCupertino || style == TButtonStyle.bsCupertinoFilled;

  IconData? get icon => _p.containsKey('icon') ? _p['icon'] as IconData? : Icons.settings;
  set icon(IconData? v) => _set('icon', v);
  double get iconSize => _num('iconSize', 24);
  set iconSize(num v) => _set('iconSize', v.toDouble());
  Color? get iconColor => radResolveColor(_get<Color?>('iconColor', null));
  set iconColor(Color? v) => _set('iconColor', v);
  TButtonStyle get style => _get('style', TButtonStyle.bsText);
  set style(TButtonStyle v) => _set('style', v);

  /// O menu que abre por baixo do botão quando se toca nele (como o DropDownMenu do Delphi).
  /// O OnClick corre antes. null = nenhum.
  TPopupMenu? get dropDownMenu => _get<TPopupMenu?>('dropDownMenu', null);
  set dropDownMenu(TPopupMenu? v) => _set('dropDownMenu', v);

  @override
  Widget createWidget(BuildContext context) {
    final VoidCallback? onPressed = enabled ? () => _clickAndDrop(dropDownMenu) : null;
    final text = badge;
    final label = _above999.hasMatch(text) ? '999+' : text;
    // O botão flutuante só com o ícone, com o tamanho dele, ao centro da caixa.
    if (_radIsFab(style)) {
      return Center(child: _radFab(style, onPressed, icon, '', color, iconColor, hint: hint, badge: label));
    }
    final ic = Icon(icon, size: iconSize);
    // Na barra de título e nas variantes com fundo manda o estilo respetivo.
    final standard = style == TButtonStyle.bsText && !_inBar && !radClassic;
    // Os 8 px de cada lado do IconButton não devem cortar o ícone numa caixa
    // pequena. Só substituir as margens do tema se a medida dada o exigir.
    double inset(double extent) => ((extent - iconSize) / 2).clamp(0.0, 8.0).toDouble();
    // O PopupMenuButton conserva a margem do Flutter quando omitida. Uma margem
    // explícita no IconButton tem de prevalecer sobre o ajuste automático do estilo.
    final requested = _num('padding', -1);
    // O espelho do IDE só tem o nome do menu. No formulário gerado há uma referência direta.
    final hasMenu = dropDownMenu != null || _designLinkName('dropDownMenu', null).isNotEmpty;
    final tight = _materialIcon && !hasMenu && !(requested.isFinite && requested >= 0) &&
        ((_p['height'] != null && height < iconSize + 16) || (_p['width'] != null && width < iconSize + 16));
    final st = IconButton.styleFrom(
      padding: tight ? EdgeInsets.symmetric(horizontal: inset(width), vertical: inset(height)) : null,
      tapTargetSize: _materialIcon && _p['height'] == null && _p['width'] == null
          ? MaterialTapTargetSize.padded : null,
      foregroundColor: iconColor ?? (standard ? Theme.of(context).colorScheme.onSurfaceVariant : null),
      backgroundColor: style == TButtonStyle.bsText ? null : color,
    );
    final content = _withIconBadge(ic, label);
    final margin = padding;
    final pad = margin.isFinite && margin >= 0 ? EdgeInsets.all(margin) : null;
    final b = switch (style) {
      TButtonStyle.bsFilled => IconButton.filled(onPressed: onPressed, icon: content, style: st, padding: pad),
      TButtonStyle.bsOutlined => IconButton.outlined(onPressed: onPressed, icon: content, style: st, padding: pad),
      TButtonStyle.bsElevated => IconButton.filledTonal(onPressed: onPressed, icon: content, style: st, padding: pad),
      TButtonStyle.bsCupertino => CupertinoButton(onPressed: onPressed, color: color, child: content),
      TButtonStyle.bsCupertinoFilled => CupertinoButton.filled(onPressed: onPressed, child: content),
      TButtonStyle.bsText ||
      TButtonStyle.bsFab ||
      TButtonStyle.bsFabSmall ||
      TButtonStyle.bsFabLarge => IconButton(onPressed: onPressed, icon: content, style: st, padding: pad),
    };
    // O Hint é também o nome do botão para leitores de ecrã.
    return Center(
      child: hint.isEmpty ? b : Semantics(label: hint, button: true, child: b),
    );
  }
}

/// Tipos de TChip: etiqueta (só mostra), ação (botão pequeno) ou filtro (liga/desliga).
/// ckChoice: escolher um de vários (o ChoiceChip do Flutter, com o Checked); ckInput: uma entrada
/// com o «x» de apagar (o InputChip, com o OnDelete).
enum TChipKind { ckLabel, ckAction, ckFilter, ckChoice, ckInput }

/// Pílula pequena: etiqueta ("Fixado", "Novo"), ação ou filtro que se liga e desliga.
/// A largura é a do texto.
class TChip extends TControl {
  @override
  String get className => 'TChip';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  IconData? get icon => _get<IconData?>('icon', null);
  set icon(IconData? v) => _set('icon', v);
  TChipKind get kind => _get('kind', TChipKind.ckLabel);
  set kind(TChipKind v) => _set('kind', v);

  /// Filtro ligado ou opção escolhida (nos ckFilter e ckChoice; tocar muda-o antes do OnClick).
  bool get checked => _get('checked', false);
  set checked(bool v) => _set('checked', v);

  /// No ckInput, o toque no «x» de apagar (sem ele, o «x» não aparece).
  TNotifyEvent? onDelete;

  /// O ChoiceChip ou o InputChip do Flutter ([kind] ckChoice ou ckInput), com [label] e [avatar].
  Widget? _choiceOrInput(Widget label, Widget? avatar) {
    if (kind == TChipKind.ckChoice) {
      return ChoiceChip(
        label: label,
        avatar: avatar,
        selected: checked,
        backgroundColor: color,
        onSelected: enabled
            ? (v) {
                checked = v;
                click();
              }
            : null,
      );
    }
    if (kind == TChipKind.ckInput) {
      return InputChip(
        label: label,
        avatar: avatar,
        backgroundColor: color,
        isEnabled: enabled,
        onPressed: onClick == null ? null : click,
        onDeleted: onDelete == null ? null : () => onDelete?.call(this),
      );
    }
    return null;
  }

  /// As medidas dos chips do Flutter (Material 3), com a densidade e a área de toque que o Flutter
  /// dá por omissão na plataforma, como numa app sem tema próprio (no telemóvel, 32 px à vista e 48
  /// com a área de toque; a letra e o ícone do chip). Num contentor que flui fica com essa altura
  /// (o Height não conta). Numa etiqueta (ckLabel), é o Chip do Flutter em vez da pílula do DartRAD
  /// (o `Chip` importado de uma app Flutter).
  bool get flutterMetrics => _get('flutterMetrics', false);
  set flutterMetrics(bool v) => _set('flutterMetrics', v);

  /// Se as medidas do Flutter contam neste chip (ver [flutterMetrics]).
  bool get _chipMetrics => flutterMetrics && !radClassic;

  @override
  Widget createWidget(BuildContext context) {
    if (_chipMetrics) return _flutterChip(context);
    final s = Theme.of(context).colorScheme;
    final label = Text(
      caption,
      style: textStyle.copyWith(color: fontColor),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final ic = icon == null ? null : Icon(icon, size: fontSize + 4);
    final Widget chip = _choiceOrInput(label, ic) ?? switch (kind) {
      TChipKind.ckFilter => FilterChip(
        label: label,
        avatar: ic,
        selected: checked,
        backgroundColor: color,
        onSelected: enabled
            ? (v) {
                checked = v;
                click();
              }
            : null,
      ),
      TChipKind.ckAction => ActionChip(
        label: label,
        avatar: ic,
        backgroundColor: color,
        onPressed: enabled ? click : null,
      ),
      // (o ckChoice e o ckInput já vieram do _choiceOrInput)
      TChipKind.ckChoice || TChipKind.ckInput => const SizedBox.shrink(),
      TChipKind.ckLabel => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: color ?? s.secondaryContainer, borderRadius: BorderRadius.circular(16)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            if (icon != null) Icon(icon, size: fontSize + 2, color: fontColor ?? s.onSecondaryContainer),
            Flexible(
              child: DefaultTextStyle.merge(
                style: TextStyle(color: s.onSecondaryContainer),
                child: label,
              ),
            ),
          ],
        ),
      ),
    };
    return Align(alignment: Alignment.centerLeft, widthFactor: 1, child: chip);
  }

  /// O Chip, o ActionChip ou o FilterChip do Flutter com as medidas dele (ver [flutterMetrics]): a letra
  /// e o ícone do tema do chip, a menos que mudados no componente.
  Widget _flutterChip(BuildContext context) {
    final theme = Theme.of(context);
    final platform = theme.platform;
    // A letra do chip, com por cima só o que foi mudado no componente (o tamanho, o negrito, o
    // peso, o itálico, o tipo de letra, a cor).
    final changed = const {'fontSize', 'fontBold', 'fontWeight', 'fontItalic', 'fontName'}.where(_p.containsKey).toSet();
    final ts = textStyle;
    final label = Text(
      caption,
      style: changed.isEmpty && fontColor == null
          ? null
          : TextStyle(
              fontSize: changed.contains('fontSize') ? ts.fontSize : null,
              fontWeight: changed.contains('fontBold') || changed.contains('fontWeight') ? ts.fontWeight : null,
              fontStyle: changed.contains('fontItalic') ? ts.fontStyle : null,
              fontFamily: changed.contains('fontName') ? ts.fontFamily : null,
              color: fontColor,
            ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    final ic = icon == null ? null : Icon(icon);
    // (sem expressões switch: o runtime copia-se para projetos com um Dart antigo, como o photobooth,
    // e cada uma dava lá erros novos no completo do 653a40d)
    final Widget chip = _choiceOrInput(label, ic) ?? (kind == TChipKind.ckFilter
        ? FilterChip(
            label: label,
            avatar: ic,
            selected: checked,
            backgroundColor: color,
            onSelected: enabled
                ? (v) {
                    checked = v;
                    click();
                  }
                : null,
          )
        : kind == TChipKind.ckAction
        ? ActionChip(label: label, avatar: ic, backgroundColor: color, onPressed: enabled ? click : null)
        : Chip(label: label, avatar: ic, backgroundColor: color));
    return Theme(
      data: theme.copyWith(
        visualDensity: VisualDensity.defaultDensityForPlatform(platform),
        materialTapTargetSize: _radFlutterTapTarget(platform),
      ),
      child: Align(alignment: Alignment.centerLeft, widthFactor: 1, heightFactor: 1, child: chip),
    );
  }
}

/// Como se desenha um TSegmentedButton: ssMaterial, a barra do Material 3; ssCupertino, o controlo segmentado do iOS
/// (CupertinoSegmentedControl); ssCupertinoSliding, o do iOS com o seletor deslizante (CupertinoSlidingSegmentedControl).
enum TSegmentedStyle { ssMaterial, ssCupertino, ssCupertinoSliding }

/// Botões segmentados (Material 3): escolher UMA opção de poucas, lado a lado
/// (por ex. o tema: Sistema / Claro / Escuro). Items = os textos.
class TSegmentedButton extends TControl {
  @override
  String get className => 'TSegmentedButton';

  TStrings get items => _strings('items');
  int get itemIndex => _int('itemIndex', 0);
  set itemIndex(int v) => _set('itemIndex', v);

  /// Mostra o ✓ na opção escolhida.
  bool get showSelectedIcon => _get('showSelectedIcon', true);
  set showSelectedIcon(bool v) => _set('showSelectedIcon', v);

  /// Ícones das opções, pela mesma ordem dos Items (null = sem ícone).
  List<IconData?> get icons => _get<List<IconData?>>('icons', const []);
  set icons(List<IconData?> v) => _set('icons', v);

  /// Deixa escolher várias opções (como filtros): vê [selectedIndexes].
  bool get multiSelect => _get('multiSelect', false);
  set multiSelect(bool v) => _set('multiSelect', v);

  /// Desenha com o SegmentedButton do Flutter (Material 3), com a densidade e a área de toque que o
  /// Flutter dá por omissão na plataforma (no telemóvel, 40 px à vista e 48 com a área de toque).
  /// Num contentor que flui fica com esse tamanho (o Width e o Height não contam); se as opções não
  /// couberem, transbordam como no Flutter. Desligado (o habitual), a barra é a do DartRAD, com o
  /// tamanho do componente, e os textos compridos encolhem.
  bool get flutterMetrics => _get('flutterMetrics', false);
  set flutterMetrics(bool v) => _set('flutterMetrics', v);

  /// ssMaterial (a barra de hoje), ou o controlo do iOS (ssCupertino, ssCupertinoSliding): estes escolhem só uma
  /// opção, sem MultiSelect nem ícones.
  TSegmentedStyle get style => _get('style', TSegmentedStyle.ssMaterial);
  set style(TSegmentedStyle v) => _set('style', v);

  /// Recuo de cada lado do texto, em pontos lógicos.
  double get cupertinoItemPadding => _num('cupertinoItemPadding', 8);
  set cupertinoItemPadding(double v) => _set('cupertinoItemPadding', v.isFinite && v >= 0 ? v : null);

  /// Recuo horizontal do controlo inteiro. Null conserva o do estilo nativo.
  double? get cupertinoOuterPadding => _get<double?>('cupertinoOuterPadding', null);
  set cupertinoOuterPadding(double? v) => _set('cupertinoOuterPadding', v != null && v.isFinite && v >= 0 ? v : null);

  /// Fundo da pista deslizante, independente da cor do segmento escolhido.
  Color? get cupertinoTrackColor => _get<Color?>('cupertinoTrackColor', null);
  set cupertinoTrackColor(Color? v) => _set('cupertinoTrackColor', v);

  /// Cor da seleção clássica e das letras das outras opções. Null usa o tema.
  Color? get selectedColor => radResolveColor(_get<Color?>('selectedColor', null));
  set selectedColor(Color? v) => _set('selectedColor', v);

  /// Cor da peça deslizante. Null conserva a cor nativa do SDK.
  Color? get thumbColor => radResolveColor(_get<Color?>('thumbColor', null));
  set thumbColor(Color? v) => _set('thumbColor', v);

  /// Só sobrepõe as partes da letra pedidas pelo conversor.
  bool get cupertinoInheritFont => _get('cupertinoInheritFont', false);
  set cupertinoInheritFont(bool v) => _set('cupertinoInheritFont', v);

  final Set<int> _multi = {};

  /// As opções escolhidas (com MultiSelect; sem ele, só a do ItemIndex).
  Set<int> get selectedIndexes => multiSelect ? Set.unmodifiable(_multi) : {if (itemIndex >= 0) itemIndex};
  set selectedIndexes(Set<int> v) {
    _multi
      ..clear()
      ..addAll(v);
    itemIndex = v.isEmpty ? -1 : (v.toList()..sort()).first;
    _changed(); // o ItemIndex pode não ter mudado
  }

  /// Os textos das opções escolhidas.
  List<String> get selectedItems => [
    for (final i in selectedIndexes.toList()..sort())
      if (i >= 0 && i < items.count) items[i],
  ];

  /// Texto da opção escolhida.
  String get text => (itemIndex >= 0 && itemIndex < items.count) ? items[itemIndex] : '';

  TNotifyEvent? onChange;

  /// Um toque na opção [i] (o guião --dartrad-drive usa-o): com MultiSelect liga ou desliga;
  /// sem ele, escolhe (e não faz nada se já for a escolhida). Corre o OnChange.
  void _choose(int i) {
    final n = items.count;
    if (i < 0 || i >= n) return;
    if (multiSelect) {
      final sel = selectedIndexes;
      selectedIndexes = sel.contains(i) ? ({...sel}..remove(i)) : {...sel, i};
    } else {
      if (itemIndex.clamp(0, n - 1) == i) return;
      itemIndex = i;
    }
    onChange?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final n = items.count;
    if (n == 0) return const SizedBox.shrink();
    final multi = multiSelect;
    final sel = multi
        ? {
            for (final i in _multi)
              if (i >= 0 && i < n) i,
          }
        : {itemIndex.clamp(0, n - 1)};
    // (os controlos do iOS exigem 2 ou mais opções; com uma só, a barra do DartRAD)
    if (style != TSegmentedStyle.ssMaterial && !multi && n >= 2) return _cupertinoBar(n, sel.first);
    if (flutterMetrics && !radClassic) return _flutterBar(context, n, sel, multi);
    return Align(
      alignment: Alignment.centerLeft,
      child: RadSegmentedBar(
        labels: [for (var i = 0; i < n; i++) items[i]],
        icons: icons,
        selected: sel,
        multiSelect: multi,
        showSelectedIcon: showSelectedIcon,
        style: textStyle,
        onTap: enabled
            ? (i) {
                if (multi) {
                  selectedIndexes = sel.contains(i) ? ({...sel}..remove(i)) : {...sel, i};
                } else {
                  if (sel.contains(i)) return; // já é a escolhida
                  itemIndex = i;
                }
                onChange?.call(this);
              }
            : null,
      ),
    );
  }

  /// O controlo segmentado do iOS (CupertinoSegmentedControl ou o deslizante), com o tamanho do componente.
  Widget _cupertinoBar(int n, int selected) {
    // (a letra só muda se o utilizador a mudou: o controlo do iOS pinta ele a cor do texto escolhido)
    final changedFont = _p.containsKey('fontSize') || fontColor != null || fontBold || fontWeight > 0;
    void pick(int i) {
      if (i == selected) return;
      itemIndex = i;
      onChange?.call(this);
    }

    final labelStyle = cupertinoInheritFont && fontColor != null && !_p.containsKey('fontSize') &&
            !fontBold && fontWeight == 0 && !fontItalic && fontName.isEmpty && fontLineHeight == 0 && fontLetterSpacing == 0
        ? TextStyle(color: fontColor)
        : changedFont ? textStyle : null;
    final inset = EdgeInsets.symmetric(horizontal: cupertinoItemPadding);
    final labels = <int, Widget>{
      for (var i = 0; i < n; i++) i: Padding(padding: inset, child: Text(items[i], style: labelStyle)),
    };
    final outer = cupertinoOuterPadding;
    final track = cupertinoTrackColor;
    final Widget bar;
    if (style == TSegmentedStyle.ssCupertinoSliding) {
      void pickSliding(int? value) => pick(value ?? selected);
      final thumb = thumbColor;
      if (outer == null && track == null) {
        bar = thumb == null
            ? CupertinoSlidingSegmentedControl<int>(groupValue: selected, children: labels, onValueChanged: pickSliding)
            : CupertinoSlidingSegmentedControl<int>(
                groupValue: selected, children: labels, onValueChanged: pickSliding, thumbColor: thumb);
      } else {
        final padding = EdgeInsets.symmetric(horizontal: outer ?? 3, vertical: 2);
        final background = track ?? CupertinoColors.tertiarySystemFill;
        bar = thumb == null
            ? CupertinoSlidingSegmentedControl<int>(
                groupValue: selected, children: labels, onValueChanged: pickSliding,
                padding: padding, backgroundColor: background)
            : CupertinoSlidingSegmentedControl<int>(
                groupValue: selected, children: labels, onValueChanged: pickSliding,
                padding: padding, backgroundColor: background, thumbColor: thumb);
      }
    } else {
      bar = CupertinoSegmentedControl<int>(
        groupValue: selected, children: labels, onValueChanged: pick,
        selectedColor: selectedColor,
        padding: outer == null ? null : EdgeInsets.symmetric(horizontal: outer),
      );
    }
    // O painel centra a caixa do seletor. Não ocupar a linha toda com espaço vazio à direita.
    final natural = flutterMetrics &&
        (_p['cupertinoItemPadding'] != null || outer != null ||
            (style == TSegmentedStyle.ssCupertinoSliding && track != null) || cupertinoInheritFont);
    return IgnorePointer(
      ignoring: !enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: Align(
          alignment: natural ? Alignment.center : Alignment.centerLeft,
          widthFactor: natural ? 1 : null,
          heightFactor: natural ? 1 : null,
          child: bar,
        ),
      ),
    );
  }

  /// O SegmentedButton do Flutter, com as medidas da plataforma (FlutterMetrics).
  Widget _flutterBar(BuildContext context, int n, Set<int> sel, bool multi) {
    final changedFont = _p.containsKey('fontSize') || fontColor != null || fontBold || fontWeight > 0;
    final bar = SegmentedButton<int>(
      segments: [
        for (var i = 0; i < n; i++)
          ButtonSegment<int>(
            value: i,
            label: Text(items[i]),
            icon: i < icons.length && icons[i] != null ? Icon(icons[i]) : null,
            enabled: enabled,
          ),
      ],
      selected: sel,
      multiSelectionEnabled: multi,
      emptySelectionAllowed: multi,
      showSelectedIcon: showSelectedIcon,
      style: changedFont ? ButtonStyle(textStyle: WidgetStatePropertyAll(textStyle)) : null,
      onSelectionChanged: enabled
          ? (v) {
              if (multi) {
                selectedIndexes = v;
              } else {
                itemIndex = v.first;
              }
              onChange?.call(this);
            }
          : null,
    );
    // O Align não pode ocupar a linha inteira quando a barra mede se os grupos cabem lado a lado.
    final group = parent;
    final outer = group?.parent;
    final compact = group is TFlowPanel &&
        (group.overflowBar || (group.contentWidth && outer is TFlowPanel && outer.overflowBar));
    // Com as Medidas Material 3, o Align fica com a largura da barra (widthFactor 1): numa coluna que
    // não estica, sem ele o Align enchia a coluna e a barra ficava à esquerda, onde o Flutter a centra
    // (material_ui/FormNavRailExample, x 132 em vez de 526,5 a 1280; m4-importador-1-3-29). Sem a
    // opção fica como estava, para os projetos que já existem.
    return Theme(
      data: _radFlutterDensity(Theme.of(context)),
      child: Align(alignment: Alignment.centerLeft, widthFactor: compact || _useM3Metrics ? 1 : null, child: bar),
    );
  }
}

/// A barra de botões segmentados do TSegmentedButton, com o aspeto do SegmentedButton do
/// Material 3. Enquanto cabem, os segmentos têm todos a largura do maior (como no Flutter).
/// Quando não cabem na largura dada, cada um fica com a largura do seu texto, e só os mais
/// compridos encolhem: o texto deles passa para duas linhas e, no limite, corta com reticências.
class RadSegmentedBar extends StatelessWidget {
  const RadSegmentedBar({
    super.key,
    required this.labels,
    required this.selected,
    required this.onTap,
    this.icons = const [],
    this.multiSelect = false,
    this.showSelectedIcon = true,
    this.style,
  });

  final List<String> labels;
  final List<IconData?> icons;
  final Set<int> selected;
  final bool multiSelect;
  final bool showSelectedIcon;
  final TextStyle? style;

  /// Tocar no segmento [index]; null = desligado.
  final ValueChanged<int>? onTap;

  static const _iconSize = 18.0, _iconGap = 8.0, _iconEnd = 4.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final on = onTap != null;
    final faint = scheme.onSurface.withValues(alpha: 0.12);
    final outline = on ? scheme.outline : faint;

    Widget segment(int i) {
      final picked = selected.contains(i);
      final icon = picked && showSelectedIcon ? Icons.check : (i < icons.length ? icons[i] : null);
      final fg = !on
          ? scheme.onSurface.withValues(alpha: 0.38)
          : picked
          ? scheme.onSecondaryContainer
          : scheme.onSurface;
      final text = Text(
        labels[i],
        style: style,
        maxLines: 2,
        textAlign: TextAlign.center,
        overflow: TextOverflow.ellipsis,
      );
      return Semantics(
        checked: picked,
        inMutuallyExclusiveGroup: !multiSelect,
        child: TextButton(
          onPressed: on ? () => onTap!(i) : null,
          style: ButtonStyle(
            backgroundColor: WidgetStatePropertyAll(picked && on ? scheme.secondaryContainer : Colors.transparent),
            foregroundColor: WidgetStatePropertyAll(fg),
            iconColor: WidgetStatePropertyAll(fg),
            overlayColor: WidgetStateProperty.resolveWith(
              (s) => s.contains(WidgetState.pressed) || s.contains(WidgetState.focused)
                  ? fg.withValues(alpha: 0.10)
                  : s.contains(WidgetState.hovered)
                  ? fg.withValues(alpha: 0.08)
                  : null,
            ),
            shape: const WidgetStatePropertyAll(RoundedRectangleBorder()),
            // As mesmas margens do Flutter: com ícone, mais 4 px do lado do texto.
            padding: WidgetStatePropertyAll(
              EdgeInsetsDirectional.only(start: 12, end: icon == null ? 12 : 12 + _iconEnd),
            ),
            minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: WidgetStatePropertyAll(theme.textTheme.labelLarge),
          ),
          child: icon == null
              ? text
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: _iconSize),
                    const SizedBox(width: _iconGap),
                    Flexible(child: text),
                  ],
                ),
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: const ShapeDecoration(shape: StadiumBorder()),
      foregroundDecoration: ShapeDecoration(
        shape: StadiumBorder(side: BorderSide(color: outline)),
      ),
      child: _RadSegmentsRow(
        dividerColor: outline,
        textDirection: Directionality.of(context),
        // Com o ✓ ligado, um segmento sem ícone guarda o lugar dele: quando as larguras
        // seguem o texto, escolher outra opção não as faz saltar.
        reserve: [
          for (var i = 0; i < labels.length; i++)
            showSelectedIcon && !selected.contains(i) && (i >= icons.length || icons[i] == null)
                ? _iconSize + _iconGap + _iconEnd
                : 0.0,
        ],
        children: [for (var i = 0; i < labels.length; i++) segment(i)],
      ),
    );
  }
}

class _RadSegmentsRow extends MultiChildRenderObjectWidget {
  const _RadSegmentsRow({
    required this.dividerColor,
    required this.textDirection,
    required this.reserve,
    required super.children,
  });
  final Color dividerColor;
  final TextDirection textDirection;
  final List<double> reserve;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderRadSegments(dividerColor, textDirection, reserve);

  @override
  void updateRenderObject(BuildContext context, covariant _RenderRadSegments renderObject) {
    renderObject
      ..dividerColor = dividerColor
      ..textDirection = textDirection
      ..reserve = reserve;
  }
}

class _RadSegmentData extends ContainerBoxParentData<RenderBox> {}

class _RenderRadSegments extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RadSegmentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RadSegmentData> {
  _RenderRadSegments(this._dividerColor, this._textDirection, this._reserve);

  Color _dividerColor;
  set dividerColor(Color v) {
    if (v == _dividerColor) return;
    _dividerColor = v;
    markNeedsPaint();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection v) {
    if (v == _textDirection) return;
    _textDirection = v;
    markNeedsLayout();
  }

  List<double> _reserve;
  set reserve(List<double> v) {
    if (listEquals(v, _reserve)) return;
    _reserve = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RadSegmentData) child.parentData = _RadSegmentData();
  }

  /// A largura de cada segmento para caberem em [maxWidth].
  List<double> _widths(double maxWidth) {
    final kids = getChildrenAsList();
    final n = kids.length;
    if (n == 0) return const [];
    final natural = [for (final k in kids) k.getMaxIntrinsicWidth(double.infinity)];
    // Cabem todos com a largura do maior: iguais, como no SegmentedButton do Flutter.
    final widest = natural.reduce(math.max);
    if (widest * n <= maxWidth) return List.filled(n, widest);
    // Não cabem iguais: cada um com a largura do seu conteúdo…
    final wanted = [for (var i = 0; i < n; i++) natural[i] + (i < _reserve.length ? _reserve[i] : 0)];
    if (wanted.reduce((a, b) => a + b) <= maxWidth) return wanted;
    // …e, se nem assim, os mais compridos encolhem até um teto comum; os curtos ficam inteiros.
    final sorted = [...wanted]..sort();
    var left = maxWidth, cap = 0.0;
    for (var i = 0; i < n; i++) {
      final share = left / (n - i);
      if (sorted[i] > share) {
        cap = share;
        break;
      }
      left -= sorted[i];
    }
    return [for (final w in wanted) math.min(w, cap)];
  }

  double _height(List<double> widths) {
    var h = 0.0, i = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      h = math.max(h, c.getMaxIntrinsicHeight(widths[i++]));
    }
    return h;
  }

  @override
  double computeMinIntrinsicWidth(double height) => computeMaxIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) => _widths(double.infinity).fold(0, (a, b) => a + b);

  @override
  double computeMinIntrinsicHeight(double width) => computeMaxIntrinsicHeight(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _height(_widths(width));

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final widths = _widths(constraints.maxWidth);
    return constraints.constrain(Size(widths.fold(0, (a, b) => a + b), _height(widths)));
  }

  @override
  void performLayout() {
    final widths = _widths(constraints.maxWidth);
    final total = widths.fold<double>(0, (a, b) => a + b);
    final h = constraints.constrainHeight(_height(widths));
    var x = 0.0, i = 0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final w = widths[i++];
      c.layout(BoxConstraints.tightFor(width: w, height: h), parentUsesSize: true);
      (c.parentData! as _RadSegmentData).offset = Offset(_textDirection == TextDirection.rtl ? total - x - w : x, 0);
      x += w;
    }
    size = constraints.constrain(Size(total, h));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
    final line = Paint()
      ..color = _dividerColor
      ..strokeWidth = 1;
    // Um traço entre cada dois segmentos.
    for (var c = firstChild; c != null; c = childAfter(c)) {
      final dx = (c.parentData! as _RadSegmentData).offset.dx;
      if (dx <= 0) continue;
      context.canvas.drawLine(offset + Offset(dx, 0), offset + Offset(dx, size.height), line);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

class _ClassicButton extends StatefulWidget {
  const _ClassicButton({
    required this.caption,
    required this.enabled,
    required this.face,
    required this.style,
    required this.onPressed,
  });
  final String caption;
  final bool enabled;
  final Color face;
  final TextStyle style;
  final VoidCallback onPressed;

  @override
  State<_ClassicButton> createState() => _ClassicButtonState();
}

class _ClassicButtonState extends State<_ClassicButton> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: widget.enabled ? (_) => _set(true) : null,
    onTapUp: (_) => _set(false),
    onTapCancel: () => _set(false),
    onTap: widget.enabled ? widget.onPressed : null,
    child: CustomPaint(
      foregroundPainter: _BevelPainter(sunken: _down),
      child: Container(
        color: widget.face,
        alignment: Alignment.center,
        padding: _down ? const EdgeInsets.only(left: 2, top: 2) : EdgeInsets.zero,
        child: Text(
          widget.caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: widget.enabled ? widget.style : widget.style.copyWith(color: _cl3DShadow),
        ),
      ),
    ),
  );
}

/// Caixa de texto ao estilo Windows clássico (moldura afundada).
Widget _classicField(TControl c, Widget field) =>
    radBevel(sunken: true, color: c.enabled ? (c.color ?? clWindow) : clClassicFace, child: field);

InputDecoration _classicDecoration(String hint) => InputDecoration(
  isCollapsed: true,
  border: InputBorder.none,
  counterText: '',
  hintText: hint.isEmpty ? null : hint,
  contentPadding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
);

/// Texto de erro e de ajuda por baixo de um campo (TEdit, TMemo, TDateEdit, TTimeEdit).
mixin TFieldInfo on TControl {
  /// Mensagem de erro por baixo do campo, a vermelho ('' = sem erro). Põe-na ao
  /// validar (por ex. no OnChange ou ao gravar) e limpa-a quando ficar certo.
  String get errorText => _get('errorText', '');
  set errorText(String v) => _set('errorText', v);

  /// Texto de ajuda por baixo do campo ('' = nenhum).
  String get helperText => _tx('helperText', _get('helperText', ''));
  set helperText(String v) => _set('helperText', v);
}

/// A moldura, o fundo, o raio e a margem interior dos campos com FlutterMetrics (TEdit e TMemo), com
/// os valores do TextField do Flutter quando não são dados.
mixin TFieldM3 on TControl {
  /// Moldura à volta do campo (o OutlineInputBorder do Flutter), em vez do sublinhado. Com FlutterMetrics.
  bool get outlined => _get('outlined', false);
  set outlined(bool v) => _set('outlined', v);

  /// Fundo cheio (o filled do Flutter), com a cor do tema (ou a Color). Com FlutterMetrics.
  bool get filled => _get('filled', false);
  set filled(bool v) => _set('filled', v);

  /// O raio dos cantos da moldura, em píxeis (-1 = o do Flutter, 4). Com FlutterMetrics e Outlined.
  num get borderRadius => _get<num>('borderRadius', -1);
  set borderRadius(num v) => _set('borderRadius', v);

  /// A margem interior, em píxeis, igual nos quatro lados (o contentPadding do Flutter; -1 = a do
  /// Flutter). Com FlutterMetrics.
  num get contentPadding => _get<num>('contentPadding', -1);
  set contentPadding(num v) => _set('contentPadding', v);

  /// A margem interior de cada lado, em píxeis (como o EdgeInsets.only e o symmetric do Flutter).
  /// -1 = a do [contentPadding] ou, sem ele, a que o Flutter põe nesse lado. Com FlutterMetrics.
  num get contentPaddingLeft => _get<num>('contentPaddingLeft', -1);
  set contentPaddingLeft(num v) => _set('contentPaddingLeft', v);
  num get contentPaddingTop => _get<num>('contentPaddingTop', -1);
  set contentPaddingTop(num v) => _set('contentPaddingTop', v);
  num get contentPaddingRight => _get<num>('contentPaddingRight', -1);
  set contentPaddingRight(num v) => _set('contentPaddingRight', v);
  num get contentPaddingBottom => _get<num>('contentPaddingBottom', -1);
  set contentPaddingBottom(num v) => _set('contentPaddingBottom', v);

  /// Se a letra foi mudada no componente (tamanho, cor, negrito, itálico ou tipo): com FlutterMetrics,
  /// sem mudança, o campo fica com a letra do TextField do Flutter.
  bool get _fontChanged =>
      _p.containsKey('fontSize') ||
      fontColor != null ||
      fontBold ||
      fontWeight > 0 ||
      fontItalic ||
      fontName.isNotEmpty;
}

/// O InputDecoration dos campos com FlutterMetrics: o do TextField do Flutter, com o que o campo dá.
InputDecoration _flutterDecoration(TControl c, {required String hint, required String label}) {
  final info = c is TFieldInfo ? c : null;
  final m3 = c is TFieldM3 ? c : null;
  final outlined = m3?.outlined ?? false;
  final filled = (m3?.filled ?? false) || c.color != null;
  final radius = (m3?.borderRadius ?? -1) >= 0 ? m3!.borderRadius.toDouble() : _radCorner;
  final pad = m3 == null ? null : _fieldPadding(m3, outlined: outlined, filled: filled);
  return InputDecoration(
    hintText: hint.isEmpty ? null : hint,
    labelText: label.isEmpty ? null : label,
    errorText: (info == null || info.errorText.isEmpty) ? null : info.errorText,
    helperText: (info == null || info.helperText.isEmpty) ? null : info.helperText,
    // Como no campo denso: a ajuda e o erro compridos partem em até 3 linhas.
    helperMaxLines: 3,
    errorMaxLines: 3,
    fillColor: c.color,
    filled: filled ? true : null,
    contentPadding: pad,
    border: outlined ? OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(radius))) : null,
  );
}

/// A margem interior do campo: cada lado dado (>= 0) ganha; os outros ficam com o ContentPadding
/// ou, sem ele, com os do InputDecorator do Material 3 nesta variante (com moldura 12/20/12/12,
/// cheio 12/8/12/8, sublinhado 0/8/0/8). Nada dado: null, e o Flutter põe a dele.
EdgeInsets? _fieldPadding(TFieldM3 m3, {required bool outlined, required bool filled}) {
  final sides = [m3.contentPaddingLeft, m3.contentPaddingTop, m3.contentPaddingRight, m3.contentPaddingBottom];
  final all = m3.contentPadding;
  if (all < 0 && sides.every((s) => s < 0)) return null;
  final flutter = outlined
      ? const [12.0, 20.0, 12.0, 12.0]
      : filled
      ? const [12.0, 8.0, 12.0, 8.0]
      : const [0.0, 8.0, 0.0, 8.0];
  double side(int i) => sides[i] >= 0 ? sides[i].toDouble() : (all >= 0 ? all.toDouble() : flutter[i]);
  return EdgeInsets.fromLTRB(side(0), side(1), side(2), side(3));
}

InputDecoration _boxDecoration(TControl c, {String? hint, String? label, bool multi = false, bool counter = false}) {
  final vPad = multi ? 6.0 : math.max(0.0, (c.height - c.fontSize * 1.3) / 2 - 1);
  final info = c is TFieldInfo ? c : null;
  return InputDecoration(
    isDense: true,
    counterText: counter ? null : '',
    hintText: (hint == null || hint.isEmpty) ? null : hint,
    labelText: (label == null || label.isEmpty) ? null : label,
    errorText: (info == null || info.errorText.isEmpty) ? null : info.errorText,
    helperText: (info == null || info.helperText.isEmpty) ? null : info.helperText,
    helperMaxLines: 3,
    errorMaxLines: 3,
    filled: true,
    fillColor: c.color ?? _radScheme?.surface ?? clWindow,
    contentPadding: EdgeInsets.symmetric(horizontal: 6, vertical: vPad),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(_radCorner)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(_radCorner),
      borderSide: BorderSide(color: _radScheme?.outline ?? const Color(0xFF9AA0A6)),
    ),
  );
}

/// Campo com máscara durante a edição. Text conserva os separadores.
class TMaskEdit extends TEdit {
  @override
  String get className => 'TMaskEdit';

  String get editMask => _get('editMask', '');
  set editMask(String v) => _set('editMask', v);

  @override
  List<TextInputFormatter>? get _inputFormatters => editMask.isEmpty ? null : [_EditMaskFormatter(editMask)];
}

class _EditMaskFormatter extends TextInputFormatter {
  _EditMaskFormatter(this.mask);
  final String mask;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (!newValue.composing.isCollapsed) return newValue;
    final input = newValue.text;
    final output = StringBuffer();
    var pos = 0;
    var caret = 0;
    var cursor = 0;
    while (pos < mask.length && cursor < input.length) {
      final token = mask[pos];
      final char = input[cursor];
      final c = input.codeUnitAt(cursor);
      final digit = c >= 48 && c <= 57;
      final letter = (c >= 65 && c <= 90) || (c >= 97 && c <= 122);
      final accepts = switch (token) {
        '0' || '#' => digit,
        'L' => letter,
        'A' => digit || letter,
        _ => null,
      };
      if (accepts == null) {
        output.write(token);
        pos++;
        if (char != token) continue;
      } else if (accepts) {
        output.write(char);
        pos++;
      }
      cursor++;
      if (cursor <= newValue.selection.extentOffset) caret = output.length;
    }
    final result = output.toString();
    if (result == input) return newValue;
    return TextEditingValue(text: result, selection: TextSelection.collapsed(offset: caret));
  }
}

class TEdit extends TControl with TFieldInfo, TFieldM3, TAutoHeight {
  List<TextInputFormatter>? get _inputFormatters => null;

  @override
  String get className => 'TEdit';

  bool get _naturalField => flutterMetrics && !radClassic && className == 'TEdit' && _p['height'] == null;

  // Sem medidor (âncoras verticais, seleção no designer), usar a altura do modelo.
  @override
  double get height => _naturalField && _useM3Metrics ? 56 : super.height;

  bool get _measureInLayout => _naturalField &&
      (align == TAlign.alTop || align == TAlign.alBottom ||
          (align == TAlign.alNone && !(anchors.contains(TAnchorKind.akTop) && anchors.contains(TAnchorKind.akBottom))));

  final TextEditingController controller = TextEditingController();

  String get text => controller.text;
  set text(String v) {
    if (controller.text != v) controller.text = v;
  }

  String get textHint => _tx('textHint', _get('textHint', ''));
  set textHint(String v) => _set('textHint', v);

  /// Rótulo do campo: fica dentro dele enquanto está vazio e sobe para a borda quando se escreve
  /// (o labelText do Flutter). '' = nenhum.
  String get labelText => _tx('labelText', _get('labelText', ''));
  set labelText(String v) => _set('labelText', v);

  /// As medidas do TextField do Flutter (Material 3), com a densidade que o Flutter dá por
  /// omissão na plataforma: letra bodyLarge, margens e altura do tema (no telemóvel, 56 px com
  /// rótulo). Desligado (o habitual), o campo é denso, com contorno e a letra do componente.
  bool get flutterMetrics => _get('flutterMetrics', false);
  set flutterMetrics(bool v) => _set('flutterMetrics', v);
  bool get password => _get('password', false);
  set password(bool v) => _set('password', v);
  bool get readOnly => _get('readOnly', false);
  set readOnly(bool v) => _set('readOnly', v);
  int get maxLength => _int('maxLength', 0);
  set maxLength(int v) => _set('maxLength', v);

  /// Com MaxLength, mostra o contador por baixo do campo, à direita ("0/120", como o TextField do
  /// Flutter por omissão). Desligado (o habitual), o limite conta mas não se vê.
  bool get showCounter => _get('showCounter', false);
  set showCounter(bool v) => _set('showCounter', v);

  /// Se o contador aparece (ShowCounter com um MaxLength).
  bool get _counter => showCounter && maxLength > 0;

  /// Que teclado aparece no telemóvel (números, email, endereço web, telefone).
  TKeyboardType get keyboardType => _get('keyboardType', TKeyboardType.ktText);
  set keyboardType(TKeyboardType v) => _set('keyboardType', v);

  TNotifyEvent? onChange;

  /// Acontece ao carregar em Enter (ou no botão "ir" do teclado do telemóvel), por ex.
  /// para pesquisar ou entrar sem tocar no botão.
  TNotifyEvent? onSubmit;

  void clear() => text = '';
  void selectAll() => controller.selection = TextSelection(baseOffset: 0, extentOffset: controller.text.length);

  @override
  void setProperty(String prop, Object? value) {
    if (prop == 'text') {
      text = value as String? ?? '';
      return;
    }
    super.setProperty(prop, value);
  }

  /// Ícone no início do campo (o prefixIcon do Flutter, por ex. search). null = nenhum.
  IconData? get prefixIcon => _get<IconData?>('prefixIcon', null);
  set prefixIcon(IconData? v) => _set('prefixIcon', v);

  /// Ícone no fim do campo (o suffixIcon, por ex. clear). Com OnSuffixClick passa a botão.
  IconData? get suffixIcon => _get<IconData?>('suffixIcon', null);
  set suffixIcon(IconData? v) => _set('suffixIcon', v);

  /// Com Password, um olho no fim do campo mostra e esconde a palavra-passe (ganha ao SuffixIcon).
  bool get passwordToggle => _get('passwordToggle', false);
  set passwordToggle(bool v) => _set('passwordToggle', v);

  /// O toque no ícone do fim (SuffixIcon), por ex. para limpar o campo.
  TNotifyEvent? onSuffixClick;

  /// Com PasswordToggle: se a palavra-passe está à vista (não muda o Password).
  bool _revealed = false;

  /// Os ícones do início e do fim; o tamanho mínimo do campo denso não muda por causa deles.
  (Widget?, Widget?) _icons(bool fm) {
    final pre = prefixIcon == null ? null : Icon(prefixIcon);
    Widget? suf;
    if (password && passwordToggle) {
      suf = IconButton(
        icon: Icon(_revealed ? Icons.visibility_off : Icons.visibility),
        visualDensity: fm ? null : VisualDensity.compact,
        onPressed: () {
          _revealed = !_revealed;
          _changed();
        },
      );
    } else if (suffixIcon != null) {
      suf = onSuffixClick == null
          ? Icon(suffixIcon)
          : IconButton(
              icon: Icon(suffixIcon),
              visualDensity: fm ? null : VisualDensity.compact,
              onPressed: enabled ? () => onSuffixClick?.call(this) : null,
            );
    }
    return (pre, suf);
  }

  @override
  Widget createWidget(BuildContext context) {
    final fm = flutterMetrics && !radClassic;
    final (pre, suf) = _icons(fm);
    // No campo denso os ícones não o fazem crescer (o Flutter dá-lhes 48 px de mínimo).
    const denseIcon = BoxConstraints(minWidth: 32, minHeight: 0);
    final field = TextField(
      controller: controller,
      inputFormatters: _inputFormatters,
      obscureText: password && !(passwordToggle && _revealed),
      readOnly: readOnly,
      maxLength: maxLength > 0 ? maxLength : null,
      keyboardType: switch (keyboardType) {
        TKeyboardType.ktNumber => TextInputType.number,
        TKeyboardType.ktDecimal => const TextInputType.numberWithOptions(decimal: true),
        TKeyboardType.ktEmail => TextInputType.emailAddress,
        TKeyboardType.ktUrl => TextInputType.url,
        TKeyboardType.ktPhone => TextInputType.phone,
        TKeyboardType.ktText => TextInputType.text,
      },
      autofillHints: switch (keyboardType) {
        TKeyboardType.ktEmail => const [AutofillHints.email],
        TKeyboardType.ktPhone => const [AutofillHints.telephoneNumber],
        _ => null,
      },
      style: fm && !_fontChanged ? null : textStyle,
      textAlignVertical: fm ? null : TextAlignVertical.center,
      onChanged: (_) => onChange?.call(this),
      textInputAction: onSubmit != null ? TextInputAction.go : null,
      onSubmitted: onSubmit == null ? null : (_) => onSubmit?.call(this),
      decoration: radClassic
          ? _classicDecoration(textHint)
          : fm
          ? _flutterDecoration(this, hint: textHint, label: labelText).copyWith(
              counterText: maxLength > 0 && !_counter ? '' : null,
              prefixIcon: pre,
              suffixIcon: suf,
            )
          : pre == null && suf == null
          ? _boxDecoration(this, hint: textHint, label: labelText, counter: _counter)
          : _boxDecoration(this, hint: textHint, label: labelText, counter: _counter).copyWith(
              prefixIcon: pre,
              suffixIcon: suf,
              prefixIconConstraints: pre == null ? null : denseIcon,
              suffixIconConstraints: suf == null ? null : denseIcon,
            ),
    );
    if (fm) return Theme(data: _radFlutterDensity(Theme.of(context)), child: field);
    if (!radClassic) return field;
    return _classicField(this, Align(alignment: Alignment.centerLeft, child: field));
  }
}

class TMemo extends TControl with TFieldInfo, TFieldM3, TAutoHeight {
  TMemo() {
    _lines = TStrings(_linesChanged);
    _p['lines'] = _lines;
    controller.addListener(_controllerChanged);
  }

  @override
  String get className => 'TMemo';

  late final TStrings _lines;
  final TextEditingController controller = TextEditingController();
  bool _sync = false;

  TStrings get lines => _lines;
  String get text => controller.text;
  set text(String v) => _lines.text = v;

  bool get readOnly => _get('readOnly', false);
  set readOnly(bool v) => _set('readOnly', v);
  int get maxLength => _int('maxLength', 0);
  set maxLength(int v) => _set('maxLength', v);

  /// Texto de ajuda, esbatido, enquanto a caixa está vazia (o hintText do Flutter). '' = nenhum.
  String get textHint => _tx('textHint', _get('textHint', ''));
  set textHint(String v) => _set('textHint', v);

  /// Rótulo do campo: fica dentro dele enquanto está vazio e sobe para a borda quando se escreve
  /// (o labelText do Flutter). '' = nenhum.
  String get labelText => _tx('labelText', _get('labelText', ''));
  set labelText(String v) => _set('labelText', v);

  /// Num contentor que flui, a caixa cresce com o texto (padrão: não, usa o Height).
  @override
  bool get autoSize => _get('autoSize', false);

  /// Linhas mínimas e máximas quando cresce com o texto (MaxLines 0 = sem limite).
  int get minLines => _int('minLines', 3);
  set minLines(int v) => _set('minLines', v);
  int get maxLines => _int('maxLines', 0);
  set maxLines(int v) => _set('maxLines', v);

  /// As medidas do TextField do Flutter (Material 3), como no TEdit: sem o campo denso, com a
  /// moldura, o fundo, o raio e a margem que se derem (Outlined, Filled, BorderRadius, ContentPadding).
  bool get flutterMetrics => _get('flutterMetrics', false);
  set flutterMetrics(bool v) => _set('flutterMetrics', v);

  /// Com MaxLength, mostra o contador por baixo do campo ("0/200"), como o TEdit e o TextField do Flutter.
  bool get showCounter => _get('showCounter', false);
  set showCounter(bool v) => _set('showCounter', v);
  bool get _counter => showCounter && maxLength > 0;

  TNotifyEvent? onChange;

  void clear() => _lines.clear();

  void _linesChanged() {
    if (_sync) return;
    _sync = true;
    controller.text = _lines.text;
    _sync = false;
  }

  void _controllerChanged() {
    if (_sync) return;
    _sync = true;
    _lines._setSilently(controller.text.isEmpty ? [] : controller.text.split('\n'));
    _sync = false;
  }

  @override
  Widget createWidget(BuildContext context) {
    // Com AutoSize, num contentor que flui, a caixa cresce com o texto (de
    // MinLines até MaxLines); senão enche o Height e desliza por dentro.
    final fm = flutterMetrics && !radClassic;
    return LayoutBuilder(
      builder: (context, cons) {
        final grow = autoSize && !cons.hasBoundedHeight;
        final field = TextField(
          controller: controller,
          readOnly: readOnly,
          minLines: grow ? math.max(1, minLines) : null,
          maxLines: grow ? (maxLines > 0 ? math.max(maxLines, minLines) : null) : null,
          expands: !grow,
          maxLength: maxLength > 0 ? maxLength : null,
          keyboardType: TextInputType.multiline,
          textAlignVertical: TextAlignVertical.top,
          style: fm && !_fontChanged ? null : textStyle,
          onChanged: (_) => onChange?.call(this),
          decoration: radClassic
              ? _classicDecoration(textHint)
              : fm
              ? _flutterDecoration(this, hint: textHint, label: labelText).copyWith(counterText: _counter ? null : '')
              : _boxDecoration(this, hint: textHint, label: labelText, multi: true, counter: _counter),
        );
        if (fm) return Theme(data: _radFlutterDensity(Theme.of(context)), child: field);
        return radClassic ? _classicField(this, field) : field;
      },
    );
  }
}

/// Calendário de mês embutido, sem abrir uma caixa de diálogo.
class TCalendar extends TControl {
  @override
  String get className => 'TCalendar';

  String get firstDate => _get('firstDate', '');
  set firstDate(String v) => _set('firstDate', v);
  String get lastDate => _get('lastDate', '');
  set lastDate(String v) => _set('lastDate', v);
  TNotifyEvent? onChange;

  DateTime get _first => DateUtils.dateOnly(DateTime.tryParse(firstDate) ?? DateTime(1900));
  DateTime get _last {
    final end = DateUtils.dateOnly(DateTime.tryParse(lastDate) ?? DateTime(2100, 12, 31));
    return end.isBefore(_first) ? _first : end;
  }

  DateTime get date {
    final day = DateUtils.dateOnly(DateTime.tryParse(_get('dateText', '')) ?? DateTime.now());
    if (day.isBefore(_first)) return _first;
    return day.isAfter(_last) ? _last : day;
  }
  set date(DateTime v) => dateText = v.toIso8601String().split('T').first;
  String get dateText => date.toIso8601String().split('T').first;
  set dateText(String v) => _set('dateText', v);

  @override
  Widget createWidget(BuildContext context) {
    final selected = date;
    return Container(
      color: color,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 340, height: 330,
          child: CalendarDatePicker(
            key: ValueKey((selected, _first, _last)),
            initialDate: selected,
            firstDate: _first,
            lastDate: _last,
            onDateChanged: (day) {
              if (DateUtils.isSameDay(day, date)) return;
              date = day;
              onChange?.call(this);
            },
          ),
        ),
      ),
    );
  }
}

/// Escolher uma data: mostra a data no formato da língua da aplicação e abre o
/// calendário ao tocar. No inspetor DateText = 'AAAA-MM-DD'; em código usa `date`.
class TDateEdit extends TControl with TFieldInfo, TAutoHeight {
  @override
  String get className => 'TDateEdit';

  /// A data como texto ISO ('2026-12-04'); '' = sem data.
  String get dateText => _get('dateText', '');
  set dateText(String v) => _set('dateText', v);

  /// A data escolhida (null = nenhuma).
  DateTime? get date => DateTime.tryParse(dateText);
  set date(DateTime? d) => dateText = _iso(d);

  /// Com Range, DateText é o início e EndDateText o fim, ambos inclusivos.
  bool get range => _get('range', false);
  set range(bool v) => _set('range', v);
  String get endDateText => _get('endDateText', '');
  set endDateText(String v) => _set('endDateText', v);
  DateTime? get endDate => DateTime.tryParse(endDateText);
  set endDate(DateTime? d) => endDateText = _iso(d);

  static String _iso(DateTime? d) => d == null
      ? ''
      : '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Primeira e última data que se podem escolher ('AAAA-MM-DD'; '' = 1900 / 2100).
  String get firstDate => _get('firstDate', '');
  set firstDate(String v) => _set('firstDate', v);
  String get lastDate => _get('lastDate', '');
  set lastDate(String v) => _set('lastDate', v);

  String get textHint => _tx('textHint', _get('textHint', ''));
  set textHint(String v) => _set('textHint', v);
  bool get readOnly => _get('readOnly', false);
  set readOnly(bool v) => _set('readOnly', v);

  /// Mostra um × para apagar a data.
  bool get allowClear => _get('allowClear', true);
  set allowClear(bool v) => _set('allowClear', v);

  /// Acontece quando a data muda (escolhida ou apagada).
  TNotifyEvent? onChange;

  Future<void> _pick(BuildContext context) async {
    final first = DateTime.tryParse(firstDate) ?? DateTime(1900);
    final last = DateTime.tryParse(lastDate) ?? DateTime(2100);
    if (range) {
      final min = DateUtils.dateOnly(first);
      final max = DateUtils.dateOnly(last);
      if (max.isBefore(min)) return;
      final start = date;
      final end = endDate;
      final valid = start != null && end != null && !start.isBefore(min) &&
          !end.isBefore(start) && !DateUtils.dateOnly(end).isAfter(max);
      final picked = await showDateRangePicker(
        context: context,
        firstDate: min,
        lastDate: max,
        initialDateRange: valid ? DateTimeRange(start: start, end: end) : null,
      );
      if (picked == null) return;
      date = picked.start;
      endDate = picked.end;
      onChange?.call(this);
      return;
    }
    var initial = date ?? DateTime.now();
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;
    final r = await showDatePicker(context: context, initialDate: initial, firstDate: first, lastDate: last);
    if (r != null) {
      date = r;
      onChange?.call(this);
    }
  }

  @override
  Widget createWidget(BuildContext context) {
    final d = date;
    final end = range ? endDate : null;
    final format = MaterialLocalizations.of(context).formatCompactDate;
    final text = d == null ? '' : end == null ? format(d) : '${format(d)} – ${format(end)}';
    return _pickerField(
      this,
      context,
      text: text,
      hint: textHint,
      icon: Icons.calendar_today_outlined,
      canClear: allowClear && (d != null || end != null),
      readOnly: readOnly,
      onTap: () => _pick(context),
      onClear: () {
        date = null;
        if (range) endDate = null;
        onChange?.call(this);
      },
    );
  }
}

/// Escolher uma hora: mostra a hora no formato do sistema e abre o relógio ao
/// tocar. No inspetor TimeText = 'HH:MM' (24 h); em código usa `time`.
class TTimeEdit extends TControl with TFieldInfo, TAutoHeight {
  @override
  String get className => 'TTimeEdit';

  /// A hora como texto ('19:30'); '' = sem hora.
  String get timeText => _get('timeText', '');
  set timeText(String v) => _set('timeText', v);

  /// A hora escolhida (null = nenhuma).
  TimeOfDay? get time {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(timeText.trim());
    if (m == null) return null;
    final h = int.parse(m[1]!), mi = int.parse(m[2]!);
    return h < 24 && mi < 60 ? TimeOfDay(hour: h, minute: mi) : null;
  }

  set time(TimeOfDay? t) =>
      timeText = t == null ? '' : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String get textHint => _tx('textHint', _get('textHint', ''));
  set textHint(String v) => _set('textHint', v);
  bool get readOnly => _get('readOnly', false);
  set readOnly(bool v) => _set('readOnly', v);
  bool get allowClear => _get('allowClear', true);
  set allowClear(bool v) => _set('allowClear', v);

  /// Acontece quando a hora muda (escolhida ou apagada).
  TNotifyEvent? onChange;

  @override
  Widget createWidget(BuildContext context) {
    final t = time;
    final text = t == null
        ? ''
        : MaterialLocalizations.of(context)
              .formatTimeOfDay(t, alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    return _pickerField(
      this,
      context,
      text: text,
      hint: textHint,
      icon: Icons.schedule,
      canClear: allowClear && t != null,
      readOnly: readOnly,
      onTap: () async {
        final r = await showTimePicker(context: context, initialTime: time ?? TimeOfDay.now());
        if (r != null) {
          time = r;
          onChange?.call(this);
        }
      },
      onClear: () {
        time = null;
        onChange?.call(this);
      },
    );
  }
}

/// Campo que se toca para escolher (data/hora): a caixa igual à do TEdit, o
/// valor, o × para apagar e o ícone.
Widget _pickerField(
  TControl c,
  BuildContext context, {
  required String text,
  required String hint,
  required IconData icon,
  required bool canClear,
  required bool readOnly,
  required VoidCallback onTap,
  required VoidCallback onClear,
}) {
  final s = Theme.of(context).colorScheme;
  final active = c.enabled && !readOnly;
  final deco = _boxDecoration(c, hint: hint).copyWith(
    suffixIcon: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (canClear && active)
          IconButton(
            tooltip: 'Apagar',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.close, size: 18),
            onPressed: onClear,
          ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Icon(icon, size: 18, color: s.onSurfaceVariant),
        ),
      ],
    ),
  );
  return InkWell(
    onTap: active ? onTap : null,
    borderRadius: BorderRadius.circular(_radCorner),
    child: InputDecorator(
      decoration: deco,
      isEmpty: text.isEmpty,
      child: Text(text, style: c.textStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
    ),
  );
}

/// Opções independentes. As posições começam em zero.
class TCheckGroup extends TControl with TAutoHeight {
  @override
  String get className => 'TCheckGroup';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  int get columns => _int('columns', 1);
  set columns(int v) => _set('columns', v);
  TStrings get items => _strings('items');
  int _last = -1;
  int get itemIndex => _last < items.count ? _last : -1;

  Set<int> get _selected {
    final result = <int>{};
    for (final part in _get('checkedIndices', '').split(',')) {
      final i = int.tryParse(part.trim(), radix: 10);
      if (i != null && i >= 0 && i < items.count) result.add(i);
    }
    return result;
  }

  String get checkedIndices => (_selected.toList()..sort()).join(',');
  set checkedIndices(String v) => _set('checkedIndices', v);

  bool isChecked(int index) => _selected.contains(index);

  void setChecked(int index, bool value) {
    if (index < 0 || index >= items.count) return;
    final selected = _selected;
    if (value) {
      selected.add(index);
    } else {
      selected.remove(index);
    }
    checkedIndices = (selected.toList()..sort()).join(',');
  }

  @override
  Widget createWidget(BuildContext context) {
    final selected = _selected;
    final style = textStyle.copyWith(color: fontColor ?? Theme.of(context).colorScheme.onSurface);
    final n = items.count;
    final cols = columns.clamp(1, math.max(1, n));
    final rows = (n / cols).ceil();

    void toggle(int i) {
      if (!enabled || i >= items.count) return;
      _last = i;
      setChecked(i, !isChecked(i));
      click();
    }

    Widget option(int i, double cellWidth) {
      if (i >= n) return const SizedBox.shrink();
      return MergeSemantics(
        child: InkWell(
          onTap: enabled ? () => toggle(i) : null,
          canRequestFocus: false,
          child: Row(children: [
            SizedBox(
              width: math.min(40.0, cellWidth),
              height: 40,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Checkbox(
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  value: selected.contains(i),
                  onChanged: enabled ? (_) => toggle(i) : null,
                ),
              ),
            ),
            Expanded(child: Text(_tr(items[i]), style: style)),
          ]),
        ),
      );
    }

    return Container(
      color: color,
      child: CustomPaint(
        foregroundPainter: _GroupBoxPainter(caption, style),
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, fontSize + 8, 8, 6),
          child: LayoutBuilder(builder: (context, bounds) {
            final cellWidth = (bounds.hasBoundedWidth ? bounds.maxWidth : width) / cols;
            return ListView.builder(
              primary: false,
              shrinkWrap: !bounds.hasBoundedHeight,
              padding: EdgeInsets.zero,
              itemCount: rows,
              itemBuilder: (context, row) => Row(children: [
                for (var col = 0; col < cols; col++)
                  SizedBox(width: cellWidth, child: option(col * rows + row, cellWidth)),
              ]),
            );
          }),
        ),
      ),
    );
  }
}

class TCheckBox extends TControl with TAutoHeight {
  @override
  String get className => 'TCheckBox';

  @override
  bool get usesOptionWidth => className == 'TCheckBox' && _useM3Metrics && _p['width'] == null && caption.isEmpty;

  @override
  double get width => usesOptionWidth ? kMinInteractiveDimension : super.width;

  // Com medidas do Flutter e sem Height, a área de toque cabe também na posição fixa.
  // A caixa ligada aos dados e o desenho clássico conservam a medida anterior.
  @override
  double get height => _useM3Metrics && className == 'TCheckBox' ? _num('height', kMinInteractiveDimension) : super.height;

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  bool get checked => _get('checked', false);
  set checked(bool v) => _set('checked', v);

  void _toggle() {
    checked = !checked;
    click();
  }

  /// Num contentor que flui (AutoSize), o texto muda de linha e a caixa cresce; com
  /// altura fixa fica numa linha com "…". O leitor de ecrã diz o texto e se está marcada.
  @override
  Widget createWidget(BuildContext context) => Semantics(
    container: true,
    checked: checked,
    enabled: enabled,
    label: caption,
    onTap: enabled ? _toggle : null,
    child: ExcludeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggle,
        child: Container(
          color: color,
          child: LayoutBuilder(
            builder: (context, cons) {
              if (usesOptionWidth) {
                return Checkbox(value: checked, onChanged: enabled ? (_) => _toggle() : null);
              }
              final wrap = !cons.hasBoundedHeight;
              // Num contentor que flui, a área de toque tem pelo menos 48 px de altura
              // (como o CheckboxListTile), com o texto ao meio.
              return ConstrainedBox(
                constraints: BoxConstraints(minHeight: wrap ? 48 : 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 22,
                      height: wrap ? fontSize * 1.45 : null,
                      child: Center(child: _checkMark(checked, enabled)),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        caption,
                        style: textStyle,
                        maxLines: wrap ? null : 1,
                        overflow: wrap ? null : TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    ),
  );
}

class TComboBox extends TControl {
  @override
  String get className => 'TComboBox';

  @override
  double get height => _useM3Metrics ? _num('height', 56) : super.height;

  TStrings get items => _strings('items');
  int get itemIndex => _int('itemIndex', -1);
  set itemIndex(int v) => _set('itemIndex', v);
  String get textHint => _tx('textHint', _get('textHint', ''));
  set textHint(String v) => _set('textHint', v);

  /// Rótulo por cima do campo (estilo Material 3, como num formulário).
  String get label => _tr(_get('label', ''), 'label');
  set label(String v) => _set('label', v);

  /// Escrever filtra a lista (bom para listas compridas: países, igrejas…).
  bool get searchable => _get('searchable', false);
  set searchable(bool v) => _set('searchable', v);

  /// Texto do item escolhido ('' se nenhum).
  String get text => (itemIndex >= 0 && itemIndex < items.count) ? items[itemIndex] : '';

  TNotifyEvent? onChange;

  @override
  Widget createWidget(BuildContext context) {
    final valid = itemIndex >= 0 && itemIndex < items.count;
    if (!radClassic && (label.isNotEmpty || searchable)) {
      // DropdownMenu do Material 3: rótulo a flutuar e, com Searchable, filtro ao escrever.
      // A chave refaz o campo quando o ItemIndex muda em código.
      return Align(
        alignment: Alignment.topLeft,
        child: DropdownMenu<int>(
          key: ValueKey(('combo', itemIndex, items.count)),
          enabled: enabled,
          expandedInsets: EdgeInsets.zero,
          initialSelection: valid ? itemIndex : null,
          label: label.isEmpty ? null : Text(label),
          hintText: textHint.isEmpty ? null : textHint,
          enableFilter: searchable,
          enableSearch: true,
          requestFocusOnTap: searchable,
          textStyle: _useM3Metrics && _p['height'] == null && !_p.keys.any((key) => key.startsWith('font'))
              ? null : textStyle,
          menuHeight: 320,
          dropdownMenuEntries: [for (var i = 0; i < items.count; i++) DropdownMenuEntry(value: i, label: items[i])],
          onSelected: (v) {
            if (v == null || v == itemIndex) return;
            itemIndex = v;
            onChange?.call(this);
          },
        ),
      );
    }
    if (radClassic) {
      return _classicField(
        this,
        DropdownButtonHideUnderline(
          child: DropdownButton<int>(
            isExpanded: true,
            isDense: true,
            value: valid ? itemIndex : null,
            padding: const EdgeInsets.only(left: 3),
            hint: textHint.isEmpty ? null : Text(textHint, style: textStyle),
            style: textStyle.copyWith(color: fontColor ?? clBlack),
            icon: SizedBox(
              width: 17,
              height: math.max(0, height - 4),
              child: radBevel(
                color: clClassicFace,
                child: const FittedBox(child: Icon(Icons.arrow_drop_down, color: clBlack)),
              ),
            ),
            items: [for (var i = 0; i < items.count; i++) DropdownMenuItem(value: i, child: Text(items[i]))],
            onChanged: enabled
                ? (v) {
                    itemIndex = v ?? -1;
                    onChange?.call(this);
                  }
                : null,
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(_radCorner),
      ),
      alignment: Alignment.centerLeft,
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          isExpanded: true,
          isDense: true,
          value: valid ? itemIndex : null,
          hint: textHint.isEmpty ? null : Text(textHint, style: textStyle),
          style: textStyle.copyWith(color: fontColor ?? Theme.of(context).colorScheme.onSurface),
          dropdownColor: Theme.of(context).colorScheme.surfaceContainer,
          items: [for (var i = 0; i < items.count; i++) DropdownMenuItem(value: i, child: Text(items[i]))],
          onChanged: enabled
              ? (v) {
                  itemIndex = v ?? -1;
                  onChange?.call(this);
                }
              : null,
        ),
      ),
    );
  }
}

class TListBox extends TControl {
  @override
  String get className => 'TListBox';

  TStrings get items => _strings('items');
  int get itemIndex => _int('itemIndex', -1);
  set itemIndex(int v) => _set('itemIndex', v);

  @override
  Widget createWidget(BuildContext context) {
    final rowH = fontSize * 1.45 + 4;
    final hl = radClassic ? clClassicHighlight : clHighlight;
    final list = ListView.builder(
      itemCount: items.count,
      itemExtent: rowH,
      itemBuilder: (context, i) {
        final sel = i == itemIndex;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            itemIndex = i;
            click();
          },
          child: Container(
            color: sel ? hl : null,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.centerLeft,
            child: Text(
              items[i],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyle.copyWith(color: sel ? clWhite : fontColor),
            ),
          ),
        );
      },
    );
    if (radClassic) return _classicField(this, list);
    return Container(
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surface,
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(_radCorner),
      ),
      clipBehavior: Clip.antiAlias,
      child: list,
    );
  }
}

/// Aspeto comum aos painéis (TPanel, TFlowPanel, TGridPanel, TScrollBox):
/// cantos arredondados, contorno, sombra, gradiente e o clique com efeito de
/// toque. Tudo desligado por omissão, para não mudar painéis antigos.
/// Como o conteúdo de um painel escala para o tamanho do painel (o BoxFit do FittedBox).
enum TContentScale { csNone, csScaleDown, csContain, csFill, csFitWidth, csFitHeight, csCover }

mixin TBoxStyle on TControl {
  /// Como o conteúdo escala para o tamanho que o painel tem na janela, como o FittedBox do Flutter:
  /// os filhos ficam no tamanho do desenho (Width × Height) e o conjunto escala. csNone = não escala.
  TContentScale get scaleContent => _get('scaleContent', TContentScale.csNone);
  set scaleContent(TContentScale v) => _set('scaleContent', v);

  /// [content] no tamanho do desenho ([width] × [height] sem a [margin], que fica por fora; sem
  /// [height], a altura do conteúdo), escalado para o tamanho do painel pelo [scaleContent]. No
  /// designer não escala.
  Widget _scaled(BuildContext context, Widget content, {double? height}) {
    final fit = switch (scaleContent) {
      TContentScale.csNone => null,
      TContentScale.csScaleDown => BoxFit.scaleDown,
      TContentScale.csContain => BoxFit.contain,
      TContentScale.csFill => BoxFit.fill,
      TContentScale.csFitWidth => BoxFit.fitWidth,
      TContentScale.csFitHeight => BoxFit.fitHeight,
      TContentScale.csCover => BoxFit.cover,
    };
    if (fit == null || RadDesign.maybeOf(context) != null) return content;
    // A margem é dada por fora (boxed): o desenho do conteúdo é o resto, para ficar a 1:1 quando o
    // painel tem o tamanho do desenho.
    final w = math.max(0.0, width - 2 * margin);
    final h = height == null ? null : math.max(0.0, height - 2 * margin);
    // O que passar do painel (csFitWidth, csCover) não se desenha fora dele.
    return ClipRect(
      child: FittedBox(fit: fit, child: SizedBox(width: w, height: h, child: content)),
    );
  }

  /// Raio dos cantos, em píxeis (0 = cantos retos).
  double get borderRadius => _num('borderRadius', 0);
  set borderRadius(num v) => _set('borderRadius', v.toDouble());

  /// Cor do contorno (null = sem contorno).
  Color? get borderColor => radResolveColor(_get<Color?>('borderColor', null));
  set borderColor(Color? v) => _set('borderColor', v);

  /// Espessura do contorno, em píxeis.
  double get borderWidth => _num('borderWidth', 1);
  set borderWidth(num v) => _set('borderWidth', v.toDouble());

  /// Altura da sombra (0 = sem sombra; 2 a 8 é o habitual).
  double get elevation => _num('elevation', 0);
  set elevation(num v) => _set('elevation', v.toDouble());

  /// Segunda cor: com ela, o fundo é um gradiente de [color] para [color2].
  Color? get color2 => radResolveColor(_get<Color?>('color2', null));
  set color2(Color? v) => _set('color2', v);

  /// Direção do gradiente, em graus: 0 = da esquerda para a direita,
  /// 90 = de cima para baixo, 45 = na diagonal.
  double get gradientAngle => _num('gradientAngle', 90);
  set gradientAngle(num v) => _set('gradientAngle', v.toDouble());

  /// O gradiente de [color] para [color2]: linear (pelo [gradientAngle]) ou radial (do [gradientCenterX] e
  /// [gradientCenterY], até ao [gradientRadius]).
  TGradientKind get gradientKind => _get('gradientKind', TGradientKind.gkLinear);
  set gradientKind(TGradientKind v) => _set('gradientKind', v);

  /// O centro do gradiente radial na horizontal: -1 = a borda esquerda, 0 = o meio, 1 = a direita.
  double get gradientCenterX => _num('gradientCenterX', 0);
  set gradientCenterX(num v) => _set('gradientCenterX', v.toDouble());

  /// O centro do gradiente radial na vertical: -1 = o topo, 0 = o meio, 1 = o fundo.
  double get gradientCenterY => _num('gradientCenterY', 0);
  set gradientCenterY(num v) => _set('gradientCenterY', v.toDouble());

  /// O raio do gradiente radial, em frações do lado mais curto (0,5 = metade).
  double get gradientRadius => _num('gradientRadius', 0.5);
  set gradientRadius(num v) => _set('gradientRadius', v.toDouble());

  /// Dois arcos finos no canto de cima à direita (o enfeite dos cartões de destaque), recortados pelos cantos.
  bool get cornerArcs => _get('cornerArcs', false);
  set cornerArcs(bool v) => _set('cornerArcs', v);

  /// A cor dos arcos do canto (null = a cor terciária do tema).
  Color? get cornerArcColor => radResolveColor(_get<Color?>('cornerArcColor', null));
  set cornerArcColor(Color? v) => _set('cornerArcColor', v);

  /// O canto dos arcos (acTopRight por omissão, como sempre foi).
  TArcCorner get cornerArcsCorner => _get('cornerArcsCorner', TArcCorner.acTopRight);
  set cornerArcsCorner(TArcCorner v) => _set('cornerArcsCorner', v);

  /// O raio do arco maior, em frações do lado mais curto da caixa (0,42 por omissão).
  double get cornerArcsRadius => _num('cornerArcsRadius', 0.42);
  set cornerArcsRadius(num v) => _set('cornerArcsRadius', v.toDouble());

  /// A espessura do traço dos arcos, em píxeis (1,5 por omissão).
  double get cornerArcsWidth => _num('cornerArcsWidth', 1.5);
  set cornerArcsWidth(num v) => _set('cornerArcsWidth', v.toDouble());

  /// Quantos arcos concêntricos (2 por omissão; cada um com 0,82 do raio do anterior). 0 = nenhum.
  int get cornerArcsCount {
    final v = _num('cornerArcsCount', 2);
    return v.isFinite ? v.clamp(0, RadCornerArcsPainter.maxCount).round() : 2;
  }

  set cornerArcsCount(num v) => _set('cornerArcsCount', v.isFinite ? v.round() : 2);

  /// Espaço à volta da caixa, em píxeis, dentro do retângulo do componente (como a margem de 4 px
  /// do Card do Flutter). A cor, o contorno e a sombra ficam para dentro dela.
  double get margin => _num('margin', 0);
  set margin(num v) => _set('margin', v.toDouble());

  /// Uma imagem de fundo, por baixo dos filhos (como um Stack de uma imagem que enche e o conteúdo):
  /// o mesmo que a Picture do TImage, 'assets/images/x.png' do projeto ou um endereço http(s). '' =
  /// nenhuma. Fica dentro dos cantos ([borderRadius]) e por baixo do contorno.
  String get backgroundPicture => _get('backgroundPicture', '');
  set backgroundPicture(String v) => _set('backgroundPicture', v);

  // O cabeçalho pinta a imagem no espaço flexível, sem a repetir na caixa exterior.
  bool get _pictureInBox => true;

  /// Como a imagem de fundo enche a caixa: os valores do Fit do TImage (ifCover por omissão; o
  /// ifAuto também conta como ifCover).
  TImageFit get backgroundFit => _get('backgroundFit', TImageFit.ifCover);
  set backgroundFit(TImageFit v) => _set('backgroundFit', v);

  /// A imagem de fundo para a decoração, ou null sem ela. A origem segue as regras do TImage: no
  /// designer pelo resolveImage (só dentro do projeto), e uma da internet não se pede (o [boxed] põe o
  /// espaço reservado); na app um asset, ou da internet com http.
  DecorationImage? _backgroundImage(BuildContext context) {
    final pic = backgroundPicture;
    if (pic.isEmpty) return null;
    final design = RadDesign.maybeOf(context);
    if (design != null && pic.startsWith('http')) return null;
    final ImageProvider prov = design?.resolveImage(pic) ??
        (pic.startsWith('http') ? NetworkImage(pic) : AssetImage(pic));
    final fit = switch (backgroundFit) {
      TImageFit.ifContain => BoxFit.contain,
      TImageFit.ifFill => BoxFit.fill,
      TImageFit.ifFitWidth => BoxFit.fitWidth,
      TImageFit.ifNone => BoxFit.none,
      TImageFit.ifCover || TImageFit.ifAuto => BoxFit.cover,
    };
    // Uma imagem que não carrega (um nome errado, em falta no pubspec) não rebenta: o painel fica com a
    // cor, e a consola diz qual foi.
    return DecorationImage(
      image: prov,
      fit: fit,
      onError: (e, _) => debugPrint('DartRAD: a imagem de fundo "$pic" de $name não carregou: $e'),
    );
  }

  /// Desenha [child] dentro da caixa, com a [margin] à volta.
  Widget boxed(BuildContext context, Widget child, {Border? bevel}) {
    // Os arcos do canto: por cima do fundo (a decoração é a caixa de fora) e por baixo dos filhos; o pintor
    // recorta-os pelos cantos. No caminho animado o recorte usa o raio final (durante a animação do raio,
    // o do painel e o dos arcos podem não coincidir por um instante).
    if (cornerArcs) {
      final cantos = borderRadius > 0 ? BorderRadius.circular(borderRadius) : BorderRadius.zero;
      child = CustomPaint(
        painter: RadCornerArcsPainter(
          cornerArcColor ?? Theme.of(context).colorScheme.tertiary,
          cantos,
          corner: cornerArcsCorner,
          radius: cornerArcsRadius,
          strokeWidth: cornerArcsWidth,
          count: cornerArcsCount,
        ),
        child: child,
      );
    }
    // No designer, uma imagem de fundo da internet não se pede: o espaço reservado, por baixo dos filhos.
    final design = RadDesign.maybeOf(context);
    final pic = backgroundPicture;
    if (_pictureInBox && design != null && pic.startsWith('http')) {
      child = Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [Positioned.fill(child: design.webImagePlaceholder(pic)), child],
      );
    }
    final anim = _animationIn(context);
    if (anim != null) {
      // Com AnimationDuration: a mesma caixa, com a margem, a decoração e o corte a animar.
      final round = borderRadius > 0;
      return _RadBox(
        duration: anim,
        curve: radCurve(animationCurve),
        margin: EdgeInsets.all(math.max(0.0, margin)),
        decoration: _boxDecoration(context),
        bevel: bevel == null || round || borderColor != null ? null : bevel,
        child: _tappable(context, child),
      );
    }
    final box = _boxed(context, child, bevel: bevel);
    return margin > 0 ? Padding(padding: EdgeInsets.all(margin), child: box) : box;
  }

  /// A decoração da caixa: a cor (ou o gradiente), a imagem de fundo, os cantos, o contorno e a sombra.
  BoxDecoration _boxDecoration(BuildContext context) {
    final round = borderRadius > 0;
    final c2 = color2;
    return BoxDecoration(
      color: c2 == null ? color : null,
      gradient: radBoxGradient(
        color: color,
        color2: c2,
        angle: gradientAngle,
        kind: gradientKind,
        center: Alignment(gradientCenterX, gradientCenterY),
        radius: gradientRadius,
      ),
      image: _pictureInBox ? _backgroundImage(context) : null,
      borderRadius: round ? BorderRadius.circular(borderRadius) : null,
      border: borderColor != null ? Border.all(color: borderColor!, width: borderWidth) : null,
      boxShadow: elevation > 0
          ? [BoxShadow(color: const Color(0x33000000), blurRadius: elevation * 2, offset: Offset(0, elevation / 2))]
          : null,
    );
  }

  /// [child] com o efeito de toque de um cartão, se o painel tem OnClick (na aplicação).
  Widget _tappable(BuildContext context, Widget child) {
    if (onClick == null || RadDesign.maybeOf(context) != null) return child;
    final round = borderRadius > 0;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(borderRadius: round ? BorderRadius.circular(borderRadius) : null, onTap: click, child: child),
    );
  }

  /// [bevel] é o relevo do Delphi (só aparece sem cantos arredondados e sem contorno próprio).
  Widget _boxed(BuildContext context, Widget child, {Border? bevel}) {
    final round = borderRadius > 0;
    // Na aplicação, um painel com OnClick reage como um cartão (efeito de toque).
    var inner = _tappable(context, child);
    if (round) inner = ClipRRect(borderRadius: BorderRadius.circular(borderRadius), child: inner);
    return DecoratedBox(
      decoration: _boxDecoration(context),
      position: DecorationPosition.background,
      child: bevel == null || round || borderColor != null
          ? inner
          : DecoratedBox(
              decoration: BoxDecoration(border: bevel),
              position: DecorationPosition.foreground,
              child: inner,
            ),
    );
  }
}

/// Ajusta o controlo anterior na ordem de alinhamento de RadLayout.
class TSplitter extends TControl {
  @override
  String get className => 'TSplitter';

  int get minSize => _int('minSize', 24);
  set minSize(int v) => _set('minSize', v);
  int get maxSize => _int('maxSize', 0);
  set maxSize(int v) => _set('maxSize', v);
  TNotifyEvent? onMoved;

  bool get _columns => align == TAlign.alLeft || align == TAlign.alRight;

  void _drag(BuildContext context, DragUpdateDetails details) {
    final owner = parent;
    if (owner is! TContainer || !enabled) return;
    final reverse = align == TAlign.alRight || align == TAlign.alBottom;
    final peers = owner.controls.where((c) => c._shown && c.align == align).toList();
    double pos(TControl c) => _columns ? c.left : c.top;
    peers.sort((a, b) => reverse ? pos(b).compareTo(pos(a)) : pos(a).compareTo(pos(b)));
    final index = peers.indexOf(this);
    if (index <= 0) return;
    final target = peers[index - 1];
    if (target is TSplitter) return;
    final area = context.findAncestorStateOfType<_RadLayoutState>()?.context.size;
    if (area == null) return;
    final extent = _columns ? area.width : area.height;
    var limit = extent;
    for (final c in owner.controls) {
      if (c == target || !c._shown) continue;
      if (_columns && (c.align == TAlign.alRight || c.align == TAlign.alLeft)) limit -= c.width;
      if (!_columns && (c.align == TAlign.alTop || c.align == TAlign.alBottom)) limit -= c.height;
    }
    if (maxSize > 0) limit = math.min(limit, maxSize.toDouble());
    if (limit <= 0 || !limit.isFinite) return;
    final old = _columns ? target.width : target.height;
    final delta = details.primaryDelta ?? 0;
    final next = (old + (reverse ? -delta : delta)).clamp(minSize.clamp(0, limit), limit);
    if (old == next) return;
    if (_columns) {
      target.width = next;
    } else {
      target.height = next;
    }
    onMoved?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final active = enabled && align != TAlign.alNone && align != TAlign.alClient;
    return MouseRegion(
      cursor: !active ? MouseCursor.defer : (_columns ? SystemMouseCursors.resizeColumn : SystemMouseCursors.resizeRow),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: active && _columns ? (d) => _drag(context, d) : null,
        onVerticalDragUpdate: active && !_columns ? (d) => _drag(context, d) : null,
        child: ColoredBox(color: color ?? Theme.of(context).dividerColor),
      ),
    );
  }
}

enum TPanelCurve { pcLinear, pcEaseInOut, pcEaseOut, pcDecelerate }

/// Painel que anima a própria caixa e a troca dos filhos visíveis.
class TAnimatedPanel extends TWinControl {
  @override
  String get className => 'TAnimatedPanel';

  int get duration => _int('duration', 300);
  set duration(int v) => _set('duration', v);
  TPanelCurve get curve => _get('curve', TPanelCurve.pcLinear);
  set curve(TPanelCurve v) => _set('curve', v);
  double get padding => _num('padding', 0);
  set padding(num v) => _set('padding', v.toDouble());

  Duration get _duration => Duration(milliseconds: duration.clamp(0, 2147483647));
  Curve get _curve => switch (curve) {
    TPanelCurve.pcLinear => Curves.linear,
    TPanelCurve.pcEaseInOut => Curves.easeInOut,
    TPanelCurve.pcEaseOut => Curves.easeOut,
    TPanelCurve.pcDecelerate => Curves.decelerate,
  };

  bool _leaving = false;
  bool _entering = false;
  double _targetOpacity = 0;

  @override
  bool get _shown => super._shown || (_leaving && !hideInApp);

  @override
  set visible(bool value) {
    if (visible == value) return;
    _entering = value && !_leaving && duration > 0;
    _leaving = !value && duration > 0 && _targetOpacity > 0 && (_anchor?.mounted ?? false);
    super.visible = value;
  }

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    final time = design ? Duration.zero : _duration;
    if (_entering && !design) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_disposed && _entering) {
          _entering = false;
          _changed();
        }
      });
    }
    _targetOpacity = !design && (!visible || _entering) ? 0 : opacity.clamp(0.0, 1.0);
    return IgnorePointer(
      ignoring: !visible && !design,
      child: AnimatedOpacity(
        opacity: _targetOpacity,
        duration: time,
        curve: _curve,
        onEnd: () {
          if (_leaving && !_disposed) {
            _leaving = false;
            _changed();
          }
        },
        child: AnimatedContainer(
          duration: time,
          curve: _curve,
          width: math.max(0.0, width),
          height: math.max(0.0, height),
          padding: EdgeInsets.all(math.max(0.0, padding)),
          decoration: BoxDecoration(color: color ?? Colors.transparent),
          clipBehavior: Clip.hardEdge,
          child: RadLayout(container: this),
        ),
      ),
    );
  }
}

class TPanel extends TWinControl with TBoxStyle {
  @override
  String get className => 'TPanel';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  TBevelCut get bevelOuter => _get('bevelOuter', TBevelCut.bvRaised);
  set bevelOuter(TBevelCut v) => _set('bevelOuter', v);

  @override
  Widget createWidget(BuildContext context) {
    const light = BorderSide(color: Color(0xFFFFFFFF));
    const dark = BorderSide(color: Color(0xFFA0A0A0));
    final bevel = switch (bevelOuter) {
      TBevelCut.bvRaised => const Border(top: light, left: light, bottom: dark, right: dark),
      TBevelCut.bvLowered => const Border(top: dark, left: dark, bottom: light, right: light),
      TBevelCut.bvNone => null,
    };
    return boxed(
      context,
      Stack(
        children: [
          if (caption.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Text(
                    caption,
                    style: textStyle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          Positioned.fill(child: _scaled(context, RadLayout(container: this), height: designHeight)),
        ],
      ),
      bevel: bevel,
    );
  }
}

/// Painel de camadas (o Stack do Flutter): os filhos ficam uns por cima dos outros, pela ordem (o
/// primeiro por baixo). Cada filho é uma camada: posicionada com as layerLeft/Top/Right/Bottom/Width/
/// Height (o Positioned), ou no [alignment] do painel, com o seu layerAlign (o Align).
class TLayerPanel extends TWinControl with TBoxStyle {
  @override
  String get className => 'TLayerPanel';

  /// Onde ficam as camadas não posicionadas (o alignment do Stack). laInherit = laTopLeft.
  TLayerAlign get alignment => _get('alignment', TLayerAlign.laTopLeft);
  set alignment(TLayerAlign v) => _set('alignment', v);

  /// O tamanho das camadas não posicionadas (o fit do Stack).
  TLayerFit get fit => _get('fit', TLayerFit.lfLoose);
  set fit(TLayerFit v) => _set('fit', v);

  /// Corta o que sair do painel (o clipBehavior do Stack: hardEdge ou none).
  bool get clipLayers => _get('clipLayers', true);
  set clipLayers(bool v) => _set('clipLayers', v);

  @override
  Widget createWidget(BuildContext context) => boxed(context, RadLayers(panel: this));

  /// As camadas desenhadas (o estado do RadLayers), para o designer medir.
  _RadLayersState? _layers;

  /// O tamanho da área das camadas, ou null se o painel não está desenhado. Para o designer.
  Size? get layersSize {
    final box = _layers?.context.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box.size : null;
  }

  /// Onde a camada [c] está desenhada, relativo à área das camadas, ou null se não está. Para o designer:
  /// arrastar parte do sítio onde ela se vê, e não do Left/Top (que aqui não contam).
  Rect? layerRectOf(TControl c) {
    final area = _layers?.context.findRenderObject();
    final ctx = c._anchor;
    final box = ctx != null && ctx.mounted ? ctx.findRenderObject() : null;
    if (area is! RenderBox || !area.attached || box is! RenderBox || !box.attached || !box.hasSize) return null;
    return area.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
  }
}

/// O alinhamento do Flutter de um [TLayerAlign] (laInherit = o do Stack, topStart).
AlignmentDirectional radLayerAlignment(TLayerAlign a) => switch (a) {
  TLayerAlign.laInherit || TLayerAlign.laTopLeft => AlignmentDirectional.topStart,
  TLayerAlign.laTopCenter => AlignmentDirectional.topCenter,
  TLayerAlign.laTopRight => AlignmentDirectional.topEnd,
  TLayerAlign.laCenterLeft => AlignmentDirectional.centerStart,
  TLayerAlign.laCenter => AlignmentDirectional.center,
  TLayerAlign.laCenterRight => AlignmentDirectional.centerEnd,
  TLayerAlign.laBottomLeft => AlignmentDirectional.bottomStart,
  TLayerAlign.laBottomCenter => AlignmentDirectional.bottomCenter,
  TLayerAlign.laBottomRight => AlignmentDirectional.bottomEnd,
};

/// As camadas de um [TLayerPanel]: um Stack com um filho por camada, pela ordem (o primeiro por baixo).
/// Uma camada com posição é um Positioned; sem ela, fica no alignment do painel (ou num Align com o
/// layerAlign dela). O eixo que as Layer* não dão fica com o tamanho que o conteúdo pede, como no
/// Stack do Flutter; com Fit = lfExpand, as camadas sem posição enchem o painel.
class RadLayers extends StatefulWidget {
  const RadLayers({super.key, required this.panel});
  final TLayerPanel panel;

  @override
  State<RadLayers> createState() => _RadLayersState();
}

class _RadLayersState extends State<RadLayers> with _RadWatchesChildren<RadLayers> {
  @override
  TContainer get watchedContainer => widget.panel;

  static double? _v(double x) => x == -1 ? null : x;

  /// Um tamanho negativo (de um .rform de fora) não existe: conta como sem valor, como o -1. As arestas
  /// negativas valem (o selo com top: -4), os tamanhos não.
  static double? _size(double x) => x < 0 ? null : x;

  Widget _layer(BuildContext context, TControl c) {
    final child = KeyedSubtree(key: ObjectKey(c), child: c.build(context));
    // A chave de fora: inserir, tirar ou esconder uma camada não refaz o estado das outras.
    final outer = ValueKey<TControl>(c);
    if (c.layerPositioned) {
      final l = _v(c.layerLeft), t = _v(c.layerTop), r = _v(c.layerRight), b = _v(c.layerBottom);
      // Com as duas arestas dadas, o tamanho não conta (o Positioned só aceita dois dos três).
      final w = l != null && r != null ? null : _size(c.layerWidth);
      final h = t != null && b != null ? null : _size(c.layerHeight);
      final freeW = w == null && (l == null || r == null);
      final freeH = h == null && (t == null || b == null);
      return Positioned(
        key: outer,
        left: l,
        top: t,
        right: r,
        bottom: b,
        width: w,
        height: h,
        child: freeW || freeH ? _RadContentWidth(width: freeW, height: freeH, fallback: true, child: child) : child,
      );
    }
    final expand = widget.panel.fit == TLayerFit.lfExpand;
    // (uma linha com um alClient ou com Flex é a Row com um Expanded do Flutter: num Stack ocupa a largura
    // toda que lhe deixam; com a do conteúdo ficava só com as margens, e os textos de um projeto real
    // FormBannerMarca com 0 a 19 px, fidelidade de 11/12. A altura continua a do conteúdo.)
    final fillsWidth = c is TFlowPanel &&
        c.direction == TFlowDirection.fdRow &&
        !c.contentWidth &&
        c.controls.any((k) => k.align == TAlign.alClient || k.flex > 0);
    final Widget sized = expand ? child : _RadContentWidth(width: !fillsWidth, height: true, fallback: true, child: child);
    if (c.layerAlign == TLayerAlign.laInherit) return KeyedSubtree(key: outer, child: sized);
    return Align(key: outer, alignment: radLayerAlignment(c.layerAlign), child: sized);
  }

  @override
  void didUpdateWidget(RadLayers old) {
    super.didUpdateWidget(old);
    if (!identical(old.panel, widget.panel) && identical(old.panel._layers, this)) old.panel._layers = null;
  }

  @override
  void dispose() {
    if (identical(widget.panel._layers, this)) widget.panel._layers = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.panel.._layers = this;
    final design = RadDesign.maybeOf(context) != null;
    return Stack(
      key: ObjectKey(p),
      alignment: radLayerAlignment(p.alignment),
      fit: p.fit == TLayerFit.lfExpand ? StackFit.expand : StackFit.loose,
      clipBehavior: p.clipLayers ? Clip.hardEdge : Clip.none,
      children: [
        for (final c in p.controls)
          if ((design && !c._inBar && !c._inRail) || c._showsIn(context)) _layer(context, c),
      ],
    );
  }
}

/// EXCEÇÃO à regra "tudo desenhado com componentes": mostra um widget Flutter
/// feito em código, para o que o DartRAD não tem como componente (o leitor da
/// Bíblia, o PDF, o vídeo do YouTube...). No designer aparece uma caixa com o nome.
///
///   void formCreate(TComponent sender) {
///     hostBible.builder = (context) => AppBible.home(config);
///   }
///
/// Pode ter componentes lá dentro: o widget feito em código recebe-os com [buildChild]
/// (todos, em coluna) ou [buildChildren] (a lista) e põe-nos onde quiser:
///
///   hostCartao.builder = (context) => MeuCartao(child: hostCartao.buildChild(context));
///
/// Sem builder, um host com filhos mostra-os em coluna.
class TWidgetHost extends TFlowContainer with TAutoHeight {
  @override
  String get className => 'TWidgetHost';

  // Os filhos vão encostados: quem quer espaço entre eles põe um TFlowPanel lá dentro.
  @override
  double get gap => _num('gap', 0);
  @override
  double get padding => _num('padding', 0);

  /// Os filhos em coluna, à largura toda, cada um com a sua altura; um filho alClient enche
  /// a altura quando o widget de fora a dá. Acompanha os filhos: um que se esconde deixa o
  /// lugar, um que se acrescenta aparece.
  Widget buildChild(BuildContext context) => RadFlow(container: this);

  /// Os filhos um a um, pela ordem, cada um com o seu tamanho (os que têm Align enchem a
  /// largura que lhes derem), para uma lista `children:` do widget de fora. Só os sem ramo (Slot).
  List<Widget> buildChildren(BuildContext context) => [
    for (final c in controls)
      if (c.slot.isEmpty && c._showsIn(context)) _hostChild(context, c),
  ];

  Widget _hostChild(BuildContext context, TControl c) => SizedBox(
    key: ObjectKey(c),
    width: c.align == TAlign.alNone ? radFlowWidth(c) : null,
    height: radFlowHeight(c),
    child: c.build(context),
  );

  /// Os filhos do ramo [slot] ('title', ou 'actions' para o ramo lista 'actions[]'), pela ordem.
  List<TControl> _inSlot(BuildContext context, String slot) => [
    for (final c in controls)
      if ((c.slot == slot || c.slot == '$slot[]') && c._showsIn(context)) c,
  ];

  /// O ramo [slot] para um argumento Widget do widget de fora: o filho tal como é; vários, em coluna
  /// pela ordem; nenhum, null (o argumento opcional fica ausente).
  Widget? buildSlot(BuildContext context, String slot) {
    final ks = _inSlot(context, slot);
    if (ks.isEmpty) return null;
    if (ks.length == 1) return _hostChild(context, ks.first);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final c in ks) _hostChild(context, c)],
    );
  }

  /// O ramo lista [slot] (o 'actions[]' do inspetor) para um argumento `List<Widget>`: os filhos pela
  /// ordem; nenhum, uma lista vazia.
  List<Widget> buildSlotList(BuildContext context, String slot) => [
    for (final c in _inSlot(context, slot)) _hostChild(context, c),
  ];

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) {
    final design = RadDesign.maybeOf(context) != null;
    // No designer, com ramos: um grupo por ramo, pela ordem do primeiro filho de cada um, com o
    // nome do ramo por cima (os sem ramo no grupo child/children).
    if (design && ctrls.any((c) => c.slot.isNotEmpty)) return _slotGroups(context, ctrls);
    // Na app, o child (o RadFlow) fica só com os filhos sem ramo; no designer vêem-se todos.
    final kids = design
        ? ctrls
        : [
            for (final c in ctrls)
              if (c.slot.isEmpty) c,
          ];
    // Com ContentWidth a largura pode não ter limite (numa linha): esticar a coluna para o AlignSelf
    // rebentava, por isso aí não conta.
    if (!kids.any((c) => c.align == TAlign.alClient)) {
      return radFlowColumn(context, kids, this, bounded: false, selfAlign: !contentWidth);
    }
    return LayoutBuilder(
      builder: (context, cons) =>
          radFlowColumn(context, kids, this, bounded: cons.hasBoundedHeight, selfAlign: !contentWidth),
    );
  }

  /// No designer: os filhos agrupados por ramo, cada grupo com o nome do ramo ("title:",
  /// "actions[]:", "child/children:") e os filhos dele em coluna, pela ordem.
  Widget _slotGroups(BuildContext context, List<TControl> ctrls) {
    final s = Theme.of(context).colorScheme;
    final label = TextStyle(color: s.primary, fontSize: 11, fontWeight: FontWeight.w600);
    final groups = <String, List<TControl>>{};
    for (final c in ctrls) {
      (groups[c.slot] ??= <TControl>[]).add(c);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final e in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('${e.key.isEmpty ? 'child/children' : e.key}:', style: label),
          ),
          radFlowColumn(context, e.value, this, bounded: false, selfAlign: !contentWidth),
        ],
      ],
    );
  }

  /// Numa linha ou numa Wrap (TFlowPanel fdRow), fica com a largura do widget (uma pílula,
  /// um chip) em vez do Width.
  bool get contentWidth => _get('contentWidth', false);
  set contentWidth(bool v) => _set('contentWidth', v);

  /// O código do widget escrito no inspetor (WidgetCode), só para o designer o
  /// mostrar; o DartRAD gera o builder a partir dele.
  String get widgetCode => _get('widgetCode', '');
  set widgetCode(String v) => _set('widgetCode', v);

  /// Devolve o widget a mostrar (põe-no em código, por ex. no OnCreate).
  WidgetBuilder? _builder;
  WidgetBuilder? get builder => _builder;
  set builder(WidgetBuilder? v) {
    _builder = v;
    _changed();
  }

  /// Por omissão a altura é a do Height (widgets que deslizam precisam dela);
  /// com AutoSize, num contentor que flui, é a do widget.
  @override
  bool get autoSize => _get('autoSize', false);

  /// Volta a pedir o widget ao [builder] (quando os teus dados mudam).
  void refresh() => _changed();

  /// Se o [code] de um WidgetCode usa a variável [name] (`child` ou `children`): a palavra
  /// solta, sem ser o nome de um argumento (`child:`) nem um membro (`.child`).
  static bool codeUses(String code, String name) {
    for (final m in RegExp('(?<![\\w\$])$name(?![\\w\$])').allMatches(code)) {
      final before = code.substring(0, m.start).trimRight();
      final after = code.substring(m.end).trimLeft();
      final member = before.endsWith('.') && !before.endsWith('...'); // `...children` é a lista
      final label = after.startsWith(':') && (before.endsWith('(') || before.endsWith(','));
      if (!member && !label) return true;
    }
    return false;
  }

  @override
  Widget createWidget(BuildContext context) {
    if (RadDesign.maybeOf(context) != null) {
      final s = Theme.of(context).colorScheme;
      if (controls.isEmpty) {
        return Container(
          decoration: BoxDecoration(
            color: s.surfaceContainerHigh,
            border: Border.all(color: s.outlineVariant),
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(8),
          child: Text(
            widgetCode.isEmpty ? '$name\n(widget feito em código)' : '$name\n$widgetCode',
            textAlign: TextAlign.center,
            style: TextStyle(color: s.onSurfaceVariant),
          ),
        );
      }
      // Com filhos: uma faixa com o nome e o código, e os filhos por baixo, em coluna. O
      // widget de fora não se desenha aqui (pode precisar de dados que só há a correr).
      final code = widgetCode.trim();
      // O aviso de sempre só conta os filhos sem ramo (os outros vão nos ramos); os problemas dos
      // ramos vêm do designer (que vê os Slots do host).
      final loose = controls.any((c) => c.slot.isEmpty);
      final unused = loose && code.isNotEmpty && !codeUses(code, 'child') && !codeUses(code, 'children');
      final problems = RadDesign.maybeOf(context)!.problemsOf(this);
      final small = TextStyle(color: s.onSurfaceVariant, fontSize: 12);
      final strip = Container(
        color: s.surfaceContainerHigh,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              code.isEmpty ? '$name (widget feito em código)' : '$name: $code',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
            if (unused)
              Text(
                'O código não usa child nem children: os filhos não aparecem.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: small.copyWith(color: s.error),
              ),
            for (final p in problems) Text(p, style: small.copyWith(color: s.error)),
          ],
        ),
      );
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(border: Border.all(color: s.outlineVariant)),
        child: LayoutBuilder(
          builder: (context, cons) {
            final Widget kids = RadFlow(container: this);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                strip,
                // Com altura fixa, o que não couber fica cortado (sem erro de transbordo).
                if (cons.hasBoundedHeight)
                  Flexible(
                    child: SingleChildScrollView(physics: const NeverScrollableScrollPhysics(), child: kids),
                  )
                else
                  kids,
              ],
            );
          },
        ),
      );
    }
    final b = _builder;
    return Container(
      color: color,
      child: b != null ? b(context) : (controls.isEmpty ? const SizedBox.shrink() : buildChild(context)),
    );
  }
}

// -----------------------------------------------------------------------------
// Navegação: TNavigationBar (com TNavItem) e TFormHost
// -----------------------------------------------------------------------------

/// Um destino de um TNavigationBar (como uma página de um TPageControl).
/// Escolhe-se no designer tocando nele; o OnClick corre quando o utilizador o escolhe.
class TNavItem extends TComponent {
  @override
  String get className => 'TNavItem';

  /// No nbDrawer, o título e a divisória pertencem ao destino, sem índice próprio.
  String get sectionHeader => _tr(_get('sectionHeader', ''));
  set sectionHeader(String v) => _set('sectionHeader', v);
  bool get dividerBefore => _get('dividerBefore', false);
  set dividerBefore(bool v) => _set('dividerBefore', v);

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  IconData? get icon => _p.containsKey('icon') ? _p['icon'] as IconData? : Icons.circle_outlined;
  set icon(IconData? v) => _set('icon', v);

  /// Ícone quando está escolhido (null = o mesmo [icon]).
  IconData? get selectedIcon => _get<IconData?>('selectedIcon', null);
  set selectedIcon(IconData? v) => _set('selectedIcon', v);

  /// Número ou texto pequeno por cima do ícone (avisos por ler). '' = nenhum.
  String get badge => _get('badge', '');
  set badge(String v) => _set('badge', v);

  /// Mostra um ponto sem perder o texto do distintivo.
  bool get badgeDot => _get('badgeDot', false);
  set badgeDot(bool v) => _set('badgeDot', v);

  bool get visible => _get('visible', true);
  set visible(bool v) => _set('visible', v);

  TNotifyEvent? onClick;

  Widget _buildIcon(bool selected) {
    final child = Icon(selected ? (selectedIcon ?? icon) : icon);
    if (badgeDot) return Badge(child: child);
    final text = badge;
    return _withIconBadge(child, _above999.hasMatch(text) ? '999+' : text);
  }

  // Uma mudança no item redesenha a barra.
  @override
  void _changed() {
    super._changed();
    _owner?._changed();
  }
}

/// Barra de navegação da aplicação: no telemóvel é a barra de baixo (Material 3);
/// em ecrãs largos (WideBreakpoint, 1000 px) vira uma barra de topo com texto,
/// e se estiver em baixo (alBottom) passa para cima (MoveToTopWhenWide).
/// Os destinos são TNavItem (botão direito ▸ Novo destino).
class TNavigationBar extends TWinControl {
  @override
  String get className => 'TNavigationBar';

  // A opção do projeto só muda a barra inferior sem altura explícita.
  @override
  double get height => style == TNavBarStyle.nbBar && _useM3Metrics ? _num('height', 80) : super.height;

  /// O destino escolhido (0 = o primeiro visível).
  int get itemIndex => _int('itemIndex', 0);
  set itemIndex(int v) => _set('itemIndex', v);

  double get wideBreakpoint => _num('wideBreakpoint', 1000);
  set wideBreakpoint(num v) => _set('wideBreakpoint', v.toDouble());
  bool get moveToTopWhenWide => _get('moveToTopWhenWide', true);
  set moveToTopWhenWide(bool v) => _set('moveToTopWhenWide', v);

  /// False: a barra é sempre a de baixo do Material 3, como o NavigationBar do Flutter, em qualquer
  /// largura (o WideBreakpoint e o MoveToTopWhenWide deixam de contar).
  bool get wideStyle => _get('wideStyle', true);
  set wideStyle(bool v) => _set('wideStyle', v);

  /// A barra de baixo (nbBar), a faixa do lado (nbRail: o NavigationRail do Flutter) ou a lista da
  /// gaveta (nbDrawer: o NavigationDrawer). No rail e na gaveta o WideBreakpoint, o
  /// MoveToTopWhenWide e o WideStyle não contam.
  TNavBarStyle get style => _get('style', TNavBarStyle.nbBar);
  set style(TNavBarStyle v) => _set('style', v);

  /// No nbRail, os rótulos de todos os destinos por baixo dos ícones (o labelType all); desligado,
  /// só os ícones.
  bool get railLabels => _get('railLabels', false);
  set railLabels(bool v) => _set('railLabels', v);

  /// No nbDrawer, o título por cima dos destinos (com 16 de margem à volta), ou nenhum.
  String get header => _tr(_get('header', ''));
  set header(String v) => _set('header', v);

  /// Acontece quando o utilizador escolhe um destino (itemIndex já tem o novo).
  TNotifyEvent? onChange;

  /// Os destinos visíveis, pela ordem.
  List<TNavItem> get items => [
    for (final c in components)
      if (c is TNavItem && c.visible) c,
  ];

  bool _wide = false;

  @override
  TAlign get align {
    final a = super.align;
    return style == TNavBarStyle.nbBar && moveToTopWhenWide && _wide && a == TAlign.alBottom ? TAlign.alTop : a;
  }

  /// Escolhe o destino [i] como se o utilizador lhe tocasse.
  void select(int i) {
    final list = items;
    if (i < 0 || i >= list.length) return;
    itemIndex = i;
    list[i].onClick?.call(list[i]);
    onChange?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) => style == TNavBarStyle.nbBar
      ? LayoutBuilder(
          // A barra ocupa a largura do ecrã (alTop/alBottom): é por ela que se vê se é largo.
          builder: (context, cons) => _bar(context, wideStyle && cons.maxWidth >= wideBreakpoint),
        )
      : _side(context);

  /// O rail (nbRail) ou a gaveta (nbDrawer), pelos widgets do Flutter. O NavigationRail pede dois
  /// destinos pelo menos: com menos, o mesmo fundo vazio da barra.
  Widget _side(BuildContext context) {
    final design = RadDesign.maybeOf(context);
    final list = items;
    final sel = list.isEmpty ? null : itemIndex.clamp(0, list.length - 1);
    void tap(int i) => design != null ? design.select(list[i]) : select(i);

    if (style == TNavBarStyle.nbRail) {
      if (list.length < 2) {
        return Container(color: color ?? Theme.of(context).colorScheme.surface);
      }
      final bar = this;
      final rail = bar is TNavigationRail ? bar : null;
      final extended = rail?.extended ?? false;
      return NavigationRail(
        extended: extended,
        minWidth: rail?._destinationWidth(context),
        leading: rail?._slot('leading'),
        trailing: rail?._slot('trailing'),
        useIndicator: rail?.useIndicator,
        indicatorColor: rail?.indicatorColor,
        scrollable: rail != null,
        backgroundColor: color,
        selectedIndex: sel,
        onDestinationSelected: tap,
        labelType: extended ? NavigationRailLabelType.none : switch (rail?.labelType) {
          TRailLabelType.rlNone => NavigationRailLabelType.none,
          TRailLabelType.rlSelected => NavigationRailLabelType.selected,
          TRailLabelType.rlAll => NavigationRailLabelType.all,
          null => railLabels ? NavigationRailLabelType.all : null,
        },
        groupAlignment: switch (rail?.groupAlignment) {
          TRailGroupAlignment.gaTop => -1.0,
          TRailGroupAlignment.gaCenter => 0.0,
          TRailGroupAlignment.gaBottom => 1.0,
          null => null,
        },
        destinations: [
          for (final it in list)
            NavigationRailDestination(icon: it._buildIcon(false), selectedIcon: it._buildIcon(true), label: Text(it.caption)),
        ],
      );
    }
    final h = header;
    return NavigationDrawer(
      backgroundColor: color,
      selectedIndex: sel,
      onDestinationSelected: tap,
      children: [
        if (h.isNotEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(h)),
        for (final it in list) ...[
          if (it.dividerBefore) const Divider(indent: 28, endIndent: 28),
          if (it.sectionHeader.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 16, 16, 10),
              child: Text(it.sectionHeader, style: Theme.of(context).textTheme.titleSmall),
            ),
          NavigationDrawerDestination(icon: it._buildIcon(false), selectedIcon: it._buildIcon(true), label: Text(it.caption)),
        ],
      ],
    );
  }

  Widget _bar(BuildContext context, bool wide) {
    final s = Theme.of(context).colorScheme;
    final design = RadDesign.maybeOf(context);
    if (wide != _wide) {
      _wide = wide;
      // A posição (em baixo/em cima) muda: o contentor volta a dispor tudo.
      WidgetsBinding.instance.addPostFrameCallback((_) => _changed());
    }
    final list = items;
    final sel = list.isEmpty ? 0 : itemIndex.clamp(0, list.length - 1);
    void tap(int i) => design != null ? design.select(list[i]) : select(i);

    if (list.isEmpty) {
      return Container(
        color: color ?? s.surfaceContainer,
        alignment: Alignment.center,
        child: design == null
            ? null
            : Text('Botão direito ▸ Novo destino', style: TextStyle(color: s.onSurfaceVariant)),
      );
    }
    if (wide) {
      return Material(
        color: color ?? s.surfaceContainer,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              const SizedBox(width: 16),
              for (var i = 0; i < list.length; i++)
                _radPlaced(
                  (c) => list[i]._place = c,
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: TextButton.icon(
                      onPressed: () => tap(i),
                      icon: list[i]._buildIcon(i == sel),
                      label: Text(list[i].caption),
                      style: TextButton.styleFrom(
                        foregroundColor: i == sel ? s.onSecondaryContainer : s.onSurfaceVariant,
                        backgroundColor: i == sel ? s.secondaryContainer : null,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return NavigationBar(
      backgroundColor: color,
      selectedIndex: sel,
      onDestinationSelected: tap,
      destinations: [
        for (var i = 0; i < list.length; i++)
          _radPlaced(
            (c) => list[i]._place = c,
            NavigationDestination(
              icon: list[i]._buildIcon(false),
              selectedIcon: list[i]._buildIcon(true),
              label: list[i].caption,
            ),
          ),
      ],
    );
  }
}

/// Faixa lateral fixa. Partilha os destinos, a seleção e os eventos da barra.
class TNavigationRail extends TNavigationBar {
  @override
  String get className => 'TNavigationRail';

  @override
  TNavBarStyle get style => TNavBarStyle.nbRail;

  TRailLabelType get labelType => _get('labelType', TRailLabelType.rlNone);
  set labelType(TRailLabelType v) => _set('labelType', v);

  TRailGroupAlignment get groupAlignment => _get('groupAlignment', TRailGroupAlignment.gaTop);
  set groupAlignment(TRailGroupAlignment v) => _set('groupAlignment', v);

  // Mantém a API usada pelos formulários gerados antes de LabelType.
  @override
  bool get railLabels => labelType == TRailLabelType.rlAll;
  @override
  set railLabels(bool v) => labelType = v ? TRailLabelType.rlAll : TRailLabelType.rlNone;

  bool get extended => _get('extended', false);
  set extended(bool v) => _set('extended', v);

  @override
  double get width => _num('width', extended ? 256 : 80);

  // Ao recolher, a faixa já tem 80 px mas a linha de cada destino ainda
  // reserva até 8 px depois do rótulo enquanto a animação do Flutter termina.
  // Reduzir só o mínimo interior, mantendo a largura da faixa e o ícone centrado.
  double? _destinationWidth(BuildContext context) {
    final theme = NavigationRailTheme.of(context);
    final normal = theme.minWidth ?? (Theme.of(context).useMaterial3 ? 80.0 : 72.0);
    final available = math.max(1.0, width - 8);
    return available < normal ? available : null;
  }

  TControl? get leading => _get<TControl?>('leading', null);
  set leading(TControl? value) => _linkSlot('leading', value);
  TControl? get trailing => _get<TControl?>('trailing', null);
  set trailing(TControl? value) => _linkSlot('trailing', value);

  @override
  void setProperty(String prop, Object? value) {
    if (prop == 'railLabels') {
      railLabels = value == true;
    } else if (prop == 'leading' || prop == 'trailing') {
      _linkSlot(prop, value is TControl ? value : null);
    } else {
      super.setProperty(prop, value);
    }
  }

  bool _ownsSlot(TControl c) {
    final form = _containingForm;
    return !_disposed && !c._disposed && form != null && c._containingForm == form && (c == leading || c == trailing);
  }

  void _detachSlot(TControl c) {
    if (leading == c) leading = null;
    if (trailing == c) trailing = null;
  }

  void _clearSlots() {
    leading = null;
    trailing = null;
  }

  void _linkSlot(String key, TControl? next) {
    final old = _get<TControl?>(key, null);
    if (next == old) return;
    if (next != null) {
      if (next._railOwner != null || next._disposed || next._containingForm != _containingForm) return;
      // Seguir também as ligações de outros painéis para não criar um ciclo de desenho.
      for (TComponent? c = this; c != null;) {
        if (c == next) return;
        c = c is TControl && c._railOwner != null ? c._railOwner : c.parent;
      }
    }
    if (old != null && old._railOwner == this) old._railOwner = null;
    next?._railOwner = this;
    _set(key, next);
    old?._changed();
    next?._changed();
  }

  Widget? _slot(String key) {
    final control = _get<TControl?>(key, null);
    if (control == null || control._railOwner != this || !_ownsSlot(control) || control._inBar) return null;
    return ListenableBuilder(
      key: ObjectKey(control),
      listenable: control,
      builder: (context, _) {
        if (RadDesign.maybeOf(context) == null && !control._visibleHere(context)) {
          return const SizedBox.shrink();
        }
        final child = control.build(context);
        if (control is TButton && _radIsFab(control.style)) return child;
        return SizedBox(width: control.width, height: control.height, child: child);
      },
    );
  }

  bool get useIndicator => _get('useIndicator', true);
  set useIndicator(bool v) => _set('useIndicator', v);

  Color? get indicatorColor => radResolveColor(_get<Color?>('indicatorColor', null));
  set indicatorColor(Color? v) => _set('indicatorColor', v);
}

/// Mostra um formulário dentro deste (a "concha" da aplicação: barra de
/// navegação + o ecrã escolhido). Os formulários já mostrados ficam vivos (não
/// voltam a correr o OnCreate nem perdem o que estava escrito).
///
///   void navMainChange(TComponent sender) {
///     hostMain.form = switch (navMain.itemIndex) { 0 => home, 1 => notices, _ => settings };
///   }
class TFormHost extends TControl {
  @override
  String get className => 'TFormHost';

  final List<TForm> _alive = [];
  TForm? _form;

  /// O formulário mostrado. Ao mudar, o anterior fica guardado (escondido).
  TForm? get form => _form;
  set form(TForm? f) {
    if (identical(f, _form)) return;
    final again = f != null && _alive.contains(f);
    if (f != null && !again) {
      _alive.add(f);
      f._embedded = true;
    }
    _form = f;
    _changed();
    // Ao voltar a um formulário já aberto, corre o OnShow dele.
    if (again) f.onShow?.call(f);
  }

  /// Fecha e esquece os formulários guardados (corre o OnClose de cada um).
  void clear() {
    _alive.clear();
    _form = null;
    _changed();
  }

  @override
  Widget createWidget(BuildContext context) {
    if (RadDesign.maybeOf(context) != null) {
      final s = Theme.of(context).colorScheme;
      return Container(
        decoration: BoxDecoration(
          color: s.surfaceContainerHigh,
          border: Border.all(color: s.outlineVariant),
        ),
        alignment: Alignment.center,
        child: Text(
          '$name\n(o formulário escolhido em código)',
          textAlign: TextAlign.center,
          style: TextStyle(color: s.onSurfaceVariant),
        ),
      );
    }
    final f = _form;
    if (f == null) return const SizedBox.shrink();
    return IndexedStack(
      index: _alive.indexOf(f),
      sizing: StackFit.expand,
      children: [for (final a in _alive) TFormView(key: ObjectKey(a), form: a)],
    );
  }
}
// -----------------------------------------------------------------------------
// Layout que flui: TFlowPanel, TGridPanel e TScrollBox
//
// Nos outros contentores cada componente tem Left/Top fixos (como no Delphi).
// Nestes, os filhos ficam uns a seguir aos outros pela ORDEM em que estão
// (a da árvore Estrutura), com Gap entre eles e Padding à volta. Assim o ecrã
// adapta-se a telemóveis, tablets e letra grande sem nada se sobrepor.
//  - Left e Top dos filhos não contam (no designer, arrastar muda a ordem).
//  - Numa coluna, a largura dos filhos é a do contentor (AlignItems=faStretch).
//  - A altura de um TLabel (AutoSize) e de um contentor que flui (AutoSize) é
//    a do conteúdo; a dos outros componentes é o Height.
//  - Numa linha, um filho com Align=alClient ocupa o espaço que sobra.
// -----------------------------------------------------------------------------

/// Sentido de um TFlowPanel: em coluna (de cima para baixo) ou em linha.
enum TFlowDirection { fdColumn, fdRow }

/// Como os filhos se alinham no outro sentido (numa coluna: na largura).
enum TFlowAlign { faStretch, faStart, faCenter, faEnd }

/// O alinhamento num TLayerPanel (o Alignment do Flutter). laInherit: numa camada, sem Align (vale o
/// do painel); no painel, o mesmo que laTopLeft.
enum TLayerAlign {
  laInherit,
  laTopLeft,
  laTopCenter,
  laTopRight,
  laCenterLeft,
  laCenter,
  laCenterRight,
  laBottomLeft,
  laBottomCenter,
  laBottomRight,
}

/// O tamanho das camadas não posicionadas de um TLayerPanel (o StackFit): lfLoose cada uma com o
/// tamanho dela; lfExpand enchem o painel.
enum TLayerFit { lfLoose, lfExpand }

/// O alinhamento de um filho no outro sentido de uma linha ou coluna (o [TControl.alignSelf]).
enum TAlignSelf { asAuto, asStart, asCenter, asEnd, asStretch }

/// Como um filho com [TControl.flex] ocupa a parte dele: ffTight enche-a (Expanded), ffLoose fica
/// com o tamanho dele, até à parte (Flexible com FlexFit.loose).
enum TFlexFit { ffTight, ffLoose }

/// A curva de uma animação implícita ([TControl.animationCurve]): as Curves do Flutter com o
/// mesmo nome (acLinear = Curves.linear, a omissão dos widgets Animated…).
enum TAnimationCurve {
  acLinear,
  acEase,
  acEaseIn,
  acEaseOut,
  acEaseInOut,
  acFastOutSlowIn,
  acDecelerate,
  acBounceOut,
  acElasticOut,
}

/// A Curve do Flutter para [c].
Curve radCurve(TAnimationCurve c) => switch (c) {
  TAnimationCurve.acLinear => Curves.linear,
  TAnimationCurve.acEase => Curves.ease,
  TAnimationCurve.acEaseIn => Curves.easeIn,
  TAnimationCurve.acEaseOut => Curves.easeOut,
  TAnimationCurve.acEaseInOut => Curves.easeInOut,
  TAnimationCurve.acFastOutSlowIn => Curves.fastOutSlowIn,
  TAnimationCurve.acDecelerate => Curves.decelerate,
  TAnimationCurve.acBounceOut => Curves.bounceOut,
  TAnimationCurve.acElasticOut => Curves.elasticOut,
};

/// O filho [w] de [c] com a parte do espaço que sobra ([TControl.flex]), ou [w] sem ela.
Widget _radFlex(TControl c, Widget w) => Flexible(
  key: ObjectKey(c),
  flex: c.flex,
  fit: c.flexFit == TFlexFit.ffLoose ? FlexFit.loose : FlexFit.tight,
  child: w,
);

/// [w] (o filho [c], já com o tamanho dele) com as frações [TControl.widthFactor] e
/// [TControl.heightFactor]: uma parte do espaço que o contentor dá, como o FractionallySizedBox.
/// Num sentido sem limite (uma linha, uma coluna que cresce com o conteúdo) a fração não conta.
Widget _radFraction(TControl c, Widget w) {
  final wf = c.widthFactor;
  final hf = c.heightFactor;
  if (wf <= 0 && hf <= 0) return w;
  return LayoutBuilder(
    builder: (context, cons) {
      final fw = wf > 0 && cons.hasBoundedWidth ? wf : null;
      final fh = hf > 0 && cons.hasBoundedHeight ? hf : null;
      if (fw == null && fh == null) return w;
      return FractionallySizedBox(
        widthFactor: fw,
        heightFactor: fh,
        alignment: AlignmentDirectional.topStart,
        child: w,
      );
    },
  );
}

/// Um filho de um contentor que flui numa caixa de [width] × [height] (null = a do conteúdo), com as
/// frações dele; a chave é o próprio componente.
Widget _radSized(TControl c, BuildContext context, {double? width, double? height}) {
  if (c.widthFactor <= 0 && c.heightFactor <= 0) {
    return SizedBox(key: ObjectKey(c), width: width, height: height, child: c.build(context));
  }
  final box = SizedBox(width: width, height: height, child: c.build(context));
  return KeyedSubtree(key: ObjectKey(c), child: _radFraction(c, box));
}

/// O [TFlowAlign] que um [TAlignSelf] pede (null = asAuto, o do contentor).
TFlowAlign? _selfAlign(TAlignSelf s) => switch (s) {
  TAlignSelf.asAuto => null,
  TAlignSelf.asStart => TFlowAlign.faStart,
  TAlignSelf.asCenter => TFlowAlign.faCenter,
  TAlignSelf.asEnd => TFlowAlign.faEnd,
  TAlignSelf.asStretch => TFlowAlign.faStretch,
};

/// Se algum dos filhos tem um AlignSelf próprio.
bool _anySelfAlign(List<TControl> ctrls) => ctrls.any((c) => c.alignSelf != TAlignSelf.asAuto);

/// Uma linha (Row) com filhos com AlignSelf que fica com a altura do mais alto (AutoSize). Mede a
/// linha duas vezes: com os filhos na altura natural (daí a altura da linha) e com cada faixa
/// ([_RadSelfAlignSlot]) nessa altura. Não usa medidas intrínsecas (IntrinsicHeight), que um
/// LayoutBuilder dentro de um filho (TMemo, TCheckBox, TListView…) não aceita.
class _RadSelfAlignRow extends SingleChildRenderObjectWidget {
  const _RadSelfAlignRow({required Widget super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSelfAlignRow();
}

class _RenderSelfAlignRow extends RenderProxyBox {
  final Set<_RenderSelfAlignSlot> _slots = {};

  /// A altura da linha na segunda medida (null na primeira).
  double? _height;

  void _redoSlots() => invokeLayoutCallback<BoxConstraints>((_) {
    for (final s in _slots) {
      s.markNeedsLayout();
    }
  });

  @override
  void performLayout() {
    final row = child;
    if (row == null) {
      size = constraints.smallest;
      return;
    }
    // Na primeira medida de sempre as faixas ainda não estão registadas (registam-se no layout
    // delas): o _redoSlots fica vazio e a segunda medida já as apanha.
    _height = null;
    _redoSlots();
    row.layout(constraints, parentUsesSize: true);
    _height = row.size.height;
    _redoSlots();
    row.layout(constraints, parentUsesSize: true);
    size = row.size;
  }
}

/// A faixa de um filho de uma linha com AlignSelf: fica com a altura da linha e põe o filho em
/// cima, ao meio, em baixo ou à altura toda ([align]). A altura vem do [_RenderSelfAlignRow] (linha
/// com AutoSize) ou da própria linha esticada (altura fixa); sem ela, fica com a do filho.
class _RadSelfAlignSlot extends SingleChildRenderObjectWidget {
  const _RadSelfAlignSlot({required this.align, required Widget super.child});

  final TFlowAlign align;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSelfAlignSlot(align);

  @override
  void updateRenderObject(BuildContext context, _RenderSelfAlignSlot renderObject) => renderObject.align = align;
}

class _RenderSelfAlignSlot extends RenderShiftedBox {
  _RenderSelfAlignSlot(this._align) : super(null);

  TFlowAlign _align;
  set align(TFlowAlign v) {
    if (v == _align) return;
    _align = v;
    markNeedsLayout();
  }

  _RenderSelfAlignRow? _row;

  @override
  void detach() {
    _row?._slots.remove(this);
    _row = null;
    super.detach();
  }

  @override
  void performLayout() {
    // A faixa é filha direta da Row, e a Row filha direta do _RenderSelfAlignRow.
    final p = parent?.parent;
    final row = p is _RenderSelfAlignRow ? p : null;
    if (!identical(row, _row)) {
      _row?._slots.remove(this);
      _row = row;
    }
    row?._slots.add(this);
    final h = row != null ? row._height : (constraints.hasTightHeight ? constraints.maxHeight : null);
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    final data = c.parentData! as BoxParentData;
    if (h == null || !h.isFinite) {
      c.layout(constraints, parentUsesSize: true);
      size = constraints.constrain(c.size);
      data.offset = Offset.zero;
      return;
    }
    c.layout(_childConstraints(constraints, h), parentUsesSize: true);
    // Um filho esticado pode crescer (texto que aumenta): a faixa cresce com ele e a linha refaz-se.
    size = constraints.constrain(Size(c.size.width, math.max(h, c.size.height)));
    final f = switch (_align) {
      TFlowAlign.faStart => 0.0,
      TFlowAlign.faEnd => 1.0,
      _ => 0.5,
    };
    data.offset = Offset(0, (size.height - c.size.height) * f);
  }

  /// Esticado: pelo menos [h], sem teto (constraints apertadas faziam do filho um relayout
  /// boundary, e uma mudança da altura dele já não chegava à linha). Senão: as de fora, sem o
  /// mínimo, para o filho ficar na altura natural (com [h] como teto, um filho que enche o que lhe
  /// dão, como o TCheckBox, ficava com a altura da linha e não se alinhava).
  BoxConstraints _childConstraints(BoxConstraints constraints, double h) => _align == TFlowAlign.faStretch
      ? constraints.copyWith(minHeight: math.min(h, constraints.maxHeight))
      : constraints.copyWith(minHeight: 0);

  /// A altura da faixa nestas [constraints] (null = a do filho). Na medida a seco, numa linha com
  /// AutoSize, conta a altura natural (a da primeira medida).
  double? _bandHeight(BoxConstraints constraints) {
    final p = parent?.parent;
    if (p is _RenderSelfAlignRow) return null;
    return constraints.hasTightHeight ? constraints.maxHeight : null;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final c = child;
    if (c == null) return constraints.smallest;
    final h = _bandHeight(constraints);
    if (h == null || !h.isFinite) return constraints.constrain(c.getDryLayout(constraints));
    final s = c.getDryLayout(_childConstraints(constraints, h));
    return constraints.constrain(Size(s.width, math.max(h, s.height)));
  }
}

/// O título grande de um formulário (TForm.LargeTitle): nenhum, o médio (112 px aberto) ou o
/// grande (152 px aberto) do Material 3. Fechado, a barra tem 64 px.
enum TLargeTitle { ltNone, ltMedium, ltLarge }

/// O estilo da página de um formulário: o do Material (Scaffold e AppBar) ou o do iOS
/// (CupertinoPageScaffold e CupertinoNavigationBar).
enum TPageStyle { psMaterial, psCupertino }

/// As medidas do título grande, as do SliverAppBar.medium e .large do Flutter.
const double _kLargeTitleBar = 64;
double _largeTitleExtent(TLargeTitle k) => switch (k) {
  TLargeTitle.ltNone => 0,
  TLargeTitle.ltMedium => 112 - _kLargeTitleBar,
  TLargeTitle.ltLarge => 152 - _kLargeTitleBar,
};

/// O título grande aberto: vai no topo do conteúdo que desliza (ou por cima dele, se nada
/// desliza), com a cor da barra.
class _RadLargeTitleHeader extends StatelessWidget {
  const _RadLargeTitleHeader({required this.caption, required this.kind});
  final String caption;
  final TLargeTitle kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final large = kind == TLargeTitle.ltLarge;
    final style = large ? theme.textTheme.headlineMedium : theme.textTheme.headlineSmall;
    final extent = _largeTitleExtent(kind);
    return Material(
      key: const ValueKey('rad-large-title'),
      color: theme.appBarTheme.backgroundColor ?? theme.colorScheme.surface,
      // Como no Flutter: a letra do título escala no máximo 1,34, e o título não é cortado.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.34,
        child: SizedBox(
          height: extent,
          child: ClipRect(
            child: CustomSingleChildLayout(
              delegate: _RadLargeTitleLayout(
                padding: EdgeInsetsDirectional.fromSTEB(16, 0, 16, large ? 28 : 20).resolve(Directionality.of(context)),
                extent: extent,
                rtl: Directionality.of(context) == TextDirection.rtl,
              ),
              child: Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (style ?? const TextStyle()).copyWith(color: theme.colorScheme.onSurface),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Põe o título grande em baixo, ao início, com a margem do Material 3. Se a linha mais a margem
/// de baixo não couberem na altura, a margem encolhe o que falta (as mesmas contas do Flutter).
class _RadLargeTitleLayout extends SingleChildLayoutDelegate {
  const _RadLargeTitleLayout({required this.padding, required this.extent, required this.rtl});
  final EdgeInsets padding;
  final double extent;
  final bool rtl;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.widthConstraints().deflate(padding);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final lift = (childSize.height + padding.bottom - extent).clamp(0.0, padding.bottom);
    final x = rtl ? size.width - padding.right - childSize.width : padding.left;
    return Offset(x, size.height - childSize.height - padding.bottom + lift);
  }

  @override
  bool shouldRelayout(_RadLargeTitleLayout old) => old.padding != padding || old.extent != extent || old.rtl != rtl;
}

/// Diz ao TScrollBox que enche o formulário que o título grande vai no topo dele.
/// Marca o corpo de uma página psCupertino com barra: o corpo fica por baixo da barra translúcida
/// (como no CupertinoPageScaffold) e um TScrollBox lá dentro usa a altura dela como margem de cima.
class _RadUnderBar extends InheritedWidget {
  const _RadUnderBar({required this.active, required super.child});
  final bool active;

  static bool activeIn(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RadUnderBar>()?.active ?? false;

  @override
  bool updateShouldNotify(_RadUnderBar old) => old.active != active;
}

class _RadLargeTitle extends InheritedWidget {
  const _RadLargeTitle({required this.scroller, required this.caption, required this.kind, required super.child});
  final TControl scroller;
  final String caption;
  final TLargeTitle kind;

  static _RadLargeTitle? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_RadLargeTitle>();

  @override
  bool updateShouldNotify(_RadLargeTitle old) =>
      !identical(old.scroller, scroller) || old.caption != caption || old.kind != kind;
}

/// Distribuição do espaço livre no eixo principal do TFlowPanel, por linha ou coluna.
enum TFlowJustify { fjStart, fjCenter, fjEnd, fjSpaceBetween, fjSpaceAround, fjSpaceEvenly }

/// Lugar do painel num formulário Material: no corpo ou no rodapé fixo do Scaffold.
enum TFlowFooter { ffNone, ffEnd, ffCenter }

/// Base dos contentores que dispõem os filhos por ordem.
abstract class TFlowContainer extends TWinControl with TBoxStyle {
  /// Espaço entre os filhos, em píxeis.
  double get gap => _num('gap', 8);
  set gap(num v) => _set('gap', v.toDouble());

  /// Margem interior, em píxeis, à volta de todos os filhos.
  double get padding => _num('padding', 8);
  set padding(num v) => _set('padding', v.toDouble());

  /// A margem de cima e de baixo, quando é diferente da dos lados (o EdgeInsets.symmetric do
  /// Flutter); o Padding fica para os lados. -1 (por omissão) = a do Padding.
  double get paddingVertical => _num('paddingVertical', -1);
  set paddingVertical(num v) => _set('paddingVertical', v.toDouble());

  /// A margem de cima, quando é diferente da de baixo (o EdgeInsets.only do Flutter).
  /// -1 (por omissão) = a do PaddingVertical (ou, sem ele, a do Padding).
  double get paddingTop => _num('paddingTop', -1);
  set paddingTop(num v) => _set('paddingTop', v.toDouble());

  /// A margem de baixo, quando é diferente da de cima. -1 (por omissão) = a do PaddingVertical (ou,
  /// sem ele, a do Padding).
  double get paddingBottom => _num('paddingBottom', -1);
  set paddingBottom(num v) => _set('paddingBottom', v.toDouble());

  /// A altura mínima do painel, em píxeis, com as margens (por ex. 72, a de uma linha de lista de duas
  /// linhas do Material 3). Numa linha (fdRow) os filhos ficam ao centro dessa altura; numa coluna, em
  /// cima. 0 (a omissão): a do conteúdo. Um valor infinito ou negativo fica 0.
  double get minHeight => _num('minHeight', 0);
  set minHeight(num v) => _set('minHeight', v.isFinite && v > 0 ? v.toDouble() : 0.0);

  /// As margens de dentro, com o PaddingVertical, o PaddingTop e o PaddingBottom por cima do Padding.
  EdgeInsets get _insets {
    final v = paddingVertical < 0 ? padding : paddingVertical;
    return EdgeInsets.fromLTRB(
      padding,
      paddingTop < 0 ? v : paddingTop,
      padding,
      paddingBottom < 0 ? v : paddingBottom,
    );
  }

  TFlowAlign get alignItems => _get('alignItems', TFlowAlign.faStretch);
  set alignItems(TFlowAlign v) => _set('alignItems', v);

  /// Largura máxima do conteúdo (0 = sem limite). Em ecrãs largos o conteúdo
  /// fica centrado com esta largura, como numa página web.
  double get maxContentWidth => _num('maxContentWidth', 0);
  set maxContentWidth(num v) => _set('maxContentWidth', v.toDouble());

  /// Se a altura do contentor é a do conteúdo (quando está dentro de outro
  /// contentor que flui). Desligado, usa o Height.
  bool get autoSize => _get('autoSize', true);
  set autoSize(bool v) => _set('autoSize', v);

  /// Dispõe os filhos (já filtrados) dentro da área sem o Padding.
  Widget layoutChildren(BuildContext context, List<TControl> ctrls);
}

/// Componentes cuja altura, num contentor que flui, pode ser a do conteúdo.
mixin TAutoHeight on TControl {
  /// Num contentor que flui (TFlowPanel, TGridPanel, TScrollBox), a altura é a
  /// do conteúdo (cresce com a letra grande). Nos outros contentores conta o Height.
  bool get autoSize => _get('autoSize', true);
  set autoSize(bool v) => _set('autoSize', v);
}

/// Filhos cuja LARGURA é a do conteúdo num contentor que flui: textos e botões
/// com AutoSize e linhas (TFlowPanel fdRow) com AutoSize. Numa linha ficam
/// flexíveis: usam o que precisam, no máximo o que sobra (e aí mudam de linha
/// ou encurtam com …).
bool radFlowFlexible(TControl c) =>
    (c is TLabel && c.autoSize) ||
    (c is TButton && (c.autoSize || (c.style == TButtonStyle.bsFab && c._useM3Metrics &&
        c.caption.isNotEmpty && c._p['width'] == null))) ||
    (c is TChip) ||
    (c is TSegmentedButton && c.flutterMetrics) ||
    (c is TWidgetHost && c.contentWidth) ||
    (c is TFlowPanel && c.contentWidth) ||
    (c is TFlowPanel && c.autoSize && c.direction == TFlowDirection.fdRow);

/// Largura de um filho numa linha, numa Wrap ou numa coluna que não estica:
/// null = a do conteúdo.
double? radFlowWidth(TControl c) => c is TAnimatedPanel || radFlowFlexible(c) || c.usesOptionWidth ? null : c.width;

/// Altura de um filho num contentor que flui (null = a do conteúdo).
double? radFlowHeight(TControl c) {
  if (c is TAnimatedPanel) return null;
  if (c is TAutoHeight && c.autoSize) return null;
  if (c is TEdit && c._naturalField) return null;
  // Um texto com a largura dada (sem AutoSize) e sem altura dada tem a altura do conteúdo, como o
  // `SizedBox(width: w, child: Text(…))` do Flutter: com os 25 de omissão, cada linha da tabela
  // do FormRodape de uma app real (a CelNum) descia 5 (fidelidade de 11/12). Os do designer têm sempre Height.
  if (c is TLabel && !c._p.containsKey('height')) return null;
  // O mesmo para o TIconButton e o TChip: sem altura dada têm a do conteúdo (o botão de 48, a pílula do
  // chip), em vez dos 25 de omissão que os cortavam ao meio (atrito 12 de uma app real). Com Height dado, vale o dado.
  if ((c is TIconButton || c is TChip) && !c._p.containsKey('height')) return null;
  // Um botão com as medidas do Flutter e AutoSize fica com a altura que o Flutter lhe dá.
  if (c is TButton && c.autoSize && c.flutterMetrics) return null;
  // Com «Medidas fiéis ao Flutter», a largura fixa de um ElevatedButton não impõe os 25 de omissão à altura.
  if (c is TButton && c.flutterMetrics && c._useM3Metrics && c.style == TButtonStyle.bsElevated && c._p['height'] == null) {
    return null;
  }
  // O chip com as medidas do Flutter também (32 à vista, 48 com a área de toque no telemóvel).
  if (c is TChip && c._chipMetrics) return null;
  // O botão flutuante com AutoSize tem a altura dele (56, 40 ou 96).
  if (c is TButton && c.autoSize && _radIsFab(c.style)) return null;
  // O mesmo para os botões segmentados com as medidas do Flutter.
  if (c is TSegmentedButton && c.flutterMetrics) return null;
  if (c is TFlowContainer && c is! TScrollBox && c.autoSize) return null;
  // O TScrollBox que desliza para o lado tem a altura do que leva (a do SingleChildScrollView).
  if (c is TScrollBox && c.horizontal && !c._sliverMode) return null;
  return c.height;
}

CrossAxisAlignment _cross(TFlowAlign a, {bool row = false}) => switch (a) {
  // Numa linha, "esticar" a altura obrigava a medir tudo duas vezes:
  // fica ao centro, que é o que se quer quase sempre.
  TFlowAlign.faStretch => row ? CrossAxisAlignment.center : CrossAxisAlignment.stretch,
  TFlowAlign.faStart => CrossAxisAlignment.start,
  TFlowAlign.faCenter => CrossAxisAlignment.center,
  TFlowAlign.faEnd => CrossAxisAlignment.end,
};

/// Os filhos em coluna (usado pelo TFlowPanel e pelo TScrollBox).
Widget radFlowColumn(
  BuildContext context,
  List<TControl> ctrls,
  TFlowContainer f, {
  required bool bounded,
  MainAxisAlignment main = MainAxisAlignment.start,
  TFlowAlign? align,
  bool selfAlign = true,
}) {
  final a = align ?? f.alignItems;
  // Sem [selfAlign] (ou com [align] dado), o AlignSelf dos filhos não conta.
  final self = selfAlign && align == null;
  // Numa coluna que não estica, um filho alTop ou alBottom enche a largura (como no Delphi)
  // e os outros ficam onde o AlignItems os põe: a coluna estica e cada um dos outros alinha-se
  // dentro da sua faixa. (Com ContentWidth não: a largura é a do conteúdo.)
  bool fills(TControl c) => c.align == TAlign.alTop || c.align == TAlign.alBottom;
  // Um filho com AlignSelf também faz a coluna esticar, para ele se alinhar na sua faixa. (Com
  // ContentWidth, [align] dado, não: a largura é a do conteúdo, e o AlignSelf não conta.)
  final fill =
      align == null && ((a != TFlowAlign.faStretch && ctrls.any(fills)) || (self && _anySelfAlign(ctrls)));
  final stretch = fill || a == TFlowAlign.faStretch;
  // O alinhamento de cada filho: alTop/alBottom enchem, o AlignSelf manda, senão o AlignItems.
  TFlowAlign own(TControl c) => fills(c) ? TFlowAlign.faStretch : (self ? _selfAlign(c.alignSelf) : null) ?? a;
  return Column(
    mainAxisSize: bounded ? MainAxisSize.max : MainAxisSize.min,
    mainAxisAlignment: main,
    crossAxisAlignment: fill ? CrossAxisAlignment.stretch : _cross(a),
    spacing: f.gap,
    children: [
      // A chave de cada filho é o próprio componente: quando um filho escondido volta a
      // aparecer, os irmãos não trocam de estado (scroll, texto, animações).
      for (final c in ctrls)
        // Com Flex, a parte do que sobra (Flexible/Expanded); só numa coluna com altura.
        if (bounded && c.flex > 0)
          _radFlex(
            c,
            _radFraction(
              c,
              SizedBox(width: stretch ? null : radFlowWidth(c), height: radFlowHeight(c), child: c.build(context)),
            ),
          )
        else if (bounded && c.align == TAlign.alClient)
          Expanded(key: ObjectKey(c), child: _radFraction(c, c.build(context)))
        else if (fill && own(c) != TFlowAlign.faStretch)
          Align(
            key: ObjectKey(c),
            alignment: switch (own(c)) {
              TFlowAlign.faEnd => Alignment.centerRight,
              TFlowAlign.faCenter => Alignment.center,
              _ => Alignment.centerLeft,
            },
            heightFactor: 1,
            child: _radFraction(
              c,
              SizedBox(width: radFlowWidth(c), height: radFlowHeight(c), child: c.build(context)),
            ),
          )
        else
          _radSized(c, context, width: stretch ? null : radFlowWidth(c), height: radFlowHeight(c)),
    ],
  );
}

/// Widget que dispõe os filhos de um contentor que flui (e se refaz quando
/// um filho muda).
class RadFlow extends StatefulWidget {
  const RadFlow({super.key, required this.container, this.insets = true});
  final TFlowContainer container;

  /// Com false, sem o Padding do contentor à volta (o modelo de um TItemGrid no designer: o Padding da
  /// grelha fica à volta da grelha toda, como na app).
  final bool insets;

  @override
  State<RadFlow> createState() => _RadFlowState();
}

class _RadFlowState extends State<RadFlow> {
  List<TControl> _watched = const [];

  @override
  void initState() {
    super.initState();
    widget.container.addListener(_containerChanged);
    _watch();
  }

  @override
  void didUpdateWidget(RadFlow old) {
    super.didUpdateWidget(old);
    if (!identical(old.container, widget.container)) {
      old.container.removeListener(_containerChanged);
      widget.container.addListener(_containerChanged);
      _watch();
    }
  }

  void _watch() {
    for (final c in _watched) {
      c.removeListener(_childChanged);
    }
    _watched = widget.container.controls;
    for (final c in _watched) {
      c.addListener(_childChanged);
    }
  }

  void _containerChanged() {
    _watch();
    if (mounted) setState(() {});
  }

  void _childChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.container.removeListener(_containerChanged);
    for (final c in _watched) {
      c.removeListener(_childChanged);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.container;
    final design = RadDesign.maybeOf(context) != null;
    final ctrls = [
      for (final c in f.controls)
        if ((design && !c._inBar && !c._inRail) || c._showsIn(context)) c,
    ];
    Widget body = Padding(padding: widget.insets ? f._insets : EdgeInsets.zero, child: f.layoutChildren(context, ctrls));
    if (f.minHeight > 0) {
      // Numa linha (também com Wrap, que por si fica em cima) o conteúdo vai ao centro da altura.
      final row = f is TFlowPanel && f.direction == TFlowDirection.fdRow;
      body = ConstrainedBox(
        constraints: BoxConstraints(minHeight: f.minHeight),
        // heightFactor 1: a altura é a do conteúdo (o ConstrainedBox já põe o mínimo); com AutoSize,
        // também a largura (a linha continua a encolher ao conteúdo).
        child: row
            ? Align(
                alignment: AlignmentDirectional.centerStart,
                heightFactor: 1,
                widthFactor: f.autoSize ? 1 : null,
                child: body,
              )
            : body,
      );
    }
    // No designer, um contentor vazio precisa de altura para lá se largar algo.
    if (design && ctrls.isEmpty) {
      body = ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: body);
    }
    if (f.maxContentWidth > 0) {
      body = Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: f.maxContentWidth),
          child: body,
        ),
      );
    }
    return body;
  }
}

/// Painel que põe os filhos uns a seguir aos outros, em coluna ou em linha
/// (como o TFlowPanel do Delphi). Com Wrap, a linha continua por baixo quando
/// não cabe.
/// Moldura, como o TFrame do Delphi: um bloco de componentes com código e estado próprios
/// (campos, métodos, `_updateTexts`), posto num formulário ou num cartão. O `context`, o
/// `mounted` e o `close` são os do formulário dono. O importador faz uma de cada widget
/// privado com estado (`_InviteForm`, `_MemberCard`…): cada instância guarda o seu estado.
class TFrame extends TFlowPanel {
  TFrame(this.form) {
    padding = 0;
    gap = 8;
    alignItems = TFlowAlign.faStretch;
  }

  /// O formulário onde a moldura está.
  final TForm form;

  @override
  String get className => 'TFrame';

  BuildContext get context => form.context;
  bool get mounted => form.mounted;
  TickerProvider get vsync => form.vsync;
  void close([Object? result]) => form.close(result);

  /// O que a moldura ouve, ouve-o o formulário onde ela está, e larga-o ao fechar (ver
  /// [TForm.listenStream] e [TForm.listenTo]): o código da moldura escreve-se como o de um formulário.
  /// A moldura guarda o que pediu, para o largar no [release] (uma moldura refeita, a de um item
  /// ou a que o _put tira, não fica a ouvir até o formulário fechar).
  StreamSubscription<T> listenStream<T>(Stream<T> stream, FutureOr<void> Function(T value) onData) {
    final sub = form.listenStream<T>(stream, onData);
    _streams.add(sub);
    return sub;
  }

  Future<void> stopListeningStream(StreamSubscription<Object?> subscription) {
    _streams.remove(subscription);
    return form.stopListeningStream(subscription);
  }

  /// Cada par (o que se ouve, o que se chama) chega ao formulário com um callback só da moldura:
  /// largá-lo nunca larga o mesmo par que o formulário, ou outra moldura, também ouça.
  Listenable listenTo(Listenable listenable, [VoidCallback? changed, Listenable? replacing]) {
    if (replacing != null && !identical(replacing, listenable)) stopListening(replacing, changed);
    final own = _listening.putIfAbsent(
      (listenable, changed),
      // (sempre uma closure nova: um tear-off igual noutra moldura juntava os pares no formulário)
      () => changed == null ? () => form._changed() : () => changed(),
    );
    form.listenTo(listenable, own);
    return listenable;
  }

  void stopListening(Listenable listenable, [VoidCallback? changed]) {
    final own = _listening.remove((listenable, changed));
    if (own != null) form.stopListening(listenable, own);
  }

  /// Larga tudo o que a moldura ouvia (o formulário continua a ouvir o seu).
  void release() {
    for (final s in [..._streams]) {
      unawaited(stopListeningStream(s));
    }
    for (final (l, cb) in [..._listening.keys]) {
      stopListening(l, cb);
    }
  }

  final _streams = <StreamSubscription<Object?>>[];
  final _listening = <(Listenable, VoidCallback?), VoidCallback>{};

  /// Corre quando a língua da interface muda (o formulário onde a moldura está avisa-a, a
  /// seguir ao OnLocaleChange dele): o sítio para refazer os textos da moldura.
  TNotifyEvent? onLocaleChange;
}

/// Mantém os comandos acessíveis mesmo numa janela estreita.
class TToolBar extends TFlowContainer {
  @override
  String get className => 'TToolBar';

  bool get vertical => _get('vertical', false);
  set vertical(bool v) => _set('vertical', v);

  @override
  Widget createWidget(BuildContext context) => boxed(context, RadFlow(container: this));

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) => _strip(context, ctrls);

  Widget _strip(BuildContext context, List<TControl> ctrls) {
    final axis = vertical ? Axis.vertical : Axis.horizontal;
    return SingleChildScrollView(
      primary: false,
      scrollDirection: axis,
      child: Flex(
        direction: axis,
        mainAxisSize: MainAxisSize.min,
        spacing: gap.isFinite && gap > 0 ? gap : 0,
        children: [
          for (final c in ctrls) _radSized(c, context, width: radFlowWidth(c), height: radFlowHeight(c)),
        ],
      ),
    );
  }
}

class TFlowPanel extends TFlowContainer {
  @override
  String get className => 'TFlowPanel';

  bool get materialCard => _get('materialCard', false);
  set materialCard(bool v) => _set('materialCard', v);

  bool get _card => materialCard && !radClassic;

  @override
  double get margin => _card ? _num('margin', 4) : super.margin;
  @override
  double get elevation => _card ? _num('elevation', 1) : super.elevation;
  @override
  double get borderRadius => _card ? _num('borderRadius', 12) : super.borderRadius;
  @override
  double get padding => _card ? _num('padding', 0) : super.padding;

  TFlowDirection get direction => _get('direction', TFlowDirection.fdColumn);
  set direction(TFlowDirection v) => _set('direction', v);

  /// Se os filhos passam para a linha (ou coluna) seguinte quando não cabem.
  bool get wrap => _get('wrap', false);

  /// Com [wrap], o espaço entre as linhas (ou colunas) que se formam, em píxeis: o runSpacing do Wrap
  /// do Flutter. -1 (a omissão) = o mesmo do Gap, como sempre foi; 0 = encostadas.
  double get runGap => _num('runGap', -1);
  set runGap(num v) => _set('runGap', v.toDouble());
  set wrap(bool v) => _set('wrap', v);

  /// Onde ficam os filhos no sentido em que fluem quando sobra espaço: numa linha, encostados
  /// à esquerda (fjStart), ao centro, à direita (fjEnd, como os botões de um diálogo) ou com
  /// o espaço repartido entre eles e, com fjSpaceAround ou fjSpaceEvenly, também nas pontas.
  /// Só conta quando o painel é maior do que o conteúdo: não
  /// faz nada se o painel encolhe ao conteúdo (AutoSize nesse sentido) ou se um filho alClient
  /// fica com o que sobra.
  TFlowJustify get justify => _get('justify', TFlowJustify.fjStart);
  set justify(TFlowJustify v) => _set('justify', v);

  /// Numa página Material, os filhos do painel passam para o rodapé nativo.
  TFlowFooter get footer => _get('footer', TFlowFooter.ffNone);
  set footer(TFlowFooter v) => setProperty('footer', v);

  @override
  void setProperty(String prop, Object? value) {
    super.setProperty(prop, value);
    // O formulário tem de voltar a escolher o painel, mesmo ao sair de ffNone.
    if (prop == 'footer' && parent is TForm) parent?._changed();
  }

  /// Em vez de quebrar uma linha em várias, passa o grupo inteiro para coluna.
  bool get overflowBar => _get('overflowBar', false);
  set overflowBar(bool v) => _set('overflowBar', v);

  /// Numa linha ou numa Wrap (dentro de outro TFlowPanel fdRow), ou numa coluna que não estica
  /// os filhos, um painel em COLUNA fica com a largura do filho mais largo em vez do Width
  /// (um botão feito de ícone e texto, um cartão pequeno). Os filhos ficam com a largura
  /// deles: com AlignItems faStretch contam como faStart. Um painel em linha já encolhe com
  /// AutoSize.
  bool get contentWidth => _get('contentWidth', false);
  set contentWidth(bool v) => _set('contentWidth', v);

  MainAxisAlignment get _main => switch (justify) {
    TFlowJustify.fjStart => MainAxisAlignment.start,
    TFlowJustify.fjCenter => MainAxisAlignment.center,
    TFlowJustify.fjEnd => MainAxisAlignment.end,
    TFlowJustify.fjSpaceBetween => MainAxisAlignment.spaceBetween,
    TFlowJustify.fjSpaceAround => MainAxisAlignment.spaceAround,
    TFlowJustify.fjSpaceEvenly => MainAxisAlignment.spaceEvenly,
  };

  @override
  Widget createWidget(BuildContext context) {
    final child = _scaled(context, RadFlow(container: this), height: autoSize ? null : height);
    // O painel continua a desenhar as decorações que o Card não suporta.
    if (!_card || color2 != null || backgroundPicture.isNotEmpty || cornerArcs || animationDuration > 0) {
      return boxed(context, child);
    }
    final line = borderColor;
    return Card(
      color: color,
      margin: EdgeInsets.all(math.max(0, margin)),
      elevation: math.max(0, elevation),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(math.max(0, borderRadius)),
        side: line == null ? BorderSide.none : BorderSide(color: line, width: math.max(0, borderWidth)),
      ),
      child: _tappable(context, child),
    );
  }

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) {
    if (overflowBar) {
      return OverflowBar(
        alignment: _main,
        spacing: gap,
        overflowSpacing: runGap >= 0 ? runGap : gap,
        children: [
          for (final c in ctrls) _radSized(c, context, width: radFlowWidth(c), height: radFlowHeight(c)),
        ],
      );
    }
    final row = direction == TFlowDirection.fdRow;
    if (wrap) {
      return Wrap(
        direction: row ? Axis.horizontal : Axis.vertical,
        alignment: switch (justify) {
          TFlowJustify.fjStart => WrapAlignment.start,
          TFlowJustify.fjCenter => WrapAlignment.center,
          TFlowJustify.fjEnd => WrapAlignment.end,
          TFlowJustify.fjSpaceBetween => WrapAlignment.spaceBetween,
          TFlowJustify.fjSpaceAround => WrapAlignment.spaceAround,
          TFlowJustify.fjSpaceEvenly => WrapAlignment.spaceEvenly,
        },
        spacing: gap,
        runSpacing: runGap >= 0 ? runGap : gap,
        crossAxisAlignment: switch (alignItems) {
          TFlowAlign.faEnd => WrapCrossAlignment.end,
          TFlowAlign.faCenter || TFlowAlign.faStretch => WrapCrossAlignment.center,
          TFlowAlign.faStart => WrapCrossAlignment.start,
        },
        children: [
          for (final c in ctrls) _radSized(c, context, width: radFlowWidth(c), height: radFlowHeight(c)),
        ],
      );
    }
    if (!row) {
      if (contentWidth) {
        // A largura é a do filho mais largo: os filhos não esticam (esticar pedia a largura
        // ao pai, que é o que se quer evitar).
        final a = alignItems == TFlowAlign.faStretch ? TFlowAlign.faStart : alignItems;
        return radFlowColumn(context, ctrls, this, bounded: !autoSize, main: _main, align: a);
      }
      // alClient com AutoSize: se o pai lhe dá uma altura (está num sítio que enche: a página,
      // uma aba, outro alClient), os filhos alClient enchem-na; se não dá (dentro de uma lista
      // que rola), fica do tamanho do conteúdo.
      // (Só com algum filho alClient, que é o único caso em que muda alguma coisa: assim o
      // LayoutBuilder não aparece onde não faz falta, por ex. numa linha de altura intrínseca.)
      if (autoSize && align == TAlign.alClient && ctrls.any((c) => c.align == TAlign.alClient)) {
        return LayoutBuilder(
          builder: (context, c) => radFlowColumn(context, ctrls, this, bounded: c.hasBoundedHeight, main: _main),
        );
      }
      return radFlowColumn(context, ctrls, this, bounded: !autoSize, main: _main);
    }
    // Com AutoSize (e sem nenhum filho alClient) a linha encolhe ao conteúdo
    // quando o pai a deixa (pílulas); esticada pelo pai, ocupa a largura toda.
    // Os filhos flexíveis (textos, botões, pílulas) ficam com o que sobra.
    final hasClient = ctrls.any((c) => c.align == TAlign.alClient);
    // Um filho com Flex divide o que sobra da linha: a linha ocupa a largura toda, como com alClient.
    final shrink = autoSize && !hasClient && !ctrls.any((c) => c.flex > 0);
    // Com algum AlignSelf, cada filho vai numa faixa da altura da linha e alinha-se nela. Com
    // AutoSize, a altura é a do mais alto: o _RadSelfAlignRow mede a linha duas vezes (sem medidas
    // intrínsecas, que um LayoutBuilder lá dentro não aceita); sem AutoSize, é a do painel.
    final selfRow = _anySelfAlign(ctrls);
    Widget sized(TControl c, {double? width}) => SizedBox(
      width: width,
      height: selfRow && c.alignSelf == TAlignSelf.asStretch ? null : radFlowHeight(c),
      child: c.build(context),
    );
    Widget slot(TControl c, Widget w) {
      if (!selfRow) return w;
      // asAuto segue o AlignItems; faStretch numa linha fica ao centro, como sem AlignSelf.
      final own = _selfAlign(c.alignSelf) ?? (alignItems == TFlowAlign.faStretch ? TFlowAlign.faCenter : alignItems);
      return _RadSelfAlignSlot(align: own, child: w);
    }

    Widget row0(double? maxFlexible) {
      final row = Row(
        mainAxisSize: shrink ? MainAxisSize.min : MainAxisSize.max,
        mainAxisAlignment: _main,
        crossAxisAlignment: selfRow
            ? (autoSize ? CrossAxisAlignment.start : CrossAxisAlignment.stretch)
            : _cross(alignItems, row: true),
        spacing: gap,
        children: [
          for (final c in ctrls)
            if (c.flex > 0)
              // A parte do que sobra (Flexible/Expanded), à frente do alClient e dos textos que encolhem.
              _radFlex(c, slot(c, _radFraction(c, sized(c, width: radFlowWidth(c)))))
            else if (c.align == TAlign.alClient)
              Expanded(key: ObjectKey(c), child: slot(c, _radFraction(c, sized(c, width: selfRow ? double.infinity : null))))
            else if (radFlowFlexible(c))
              maxFlexible != null
                  // Ao lado de um alClient: usa só o que precisa (até 60% da linha) e o
                  // alClient fica com o resto (um Flexible dividiria a linha ao meio).
                  ? KeyedSubtree(
                      key: ObjectKey(c),
                      child: slot(c, ConstrainedBox(constraints: BoxConstraints(maxWidth: maxFlexible), child: sized(c))),
                    )
                  // Texto/botão/pílula numa linha: usa o que precisa, no máximo o que sobra.
                  : Flexible(key: ObjectKey(c), child: slot(c, sized(c)))
            else
              KeyedSubtree(key: ObjectKey(c), child: slot(c, _radFraction(c, sized(c, width: radFlowWidth(c))))),
        ],
      );
      return selfRow && autoSize ? _RadSelfAlignRow(child: row) : row;
    }
    if (!hasClient || !ctrls.any(radFlowFlexible)) return row0(null);
    return LayoutBuilder(builder: (context, cons) => row0(cons.hasBoundedWidth ? cons.maxWidth * 0.6 : null));
  }
}

/// Grelha que se adapta à largura: o número de colunas muda entre telemóvel
/// (menos de 600 px), tablet (menos de 1000 px) e computador. Com
/// MinItemWidth > 0, cabem tantas colunas quantas couberem com essa largura.
class TGridPanel extends TFlowContainer {
  @override
  String get className => 'TGridPanel';

  int get columnsPhone => _int('columnsPhone', 2);
  set columnsPhone(int v) => _set('columnsPhone', v);
  int get columnsTablet => _int('columnsTablet', 3);
  set columnsTablet(int v) => _set('columnsTablet', v);
  int get columnsDesktop => _int('columnsDesktop', 4);
  set columnsDesktop(int v) => _set('columnsDesktop', v);

  /// Largura mínima de cada célula (0 = usar ColumnsPhone/Tablet/Desktop).
  double get minItemWidth => _num('minItemWidth', 0);
  set minItemWidth(num v) => _set('minItemWidth', v.toDouble());

  /// Altura de cada célula (0 = a do componente: Height, ou o conteúdo).
  double get itemHeight => _num('itemHeight', 0);
  set itemHeight(num v) => _set('itemHeight', v.toDouble());

  /// Centra as células de cada linha (a última, incompleta, fica ao meio).
  bool get centerItems => _get('centerItems', false);
  set centerItems(bool v) => _set('centerItems', v);

  /// Quantas colunas para a largura [w].
  int columnsFor(double w) {
    if (minItemWidth > 0) {
      return math.max(1, ((w + gap) / (minItemWidth + gap)).floor());
    }
    final n = w < 600 ? columnsPhone : (w < 1000 ? columnsTablet : columnsDesktop);
    return math.max(1, n);
  }

  @override
  Widget createWidget(BuildContext context) => boxed(context, RadFlow(container: this));

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) => LayoutBuilder(
    builder: (context, cons) {
      final w = cons.maxWidth.isFinite ? cons.maxWidth : math.max(0.0, width - 2 * padding);
      final cols = columnsFor(w);
      final cell = math.max(0.0, (w - gap * (cols - 1)) / cols).floorToDouble();
      if (itemHeight <= 0) {
        // Sem altura fixa: linha a linha, cada linha fica com a altura do
        // componente mais alto dela (cartões que crescem com letra grande
        // ficam todos iguais na mesma linha).
        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: gap,
          children: [
            for (var i = 0; i < ctrls.length; i += cols)
              IntrinsicHeight(
                child: Row(
                  mainAxisAlignment: centerItems ? MainAxisAlignment.center : MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (final c in ctrls.skip(i).take(cols))
                      SizedBox(key: ObjectKey(c), width: cell, height: radFlowHeight(c), child: c.build(context)),
                  ],
                ),
              ),
          ],
        );
      }
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        alignment: centerItems ? WrapAlignment.center : WrapAlignment.start,
        children: [
          for (final c in ctrls)
            SizedBox(
              key: ObjectKey(c),
              width: cell,
              height: itemHeight > 0 ? itemHeight : radFlowHeight(c),
              child: c.build(context),
            ),
        ],
      );
    },
  );
}

/// Faixa com deslocamento por arrasto e por botões.
class TPageScroller extends TFlowContainer {
  @override
  String get className => 'TPageScroller';

  TFlowDirection get direction => _get('direction', TFlowDirection.fdRow);
  set direction(TFlowDirection v) => _set('direction', v);
  bool get vertical => direction == TFlowDirection.fdColumn;
  set vertical(bool v) => direction = v ? TFlowDirection.fdColumn : TFlowDirection.fdRow;

  double get step => _num('step', 120);
  set step(num v) => _set('step', v.toDouble());

  @override
  Widget createWidget(BuildContext context) => boxed(context, RadFlow(container: this));

  Widget _strip(BuildContext context, List<TControl> ctrls, ScrollController controller) {
    final axis = vertical ? Axis.vertical : Axis.horizontal;
    return SingleChildScrollView(
      controller: controller,
      primary: false,
      scrollDirection: axis,
      child: Flex(
        direction: axis,
        mainAxisSize: MainAxisSize.min,
        spacing: gap.isFinite && gap > 0 ? gap : 0,
        children: [
          for (final c in ctrls) _radSized(c, context, width: radFlowWidth(c), height: radFlowHeight(c)),
        ],
      ),
    );
  }

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) =>
      _PageScrollerView(key: ValueKey(vertical), bar: this, controls: ctrls);
}

class _PageScrollerView extends StatefulWidget {
  const _PageScrollerView({super.key, required this.bar, required this.controls});
  final TPageScroller bar;
  final List<TControl> controls;
  @override
  State<_PageScrollerView> createState() => _PageScrollerState();
}

class _PageScrollerState extends State<_PageScrollerView> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _move(int direction) {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    final step = widget.bar.step;
    final delta = step.isFinite && step > 0 ? step : p.viewportDimension;
    final to = (p.pixels + direction * delta).clamp(p.minScrollExtent, p.maxScrollExtent);
    _scroll.animateTo(to, duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
  }

  @override
  Widget build(BuildContext context) {
    final bar = widget.bar;
    final vertical = bar.vertical;
    final labels = MaterialLocalizations.of(context);
    return LayoutBuilder(builder: (context, bounds) {
      final main = vertical ? bounds.maxHeight : bounds.maxWidth;
      final cross = vertical ? bounds.maxWidth : bounds.maxHeight;
      final side = math.min(40.0, math.min(cross, main / 3));
      Widget arrow(int direction, IconData icon) => SizedBox.square(
        dimension: side,
        child: IconButton(
          tooltip: direction < 0 ? labels.previousPageTooltip : labels.nextPageTooltip,
          padding: EdgeInsets.zero,
          iconSize: math.min(side, 24),
          icon: Icon(icon),
          onPressed: !bar.enabled ? null : () => _move(direction),
        ),
      );
      final strip = bar._strip(context, widget.controls, _scroll);
      if (!main.isFinite) return strip;
      return Flex(direction: vertical ? Axis.vertical : Axis.horizontal, children: [
        arrow(-1, vertical ? Icons.expand_less : Icons.chevron_left),
        Expanded(child: strip),
        arrow(1, vertical ? Icons.expand_more : Icons.chevron_right),
      ]);
    });
  }
}

/// Área que desliza na vertical, com os filhos em coluna (o ecrã típico de um
/// telemóvel). Com OnRefresh, puxar para baixo no topo chama o evento (para
/// voltar a carregar os dados); o círculo de espera fica enquanto o evento
/// estiver a correr, se ele for `async`.
class TScrollBox extends TFlowContainer {
  @override
  String get className => 'TScrollBox';

  /// Desliza para o lado (o `SingleChildScrollView(scrollDirection: Axis.horizontal)` do Flutter):
  /// os filhos numa linha, cada um com a sua largura, e a altura do TScrollBox num contentor que
  /// flui é a do conteúdo (uma fila de botões ou uma tabela mais larga do que o ecrã). Com
  /// secções (TScrollHeader, TScrollSection) não conta: a rolagem fica na vertical.
  bool get horizontal => _get('horizontal', false);
  set horizontal(bool v) => _set('horizontal', v);

  /// "Puxar para atualizar".
  TNotifyEvent? onRefresh;

  Future<void> _refresh() async {
    final Function? f = onRefresh;
    if (f == null) return;
    final Object? r = f(this);
    if (r is Future) await r;
  }

  /// Com algum TScrollHeader ou TScrollSection, a rolagem é feita de secções (os slivers do
  /// Flutter): o cabeçalho que recolhe, as secções e os filhos soltos, pela ordem.
  bool get _sliverMode => components.any((c) => c is TScrollHeader || c is TScrollSection);

  /// As secções, para a CustomScrollView: cada cabeçalho à parte (para o Pinned ficar no topo da
  /// rolagem toda); o resto entre cabeçalhos num grupo com o Padding, e o Gap entre os filhos.
  List<Widget> _slivers(BuildContext context, _RadLargeTitle? lt) {
    final out = <Widget>[
      if (lt != null && identical(lt.scroller, this))
        SliverToBoxAdapter(child: _RadLargeTitleHeader(caption: lt.caption, kind: lt.kind)),
    ];
    final body = <Widget>[];
    void flush() {
      if (body.isEmpty) return;
      out.add(SliverPadding(padding: _insets, sliver: SliverMainAxisGroup(slivers: List.of(body))));
      body.clear();
    }

    for (final c in controls) {
      if (!c._showsIn(context)) continue;
      if (c is TScrollHeader) {
        flush();
        out.add(c._sliverWidget(context));
        continue;
      }
      final s = c is TScrollSection
          ? c._sliverWidget(context)
          : SliverToBoxAdapter(child: _radSliverChild(this, c, context));
      body.add(body.isEmpty || gap <= 0 ? s : SliverPadding(padding: EdgeInsets.only(top: gap), sliver: s));
    }
    flush();
    return out;
  }

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    final pull = onRefresh != null && !design;
    _designSlivers = design && _sliverMode;
    if (!design && _sliverMode) {
      Widget scroll = CustomScrollView(
        physics: pull ? const AlwaysScrollableScrollPhysics() : null,
        slivers: _slivers(context, _RadLargeTitle.maybeOf(context)),
      );
      if (pull) scroll = RefreshIndicator(onRefresh: _refresh, child: scroll);
      return boxed(context, scroll);
    }
    Widget content = RadFlow(container: this);
    // Com TForm.LargeTitle, o título grande vai no topo do que desliza (e sai com ele).
    final lt = design ? null : _RadLargeTitle.maybeOf(context);
    if (lt != null && identical(lt.scroller, this)) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          _RadLargeTitleHeader(caption: lt.caption, kind: lt.kind),
          content,
        ],
      );
    }
    // Por baixo da barra translúcida do iOS: a margem de cima é a da barra (o MediaQuery.padding),
    // e o conteúdo rola por baixo dela, como num ListView do Flutter.
    final under = !design && _RadUnderBar.activeIn(context);
    final top = under ? MediaQuery.paddingOf(context).top : 0.0;
    if (top > 0) content = MediaQuery.removePadding(context: context, removeTop: true, child: content);
    Widget scroll = SingleChildScrollView(
      scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
      physics: pull ? const AlwaysScrollableScrollPhysics() : null,
      padding: top > 0 ? EdgeInsets.only(top: top) : null,
      child: content,
    );
    if (pull) scroll = RefreshIndicator(onRefresh: _refresh, child: scroll);
    return boxed(context, scroll);
  }

  /// No designer, com secções: desenha-se como a app (cada cabeçalho à largura toda, o Padding em
  /// cada grupo entre cabeçalhos). O RadFlow não põe o Padding à volta de tudo (ver [_insets]).
  bool _designSlivers = false;

  @override
  EdgeInsets get _insets => _designSlivers ? EdgeInsets.zero : _ownInsets;

  /// O Padding do TScrollBox (o [_insets] de qualquer contentor que flui).
  EdgeInsets get _ownInsets => super._insets;

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) {
    if (horizontal && !_designSlivers && !_sliverMode) {
      // (numa linha sem limite de largura: cada filho com a sua largura, ou a do conteúdo)
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: gap,
        children: [
          for (final c in ctrls)
            SizedBox(key: ObjectKey(c), width: radFlowWidth(c), height: radFlowHeight(c), child: c.build(context)),
        ],
      );
    }
    if (!_designSlivers) return radFlowColumn(context, ctrls, this, bounded: false);
    final parts = <Widget>[];
    var run = <TControl>[];
    void flush() {
      if (run.isEmpty) return;
      parts.add(Padding(padding: _ownInsets, child: radFlowColumn(context, run, this, bounded: false)));
      run = <TControl>[];
    }

    for (final c in ctrls) {
      if (c is TScrollHeader) {
        flush();
        parts.add(KeyedSubtree(key: ObjectKey(c), child: c.build(context)));
      } else {
        run.add(c);
      }
    }
    flush();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: parts);
  }
}

/// Um filho [c] de [f] numa lista de secções (uma linha da SliverList ou um SliverToBoxAdapter):
/// à largura toda com faStretch; senão com a largura dele, alinhado pelo AlignItems.
Widget _radSliverChild(TFlowContainer f, TControl c, BuildContext context) {
  final h = radFlowHeight(c);
  if (f.alignItems == TFlowAlign.faStretch) {
    return SizedBox(key: ObjectKey(c), height: h, child: c.build(context));
  }
  return Align(
    key: ObjectKey(c),
    alignment: switch (f.alignItems) {
      TFlowAlign.faCenter => AlignmentDirectional.center,
      TFlowAlign.faEnd => AlignmentDirectional.centerEnd,
      _ => AlignmentDirectional.centerStart,
    },
    child: SizedBox(width: radFlowWidth(c), height: h, child: c.build(context)),
  );
}

/// As alturas do cabeçalho que recolhe ([TScrollHeader]), as do app_bar.dart do Flutter: o pequeno
/// tem a do AppBar (kToolbarHeight); o médio e o grande, as do SliverAppBar.medium e .large
/// (_MediumScrollUnderFlexibleConfig e _LargeScrollUnderFlexibleConfig: recolhido e aberto).
const double radHeaderSmallHeight = kToolbarHeight;
const double radHeaderMediumCollapsed = 64;
const double radHeaderMediumExpanded = 112;
const double radHeaderLargeCollapsed = 64;
const double radHeaderLargeExpanded = 152;

/// O tamanho do [TScrollHeader]: o do AppBar, o médio (64 a 112) ou o grande (64 a 152).
enum TScrollHeaderKind { shSmall, shMedium, shLarge }

/// Deslocação do fundo quando o cabeçalho recolhe, como no FlexibleSpaceBar.
enum TCollapseMode { cmParallax, cmPin, cmNone }

/// O cabeçalho que recolhe de um TScrollBox (o SliverAppBar do Flutter): o Caption como título e os
/// filhos como ações, à direita. No TScrollBox, rola com o conteúdo; com Pinned fica no topo
/// (recolhido, no médio e no grande); com Floating volta logo que se rola para cima, e com Snap
/// aparece de uma vez. Fora de um TScrollBox (e no designer) desenha-se aberto, no sítio.
class TScrollHeader extends TFlowContainer {
  @override
  String get className => 'TScrollHeader';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  TScrollHeaderKind get kind => _get('kind', TScrollHeaderKind.shSmall);
  set kind(TScrollHeaderKind v) => _set('kind', v);

  /// Desenha o Caption no espaço que encolhe ao rolar, alinhado ao início.
  bool get flexibleTitle => _get('flexibleTitle', false);
  set flexibleTitle(bool v) => _set('flexibleTitle', v);

  Color? get flexibleColor => radResolveColor(_get<Color?>('flexibleColor', null));
  set flexibleColor(Color? v) => _set('flexibleColor', v);
  Color? get flexibleColor2 => radResolveColor(_get<Color?>('flexibleColor2', null));
  set flexibleColor2(Color? v) => _set('flexibleColor2', v);
  TCollapseMode get collapseMode => _get('collapseMode', TCollapseMode.cmParallax);
  set collapseMode(TCollapseMode v) => _set('collapseMode', v);

  @override
  bool get _pictureInBox => false;

  FlexibleSpaceBar? _flexibleSpace(BuildContext context) {
    final first = flexibleColor, last = flexibleColor2;
    final pic = backgroundPicture;
    Widget? background;
    if (first != null || last != null || pic.isNotEmpty) {
      final design = RadDesign.maybeOf(context);
      background = DecoratedBox(
        decoration: BoxDecoration(
          color: first ?? last,
          gradient: first != null && last != null
              ? LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [first, last])
              : null,
          image: _backgroundImage(context),
        ),
        child: design != null && pic.startsWith('http') ? design.webImagePlaceholder(pic) : null,
      );
    }
    if (!flexibleTitle && background == null) return null;
    return FlexibleSpaceBar(
      centerTitle: false,
      title: flexibleTitle ? Text(caption) : null,
      background: background,
      collapseMode: switch (collapseMode) {
        TCollapseMode.cmParallax => CollapseMode.parallax,
        TCollapseMode.cmPin => CollapseMode.pin,
        TCollapseMode.cmNone => CollapseMode.none,
      },
    );
  }

  /// Fica no topo ao rolar (recolhido, no médio e no grande).
  bool get pinned => _get('pinned', false);
  set pinned(bool v) => _set('pinned', v);

  /// Volta a aparecer logo que se rola para cima, sem ir ao início.
  bool get floating => _get('floating', false);
  set floating(bool v) => _set('floating', v);

  /// Com Floating: aparece e desaparece de uma vez, sem ficar a meio.
  bool get snap => _get('snap', false);
  set snap(bool v) => _set('snap', v);

  /// A altura aberta, em píxeis. 0 = a do tamanho (56, 112 ou 152).
  double get expandedHeight => _num('expandedHeight', 0);
  set expandedHeight(num v) => _set('expandedHeight', v.toDouble());

  /// A seta de voltar à esquerda do título (o BackButton do Material): volta como o Voltar do sistema (e
  /// pergunta antes se o formulário tem OnCloseQuery). Só aparece quando há um ecrã por baixo a que voltar;
  /// no primeiro ecrã não há seta. False (a omissão): sem seta.
  bool get backButton => _get('backButton', false);
  set backButton(bool v) => _set('backButton', v);

  /// A seta de voltar à vista, ou null. No designer é só o desenho dela (não volta a nada).
  Widget? _backWidget(BuildContext context) {
    if (!backButton) return null;
    if (RadDesign.maybeOf(context) != null) {
      return const Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Icon(Icons.arrow_back));
    }
    return (ModalRoute.of(context)?.canPop ?? false) ? const BackButton() : null;
  }

  double get _collapsed => kind == TScrollHeaderKind.shSmall ? radHeaderSmallHeight : radHeaderMediumCollapsed;

  double get _expanded {
    if (expandedHeight > 0) return expandedHeight;
    return switch (kind) {
      TScrollHeaderKind.shSmall => radHeaderSmallHeight,
      TScrollHeaderKind.shMedium => radHeaderMediumExpanded,
      TScrollHeaderKind.shLarge => radHeaderLargeExpanded,
    };
  }

  /// O SliverAppBar, refeito quando o cabeçalho muda.
  Widget _sliverWidget(BuildContext context) => ListenableBuilder(
    listenable: this,
    builder: (context, child) {
      final space = _flexibleSpace(context);
      final title = flexibleTitle ? null : Text(caption);
      final actions = [
        for (final c in controls)
          if (c._showsIn(context))
            Center(
              key: ObjectKey(c),
              child: SizedBox(width: radFlowWidth(c), height: radFlowHeight(c), child: c.build(context)),
            ),
      ];
      final eh = expandedHeight > 0 ? expandedHeight : null;
      final fl = floating || snap; // o Snap só existe com Floating
      final back = _backWidget(context);
      return switch (kind) {
        TScrollHeaderKind.shSmall => SliverAppBar(
          leading: back,
          title: title,
          flexibleSpace: space,
          actions: actions,
          pinned: pinned,
          floating: fl,
          snap: snap,
          expandedHeight: eh,
          backgroundColor: color,
          automaticallyImplyLeading: false,
        ),
        TScrollHeaderKind.shMedium => SliverAppBar.medium(
          leading: back,
          title: title,
          flexibleSpace: space,
          actions: actions,
          pinned: pinned,
          floating: fl,
          snap: snap,
          expandedHeight: eh,
          backgroundColor: color,
          automaticallyImplyLeading: false,
        ),
        TScrollHeaderKind.shLarge => SliverAppBar.large(
          leading: back,
          title: title,
          flexibleSpace: space,
          actions: actions,
          pinned: pinned,
          floating: fl,
          snap: snap,
          expandedHeight: eh,
          backgroundColor: color,
          automaticallyImplyLeading: false,
        ),
      };
    },
  );

  /// Fora de um TScrollBox e no designer: o cabeçalho aberto, com o título e as ações.
  @override
  Widget createWidget(BuildContext context) {
    final theme = Theme.of(context);
    final small = kind == TScrollHeaderKind.shSmall;
    final back = _backWidget(context);
    final bar = Row(
      children: [
        back ?? const SizedBox(width: 16),
        Expanded(
          child: small && !flexibleTitle
              ? Text(caption, style: theme.textTheme.titleLarge, overflow: TextOverflow.ellipsis)
              : const SizedBox(),
        ),
        RadFlow(container: this),
        const SizedBox(width: 4),
      ],
    );
    Widget header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: _collapsed, child: bar),
        if (!small && !flexibleTitle)
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
                child: Text(
                  caption,
                  style: kind == TScrollHeaderKind.shLarge
                      ? theme.textTheme.headlineMedium
                      : theme.textTheme.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
      ],
    );
    // Fora da lista não há SliverAppBar para fornecer as medidas do espaço flexível.
    final space = _flexibleSpace(context);
    if (space != null) {
      final extent = math.max(_collapsed, _expanded);
      header = Stack(
        fit: StackFit.expand,
        children: [
          FlexibleSpaceBar.createSettings(
            minExtent: _collapsed,
            maxExtent: extent,
            currentExtent: extent,
            hasLeading: back != null,
            child: space,
          ),
          header,
        ],
      );
    }
    // No designer: uma etiqueta em baixo, à direita, com o tamanho e as opções (o que não se vê
    // parado), e o aviso quando não está num TScrollBox (aí não recolhe).
    if (RadDesign.maybeOf(context) != null) header = Stack(fit: StackFit.expand, children: [header, _designTag(theme)]);
    return boxed(
      context,
      Material(
        color: color ?? theme.colorScheme.surface,
        child: SizedBox(height: _expanded, child: header),
      ),
    );
  }

  /// A etiqueta do designer: "shMedium · Pinned · Floating · Snap" e, fora de um TScrollBox, o aviso.
  Widget _designTag(ThemeData theme) {
    final s = theme.colorScheme;
    final small = TextStyle(color: s.onSurfaceVariant, fontSize: 11);
    final options = [
      kind.name,
      if (flexibleTitle) 'FlexibleTitle',
      if (pinned) 'Pinned',
      if (floating || snap) 'Floating',
      if (snap) 'Snap',
    ];
    return PositionedDirectional(
      end: 4,
      bottom: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (parent is! TScrollBox)
            Text('fora de um TScrollBox: não recolhe', style: small.copyWith(color: s.error)),
          Text(options.join(' · '), style: small),
        ],
      ),
    );
  }

  /// As ações, em linha.
  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: gap,
    children: [
      for (final c in ctrls)
        SizedBox(key: ObjectKey(c), width: radFlowWidth(c), height: radFlowHeight(c), child: c.build(context)),
    ],
  );
}

/// Como um [TScrollSection] põe os filhos: ssBox num bloco (o SliverToBoxAdapter), ssList numa lista
/// preguiçosa (a SliverList: só se constroem os que se veem), ssGrid numa grelha preguiçosa (a
/// SliverGrid) e ssFill no espaço que sobra da vista (o SliverFillRemaining).
enum TSectionKind { ssBox, ssList, ssGrid, ssFill }

/// Uma secção de um TScrollBox (um sliver do Flutter). ssBox: os filhos num bloco, em coluna, como
/// num TFlowPanel. ssList: os filhos numa lista preguiçosa, e um TItemList lá dentro dá os itens dele
/// à mesma lista (a SliverList.builder), sem rolar por si. Fora de um TScrollBox (e no designer)
/// desenha-se como um TFlowPanel em coluna.
class TScrollSection extends TFlowContainer {
  @override
  String get className => 'TScrollSection';

  TSectionKind get kind => _get('kind', TSectionKind.ssBox);
  set kind(TSectionKind v) => _set('kind', v);

  /// Com ssGrid: quantas colunas (sem MinItemWidth).
  int get columns => _int('columns', 2);
  set columns(int v) => _set('columns', v);

  /// Com ssGrid: a largura mínima de cada célula; cabem tantas colunas quantas couberem (como no
  /// TGridPanel). 0 = as Columns.
  double get minItemWidth => _num('minItemWidth', 0);
  set minItemWidth(num v) => _set('minItemWidth', v.toDouble());

  /// Com ssGrid: a altura de cada célula (o mainAxisExtent). 0 = células quadradas (o aspeto 1 do
  /// SliverGrid do Flutter).
  double get itemHeight => _num('itemHeight', 0);
  set itemHeight(num v) => _set('itemHeight', v.toDouble());

  /// Quantas colunas numa largura [w].
  int _columnsFor(double w) =>
      minItemWidth > 0 ? math.max(1, ((w + gap) / (minItemWidth + gap)).floor()) : math.max(1, columns);

  /// O sliver da secção, refeito quando ela, a lista dos filhos ou um TItemList dela muda.
  Widget _sliverWidget(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([
      this,
      for (final c in controls)
        if (c is TItemList) c,
    ]),
    builder: (context, child) => switch (kind) {
      TSectionKind.ssBox => SliverToBoxAdapter(child: build(context)),
      TSectionKind.ssList => _list(context),
      TSectionKind.ssGrid => _grid(context),
      TSectionKind.ssFill => SliverFillRemaining(child: build(context)),
    },
  );

  /// ssGrid: cada filho solto é uma célula e cada TItemList dá uma célula por item, pela ordem,
  /// numa SliverGrid preguiçosa com o Padding à volta e o Gap entre as células.
  Widget _grid(BuildContext context) {
    final ctrls = [
      for (final c in controls)
        if (c._showsIn(context)) c,
    ];
    int cells(TControl c) => c is TItemList ? c.count : 1;
    final total = ctrls.fold<int>(0, (n, c) => n + cells(c));
    Widget cell(BuildContext context, int index) {
      var k = index;
      for (final c in ctrls) {
        final n = cells(c);
        if (k < n) return c is TItemList ? c._item(k).build(context) : KeyedSubtree(key: ObjectKey(c), child: c.build(context));
        k -= n;
      }
      return const SizedBox.shrink();
    }

    return SliverPadding(
      padding: _insets,
      sliver: SliverLayoutBuilder(
        builder: (context, cons) => SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _columnsFor(cons.crossAxisExtent),
            mainAxisSpacing: gap,
            crossAxisSpacing: gap,
            mainAxisExtent: itemHeight > 0 ? itemHeight : null,
          ),
          delegate: SliverChildBuilderDelegate(cell, childCount: total),
        ),
      ),
    );
  }

  /// A grelha parada (no designer e fora de um TScrollBox): as células com a largura das colunas e a
  /// altura do ItemHeight (ou quadradas); um TItemList à largura toda, com o modelo.
  Widget _gridBox(BuildContext context, List<TControl> ctrls) => LayoutBuilder(
    builder: (context, cons) {
      final w = cons.maxWidth.isFinite ? cons.maxWidth : math.max(0.0, width - 2 * padding);
      final cols = _columnsFor(w);
      final cw = math.max(0.0, (w - gap * (cols - 1)) / cols).floorToDouble();
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final c in ctrls)
            SizedBox(
              key: ObjectKey(c),
              width: c is TItemList ? w : cw,
              height: c is TItemList ? radFlowHeight(c) : (itemHeight > 0 ? itemHeight : cw),
              child: c.build(context),
            ),
        ],
      );
    },
  );

  /// ssList: os filhos soltos em SliverList preguiçosas e cada TItemList com os itens dele, pela
  /// ordem, com o Padding à volta e o Gap entre eles.
  Widget _list(BuildContext context) {
    final ctrls = [
      for (final c in controls)
        if (c._showsIn(context)) c,
    ];
    final slivers = <Widget>[];
    var run = <TControl>[];
    var first = true;
    Widget spaced(Widget sliver, bool top) =>
        top && gap > 0 ? SliverPadding(padding: EdgeInsets.only(top: gap), sliver: sliver) : sliver;
    void flush() {
      if (run.isEmpty) return;
      final r = run;
      run = <TControl>[];
      final top = !first;
      first = false;
      slivers.add(spaced(
        SliverList.separated(
          itemCount: r.length,
          itemBuilder: (context, i) => _radSliverChild(this, r[i], context),
          separatorBuilder: (context, i) => SizedBox(height: gap),
        ),
        top,
      ));
    }

    for (final c in ctrls) {
      if (c is TItemList) {
        flush();
        final top = !first;
        first = false;
        slivers.add(spaced(c._sliver(context), top));
      } else {
        run.add(c);
      }
    }
    flush();
    return SliverPadding(padding: _insets, sliver: SliverMainAxisGroup(slivers: slivers));
  }

  @override
  Widget createWidget(BuildContext context) {
    final Widget flow = RadFlow(container: this);
    if (RadDesign.maybeOf(context) == null) return boxed(context, flow);
    // No designer: uma faixa com o nome e o Kind por cima dos filhos (o bloco e a lista desenham-se
    // iguais, parados) e, fora de um TScrollBox, o aviso.
    final s = Theme.of(context).colorScheme;
    final small = TextStyle(color: s.onSurfaceVariant, fontSize: 12);
    final what = switch (kind) {
      TSectionKind.ssBox => 'ssBox (um bloco)',
      TSectionKind.ssList => 'ssList (lista preguiçosa)',
      TSectionKind.ssGrid => 'ssGrid (grelha preguiçosa)',
      TSectionKind.ssFill => 'ssFill (enche o resto da vista)',
    };
    return boxed(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            color: s.surfaceContainerHigh,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('$name · $what', maxLines: 1, overflow: TextOverflow.ellipsis, style: small),
                if (parent is! TScrollBox)
                  Text(
                    'fora de um TScrollBox: desenha-se como um painel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: small.copyWith(color: s.error),
                  ),
              ],
            ),
          ),
          flow,
        ],
      ),
    );
  }

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) {
    if (kind == TSectionKind.ssGrid) return _gridBox(context, ctrls);
    // ssFill: no SliverFillRemaining a secção tem a altura que sobra e um filho alClient estica
    // nela; sem altura dada (no designer, fora de um TScrollBox), fica com a do conteúdo.
    if (kind == TSectionKind.ssFill) {
      return LayoutBuilder(
        builder: (context, cons) => radFlowColumn(context, ctrls, this, bounded: cons.hasBoundedHeight),
      );
    }
    return radFlowColumn(context, ctrls, this, bounded: false);
  }
}

/// O LayoutBuilder do Flutter como contentor: os filhos ficam em coluna, como num TFlowPanel, e os
/// VisibleFromWidth e VisibleUntilWidth dos filhos diretos medem a largura da caixa (a que o pai lhe
/// dá), e não a da janela. Assim um painel lateral ou um diálogo estreito escolhe o ramo estreito
/// mesmo numa janela larga: põe o ramo largo com VisibleFromWidth 600 e o estreito com
/// VisibleUntilWidth 600. Os filhos sem limites aparecem sempre; os netos continuam a medir a janela.
/// No designer só se desenha o ramo da largura atual (os outros ficam na árvore Estrutura).
/// O número do frame (para o OnLayout saber se corre em frames seguidos). Conta só depois de o primeiro
/// TLayoutBox com OnLayout se desenhar.
int _radFrame = 0;
bool _radCountingFrames = false;

void _radCountFrames() {
  if (_radCountingFrames) return;
  _radCountingFrames = true;
  WidgetsBinding.instance.addPersistentFrameCallback((_) => _radFrame++);
}

class TLayoutBox extends TFlowContainer {
  @override
  String get className => 'TLayoutBox';

  /// Acontece quando as restrições da caixa mudam (o builder de um LayoutBuilder): o código lê
  /// [layoutMaxWidth] e [layoutMaxHeight] e põe medidas nos componentes. A primeira vez corre dentro do
  /// layout, antes de os filhos se construírem (o primeiro frame já sai certo); as seguintes, depois do
  /// frame em que o maxWidth ou o maxHeight mudaram. Não corre no designer.
  TNotifyEvent? onLayout;

  /// O maxWidth das restrições da caixa na última vez que o [onLayout] correu (double.infinity sem
  /// limite; 0 antes da primeira).
  double get layoutMaxWidth => _layoutW;

  /// O maxHeight das restrições da caixa na última vez que o [onLayout] correu.
  double get layoutMaxHeight => _layoutH;

  double _layoutW = 0, _layoutH = 0;
  Size? _layoutSeen;

  /// Quantas vezes seguidas o OnLayout correu por causa dele próprio, e em que frame foi a última.
  int _layoutStreak = 0, _layoutFrame = -2;
  bool _layoutWarned = false;

  /// Se a última vez o handler mudou a caixa ou algo fora dela (o que pode mudar as restrições dela).
  bool _layoutTouchedOutside = false;

  /// Guarda contra o ciclo: o máximo de vezes seguidas em que o handler muda o que muda as restrições da
  /// própria caixa (um handler assim não pára de outra maneira). As mudanças de fora (a janela a
  /// redimensionar) não contam: correm sempre.
  static const _maxLayoutStreak = 2;

  /// Se [c] está dentro da caixa (um filho, ou um filho de um filho): o que lá muda não muda as
  /// restrições dela.
  bool _insideBox(TComponent c) {
    for (var p = c.parent; p != null; p = p.parent) {
      if (identical(p, this)) return true;
    }
    return false;
  }

  void _layoutChanged(BuildContext context, BoxConstraints cons) {
    final seen = Size(cons.maxWidth, cons.maxHeight);
    if (seen == _layoutSeen) return;
    final first = _layoutSeen == null;
    final frame = _radFrame;
    // Em ciclo só se a mudança vem no frame logo a seguir a uma vez em que o handler mexeu no que muda
    // as restrições da caixa.
    final caused = frame - _layoutFrame <= 1 && _layoutTouchedOutside;
    _layoutStreak = caused ? _layoutStreak + 1 : 1;
    if (_layoutStreak == 1) _layoutWarned = false;
    if (_layoutStreak > _maxLayoutStreak) {
      if (!_layoutWarned) {
        _layoutWarned = true;
        debugPrint('DartRAD: o OnLayout de $name mudou as restrições da própria caixa $_maxLayoutStreak vezes '
            'seguidas; parou para não entrar em ciclo (fica o último valor).');
      }
      return;
    }
    _layoutSeen = seen;
    _layoutFrame = frame;
    void run() {
      _layoutW = seen.width;
      _layoutH = seen.height;
      final changed = TComponent._trackedChanges = <TComponent>{};
      try {
        onLayout?.call(this);
      } finally {
        TComponent._trackedChanges = null;
        _layoutTouchedOutside = changed.any((c) => !_insideBox(c));
      }
    }

    if (first) {
      TComponent._holdChanges(run);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // A caixa pode ter saído entretanto (o formulário fechou): não se corre o código dela.
        if (context.mounted) run();
      });
    }
  }

  @override
  void destroying() {
    super.destroying();
    // O formulário fechou: se voltar a abrir, o OnLayout corre outra vez a primeira vez dentro do layout.
    _layoutSeen = null;
    _layoutStreak = 0;
    _layoutFrame = -2;
    _layoutWarned = false;
    _layoutTouchedOutside = false;
  }

  /// A largura que o LayoutBuilder deu à caixa na última vez (null antes de se desenhar ou sem limite).
  double? _boxWidth;
  bool _boxBoundedHeight = false;

  @override
  Widget createWidget(BuildContext context) => boxed(
    context,
    LayoutBuilder(
      builder: (context, cons) {
        _boxWidth = cons.hasBoundedWidth ? cons.maxWidth : null;
        _boxBoundedHeight = cons.hasBoundedHeight;
        if (onLayout != null && RadDesign.maybeOf(context) == null) {
          _radCountFrames();
          _layoutChanged(context, cons);
        }
        return RadFlow(container: this);
      },
    ),
  );

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) {
    // A correr, o RadFlow já deixou de fora os que não cabem; no designer chegam todos, e a caixa
    // mostra só o ramo da largura atual.
    final kids = [
      for (final c in ctrls)
        if (c._fitsWidth(context)) c,
    ];
    // Como no TFlowPanel: um filho alClient enche a altura quando a caixa a tem.
    final fill = !autoSize || kids.any((c) => c.align == TAlign.alClient);
    return radFlowColumn(context, kids, this, bounded: _boxBoundedHeight && fill);
  }
}

/// Gaveta lateral do formulário (Drawer do Flutter), com os filhos em coluna.
/// No designer vê-se no sítio (Left/Top/Height) para se desenhar o conteúdo.
/// Na app abre pelo botão de menu da barra, pelo gesto da borda ou em código.
///
///   void btnMenuClick(TComponent sender) => drawer1.open();
class TDrawer extends TFlowContainer {
  @override
  String get className => 'TDrawer';

  /// Mostra a gaveta no corpo da página em vez de a ligar ao Scaffold.
  bool get inline => _get('inline', false);
  set inline(bool v) => setProperty('inline', v);

  /// dsStart usa o drawer do Scaffold e dsEnd usa o endDrawer.
  TDrawerSide get side => _get('side', TDrawerSide.dsStart);
  set side(TDrawerSide v) => setProperty('side', v);

  @override
  void setProperty(String prop, Object? value) {
    super.setProperty(prop, value);
    // O lado muda a barra e o Scaffold, mesmo com a gaveta fechada.
    if (prop == 'side' || prop == 'inline') _ownerForm?._changed();
  }

  /// A largura da gaveta, em píxeis (304 = a do Drawer do Flutter).
  @override
  double get width => _num('width', 304);

  // Por omissão vai para a gaveta do Scaffold.
  @override
  bool get _shown => inline && super._shown;

  TForm? get _ownerForm {
    for (TComponent? c = parent; c != null; c = c.parent) {
      if (c is TForm) return c;
    }
    return null;
  }

  /// Só a primeira gaveta visível de cada lado fica ligada ao Scaffold.
  static ({TDrawer? start, TDrawer? end}) _forForm(TForm form) {
    TDrawer? start, end;
    for (final d in form.allComponents.whereType<TDrawer>()) {
      if (!d._available) continue;
      if (d.side == TDrawerSide.dsEnd) {
        end ??= d;
      } else {
        start ??= d;
      }
      if (start != null && end != null) break;
    }
    return (start: start, end: end);
  }

  bool get _atEnd => side == TDrawerSide.dsEnd;

  ScaffoldState? get _scaffold {
    final form = _ownerForm;
    if (form == null) return null;
    final drawers = _forForm(form);
    if (!identical(this, _atEnd ? drawers.end : drawers.start)) return null;
    // A página à frente (a rota atual) ou a mais recente que ainda tenha esta gaveta.
    ScaffoldState? last;
    for (final k in form._scaffoldKeys.reversed) {
      final s = k.currentState;
      if (s == null || !(_atEnd ? s.hasEndDrawer : s.hasDrawer)) continue;
      if (ModalRoute.of(s.context)?.isCurrent ?? true) return s;
      last ??= s;
    }
    return last;
  }

  /// Se a gaveta conta: ela e os painéis à volta dela à vista (Visible).
  bool get _available {
    if (inline) return false;
    for (TComponent? c = this; c != null && c is! TForm; c = c.parent) {
      if (c is TControl && !c.visible) return false;
    }
    return true;
  }

  /// Abre a gaveta.
  void open() {
    if (_atEnd) {
      _scaffold?.openEndDrawer();
    } else {
      _scaffold?.openDrawer();
    }
  }

  /// Fecha a gaveta.
  void close() {
    if (_atEnd) {
      _scaffold?.closeEndDrawer();
    } else {
      _scaffold?.closeDrawer();
    }
  }

  /// Se a gaveta está aberta.
  bool get isOpen => (_atEnd ? _scaffold?.isEndDrawerOpen : _scaffold?.isDrawerOpen) ?? false;

  @override
  Widget createWidget(BuildContext context) => boxed(context, RadFlow(container: this, insets: !inline));

  /// A gaveta do Scaffold: o Drawer com a largura e a cor dela e os filhos a deslizar.
  Widget _drawer() => ListenableBuilder(
    listenable: this,
    builder: (context, _) => Drawer(
      width: width,
      backgroundColor: color,
      child: SafeArea(child: SingleChildScrollView(child: RadFlow(container: this))),
    ),
  );

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) {
    if (inline && ctrls.length == 1) {
      final nav = ctrls.single;
      if (nav is TNavigationBar && nav.style == TNavBarStyle.nbDrawer) {
        // O NavigationDrawer já inclui Drawer, SafeArea e deslocamento próprios.
        return _radSized(nav, context, height: height);
      }
    }
    final column = radFlowColumn(context, ctrls, this, bounded: false);
    return inline ? Padding(padding: _insets, child: column) : column;
  }
}

/// Secção de lista do iOS. Cada filho é uma linha com os seus próprios eventos.
class TListSection extends TFlowContainer {
  @override
  String get className => 'TListSection';

  bool get insetGrouped => _get('insetGrouped', false);
  set insetGrouped(bool v) => _set('insetGrouped', v);

  /// Desenha como a secção dos formulários do iOS (a CupertinoFormSection): os divisores começam na
  /// margem (as linhas não têm ícone à esquerda reservado), o cabeçalho e o rodapé em 13 px na cor
  /// secundária, e sem margem à volta. Desligado (a omissão), é a secção de lista (m4-importador-1-3-31).
  bool get formStyle => _get('formStyle', false);
  set formStyle(bool v) => _set('formStyle', v);
  String get header => _tr(_get('header', ''));
  set header(String v) => _set('header', v);
  String get footer => _tr(_get('footer', ''));
  set footer(String v) => _set('footer', v);

  @override
  Widget createWidget(BuildContext context) => SingleChildScrollView(
        primary: false,
        child: RadFlow(container: this, insets: false),
      );

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) {
    final title = header.isEmpty ? null : Text(header);
    final note = footer.isEmpty ? null : Text(footer);
    // O CupertinoListSection exige pelo menos uma linha ou um cabeçalho.
    if (ctrls.isEmpty && title == null) return note ?? const SizedBox.shrink();
    final rows = [for (final c in ctrls) _radSized(c, context, height: radFlowHeight(c))];
    final background = color ?? CupertinoColors.systemGroupedBackground;
    // (a CupertinoFormSection é a CupertinoListSection com hasLeading false, o cabeçalho e o rodapé em
    // 13 px secondaryLabel e a margem dela; sem linhas fica a de lista, que aceita só o cabeçalho)
    if (formStyle && rows.isNotEmpty) {
      return insetGrouped
          ? CupertinoFormSection.insetGrouped(header: title, footer: note, backgroundColor: background, children: rows)
          : CupertinoFormSection(header: title, footer: note, backgroundColor: background, children: rows);
    }
    return insetGrouped
        ? CupertinoListSection.insetGrouped(header: title, footer: note, backgroundColor: background, children: rows)
        : CupertinoListSection(header: title, footer: note, backgroundColor: background, children: rows);
  }
}

/// Painel recolhível (como o TCategoryPanel do Delphi): um cabeçalho com o
/// Caption e uma seta; tocar no cabeçalho abre ou fecha o conteúdo. Os filhos
/// ficam em coluna, como num TFlowPanel. Útil para "Mais opções", perguntas
/// frequentes ou secções longas de um formulário.
///  - Expanded diz se está aberto (podes mudá-lo em código).
///  - OnChange é chamado depois de o utilizador abrir ou fechar.
///  - No designer o conteúdo vê-se sempre, para poderes editar os filhos.
class TExpander extends TFlowContainer {
  @override
  String get className => 'TExpander';

  /// Texto do cabeçalho.
  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  /// Ícone opcional à esquerda do Caption.
  IconData? get icon => _get<IconData?>('icon', null);
  set icon(IconData? v) => _set('icon', v);

  /// Se o conteúdo está à vista.
  bool get expanded => _get('expanded', true);
  set expanded(bool v) => _set('expanded', v);

  /// Chamado quando o utilizador abre ou fecha o painel (lê [expanded]).
  TNotifyEvent? onChange;

  /// Abre se estiver fechado e fecha se estiver aberto (como tocar no cabeçalho).
  void toggle() {
    expanded = !expanded;
    final Function? f = onChange;
    if (f != null) f(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    final s = Theme.of(context).colorScheme;
    final open = expanded || design;
    final header = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: design || !enabled ? null : toggle,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding, vertical: 10),
          child: Row(
            spacing: 8,
            children: [
              if (icon != null) Icon(icon, size: fontSize + 6, color: fontColor ?? s.primary),
              Expanded(
                child: Text(
                  caption,
                  style: textStyle.copyWith(color: fontColor, fontWeight: FontWeight.w600),
                ),
              ),
              // A seta roda meia volta quando abre.
              AnimatedRotation(
                turns: open ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.expand_more, color: s.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
    return boxed(
      context,
      Column(
        mainAxisSize: autoSize ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(button: true, expanded: open, child: header),
          // AnimatedSize faz o conteúdo abrir e fechar suavemente.
          if (autoSize)
            ClipRect(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: open ? RadFlow(container: this) : const SizedBox(width: double.infinity),
              ),
            )
          else if (open)
            Expanded(
              child: SingleChildScrollView(child: RadFlow(container: this)),
            ),
        ],
      ),
    );
  }

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) =>
      radFlowColumn(context, ctrls, this, bounded: false);
}

class TGroupBox extends TWinControl {
  @override
  String get className => 'TGroupBox';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  @override
  Widget createWidget(BuildContext context) => Container(
    color: color,
    child: Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              // Sem fontColor, a cor do texto do tema (como o título do TRadioGroup): o preto fixo
              // não se lia no tema escuro.
              painter: _GroupBoxPainter(
                caption,
                textStyle.copyWith(color: fontColor ?? Theme.of(context).colorScheme.onSurface),
              ),
            ),
          ),
        ),
        Positioned.fill(child: RadLayout(container: this)),
      ],
    ),
  );
}

class _GroupBoxPainter extends CustomPainter {
  _GroupBoxPainter(this.caption, this.style);
  final String caption;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final tp = TextPainter(
      text: TextSpan(text: caption, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: math.max(0, size.width - 24));
    final y = caption.isEmpty ? 0.5 : tp.height / 2;
    final paint = Paint()
      ..color = const Color(0xFFB0B4BA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.save();
    if (caption.isNotEmpty) {
      canvas.clipRect(Rect.fromLTWH(6, 0, tp.width + 8, tp.height + 1), clipOp: ui.ClipOp.difference);
    }
    if (radClassic) {
      // Linha "gravada": cinzenta com uma branca ao lado.
      paint.color = _cl3DShadow;
      canvas.drawRect(Rect.fromLTRB(0.5, y, size.width - 1.5, size.height - 1.5), paint);
      paint.color = _cl3DLight;
      canvas.drawRect(Rect.fromLTRB(1.5, y + 1, size.width - 0.5, size.height - 0.5), paint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(0.5, y, size.width - 0.5, size.height - 0.5), const Radius.circular(4)),
        paint,
      );
    }
    canvas.restore();
    if (caption.isNotEmpty) tp.paint(canvas, const Offset(10, 0));
  }

  @override
  bool shouldRepaint(_GroupBoxPainter old) => old.caption != caption || old.style != style;
}

// -----------------------------------------------------------------------------
// Página "Additional"
// -----------------------------------------------------------------------------

/// A variante de um TListTile: só a linha, ou com uma caixa, um interruptor ou um rádio.
enum TTileControl { tcNone, tcCheckBox, tcSwitch, tcRadio }

/// De que lado fica o controlo de um TListTile: csAuto como no Flutter (caixa e interruptor no
/// fim, rádio no início), ou sempre no início, ou sempre no fim.
enum TTileControlSide { csAuto, csLeading, csTrailing }

/// Como se desenha um TListTile: lsMaterial, o ListTile do Material 3; lsCupertino, a linha do iOS
/// (o CupertinoListTile do Flutter, só sem controlo: a caixa, o interruptor e o rádio são do Material).
enum TListTileStyle { lsMaterial, lsCupertino }

/// O lado da barra de título para onde vai um TIconButton com InTitleBar: as ações, à direita, ou o
/// botão da esquerda (o leading da AppBar, por ex. o menu que abre a gaveta).
enum TTitleBarSide { tsActions, tsLeading }

/// Uma linha de lista do Material 3: o ListTile do Flutter (título, subtítulo, ícone à esquerda,
/// ícone ou texto à direita) e as variantes com caixa, interruptor ou rádio (CheckboxListTile,
/// SwitchListTile, RadioListTile). Tem as medidas do Flutter (56, 72 ou 88 px no telemóvel), com
/// a densidade e a área de toque que o Flutter dá na plataforma.
///  - Nas variantes com controlo, tocar na linha muda o Checked e corre o OnChange.
///  - Rádios com o mesmo GroupName, no mesmo contentor, são um grupo.
class TListTile extends TControl with TAutoHeight {
  @override
  String get className => 'TListTile';

  bool get _naturalHeight => _p['height'] == null && style == TListTileStyle.lsMaterial;

  // Com AutoSize num fluxo, o próprio ListTile mede o conteúdo e a densidade.
  // Para uma caixa fixa sem Height, usar os mínimos do Material à densidade normal.
  @override
  double get height {
    if (!_naturalHeight) return super.height;
    if (threeLine) return dense ? 76 : 88;
    if (subtitle.isNotEmpty) return dense ? 64 : 72;
    return dense ? 48 : 56;
  }

  /// O título.
  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  /// A linha de baixo ('' = nenhuma).
  String get subtitle => _tx('subtitle', _get('subtitle', ''));
  set subtitle(String v) => _set('subtitle', v);

  /// O ícone à esquerda (nas variantes com controlo, fica do lado contrário ao controlo).
  IconData? get icon => _get<IconData?>('icon', null);
  set icon(IconData? v) => _set('icon', v);

  /// Um avatar redondo à esquerda (o CircleAvatar do Flutter, 40 px), no lugar do Icon: aparece
  /// com uma cor de fundo, uma letra ou uma imagem. null = a cor do tema (com letra ou imagem).
  Color? get avatarColor => radResolveColor(_get<Color?>('avatarColor', null));
  set avatarColor(Color? v) => _set('avatarColor', v);

  /// O texto dentro do avatar (por ex. uma inicial). '' = nenhum.
  String get avatarText => _get('avatarText', '');
  set avatarText(String v) => _set('avatarText', v);

  /// A imagem do avatar (endereço http ou recurso do projeto). '' = nenhuma.
  String get avatarImage => _get('avatarImage', '');
  set avatarImage(String v) => _set('avatarImage', v);

  /// Um ícone dentro do avatar (o CircleAvatar(child: Icon(…)) do Flutter). null = nenhum. Com AvatarText,
  /// fica o texto.
  IconData? get avatarIcon => _get<IconData?>('avatarIcon', null);
  set avatarIcon(IconData? v) => _set('avatarIcon', v);

  bool get _hasAvatar =>
      avatarColor != null || avatarText.isNotEmpty || avatarImage.isNotEmpty || avatarIcon != null;

  /// O ícone à direita (só sem controlo).
  IconData? get trailingIcon => _get<IconData?>('trailingIcon', null);
  set trailingIcon(IconData? v) => _set('trailingIcon', v);

  /// Um texto curto à direita (só sem controlo e sem TrailingIcon).
  String get trailingText => _get('trailingText', '');
  set trailingText(String v) => _set('trailingText', v);

  /// A cor do Icon e do TrailingIcon, também no botão da direita (o iconColor do ListTile do Flutter;
  /// desativada, esbate-se como o resto). null = a do tema.
  Color? get iconColor => radResolveColor(_get<Color?>('iconColor', null));
  set iconColor(Color? v) => _set('iconColor', v);

  TTileControl get control => _get('control', TTileControl.tcNone);
  set control(TTileControl v) => _set('control', v);

  /// O estado da caixa, do interruptor ou do rádio. Marcar um rádio desmarca os outros do mesmo
  /// GroupName no mesmo contentor.
  bool get checked => _get('checked', false);
  set checked(bool v) {
    _set('checked', v);
    if (!v || control != TTileControl.tcRadio || groupName.isEmpty) return;
    final o = parent;
    if (o is! TContainer) return;
    for (final c in o.components) {
      if (c is TListTile && !identical(c, this) && c.control == TTileControl.tcRadio && c.groupName == groupName) {
        c.checked = false;
      }
    }
  }

  /// Rádios com o mesmo nome, no mesmo contentor, são um grupo ('' = sozinho).
  String get groupName => _get('groupName', '');
  set groupName(String v) => _set('groupName', v);

  TTileControlSide get controlSide => _get('controlSide', TTileControlSide.csAuto);
  set controlSide(TTileControlSide v) => _set('controlSide', v);

  /// O ListTile do Material 3 (lsMaterial) ou a linha do iOS (lsCupertino: o CupertinoListTile do
  /// Flutter, com as medidas e a letra dele; com um controlo, fica a do Material).
  TListTileStyle get style => _get('style', TListTileStyle.lsMaterial);
  set style(TListTileStyle v) => _set('style', v);

  /// O indicador de «abrir» do iOS à direita (o CupertinoListTileChevron), no lugar do TrailingIcon e
  /// do TrailingText. Serve nos dois estilos.
  bool get chevron => _get('chevron', false);
  set chevron(bool v) => _set('chevron', v);

  bool get notched => _get('notched', false);
  set notched(bool v) => _set('notched', v);
  Color? get leadingColor => radResolveColor(_get<Color?>('leadingColor', null));
  set leadingColor(Color? v) => _set('leadingColor', v);
  String get additionalInfo => _tr(_get('additionalInfo', ''));
  set additionalInfo(String v) => _set('additionalInfo', v);

  /// Três linhas (88 px): o subtítulo pode ter duas.
  bool get threeLine => _get('threeLine', false);
  set threeLine(bool v) => _set('threeLine', v);

  /// A versão densa (48, 64 ou 76 px).
  bool get dense => _get('dense', false);
  set dense(bool v) => _set('dense', v);

  /// A margem dos lados, em píxeis (o contentPadding do Flutter; 0 = o texto e o controlo
  /// encostados aos lados). -1 = a do Flutter (16 dos lados, 24 à direita com controlo no fim).
  double get contentPadding => _num('contentPadding', -1);
  set contentPadding(double v) => _set('contentPadding', v);

  /// Depois de um toque mudar o Checked.
  TNotifyEvent? onChange;

  /// Com ele, o TrailingIcon passa a botão (o IconButton do Flutter): o toque no botão corre este
  /// evento e não o OnClick da linha.
  TNotifyEvent? onTrailingClick;

  /// Um toque na linha: nas variantes com controlo muda o Checked (o rádio só marca) e corre o
  /// OnChange; depois corre o OnClick.
  void _tap() {
    switch (control) {
      case TTileControl.tcNone:
        break;
      case TTileControl.tcRadio:
        if (!checked) {
          checked = true;
          onChange?.call(this);
        }
      case TTileControl.tcCheckBox || TTileControl.tcSwitch:
        checked = !checked;
        onChange?.call(this);
    }
    onClick?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final title = caption.isEmpty ? null : Text(caption);
    // O ListTile exige um subtítulo em ThreeLine, mesmo enquanto se edita o texto.
    final sub = subtitle.isNotEmpty || (threeLine && _naturalHeight) ? Text(subtitle) : null;
    final Widget? lead;
    if (_hasAvatar) {
      final img = avatarImage;
      final design = RadDesign.maybeOf(context);
      // No designer, uma imagem da internet não se pede: o espaço reservado (aqui pequeno, um ícone).
      final webInDesign = design != null && img.startsWith('http');
      lead = CircleAvatar(
        backgroundColor: avatarColor,
        backgroundImage: img.isEmpty || webInDesign
            ? null
            : design?.resolveImage(img) ??
                  (img.startsWith('http') ? NetworkImage(img) : AssetImage(img) as ImageProvider),
        child: webInDesign
            ? design.webImagePlaceholder(img)
            : avatarText.isNotEmpty
            ? Text(avatarText)
            : avatarIcon != null
            ? Icon(avatarIcon)
            : null,
      );
    } else {
      lead = icon == null ? null : Icon(icon);
    }
    final affinity = switch (controlSide) {
      TTileControlSide.csAuto => ListTileControlAffinity.platform,
      TTileControlSide.csLeading => ListTileControlAffinity.leading,
      TTileControlSide.csTrailing => ListTileControlAffinity.trailing,
    };
    final on = enabled;
    final pad = contentPadding < 0 ? null : EdgeInsets.symmetric(horizontal: contentPadding);
    final Widget? trail = chevron
        ? const CupertinoListTileChevron()
        : trailingIcon != null
        ? (onTrailingClick == null
              ? Icon(trailingIcon)
              : IconButton(
                  // (o IconButton tem cor própria: o ListTileTheme não lhe chega; desativado, esbate-se)
                  color: iconColor,
                  icon: Icon(trailingIcon),
                  tooltip: hint.isEmpty ? null : hint,
                  onPressed: on ? () => onTrailingClick?.call(this) : null,
                ))
        : trailingText.isNotEmpty
        ? Text(trailingText)
        : null;
    final iosTile = notched ? CupertinoListTile.notched : CupertinoListTile.new;
    final square = leadingColor;
    final Widget tile = switch (control) {
      TTileControl.tcNone when style == TListTileStyle.lsCupertino => iosTile(
        leading: square == null ? lead : ColoredBox(color: square),
        title: title ?? const Text(''),
        subtitle: sub,
        additionalInfo: additionalInfo.isEmpty ? null : Text(additionalInfo),
        trailing: trail,
        backgroundColor: color,
        onTap: onClick == null || !on ? null : _tap,
      ),
      TTileControl.tcNone => ListTile(
        leading: lead,
        title: title,
        subtitle: sub,
        trailing: trail,
        isThreeLine: threeLine,
        dense: dense,
        contentPadding: pad,
        enabled: on,
        tileColor: color,
        onTap: onClick == null ? null : _tap,
      ),
      TTileControl.tcCheckBox => CheckboxListTile(
        value: checked,
        onChanged: on ? (_) => _tap() : null,
        title: title,
        subtitle: sub,
        secondary: lead,
        controlAffinity: affinity,
        isThreeLine: threeLine,
        dense: dense,
        contentPadding: pad,
        enabled: on,
        tileColor: color,
      ),
      TTileControl.tcSwitch => SwitchListTile(
        value: checked,
        onChanged: on ? (_) => _tap() : null,
        title: title,
        subtitle: sub,
        secondary: lead,
        controlAffinity: affinity,
        isThreeLine: threeLine,
        dense: dense,
        contentPadding: pad,
        tileColor: color,
      ),
      TTileControl.tcRadio => RadioGroup<bool>(
        groupValue: checked ? true : null,
        onChanged: (_) => _tap(),
        child: RadioListTile<bool>(
          value: true,
          title: title,
          subtitle: sub,
          secondary: lead,
          controlAffinity: affinity,
          isThreeLine: threeLine,
          dense: dense,
          contentPadding: pad,
          enabled: on,
          tileColor: color,
        ),
      ),
    };
    // As medidas do Flutter com a densidade da plataforma (não a compacta do tema do DartRAD).
    return Theme(
      data: _radFlutterDensity(Theme.of(context)),
      // O IconColor pelo tema da linha: chega ao ícone em todas as variantes (o secondary das com
      // controlo) e, desativada, o ListTile esbate-o como o resto.
      child: Material(
        type: MaterialType.transparency,
        child: ListTileTheme.merge(iconColor: iconColor, child: tile),
      ),
    );
  }
}

/// Como se desenha um TSwitch: swMaterial, o Switch do Material 3; swCupertino, o interruptor do iOS (CupertinoSwitch).
enum TSwitchStyle { swMaterial, swCupertino }

class TSwitch extends TControl with TAutoHeight {
  @override
  String get className => 'TSwitch';

  @override
  double get height => _useM3Metrics && style == TSwitchStyle.swMaterial
      ? _num('height', kMinInteractiveDimension)
      : super.height;

  TSwitchStyle get style => _get('style', TSwitchStyle.swMaterial);
  set style(TSwitchStyle v) => _set('style', v);

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  bool get checked => _get('checked', false);
  set checked(bool v) => _set('checked', v);

  /// Se o texto muda de linha quando não cabe (letra grande, línguas compridas).
  bool get wordWrap => _get('wordWrap', false);
  set wordWrap(bool v) => _set('wordWrap', v);

  void _setChecked(bool v) {
    checked = v;
    click();
  }

  /// Como no TCheckBox, tocar no texto do Caption também liga e desliga (e o `click` do
  /// guião, que toca no centro do componente, chega lá). O leitor de ecrã diz o texto
  /// junto com o interruptor.
  @override
  Widget createWidget(BuildContext context) => MergeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      // O leitor de ecrã usa a ação do próprio Switch.
      excludeFromSemantics: true,
      onTap: enabled ? () => _setChecked(!checked) : null,
      child: _switchRow(),
    ),
  );

  Widget _switchButton() {
    final toggle = FittedBox(
      child: style == TSwitchStyle.swCupertino
          ? CupertinoSwitch(value: checked, onChanged: enabled ? _setChecked : null)
          : Switch(value: checked, onChanged: enabled ? _setChecked : null),
    );
    // Só o Switch Material sem altura dada segue a área de toque do tema.
    if (style != TSwitchStyle.swCupertino && _useM3Metrics && _p['height'] == null) {
      return caption.isEmpty ? Flexible(child: toggle) : toggle;
    }
    return SizedBox(height: height.clamp(24, 40).toDouble(), child: toggle);
  }

  Widget _switchRow() => Container(
    color: color,
    constraints: const BoxConstraints(minHeight: 32),
    child: Row(
      children: [
        _switchButton(),
        if (caption.isNotEmpty) ...[
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              caption,
              style: textStyle,
              maxLines: wordWrap ? null : 1,
              overflow: wordWrap ? null : TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    ),
  );
}

class TProgressBar extends TControl {
  @override
  String get className => 'TProgressBar';

  /// Usa o indicador circular do Material, com ou sem valor de progresso.
  bool get circular => _get('circular', false);
  set circular(bool v) => _set('circular', v);

  @override
  double get width => circular ? _num('width', 36) : super.width;

  @override
  double get height => circular ? _num('height', 36) : (_useM3Metrics ? _num('height', 4) : super.height);

  double get position => _num('position', 0);
  set position(num v) => _set('position', v.toDouble());
  double get min => _num('min', 0);
  set min(num v) => _set('min', v.toDouble());
  double get max => _num('max', 100);
  set max(num v) => _set('max', v.toDouble());

  /// pbMarquee: sem valor, uma barra a correr (para "a trabalhar…").
  TProgressStyle get style => _get('style', TProgressStyle.pbNormal);
  set style(TProgressStyle v) => _set('style', v);

  @override
  Widget createWidget(BuildContext context) {
    final range = max - min;
    final v = range <= 0 ? 0.0 : ((position - min) / range).clamp(0.0, 1.0);
    final value = style == TProgressStyle.pbMarquee ? null : v;
    if (circular) {
      return Center(
        child: SizedBox.square(
          dimension: math.min(width, height),
          child: CircularProgressIndicator(value: value, color: fontColor, backgroundColor: color),
        ),
      );
    }
    if (radClassic) {
      return radBevel(
        thin: true,
        sunken: true,
        color: color ?? clClassicFace,
        child: CustomPaint(painter: _BlocksPainter(v, fontColor ?? clClassicHighlight), child: const SizedBox.expand()),
      );
    }
    return Center(
      child: LinearProgressIndicator(
        value: value,
        minHeight: height,
        color: fontColor,
        backgroundColor: color,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}

/// Classificação inteira por estrelas.
class TRating extends TControl {
  @override
  String get className => 'TRating';

  int get starCount => _int('starCount', 5).clamp(1, 10);
  set starCount(int v) => _set('starCount', v.clamp(1, 10));
  int get value => _int('value', 0).clamp(0, starCount);
  set value(int v) => _set('value', v.clamp(0, starCount));
  bool get readOnly => _get('readOnly', false);
  set readOnly(bool v) => _set('readOnly', v);
  Color? get starColor => radResolveColor(_get<Color?>('starColor', null));
  set starColor(Color? v) => _set('starColor', v);
  TNotifyEvent? onChange;

  void _rate(int next) {
    if (!enabled || readOnly || value == next) return;
    value = next;
    onChange?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final active = starColor ?? Theme.of(context).colorScheme.primary;
    return Container(
      color: color,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 1; i <= starCount; i++)
            IconButton(
              tooltip: '$i / $starCount',
              isSelected: i <= value,
              icon: const Icon(Icons.star_border),
              selectedIcon: Icon(Icons.star, color: active),
              onPressed: enabled && !readOnly ? () => _rate(i) : null,
            ),
        ]),
      ),
    );
  }
}

class TTrackBar extends TControl {
  @override
  String get className => 'TTrackBar';

  /// Dois cursores. Position e EndPosition delimitam o intervalo.
  bool get rangeMode => _get('rangeMode', false);
  set rangeMode(bool v) => _set('rangeMode', v);
  double get endPosition => _num('endPosition', 10);
  set endPosition(num v) => _set('endPosition', v.toDouble());

  @override
  double get height => _useM3Metrics ? _num('height', kMinInteractiveDimension) : super.height;

  double get position => _num('position', 0);
  set position(num v) => _set('position', v.toDouble());
  double get min => _num('min', 0);
  set min(num v) => _set('min', v.toDouble());
  double get max => _num('max', 10);
  set max(num v) => _set('max', v.toDouble());

  TNotifyEvent? onChange;

  void _userSet(double v) {
    final lo = min, hi = math.max(min, max);
    final steps = (hi - lo).round();
    if (steps > 0 && steps <= 1000) v = v.roundToDouble();
    v = v.clamp(lo, hi).toDouble();
    if (v == position) return;
    position = v;
    onChange?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final lo = min, hi = math.max(min, max);
    final steps = (hi - lo).round();
    if (rangeMode) {
      final a = position.clamp(lo, hi).toDouble();
      final b = endPosition.clamp(lo, hi).toDouble();
      return Container(
        color: color,
        child: RangeSlider(
          values: RangeValues(math.min(a, b), math.max(a, b)),
          min: lo,
          max: hi,
          divisions: steps > 0 && steps <= 1000 ? steps : null,
          onChanged: enabled && hi > lo
              ? (v) {
                  position = v.start;
                  endPosition = v.end;
                  onChange?.call(this);
                }
              : null,
        ),
      );
    }
    if (radClassic) {
      return Container(
        color: color,
        child: LayoutBuilder(
          builder: (context, cons) {
            final w = cons.maxWidth;
            double valueAt(double x) => lo + ((x - 8) / math.max(1, w - 16)).clamp(0.0, 1.0) * (hi - lo);
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: enabled ? (d) => _userSet(valueAt(d.localPosition.dx)) : null,
              onHorizontalDragUpdate: enabled ? (d) => _userSet(valueAt(d.localPosition.dx)) : null,
              child: CustomPaint(
                painter: _ClassicTrackPainter(hi > lo ? ((position - lo) / (hi - lo)).clamp(0.0, 1.0) : 0.0),
                child: const SizedBox.expand(),
              ),
            );
          },
        ),
      );
    }
    return Container(
      color: color,
      child: Slider(
        value: position.clamp(lo, hi).toDouble(),
        min: lo,
        max: hi,
        divisions: steps > 0 && steps <= 1000 ? steps : null,
        onChanged: enabled
            ? (v) {
                position = v;
                onChange?.call(this);
              }
            : null,
      ),
    );
  }
}

class _BlocksPainter extends CustomPainter {
  _BlocksPainter(this.value, this.color);
  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final bw = math.max(4.0, size.height * 0.6);
    final end = size.width * value;
    for (var x = 1.0; x + 1 < end; x += bw + 2) {
      canvas.drawRect(Rect.fromLTWH(x, 1, math.min(bw, end - x), size.height - 2), p);
    }
  }

  @override
  bool shouldRepaint(_BlocksPainter old) => old.value != value || old.color != color;
}

class _ClassicTrackPainter extends CustomPainter {
  _ClassicTrackPainter(this.frac);
  final double frac;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = (size.height / 2).floorToDouble();
    final track = Rect.fromLTRB(8, cy - 2, size.width - 8, cy + 2);
    canvas.drawRect(track, Paint()..color = clWindow);
    _bevelFrame(canvas, track, _cl3DShadow, _cl3DLight);
    _bevelFrame(canvas, track.deflate(1), _cl3DDkShadow, clClassicFace);
    final th = math.min(21.0, size.height - 2);
    final x = 8 + frac * (size.width - 16);
    final thumb = Rect.fromLTWH((x - 5).roundToDouble(), (cy - th / 2).roundToDouble(), 11, th);
    canvas.drawRect(thumb, Paint()..color = clClassicFace);
    _bevelFrame(canvas, thumb, _cl3DLight, _cl3DDkShadow);
    _bevelFrame(canvas, thumb.deflate(1), const Color(0xFFEDEBE6), _cl3DShadow);
  }

  @override
  bool shouldRepaint(_ClassicTrackPainter old) => old.frac != frac;
}

/// Como a imagem ocupa o espaço do componente.
enum TImageFit { ifAuto, ifCover, ifContain, ifFill, ifFitWidth, ifNone }

/// O gradiente dos painéis: linear (segue o GradientAngle) ou radial (sai do GradientCenter em círculo).
enum TGradientKind { gkLinear, gkRadial }

/// O canto de uma caixa onde ficam os arcos do enfeite (CornerArcsCorner).
enum TArcCorner { acTopRight, acTopLeft, acBottomLeft, acBottomRight }

/// O desenho das abas do TPageControl: sublinhado (o Material de sempre), em pílula (uma faixa arredondada
/// com a escolhida numa pílula clara) ou segmentado (uma faixa com contorno).
enum TTabStyle { tsUnderline, tsPill, tsSegmented }

enum TTabIconPosition { tipLeft, tipTop }

/// O gradiente de uma caixa de [color] para [color2] (null sem a segunda cor). Linear, pelo [angle] em graus;
/// radial, do [center] e com o [radius] em frações do lado mais curto (um raio impossível volta a 0,5).
Gradient? radBoxGradient({
  required Color? color,
  required Color? color2,
  required double angle,
  required TGradientKind kind,
  required Alignment center,
  required double radius,
}) {
  if (color2 == null) return null;
  final cores = [color ?? const Color(0x00000000), color2];
  if (kind == TGradientKind.gkRadial) {
    // Um centro infinito ou NaN (por ex. 1e400 num .rform) daria NaN num painel de tamanho 0: volta ao meio.
    final centro = Alignment(center.x.isFinite ? center.x : 0, center.y.isFinite ? center.y : 0);
    return RadialGradient(center: centro, radius: radius.isFinite && radius > 0 ? radius : 0.5, colors: cores);
  }
  final a = angle * math.pi / 180;
  return LinearGradient(
    begin: Alignment(-math.cos(a), -math.sin(a)),
    end: Alignment(math.cos(a), math.sin(a)),
    colors: cores,
  );
}

/// Arcos finos e concêntricos num canto de uma caixa (por omissão dois, no de cima à direita), recortados
/// pelos [corners] arredondados (a partir da resposta do GPT 6.2 Astra). O raio do maior é [radius] vezes o
/// lado mais curto (0,42), cada um dos outros 0,82 do anterior. Valores fora de jogo de um .rform alheio nunca
/// rebentam: NaN e infinito voltam ao habitual, os negativos e os enormes ao limite mais próximo; com
/// espessura 0 não se desenha nada (no Flutter, 0 seria um fio de 1 px).
class RadCornerArcsPainter extends CustomPainter {
  const RadCornerArcsPainter(
    this.color,
    this.corners, {
    this.corner = TArcCorner.acTopRight,
    this.radius = 0.42,
    this.strokeWidth = 1.5,
    this.count = 2,
  });
  final Color color;
  final BorderRadius corners;
  final TArcCorner corner;
  final double radius;
  final double strokeWidth;
  final int count;

  /// Teto dos arcos desenhados e dos valores aceites.
  static const maxCount = 8;
  static const maxRadius = 2.0;
  static const maxStroke = 32.0;

  static double _limit(double v, double fallback, double min, double max) =>
      v.isFinite ? v.clamp(min, max).toDouble() : fallback;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || !size.width.isFinite || !size.height.isFinite) return;
    final n = count.clamp(0, maxCount);
    if (n == 0) return;
    final rect = Offset.zero & size;
    final (centro, inicio) = switch (corner) {
      TArcCorner.acTopRight => (Offset(size.width, 0), math.pi / 2),
      TArcCorner.acTopLeft => (Offset.zero, 0.0),
      TArcCorner.acBottomLeft => (Offset(0, size.height), -math.pi / 2),
      TArcCorner.acBottomRight => (Offset(size.width, size.height), math.pi),
    };
    final raio = math.min(size.width, size.height) * _limit(radius, 0.42, 0.0, maxRadius);
    final espessura = _limit(strokeWidth, 1.5, 0.0, maxStroke);
    if (espessura == 0) return;
    final pena = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = espessura;
    canvas.save();
    canvas.clipRRect(corners.toRRect(rect));
    var escala = 1.0;
    for (var i = 0; i < n; i++, escala *= 0.82) {
      canvas.drawArc(Rect.fromCircle(center: centro, radius: raio * escala), inicio, math.pi / 2, false, pena);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(RadCornerArcsPainter oldDelegate) =>
      color != oldDelegate.color ||
      corners != oldDelegate.corners ||
      corner != oldDelegate.corner ||
      radius != oldDelegate.radius ||
      strokeWidth != oldDelegate.strokeWidth ||
      count != oldDelegate.count;
}

/// Superfície para desenho personalizado pelo evento OnPaint.
class TPaintBox extends TControl {
  @override
  String get className => 'TPaintBox';

  Canvas? _canvas;
  Size _paintSize = Size.zero;
  Canvas? get canvas => _canvas;
  Size get paintSize => _paintSize;
  TNotifyEvent? onPaint;

  void repaint() => _changed();

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context) != null;
    final area = CustomPaint(
      size: Size(width, height),
      painter: design ? null : _PaintBoxPainter(this),
      child: design ? const Center(child: Icon(Icons.brush_outlined)) : null,
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onClick == null ? null : click,
      child: Container(color: color, child: area),
    );
  }
}

class _PaintBoxPainter extends CustomPainter {
  _PaintBoxPainter(this.box);
  final TPaintBox box;

  @override
  void paint(Canvas canvas, Size size) {
    final count = canvas.getSaveCount();
    canvas.save();
    try {
      canvas.clipRect(Offset.zero & size);
      box._canvas = canvas;
      box._paintSize = size;
      box.onPaint?.call(box);
    } finally {
      box._canvas = null;
      canvas.restoreToCount(count);
    }
  }

  @override
  bool shouldRepaint(_PaintBoxPainter oldDelegate) => true;
}

class TImage extends TControl with TAutoHeight {
  @override
  String get className => 'TImage';

  /// Recorta um avatar no centro, sem deformar o círculo numa caixa retangular.
  bool get circular => _get('circular', false);
  set circular(bool v) => _set('circular', v);
  bool get zoomEnabled => _get('zoomEnabled', false);
  set zoomEnabled(bool v) => _set('zoomEnabled', v);

  /// Num contentor que flui, a altura é proporcional à largura (a da imagem) em vez do Height:
  /// a imagem enche a largura e fica com a altura que as proporções dela pedem. Enquanto não
  /// chega, não ocupa altura. Desligado (o habitual), usa o Height.
  @override
  bool get autoSize => _get('autoSize', false);

  /// Sem imagem para mostrar (Picture vazio e sem bytes, ou a imagem não carregou), a TImage
  /// não ocupa espaço: num contentor que flui os vizinhos fecham o lugar dela. Volta a aparecer
  /// quando lhe dão outra imagem.
  bool get hideWhenEmpty => _get('hideWhenEmpty', false);
  set hideWhenEmpty(bool v) => _set('hideWhenEmpty', v);

  /// O que falhou ao carregar (o Picture ou os bytes dessa altura); outra imagem volta a tentar.
  Object? _failedFor;

  Object get _source => _bytes ?? picture;

  bool get _empty => (_bytes == null && picture.isEmpty) || identical(_failedFor, _source) || _failedFor == _source;

  @override
  bool get _shown => visible && !(hideWhenEmpty && _empty);

  /// A imagem [source] não carregou. Com [later], depois do desenho: não se mexe em estado a
  /// meio de um build.
  void _markFailed(Object source, {bool notify = false, bool later = true}) {
    void mark() {
      if (_failedFor == source || _source != source) return;
      _failedFor = source;
      if (notify) onError?.call(this);
      if (hideWhenEmpty) _changed();
    }

    if (later) {
      WidgetsBinding.instance.addPostFrameCallback((_) => mark());
    } else {
      mark();
    }
  }

  /// Caminho da imagem: 'assets/images/x.png' ou um endereço http(s).
  String get picture => _get('picture', '');
  set picture(String v) => _set('picture', v);
  bool get stretch => _get('stretch', true);
  set stretch(bool v) => _set('stretch', v);
  bool get proportional => _get('proportional', true);
  set proportional(bool v) => _set('proportional', v);

  /// ifAuto = como dizem Stretch e Proportional (o comportamento antigo);
  /// ifCover enche cortando as sobras (capas, fotos); ifContain mostra tudo.
  TImageFit get fit => _get('fit', TImageFit.ifAuto);
  set fit(TImageFit v) => _set('fit', v);

  /// Raio dos cantos, em píxeis.
  double get borderRadius => _num('borderRadius', 0);
  set borderRadius(num v) => _set('borderRadius', v.toDouble());

  /// Cabeçalhos HTTP desta imagem (por ex. autorização). Só em código, nunca
  /// no .rform: as chaves não vão para o desenho. Ver também
  /// Application.imageHeaders e Application.resolveImageUrl, que valem para todas.
  Map<String, String>? headers;

  /// Texto mostrado quando a imagem da internet não carrega ('' = um ícone de imagem partida).
  String get errorText => _get('errorText', '');
  set errorText(String v) => _set('errorText', v);

  /// Acontece quando a imagem da internet não carrega (por ex. para a esconder ou trocar).
  TNotifyEvent? onError;

  Uint8List? _bytes;

  /// Imagem em memória (como o Picture.LoadFromStream do Delphi), por ex. uma capa
  /// descarregada com autorização. Só em código; quando não é null, ganha à
  /// [picture]. Se os bytes não forem uma imagem válida, não mostra nada.
  Uint8List? get bytes => _bytes;
  set bytes(Uint8List? v) {
    _bytes = v;
    _changed();
  }

  BoxFit get boxFit => switch (fit) {
    TImageFit.ifAuto when circular => BoxFit.cover,
    TImageFit.ifCover => BoxFit.cover,
    TImageFit.ifContain => BoxFit.contain,
    TImageFit.ifFill => BoxFit.fill,
    TImageFit.ifFitWidth => BoxFit.fitWidth,
    TImageFit.ifNone => BoxFit.none,
    TImageFit.ifAuto =>
      !stretch
          ? BoxFit.none
          : proportional
          ? BoxFit.contain
          : BoxFit.fill,
  };

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context);
    final p = picture;
    // Com AutoSize a altura é a que a imagem pede para a largura que tem; o que não é imagem
    // (espera, erro, marcador do designer) fica com o Height, ou com nada.
    final auto = autoSize && !circular;
    Widget w;
    final mem = _bytes;
    if (mem != null) {
      w = Image.memory(
        mem,
        fit: boxFit,
        width: double.infinity,
        height: auto ? null : double.infinity,
        semanticLabel: hint.isEmpty ? null : hint,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) {
          _markFailed(mem);
          return auto ? const SizedBox.shrink() : const SizedBox.expand();
        },
      );
    } else if (p.isEmpty) {
      w = design == null
          ? (auto ? const SizedBox.shrink() : const SizedBox.expand())
          : Container(
              height: auto ? height : null,
              decoration: BoxDecoration(border: Border.all(color: const Color(0xFF9AA0A6))),
              child: const Center(child: Icon(Icons.image_outlined, color: Color(0xFF9AA0A6))),
            );
    } else if (p.startsWith('http') && design != null) {
      // No designer não se vai à internet: o espaço reservado, com o endereço.
      w = SizedBox(height: auto ? height : null, child: design.webImagePlaceholder(p));
    } else if (p.startsWith('http')) {
      w = RadNetworkImage(
        url: p,
        fit: boxFit,
        headers: headers,
        semanticLabel: hint,
        errorText: errorText,
        errorStyle: textStyle,
        autoHeight: auto,
        errorHeight: height,
        onError: () => _markFailed(p, notify: true, later: false),
      );
    } else {
      final ImageProvider prov = design?.resolveImage(p) ?? (p.startsWith('http') ? NetworkImage(p) : AssetImage(p));
      w = Image(
        image: prov,
        fit: boxFit,
        width: auto ? double.infinity : null,
        semanticLabel: hint.isEmpty ? null : hint,
        errorBuilder: (_, __, ___) {
          if (design == null) _markFailed(p);
          const icon = Center(child: Icon(Icons.broken_image_outlined));
          return auto ? SizedBox(height: height, child: icon) : icon;
        },
      );
    }
    if (zoomEnabled && design == null && enabled && (mem != null || p.isNotEmpty)) {
      w = InteractiveViewer(key: ValueKey(_source), child: w);
    }
    if (!circular && borderRadius > 0) {
      w = ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: auto ? w : SizedBox.expand(child: w),
      );
    }
    w = Container(color: color, child: w);
    if (onClick != null) {
      w = GestureDetector(behavior: HitTestBehavior.opaque, onTap: click, child: w);
    }
    if (circular) {
      w = Center(child: AspectRatio(aspectRatio: 1, child: ClipOval(child: w)));
    }
    return w;
  }
}

/// Imagem da internet com o que as apps reais precisam: endereço resolvido na
/// hora (URLs assinados), cabeçalhos (autorização), espera e erro desenhados.
/// Usada pelo TImage, pelo TListView e pelo TBlocksView.
class RadNetworkImage extends StatefulWidget {
  const RadNetworkImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.headers,
    this.semanticLabel = '',
    this.errorText = '',
    this.errorStyle,
    this.onError,
    this.autoHeight = false,
    this.errorHeight = 0,
  });

  /// A altura é a que a imagem pede para a largura que tem (TImage com AutoSize): enquanto
  /// não chega não ocupa altura, e o aviso de erro fica com [errorHeight].
  final bool autoHeight;
  final double errorHeight;
  final String url;
  final BoxFit fit;
  final Map<String, String>? headers;
  final String semanticLabel;

  /// Texto mostrado em vez do ícone de imagem partida ('' = o ícone).
  final String errorText;

  /// Letra do [errorText] (por ex. o Font.Size do TImage); encolhe para caber.
  final TextStyle? errorStyle;

  /// Chamado uma vez quando a imagem não carrega.
  final VoidCallback? onError;

  @override
  State<RadNetworkImage> createState() => _RadNetworkImageState();
}

class _RadNetworkImageState extends State<RadNetworkImage> {
  late Future<(Uint8List?, String)> _load;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    _load = _resolve();
  }

  @override
  void didUpdateWidget(RadNetworkImage old) {
    super.didUpdateWidget(old);
    if (old.url != widget.url) {
      _reported = false;
      _load = _resolve();
    }
  }

  /// Primeiro o Application.imageLoader (bytes); se não houver ou devolver null, o
  /// endereço (resolvido pelo Application.resolveImageUrl).
  Future<(Uint8List?, String)> _resolve() async {
    final loader = Application.imageLoader;
    if (loader != null) {
      final bytes = await loader(widget.url);
      if (bytes != null) return (bytes, widget.url);
    }
    final r = Application.resolveImageUrl;
    return (null, r == null ? widget.url : await r(widget.url));
  }

  /// Avisa uma vez (depois do desenho: não se mexe em estado a meio de um build).
  void _failed() {
    if (_reported || widget.onError == null) return;
    _reported = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.onError?.call());
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final auto = widget.autoHeight;
    final Widget waiting = auto
        ? const SizedBox.shrink()
        : ColoredBox(color: s.surfaceContainerHigh, child: const SizedBox.expand());
    final Widget broken0 = ColoredBox(
      color: s.surfaceContainerHigh,
      child: Center(
        child: widget.errorText.isEmpty
            ? Icon(Icons.broken_image_outlined, color: s.onSurfaceVariant)
            : Padding(
                padding: const EdgeInsets.all(8),
                // Numa miniatura pequena o texto encolhe para caber, em vez de ser cortado.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    widget.errorText,
                    textAlign: TextAlign.center,
                    style: (widget.errorStyle ?? const TextStyle()).copyWith(
                      color: widget.errorStyle?.color ?? s.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
      ),
    );
    final broken = auto ? SizedBox(height: widget.errorHeight, child: broken0) : broken0;
    Widget fail() {
      _failed();
      return broken;
    }

    return FutureBuilder<(Uint8List?, String)>(
      future: _load,
      builder: (context, snap) {
        if (snap.hasError) return fail();
        final data = snap.data;
        if (data == null) return waiting;
        final (bytes, url) = data;
        if (bytes != null) {
          return Image.memory(
            bytes,
            fit: widget.fit,
            width: double.infinity,
            height: auto ? null : double.infinity,
            gaplessPlayback: true,
            semanticLabel: widget.semanticLabel.isEmpty ? null : widget.semanticLabel,
            excludeFromSemantics: widget.semanticLabel.isEmpty,
            errorBuilder: (_, __, ___) => fail(),
          );
        }
        final headers = widget.headers ?? Application.imageHeaders?.call(url);
        return Image.network(
          url,
          headers: headers,
          fit: widget.fit,
          width: double.infinity,
          height: auto ? null : double.infinity,
          semanticLabel: widget.semanticLabel.isEmpty ? null : widget.semanticLabel,
          excludeFromSemantics: widget.semanticLabel.isEmpty,
          loadingBuilder: (context, child, progress) => progress == null ? child : waiting,
          errorBuilder: (_, __, ___) => fail(),
        );
      },
    );
  }
}

// -----------------------------------------------------------------------------
// TListView: lista ligada a dados
// -----------------------------------------------------------------------------

/// Um item de um TListView. Monta-os no código a partir dos teus dados:
///   listAvisos.items = [for (final a in avisos) TListItem(title: a.titulo, subtitle: a.data, icon: Icons.campaign, data: a)];
class TListItem {
  TListItem({
    required this.title,
    this.subtitle = '',
    this.icon,
    this.imageUrl = '',
    this.trailing = '',
    this.badge = '',
    this.section = '',
    this.data,
    this.enabled = true,
  });

  /// Texto principal (até 3 linhas).
  final String title;

  /// Texto secundário, por baixo (até 3 linhas). '' = nenhum.
  final String subtitle;

  /// Ícone à esquerda (se não houver imagem).
  final IconData? icon;

  /// Imagem à esquerda (assets/… ou http…), por ex. a capa.
  final String imageUrl;

  /// Texto pequeno à direita (por ex. a data).
  final String trailing;

  /// Etiqueta destacada à direita (por ex. 'Novo', 'Em breve'). '' = nenhuma.
  final String badge;

  /// Secção: quando muda de um item para o seguinte, aparece um título de secção
  /// (por ex. o mês). '' = sem secções.
  final String section;

  /// O teu objeto (o aviso, o devocional…), para o usares no OnItemClick.
  final Object? data;

  final bool enabled;
}

class TListView extends TControl with TAutoHeight {
  @override
  String get className => 'TListView';

  /// Itens fixos escritos no inspetor, um por linha: "Título;Subtítulo".
  /// Se [items] tiver itens (postos em código), são esses que contam.
  TStrings get lines => _strings('lines');

  List<TListItem> _items = const [];

  /// Os itens da lista (em código). Mudar a lista volta a desenhá-la.
  List<TListItem> get items => _items;
  set items(List<TListItem> v) {
    _items = List.unmodifiable(v);
    _changed();
  }

  /// Texto quando a lista está vazia.
  String get emptyText => _tx('emptyText', _get('emptyText', ''));
  set emptyText(String v) => _set('emptyText', v);
  bool get separators => _get('separators', true);
  set separators(bool v) => _set('separators', v);
  bool get dense => _get('dense', false);
  set dense(bool v) => _set('dense', v);

  /// Seta › à direita dos itens (quando há OnItemClick).
  bool get showChevron => _get('showChevron', true);
  set showChevron(bool v) => _set('showChevron', v);

  /// O item tocado ou deslizado (válido dentro do evento).
  int itemIndex = -1;
  TListItem? get selectedItem {
    final l = effectiveItems;
    return itemIndex >= 0 && itemIndex < l.length ? l[itemIndex] : null;
  }

  /// Acontece quando se toca num item ([itemIndex] e [selectedItem] dizem qual).
  TNotifyEvent? onItemClick;

  /// Deslizar para a esquerda ou direita. O evento decide se retira o item.
  TNotifyEvent? onSwipeLeft, onSwipeRight;

  /// Se tocar num item faz alguma coisa (a lista ligada a dados move o registo atual).
  @protected
  bool get hasTapAction => onItemClick != null;

  /// Um toque no item [i]: guarda-o em [itemIndex] e corre o OnItemClick.
  @protected
  void itemTapped(int i) {
    itemIndex = i;
    onItemClick?.call(this);
  }

  /// Deixa mudar a ordem arrastando (pela pega ≡ à direita). Sem secções.
  bool get reorderable => _get('reorderable', false);
  set reorderable(bool v) => _set('reorderable', v);

  /// No OnReorder: de onde saiu e para onde foi o item (posições já finais).
  int reorderFrom = -1, reorderTo = -1;

  /// Acontece depois de o utilizador mudar a ordem: os itens já estão na ordem
  /// nova (em [items] ou em Lines); guarda-a nos teus dados.
  TNotifyEvent? onReorder;

  void _move(int from, int to) {
    if (from == to) return;
    if (_items.isNotEmpty) {
      final l = List.of(_items);
      l.insert(to, l.removeAt(from));
      _items = List.unmodifiable(l);
    } else {
      final l = lines.items.toList();
      l.insert(to, l.removeAt(from));
      lines.assign(l);
    }
    reorderFrom = from;
    reorderTo = to;
    _changed();
    onReorder?.call(this);
  }

  /// O que o designer mostra enquanto a lista está vazia.
  List<TListItem> get _designItems => [
    for (var i = 1; i <= 3; i++) TListItem(title: 'Item $i', subtitle: 'items em código ou Lines no inspetor'),
  ];

  /// Os itens que se mostram: os de [items] ou, se vazio, os de [lines].
  List<TListItem> get effectiveItems {
    if (_items.isNotEmpty) return _items;
    return [
      for (final l in lines.items)
        if (l.trim().isNotEmpty)
          TListItem(
            title: l.split(';').first.trim(),
            subtitle: l.contains(';') ? l.substring(l.indexOf(';') + 1).trim() : '',
          ),
    ];
  }

  @override
  Widget createWidget(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final design = RadDesign.maybeOf(context) != null;
    var list = effectiveItems;
    if (design && list.isEmpty) list = _designItems;

    Widget leading(TListItem it) {
      if (it.imageUrl.isNotEmpty) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: dense ? 40 : 56,
            height: dense ? 40 : 56,
            child: it.imageUrl.startsWith('http') && !design
                ? RadNetworkImage(url: it.imageUrl)
                // No designer, uma imagem da internet não se pede: o espaço reservado.
                : it.imageUrl.startsWith('http')
                ? RadDesign.maybeOf(context)!.webImagePlaceholder(it.imageUrl)
                : Image(
                    image: it.imageUrl.startsWith('http') ? NetworkImage(it.imageUrl) : AssetImage(it.imageUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Icon(Icons.image_outlined, color: s.onSurfaceVariant),
                  ),
          ),
        );
      }
      return Container(
        width: dense ? 36 : 44,
        height: dense ? 36 : 44,
        decoration: BoxDecoration(color: s.primaryContainer, borderRadius: BorderRadius.circular(12)),
        child: Icon(it.icon, color: s.onPrimaryContainer, size: dense ? 20 : 24),
      );
    }

    Widget? trailing(TListItem it) {
      final parts = <Widget>[
        if (it.badge.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: s.secondaryContainer, borderRadius: BorderRadius.circular(10)),
            child: Text(it.badge, style: theme.textTheme.labelSmall?.copyWith(color: s.onSecondaryContainer)),
          ),
        if (it.trailing.isNotEmpty)
          Text(it.trailing, style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
        if (showChevron && onItemClick != null && it.enabled) Icon(Icons.chevron_right, color: s.onSurfaceVariant),
      ];
      if (parts.isEmpty) return null;
      return Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: parts);
    }

    Widget swipe(int index, ListTile tile) {
      if (design || !enabled || !tile.enabled || (onSwipeLeft == null && onSwipeRight == null)) return tile;
      final item = list[index];
      final ltr = Directionality.of(context) == TextDirection.ltr;
      final left = ltr ? DismissDirection.endToStart : DismissDirection.startToEnd;
      final right = ltr ? DismissDirection.startToEnd : DismissDirection.endToStart;
      // Lines recria os TListItem. O índice distingue duas linhas de texto igual.
      final id = _items.isEmpty ? (item.title, item.subtitle) : item;
      return Dismissible(
        key: ValueKey((index, id)),
        direction: onSwipeLeft == null ? right : (onSwipeRight == null ? left : DismissDirection.horizontal),
        confirmDismiss: (direction) async {
          final action = direction == left ? onSwipeLeft : onSwipeRight;
          if (enabled && action != null) {
            itemIndex = index;
            action(this);
          }
          // A aplicação pode alterar items ou Lines no evento. Se ficar, a linha volta ao sítio.
          return false;
        },
        child: tile,
      );
    }

    final rows = <Widget>[];
    var section = '';
    for (var i = 0; i < list.length; i++) {
      final it = list[i];
      if (it.section.isNotEmpty && it.section != section) {
        section = it.section;
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: Text(it.section, style: theme.textTheme.titleSmall?.copyWith(color: s.primary)),
            ),
          ),
        );
      } else if (separators && i > 0) {
        rows.add(const Divider(height: 1, indent: 16, endIndent: 16));
      }
      rows.add(swipe(
        i,
        ListTile(
          dense: dense,
          enabled: it.enabled,
          leading: (it.icon != null || it.imageUrl.isNotEmpty) ? leading(it) : null,
          title: Text(it.title, maxLines: 3, overflow: TextOverflow.ellipsis),
          subtitle: it.subtitle.isEmpty ? null : Text(it.subtitle, maxLines: 3, overflow: TextOverflow.ellipsis),
          trailing: trailing(it),
          onTap: !hasTapAction || design ? null : () => itemTapped(i),
        ),
      ));
    }

    if (reorderable && list.isNotEmpty) {
      // Lista que se reordena: uma linha por item (sem secções nem separadores).
      final tiles = [
        for (var i = 0; i < list.length; i++)
          swipe(
            i,
            ListTile(
              key: ObjectKey(list[i]),
              dense: dense,
              enabled: list[i].enabled,
              leading: (list[i].icon != null || list[i].imageUrl.isNotEmpty) ? leading(list[i]) : null,
              title: Text(list[i].title, maxLines: 3, overflow: TextOverflow.ellipsis),
              subtitle: list[i].subtitle.isEmpty
                  ? null
                  : Text(list[i].subtitle, maxLines: 3, overflow: TextOverflow.ellipsis),
              trailing: design ? const Icon(Icons.drag_handle) : null,
              onTap: !hasTapAction || design ? null : () => itemTapped(i),
            ),
          ),
      ];
      return LayoutBuilder(
        builder: (context, cons) => Material(
          color: color ?? Colors.transparent,
          child: ReorderableListView(
            shrinkWrap: !cons.hasBoundedHeight,
            physics: cons.hasBoundedHeight ? null : const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: !design,
            onReorderItem: design ? (_, __) {} : _move,
            children: tiles,
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, cons) {
        Widget body;
        if (list.isEmpty) {
          body = Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                emptyText,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(color: s.onSurfaceVariant),
              ),
            ),
          );
        } else if (cons.hasBoundedHeight) {
          body = ListView(padding: EdgeInsets.zero, children: rows); // altura fixa: a lista desliza
        } else {
          body = Column(mainAxisSize: MainAxisSize.min, children: rows); // num contentor que flui
        }
        return Material(color: color ?? Colors.transparent, child: body);
      },
    );
  }
}

// -----------------------------------------------------------------------------
// TBlocksView: conteúdo rico (blocos de texto)
// -----------------------------------------------------------------------------

/// Se [url] se pode descarregar como imagem: http ou https, com servidor. O resto (javascript:, file:, httpx:…)
/// nunca sai da aplicação.
bool radHttpUrlOk(String url) {
  final u = Uri.tryParse(url.trim());
  return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.isNotEmpty;
}

/// Mostra conteúdo em blocos (como os devocionais e avisos): parágrafo,
/// título, citação, lista e imagem. Cores e letra vêm do tema (modo escuro e
/// letra grande funcionam sozinhos).
///
/// Em código, a partir do JSON da API:
///   blocksDevocional.blocks = post.body['blocks'] as List;
/// Cada bloco é um mapa: {'type': 'paragraph'|'heading'|'quote'|'list'|'image',
/// 'text': ..., 'items': [...], 'url': ..., 'caption': ...}.
class TBlocksView extends TControl with TAutoHeight {
  @override
  String get className => 'TBlocksView';

  /// Conteúdo fixo escrito no inspetor (texto simples): '# ' título,
  /// '> ' citação, '- ' item de lista; as outras linhas são parágrafos.
  TStrings get lines => _strings('lines');

  List<Map<String, Object?>> _blocks = const [];

  /// Os blocos (em código). Aceita a lista do JSON tal como vem da API.
  List<Map<String, Object?>> get blocks => _blocks;
  set blocks(List<Object?> v) {
    _blocks = List.unmodifiable([
      for (final b in v)
        if (b is Map) Map<String, Object?>.from(b),
    ]);
    _changed();
  }

  /// Espaço entre blocos, em píxeis.
  double get gap => _num('gap', 10);
  set gap(num v) => _set('gap', v.toDouble());

  /// Converte texto simples em blocos ('# ', '> ', '- ').
  static List<Map<String, Object?>> parseText(List<String> lines) {
    final out = <Map<String, Object?>>[];
    for (final raw in lines) {
      final l = raw.trimRight();
      if (l.trim().isEmpty) continue;
      if (l.startsWith('# ')) {
        out.add({'type': 'heading', 'text': l.substring(2).trim()});
      } else if (l.startsWith('> ')) {
        out.add({'type': 'quote', 'text': l.substring(2).trim()});
      } else if (l.startsWith('- ')) {
        final item = l.substring(2).trim();
        if (out.isNotEmpty && out.last['type'] == 'list') {
          (out.last['items']! as List<String>).add(item);
        } else {
          out.add({
            'type': 'list',
            'items': <String>[item],
          });
        }
      } else {
        out.add({'type': 'paragraph', 'text': l.trim()});
      }
    }
    return out;
  }

  @override
  Widget createWidget(BuildContext context) {
    final theme = Theme.of(context);
    final s = theme.colorScheme;
    final design = RadDesign.maybeOf(context) != null;
    var list = _blocks.isNotEmpty ? _blocks : parseText(lines.items);
    if (design && list.isEmpty) {
      list = parseText([
        '# Título',
        'Um parágrafo do conteúdo.',
        '> Uma citação.',
        '- primeiro item',
        '- segundo item',
      ]);
    }
    String text(Map<String, Object?> b) => '${b['text'] ?? ''}';

    Widget block(Map<String, Object?> b) => switch ('${b['type']}') {
      // Título: anunciado como cabeçalho pelos leitores de ecrã.
      'heading' => Semantics(header: true, child: Text(text(b), style: theme.textTheme.titleMedium)),
      // Citação: itálico com uma barra na cor principal.
      'quote' => Container(
        padding: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: s.primary, width: 3)),
        ),
        child: Text(text(b), style: theme.textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic)),
      ),
      'list' => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in (b['items'] as List? ?? const []))
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: theme.textTheme.bodyLarge),
                  Expanded(child: Text('$item', style: theme.textTheme.bodyLarge)),
                ],
              ),
            ),
        ],
      ),
      'image' => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: radHttpUrlOk('${b['url'] ?? ''}') && !design
                  ? RadNetworkImage(url: '${b['url']}', semanticLabel: '${b['caption'] ?? ''}')
                  : ColoredBox(
                      color: s.surfaceContainerHigh,
                      child: Icon(Icons.image_outlined, color: s.onSurfaceVariant),
                    ),
            ),
          ),
          if ('${b['caption'] ?? ''}'.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('${b['caption']}', style: theme.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant)),
            ),
        ],
      ),
      // Tipos desconhecidos viram parágrafo (versões futuras do conteúdo).
      _ => Text(text(b), style: theme.textTheme.bodyLarge),
    };

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: gap,
      children: [for (final b in list) block(b)],
    );
    return LayoutBuilder(
      builder: (context, cons) => Container(
        color: color,
        child: cons.hasBoundedHeight ? SingleChildScrollView(child: column) : column,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Página "Data": conjuntos de dados e controlos ligados a dados (como no Delphi)
// -----------------------------------------------------------------------------

/// Estado de um [TDataSet] (como o TDataSetState do Delphi).
enum TDataSetState { dsInactive, dsBrowse, dsEdit, dsInsert }

/// Um registo: nome do campo → valor.
typedef TRecord = Map<String, Object?>;

/// Conjunto de dados: registos (mapas campo → valor), um registo atual e os estados de
/// edição do Delphi (Edit, Insert, Post, Cancel, Delete). O [TMemTable] guarda os registos em
/// memória; o TSupabaseTable (unidade rest) lê e grava numa tabela do Supabase. Os controlos
/// ligam-se a ele por um [TDataSource].
///
/// ```dart
/// memTable1.first();                // vai ao primeiro registo
/// labelNome.caption = memTable1.fieldText('nome');
/// memTable1['nome'] = 'Ana';        // passa a Edit sozinho
/// await memTable1.post();           // grava
/// ```
abstract class TDataSet extends TComponent {
  /// Todos os registos; os [_rows] são os que passam o [filterText] (os mesmos mapas, não cópias).
  final List<TRecord> _all = [];
  final List<TRecord> _rows = [];
  String _filterText = '';
  List<String> _filterFields = const [];
  int _index = -1;
  TDataSetState _state = TDataSetState.dsInactive;
  TRecord? _buffer;

  /// O registo original de uma edição em curso (o [_buffer] é uma cópia): o Post grava por cima dele, mesmo que
  /// uma pesquisa tenha mudado a vista entretanto.
  TRecord? _editOrig;
  bool _busy = false;

  /// Abre ao mostrar o formulário (como o Active do Delphi no desenho).
  bool get active => _get('active', true);
  set active(bool v) {
    _set('active', v);
    if (_loaded) v ? open() : close();
  }

  bool _loaded = false;

  @override
  void loaded() {
    _loaded = true;
    if (active) open();
  }

  @override
  void destroying() => _loaded = false;

  TDataSetState get state => _state;

  /// A ler ou a gravar (aberto/gravado numa rede, por ex.).
  bool get busy => _busy;

  /// O último erro (do Open, Post ou Delete), ou null.
  Object? lastError;

  /// Os registos (só leitura: muda-os com Edit/Insert/Post/Delete ou [setRows]). Com [filterText], só os que
  /// o passam.
  List<TRecord> get rows => List.unmodifiable(_rows);

  /// Filtro simples: só ficam à vista os registos em que algum dos [filterFields] (ou, sem eles, qualquer
  /// campo) contém este texto, sem diferença de maiúsculas nem de acentos. '' = sem filtro. Os registos de
  /// fora do filtro continuam no conjunto (o Post, o Delete e a gravação do FileName tratam-nos todos).
  String get filterText => _filterText;
  set filterText(String v) {
    if (v == _filterText) return;
    _filterText = v;
    _applyFilter();
  }

  /// Os campos onde o [filterText] procura (vazio = todos).
  List<String> get filterFields => _filterFields;
  set filterFields(List<String> v) {
    if (_sameFields(v)) return;
    _filterFields = List.unmodifiable(v);
    if (_filterText.trim().isNotEmpty) _applyFilter();
  }

  bool _sameFields(List<String> v) => v.length == _filterFields.length && [for (var i = 0; i < v.length; i++) v[i] == _filterFields[i]].every((b) => b);

  /// Muda o [filterText] e os [filterFields] de uma vez (e avisa uma só vez); sem [fields] mantêm-se os de agora.
  void setFilter(String text, {List<String>? fields}) {
    final same = text == _filterText && (fields == null || _sameFields(fields));
    if (same) return;
    _filterText = text;
    if (fields != null) _filterFields = List.unmodifiable(fields);
    _applyFilter();
  }

  bool _passes(TRecord r, String needle) {
    final fields = _filterFields.isEmpty ? r.keys : _filterFields;
    for (final k in fields) {
      final v = r[k];
      if (v != null && _foldText('$v').contains(needle)) return true;
    }
    return false;
  }

  /// Volta a calcular os registos à vista, ficando no atual se ainda passar o filtro.
  void _applyFilter({TRecord? keep}) {
    // O registo a manter: o original (não a cópia que se edita), para a posição não se perder.
    // Uma edição ou inserção em curso continua (o buffer é uma cópia e o Post grava por identidade).
    final at = keep ?? _editOrig ?? (_index >= 0 && _index < _rows.length ? _rows[_index] : null);
    final needle = _foldText(_filterText.trim());
    _rows
      ..clear()
      ..addAll(needle.isEmpty ? _all : _all.where((r) => _passes(r, needle)));
    final i = at == null ? -1 : _rows.indexWhere((r) => identical(r, at));
    _index = i >= 0 ? i : (_rows.isEmpty ? -1 : 0);
    _dataChanged();
    onAfterScroll?.call(this);
  }
  int get recordCount => _rows.length;
  bool get isEmpty => _rows.isEmpty;

  /// Posição do registo atual, a contar de 0 (-1 = nenhum).
  int get index => _index;

  /// Posição do registo atual, a contar de 1, como no Delphi (0 = nenhum).
  int get recNo => _index + 1;

  bool get bof => _index <= 0;
  bool get eof => _index < 0 || _index >= _rows.length - 1;

  /// O registo atual (o que está a ser editado, em Edit/Insert).
  TRecord? get current => _buffer ?? (_index >= 0 && _index < _rows.length ? _rows[_index] : null);

  /// O valor do campo [field] no registo atual.
  Object? operator [](String field) => current?[field];

  /// Muda um campo do registo atual (passa a Edit se estava a navegar).
  void operator []=(String field, Object? value) {
    if (_state == TDataSetState.dsBrowse) edit();
    if (_buffer == null) return;
    _buffer![field] = value;
    _dataChanged();
  }

  /// O campo [field] do registo atual como texto ('' se não houver).
  String fieldText(String field) {
    final v = current?[field];
    return v == null ? '' : '$v';
  }

  /// Os nomes dos campos (os de todos os registos, pela ordem em que aparecem).
  List<String> get fieldNames => {for (final r in _rows) ...r.keys}.toList();

  TNotifyEvent? onAfterOpen;
  TNotifyEvent? onAfterScroll;
  TNotifyEvent? onAfterPost;
  TNotifyEvent? onAfterDelete;

  /// Acontece quando o Open, o Post ou o Delete falham ([lastError] diz o quê). Sem ele, o
  /// erro segue para quem chamou.
  TNotifyEvent? onError;

  /// Lê os registos (o TMemTable do JsonData; o TSupabaseTable da tabela).
  @protected
  Future<List<TRecord>> doLoad();

  /// Grava um registo novo; devolve-o como ficou gravado (com o id, por ex.) ou null.
  @protected
  Future<TRecord?> doInsert(TRecord row) async => row;

  /// Grava as mudanças de um registo; devolve-o como ficou gravado ou null.
  @protected
  Future<TRecord?> doUpdate(TRecord before, TRecord after) async => after;

  /// Apaga um registo.
  @protected
  Future<void> doDelete(TRecord row) async {}

  /// Depois de um Post ou de um Delete, já com os registos mudados (o TMemTable grava aqui o
  /// FileName). Um erro vai para o OnError, como os outros.
  @protected
  Future<void> doAfterChange() async {}

  /// Avisa os controlos ligados (e quem ouve este componente).
  void _dataChanged() => notifyListeners();

  Future<T?> _guard<T>(Future<T> Function() f) async {
    _busy = true;
    lastError = null;
    _dataChanged();
    try {
      return await f();
    } catch (e) {
      lastError = e;
      if (onError == null) rethrow;
      onError!(this);
      return null;
    } finally {
      _busy = false;
      _dataChanged();
    }
  }

  /// Lê os registos e vai ao primeiro.
  Future<void> open() async {
    final rows = await _guard(doLoad);
    if (rows == null) return;
    setRows(rows);
    onAfterOpen?.call(this);
  }

  /// Fecha (esquece os registos).
  void close() {
    _editOrig = null;
    _all.clear();
    _rows.clear();
    _index = -1;
    _buffer = null;
    _editOrig = null;
    _state = TDataSetState.dsInactive;
    _dataChanged();
  }

  /// Volta a ler, ficando no mesmo registo (se ainda existir).
  Future<void> refresh() async {
    final at = _index;
    await open();
    if (at >= 0 && at < _rows.length) moveTo(at);
  }

  /// Põe estes registos (por ex. vindos de um TRESTRequest) e vai ao primeiro.
  void setRows(List<TRecord> rows) {
    _all
      ..clear()
      ..addAll([for (final r in rows) Map<String, Object?>.of(r)]);
    _buffer = null;
    _editOrig = null;
    _state = TDataSetState.dsBrowse;
    _rows
      ..clear()
      ..addAll(_all);
    _index = _rows.isEmpty ? -1 : 0;
    if (_filterText.trim().isNotEmpty) {
      _applyFilter();
      return;
    }
    _dataChanged();
    onAfterScroll?.call(this);
  }

  /// Vai ao registo [i] (a contar de 0). Com uma edição ou inserção em curso, cancela-a (como sempre); para a gravar
  /// primeiro usa [postAndMove].
  void moveTo(int i) {
    if (_rows.isEmpty) return;
    if (_state == TDataSetState.dsEdit || _state == TDataSetState.dsInsert) cancel();
    _moveNow(i);
  }

  /// Grava a edição ou inserção em curso (se houver) e só depois vai ao registo [i], como as caixas de dados do
  /// Delphi ao percorrer. Devolve false (e fica onde está, com a edição) se a gravação falhou ou se outro pedido
  /// estava a gravar. É um método à parte, que se espera (`await ds.postAndMove(2)`), e não um modo do [moveTo]: um
  /// laço `while (!ds.eof) ds.next()` nunca pode ficar pendurado à espera da rede.
  Future<bool> postAndMove(int i) async {
    if (_rows.isEmpty) return false;
    if (_state == TDataSetState.dsEdit || _state == TDataSetState.dsInsert) {
      if (_busy) return false;
      await post();
      if (lastError != null || _state == TDataSetState.dsEdit || _state == TDataSetState.dsInsert) return false;
    }
    _moveNow(i);
    return true;
  }

  void _moveNow(int i) {
    if (_rows.isEmpty) return;
    final n = i.clamp(0, _rows.length - 1);
    if (n == _index) return;
    _index = n;
    _dataChanged();
    onAfterScroll?.call(this);
  }

  void first() => moveTo(0);
  void last() => moveTo(_rows.length - 1);
  void next() => moveTo(_index + 1);
  void prior() => moveTo(_index - 1);

  /// Passa a editar o registo atual.
  void edit() {
    if (_state == TDataSetState.dsInactive || current == null) return;
    if (_state == TDataSetState.dsBrowse) {
      _editOrig = _rows[_index];
      _buffer = Map.of(_rows[_index]);
      _state = TDataSetState.dsEdit;
      _dataChanged();
    }
  }

  /// Começa um registo novo (vazio, ou com [values]); grava-se com [post].
  void insert([TRecord values = const {}]) {
    if (_state == TDataSetState.dsInactive) _state = TDataSetState.dsBrowse;
    _buffer = Map.of(values);
    _state = TDataSetState.dsInsert;
    _dataChanged();
  }

  /// Desiste da edição (o registo fica como estava).
  void cancel() {
    if (_state != TDataSetState.dsEdit && _state != TDataSetState.dsInsert) return;
    _buffer = null;
    _editOrig = null;
    _state = TDataSetState.dsBrowse;
    _dataChanged();
  }

  /// Grava o registo que está a ser editado ou inserido.
  Future<void> post() async {
    final buf = _buffer;
    if (buf == null || _busy) return; // enquanto um pedido corre, o segundo toque em Gravar não faz nada
    if (_state == TDataSetState.dsInsert) {
      final saved = await _guard(() => doInsert(Map.of(buf)));
      if (lastError != null) return;
      final novo = saved ?? buf;
      _all.add(novo);
      _rows.add(novo);
      _index = _rows.length - 1;
      _buffer = null;
      _state = TDataSetState.dsBrowse;
      if (_filterText.trim().isNotEmpty) _applyFilter(keep: novo);
    } else {
      final before = _editOrig ?? _rows[_index];
      final saved = await _guard(() => doUpdate(before, Map.of(buf)));
      if (lastError != null) return;
      final novo = saved ?? buf;
      // Por identidade, não pelo índice: durante o await a pesquisa pode ter mudado o filtro e a vista.
      final k = _all.indexWhere((r) => identical(r, before));
      if (k >= 0) _all[k] = novo;
      final v = _rows.indexWhere((r) => identical(r, before));
      if (v >= 0) _rows[v] = novo;
      _buffer = null;
      _state = TDataSetState.dsBrowse;
      if (_filterText.trim().isNotEmpty) _applyFilter(keep: novo);
    }
    _buffer = null;
    _editOrig = null;
    _state = TDataSetState.dsBrowse;
    _dataChanged();
    await _guard(doAfterChange);
    onAfterPost?.call(this);
  }

  /// Apaga o registo atual.
  Future<void> delete() async {
    if (_busy) return; // um Post ou outro Delete a meio: este espera que o utilizador tente outra vez
    if (_state == TDataSetState.dsInsert) return cancel();
    // Em edição o alvo é o registo que se editava, não o da posição atual: uma pesquisa pode ter tirado esse
    // registo da vista, e o _index já aponta para outro.
    final editing = _state == TDataSetState.dsEdit ? _editOrig : null;
    if (editing == null && (current == null || _index < 0)) return;
    final target = editing ?? _rows[_index];
    await _guard(() => doDelete(target));
    if (lastError != null) return;
    _buffer = null;
    _editOrig = null;
    _state = TDataSetState.dsBrowse;
    // Por identidade, não pelo índice: durante o await a pesquisa pode ter mudado o filtro e a vista.
    _all.removeWhere((r) => identical(r, target));
    final v = _rows.indexWhere((r) => identical(r, target));
    if (v >= 0) {
      _rows.removeAt(v);
      if (v < _index) _index--;
    }
    if (_index >= _rows.length) _index = _rows.length - 1;
    _dataChanged();
    await _guard(doAfterChange);
    onAfterDelete?.call(this);
  }
}

/// [s] em minúsculas e sem acentos (para o [TDataSet.filterText]).
String _foldText(String s) {
  const from = 'àáâãäåèéêëìíîïòóôõöùúûüýÿçñ';
  const to = 'aaaaaaeeeeiiiiooooouuuuyycn';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString();
}

/// Tabela em memória: os registos vêm do JsonData (uma lista JSON de objetos, escrita no
/// inspetor) ou do teu código ([setRows], [insert]…). Serve para protótipos, listas fixas
/// e para guardar o resultado de um TRESTRequest.
class TMemTable extends TDataSet {
  @override
  String get className => 'TMemTable';

  /// Os registos iniciais, em JSON: `[{"nome": "Ana", "idade": 30}, …]`.
  String get jsonData => _get('jsonData', '');
  set jsonData(String v) => _set('jsonData', v);

  /// O ficheiro JSON onde os registos ficam guardados (a mesma lista do JsonData). Um nome sem pasta
  /// (`clientes.json`) fica na pasta de dados da app ([Application.dataDir]). Vazio = só em memória.
  /// Ao abrir lê-se o ficheiro; se ainda não existir, começa-se pelo JsonData.
  String get fileName => _get('fileName', '');
  set fileName(String v) => _set('fileName', v);

  /// Grava o [fileName] depois de cada Post e de cada Delete. Desligado, grava-se com [saveToFile].
  bool get autoSave => _get('autoSave', true);
  set autoSave(bool v) => _set('autoSave', v);

  /// O caminho completo do [fileName] ('' sem ele, ou na web, onde não há ficheiros).
  String get filePath {
    final n = fileName.trim();
    if (n.isEmpty || kIsWeb) return '';
    if (io.File(n).isAbsolute) return n;
    return '${Application.dataDir}${io.Platform.pathSeparator}$n';
  }

  Future<void> _saving = Future.value();

  /// Grava os registos no [fileName], por cima do que lá estava (escreve num .tmp e troca, para um
  /// corte a meio não deixar o ficheiro estragado). Sem FileName não faz nada.
  Future<void> saveToFile() {
    final path = filePath;
    if (path.isEmpty) return Future.value();
    final text = _jsonFile.convert(List<TRecord>.of(_all));
    // Uma gravação de cada vez, pela ordem em que se pediram.
    final done = _saving.then((_) async {
      await io.File(path).parent.create(recursive: true);
      final tmp = io.File('$path.tmp');
      await tmp.writeAsString(text, flush: true);
      await tmp.rename(path);
    });
    _saving = done.catchError((Object _) {});
    return done;
  }

  static final _jsonFile = JsonEncoder.withIndent(
    '  ',
    (Object? o) => o is DateTime ? o.toIso8601String() : o.toString(),
  );

  /// Se a última abertura leu o ficheiro (ou o JsonData) sem erro. Até lá, o AutoSave não grava:
  /// um ficheiro estragado, ou ainda por ler, não se perde por baixo de um registo novo.
  bool _readOk = false;

  @override
  Future<List<TRecord>> doLoad() async {
    _readOk = false;
    final path = filePath;
    List<TRecord> rows;
    if (path.isNotEmpty && await io.File(path).exists()) {
      rows = _records(await io.File(path).readAsString(), 'O ficheiro $fileName');
    } else {
      rows = _records(jsonData, 'O JsonData');
    }
    _readOk = true;
    return rows;
  }

  @override
  Future<void> doAfterChange() async {
    if (!autoSave || filePath.isEmpty) return;
    if (!_readOk) {
      throw StateError('O ficheiro $fileName não se leu (estragado, ou ainda a abrir): não se grava por cima. '
          'Corrige-o ou tira-o, e abre outra vez.');
    }
    await saveToFile();
  }

  static List<TRecord> _records(String json, String what) {
    final t = json.trim();
    if (t.isEmpty) return [];
    final v = jsonDecode(t);
    if (v is! List) throw FormatException('$what tem de ser uma lista de objetos: [{…}, {…}]');
    return [
      for (final r in v)
        if (r is Map) r.map((k, x) => MapEntry('$k', x)),
    ];
  }
}

/// A pasta de dados de uma app chamada [title] em [os] (o Platform.operatingSystem), com as variáveis
/// [env] e a pasta temporária [temp]: no Windows `%APPDATA%\<título>`, no Linux
/// `$XDG_DATA_HOME/<título>` (ou `~/.local/share`), no macOS `~/Library/Application Support/<título>`,
/// no Android e no iOS a pasta da app ao lado da temporária. É o que [Application.dataDir] usa.
String radDefaultDataDir({
  required String title,
  required String os,
  required Map<String, String> env,
  required String temp,
}) {
  // Sem os caracteres que o disco recusa, sem pontos e espaços no fim (o Windows tira-os, e '..'
  // seria a pasta acima), e sem os nomes de dispositivo do Windows (CON, NUL, COM1…).
  var name = title.trim().replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_').replaceAll(RegExp(r'[. ]+$'), '');
  if (name.isEmpty) name = 'DartRAD';
  if (RegExp(r'^(CON|PRN|AUX|NUL|COM[0-9]|LPT[0-9])$', caseSensitive: false).hasMatch(name)) name = '${name}_';
  String parentOf(String path) {
    final i = path.replaceAll('\\', '/').lastIndexOf('/');
    return i <= 0 ? path : path.substring(0, i);
  }

  final home = env['HOME'] ?? env['USERPROFILE'] ?? temp;
  return switch (os) {
    'windows' => '${env['APPDATA'] ?? temp}\\$name',
    'macos' => '$home/Library/Application Support/$name',
    'android' => '${parentOf(temp)}/app_flutter/$name',
    'ios' => '${parentOf(temp)}/Library/Application Support/$name',
    _ => '${env['XDG_DATA_HOME'] ?? '$home/.local/share'}/$name',
  };
}

/// Os textos do código numa língua (página System): em [items], uma linha por texto, `texto=tradução`
/// (o texto como está no código, depois do primeiro `=` a tradução). [lang] é a língua da tradução
/// ('en'). No código, [TTextos.tr] e [TTextos.trf] procuram nos TTextos dos formulários abertos da língua do
/// [Application.locale]. Os textos do desenho traduzem-se no inspetor (Caption@en…), não aqui.
class TTextos extends TComponent {
  @override
  String get className => 'TTextos';

  /// A língua das traduções (o código: 'en', 'es', 'fr'…).
  String get lang => _get('lang', 'en');
  set lang(String v) => _set('lang', v);

  /// `texto=tradução`, um por linha.
  TStrings get items => _strings('items');

  static final List<TTextos> _active = [];

  @override
  void loaded() {
    super.loaded();
    if (!_active.contains(this)) _active.add(this);
  }

  @override
  void destroying() {
    _active.remove(this);
    super.destroying();
  }

  String? _find(String text) {
    for (final line in items.items) {
      final i = line.indexOf('=');
      if (i > 0 && line.substring(0, i) == text) return line.substring(i + 1);
    }
    return null;
  }

  /// [text] na língua do [Application.locale], pelos TTextos abertos dessa língua (o mais recente
  /// primeiro). Sem língua escolhida ou sem tradução, [text] tal como está. É estático, e não uma
  /// função de topo, para não chocar com um tr() da app ou de um pacote.
  static String tr(String text) {
    final code = Application.locale?.languageCode.toLowerCase();
    if (code == null) return text;
    for (final t in _active.reversed) {
      if (t.lang.trim().toLowerCase() != code) continue;
      final v = t._find(text);
      if (v != null) return v;
    }
    return text;
  }

  /// Como [tr], e depois troca `{0}`, `{1}`… por [args] (`TTextos.trf("{0} clientes", [n])`).
  static String trf(String text, List<Object?> args) => tr(text).replaceAllMapped(RegExp(r'\{(\d+)\}'), (m) {
        // Numa só passagem: um argumento que traga «{1}» fica como está (não recebe o seguinte).
        final i = int.tryParse(m.group(1)!);
        return i != null && i < args.length ? '${args[i]}' : m.group(0)!;
      });
}

/// A ponte entre um conjunto de dados e os controlos (como o TDataSource do Delphi): os
/// controlos ligam-se a ela e redesenham-se quando os dados mudam.
class TDataSource extends TComponent {
  @override
  String get className => 'TDataSource';

  TDataSet? _dataSet;
  TDataSet? get dataSet => _dataSet;
  set dataSet(TDataSet? v) {
    if (identical(v, _dataSet)) return;
    _dataSet?.removeListener(notifyListeners);
    _dataSet = v;
    v?.addListener(notifyListeners);
    notifyListeners();
  }
}

/// Liga um controlo a um campo de um [TDataSource] (como o TFieldDataLink do Delphi).
class TDataLink {
  TDataLink(this._onChange);

  final VoidCallback _onChange;
  TDataSource? _source;
  TDataSource? get dataSource => _source;
  set dataSource(TDataSource? v) {
    if (identical(v, _source)) return;
    _source?.removeListener(_onChange);
    _source = v;
    v?.addListener(_onChange);
    _onChange();
  }

  TDataSet? get dataSet => _source?.dataSet;
}

/// Texto ligado a um campo (como o TDBText): mostra o campo [dataField] do registo atual.
class TDBText extends TLabel {
  TDBText() {
    _link = TDataLink(_changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TDBText';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get dataField => _get('dataField', '');
  set dataField(String v) => _set('dataField', v);

  @override
  String get caption {
    final ds = _link.dataSet;
    if (ds != null && dataField.isNotEmpty) return ds.fieldText(dataField);
    // No desenho (sem dados): o nome do campo, para se ver o que vai ali.
    return dataField.isEmpty ? super.caption : '[$dataField]';
  }
}

/// Caixa de texto ligada a um campo (como o TDBEdit): mostra o campo do registo atual e,
/// quando se escreve, muda-o (o conjunto de dados passa a Edit; grava-se com Post).
class TDBEdit extends TEdit {
  TDBEdit() {
    _link = TDataLink(_fromData);
    controller.addListener(_toData);
  }

  late final TDataLink _link;
  bool _syncing = false;

  @override
  String get className => 'TDBEdit';

  /// Um campo que já é mais comprido que o MaxLength não se corta à primeira tecla (o limite do TextField trunca o
  /// valor inteiro e o corte ia para o registo): o limite só vale a partir de um texto que já cabe.
  @override
  int get maxLength {
    final m = super.maxLength;
    if (m <= 0) return m;
    final ds = _link.dataSet;
    final cur = ds == null || dataField.isEmpty ? '' : ds.fieldText(dataField);
    return cur.length > m ? 0 : m;
  }

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get dataField => _get('dataField', '');
  set dataField(String v) {
    _set('dataField', v);
    _fromData();
  }

  void _fromData() {
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty) return;
    final v = ds.fieldText(dataField);
    if (controller.text != v) {
      _syncing = true;
      controller.text = v;
      _syncing = false;
    }
    _changed();
  }

  void _toData() {
    if (_syncing) return;
    final ds = _link.dataSet;
    if (ds == null || dataField.isEmpty || ds.current == null) return;
    if (ds.fieldText(dataField) == controller.text) return;
    ds[dataField] = controller.text;
  }
}

/// Lista ligada a dados (como uma grelha simples): um item por registo, com o título e o
/// subtítulo tirados dos campos; tocar num item torna-o o registo atual (e corre o
/// OnItemClick, se houver).
class TDBListView extends TListView {
  TDBListView() {
    _link = TDataLink(_changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TDBListView';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get titleField => _get('titleField', '');
  set titleField(String v) => _set('titleField', v);
  String get subtitleField => _get('subtitleField', '');
  set subtitleField(String v) => _set('subtitleField', v);
  String get imageField => _get('imageField', '');
  set imageField(String v) => _set('imageField', v);
  String get trailingField => _get('trailingField', '');
  set trailingField(String v) => _set('trailingField', v);

  String _text(TRecord r, String f) => f.isEmpty || r[f] == null ? '' : '${r[f]}';

  @override
  List<TListItem> get effectiveItems {
    final ds = _link.dataSet;
    if (ds == null) return super.effectiveItems;
    final title = titleField.isNotEmpty ? titleField : (ds.fieldNames.firstOrNull ?? '');
    return [
      for (final r in ds.rows)
        TListItem(
          title: _text(r, title),
          subtitle: _text(r, subtitleField),
          imageUrl: _text(r, imageField),
          trailing: _text(r, trailingField),
          data: r,
        ),
    ];
  }

  /// No designer, ligada a um DataSource sem registos: os campos que cada linha vai mostrar
  /// ({nome}), e de onde vêm os dados.
  @override
  List<TListItem> get _designItems {
    final src = _designLinkName('dataSource', dataSource);
    if (src.isEmpty) return super._designItems;
    final title = titleField.isNotEmpty ? titleField : (_link.dataSet?.fieldNames.firstOrNull ?? 'TitleField');
    return [
      for (var i = 0; i < 3; i++)
        TListItem(
          title: '{$title}',
          subtitle: subtitleField.isNotEmpty ? '{$subtitleField}' : src,
          trailing: trailingField.isEmpty ? '' : '{$trailingField}',
        ),
    ];
  }

  @override
  bool get hasTapAction => _link.dataSet != null || super.hasTapAction;

  @override
  void itemTapped(int i) {
    _link.dataSet?.moveTo(i);
    super.itemTapped(i);
  }
}

/// O aspeto de uma célula do [TDBGrid], que o [TDBGrid.cellStyle] devolve: a cor de fundo, a cor
/// do texto, um ícone (em vez do texto) e o negrito. O que for null fica como o resto da grelha.
@immutable
class TCellStyle {
  const TCellStyle({this.color, this.fontColor, this.icon, this.bold = false, this.semanticLabel});

  final Color? color;
  final Color? fontColor;
  final IconData? icon;
  final bool bold;

  /// O que o leitor de ecrã diz da célula (null = o valor do campo). Útil com um [icon].
  final String? semanticLabel;
}

/// O aspeto da célula do campo [field] no registo [record] (null = o normal).
typedef TCellStyleFunc = TCellStyle? Function(String field, TRecord record);

/// Uma coluna do [TDBGrid]: o campo, o título no cabeçalho e a largura.
typedef TDBGridColumn = ({String field, String title, double width});

/// Grelha ligada a dados (como o TDBGrid do Delphi): uma linha por registo do [dataSource] e
/// as colunas do [columns]. O registo atual fica realçado e tocar numa célula muda-o. A cor ou o
/// ícone de cada célula vêm do [cellStyle], posto em código:
///
///   dbGrid1.cellStyle = (campo, r) => campo == 'ativo'
///       ? TCellStyle(icon: r['ativo'] == true ? Icons.check : Icons.close)
///       : null;
class TDBGrid extends TControl {
  TDBGrid() {
    _link = TDataLink(_changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TDBGrid';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  /// As colunas, uma por linha: `campo=Título`, ou `campo=Título=largura`. Vazio = uma coluna por
  /// campo dos dados, com o nome do campo no cabeçalho.
  TStrings get columns => _strings('columns');

  /// A largura de uma coluna que não diz a sua, em píxeis.
  double get defaultColWidth => _num('defaultColWidth', 100);
  set defaultColWidth(num v) => _set('defaultColWidth', v.toDouble());

  /// A altura de cada linha (e do cabeçalho), em píxeis.
  double get rowHeight => _num('rowHeight', 32);
  set rowHeight(num v) => _set('rowHeight', v.toDouble());

  /// Mostra a linha dos títulos.
  bool get showHeader => _get('showHeader', true);
  set showHeader(bool v) => _set('showHeader', v);

  /// O aspeto de cada célula (cor, cor do texto, ícone), pelo campo e pelo registo.
  TCellStyleFunc? cellStyle;

  /// Acontece ao tocar numa célula, depois de o registo dela passar a ser o atual: o campo
  /// tocado está em [selectedField].
  TNotifyEvent? onCellClick;

  String _selectedField = '';

  /// O campo da última célula tocada ('' = nenhuma).
  String get selectedField => _selectedField;

  /// Uma medida em píxeis que dá para desenhar: finita e maior do que 0 (senão, [def]).
  static double _size(double? v, double def) => v != null && v.isFinite && v > 0 ? v : def;

  /// A largura das colunas sem largura própria, sempre válida (um 0 ou um negativo valem 100).
  double get _colWidth => _size(defaultColWidth, 100);

  /// As colunas à vista (as do [columns], ou uma por campo dos dados).
  List<TDBGridColumn> get gridColumns {
    // Sem elementos null-aware (`?x`, Dart 3.8): o runtime compila desde o Dart 3.6.
    final specs = columns.items.map(_column).whereType<TDBGridColumn>().toList();
    if (specs.isNotEmpty || columns.items.any((l) => l.trim().isNotEmpty)) return specs;
    return [for (final f in _link.dataSet?.fieldNames ?? const <String>[]) (field: f, title: f, width: _colWidth)];
  }

  /// Uma linha do [columns]: `campo`, `campo=Título` ou `campo=Título=largura`. A última parte só é
  /// a largura se for um número válido (o resto, com os '=' que tiver, é o título). null = sem campo.
  TDBGridColumn? _column(String line) {
    final parts = line.split('=');
    final field = parts.first.trim();
    if (field.isEmpty) return null;
    var rest = parts.skip(1).toList();
    double? width;
    if (rest.length > 1) {
      final w = double.tryParse(rest.last.trim());
      if (w != null) {
        width = w;
        rest = rest.sublist(0, rest.length - 1);
      }
    }
    final title = rest.join('=').trim();
    return (field: field, title: title.isEmpty ? field : title, width: _size(width, _colWidth));
  }

  void _tapped(int row, String field) {
    _link.dataSet?.moveTo(row);
    _selectedField = field;
    _changed();
    onCellClick?.call(this);
  }

  /// Os registos à vista. No designer, ligada a dados ainda sem registos, três linhas com o campo
  /// de cada coluna ({nome}).
  List<TRecord> _rowsFor(bool design, List<TDBGridColumn> cols) {
    final rows = _link.dataSet?.rows ?? const <TRecord>[];
    if (!design || rows.isNotEmpty || _designLinkName('dataSource', dataSource).isEmpty) return rows;
    return [
      for (var i = 0; i < 3; i++) {for (final c in cols) c.field: '{${c.field}}'},
    ];
  }

  @override
  Widget createWidget(BuildContext context) {
    final cols = gridColumns;
    final rh = _size(rowHeight, 32);
    final scheme = Theme.of(context).colorScheme;
    final design = RadDesign.maybeOf(context) != null;
    // O fundo das células: o Color, ou o do tema (no clássico, o branco da janela).
    final cellBg = color ?? (radClassic ? clWindow : scheme.surface);
    final headBg = radClassic ? clClassicFace : scheme.surfaceContainerHighest;
    final lines = radClassic ? clSilver : scheme.outlineVariant;
    final currentBg = radClassic ? clClassicHighlight : scheme.secondaryContainer;
    final currentFg = radClassic ? clWhite : scheme.onSecondaryContainer;
    final rows = _rowsFor(design, cols);
    final current = design ? -1 : (_link.dataSet?.index ?? -1);
    final border = Border(right: BorderSide(color: lines), bottom: BorderSide(color: lines));

    Widget cell(TDBGridColumn c, TRecord r, int i) {
      final style = design ? null : cellStyle?.call(c.field, r);
      final isCurrent = i == current;
      // Uma célula com cor própria fica com o texto normal (o do realce podia não se ler nela).
      final ownBg = style?.color != null;
      final fg = style?.fontColor ?? (isCurrent && !ownBg ? currentFg : fontColor);
      final icon = style?.icon;
      final value = r[c.field] == null ? '' : '${r[c.field]}';
      final Widget box = Container(
        width: c.width,
        height: rh,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: icon != null ? Alignment.center : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: style?.color ?? (isCurrent ? currentBg : cellBg),
          border: border,
        ),
        child: icon != null
            ? Icon(icon, size: rh * 0.6, color: fg)
            : Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle.copyWith(color: fg, fontWeight: style?.bold == true ? FontWeight.w600 : null),
              ),
      );
      if (design) return box;
      return Semantics(
        button: true,
        selected: isCurrent,
        label: '${c.title}: ${style?.semanticLabel ?? value}',
        excludeSemantics: true,
        child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _tapped(i, c.field), child: box),
      );
    }

    final header = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final c in cols)
          Container(
            width: c.width,
            height: rh,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(color: headBg, border: border),
            child: Semantics(
              header: true,
              child: Text(
                c.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyle.copyWith(fontWeight: radClassic ? null : FontWeight.w600),
              ),
            ),
          ),
      ],
    );
    final grid = SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showHeader && cols.isNotEmpty) header,
            for (final (i, r) in rows.indexed)
              Row(mainAxisSize: MainAxisSize.min, children: [for (final c in cols) cell(c, r, i)]),
          ],
        ),
      ),
    );
    if (radClassic) return radBevel(sunken: true, color: color ?? clWindow, child: grid);
    return Container(
      decoration: BoxDecoration(color: cellBg, border: Border.all(color: scheme.outline)),
      child: grid,
    );
  }
}

/// O separador entre os itens de um [TItemList].
enum TItemSeparator { isNone, isGap, isDivider }

/// Um item de um [TItemList]: uma coluna com as cópias dos filhos do modelo, para o item [index]
/// (e o [record], com um DataSource). Nos eventos dos filhos do modelo, `TItemView.of(sender)` diz
/// de que item vem o toque; `item['LabelNome']` dá a cópia desse filho neste item.
class TItemView extends TFlowPanel {
  TItemView._(this.list, this.index, this.record);

  /// A lista a que o item pertence.
  final TItemList list;

  /// A posição do item (0 = o primeiro).
  final int index;

  /// O registo do item, com um DataSource (null sem ele).
  final TRecord? record;

  @override
  String get className => 'TItemView';

  /// A cópia, neste item, do filho do modelo chamado [name] (sem diferença de maiúsculas).
  TControl? operator [](String name) {
    final n = name.toLowerCase();
    TControl? find(List<TControl> cs) {
      for (final c in cs) {
        if (c.name.toLowerCase() == n) return c;
        if (c is TContainer) {
          final r = find((c as TContainer).controls);
          if (r != null) return r;
        }
      }
      return null;
    }

    return find(controls);
  }

  /// O item de onde vem [c] (um filho do modelo, por ex. o sender de um evento); null fora de um item.
  static TItemView? of(TComponent? c) {
    for (var x = c; x != null; x = x.parent) {
      if (x is TItemView) return x;
    }
    return null;
  }
}

/// Lista com modelo de item (como o TDBCtrlGrid do Delphi): os filhos do TItemList são o modelo de
/// UM item, desenhado no designer; na app repete-se por item, só os que se veem (preguiçosa, como o
/// ListView.builder). Os dados vêm do [dataSource] (um item por registo; `{campo}` nos textos dos
/// filhos troca-se pelo valor) ou do código ([itemCount] e [onItem]). O codegen escreve o modelo em
/// [template], uma função que cria os filhos de novo para cada item.
class TItemList extends TFlowContainer {
  TItemList() {
    _link = TDataLink(_changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TItemList';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  /// Quantos itens, sem DataSource (com ele, um por registo).
  int get itemCount => _int('itemCount', 0);
  set itemCount(int v) => _set('itemCount', v);

  /// O que fica entre os itens: nada, um espaço ou uma linha.
  TItemSeparator get separator => _get('separator', TItemSeparator.isNone);
  set separator(TItemSeparator v) => _set('separator', v);

  /// A altura do separador, em píxeis (o espaço, ou a faixa da linha).
  double get separatorSize => _num('separatorSize', _useM3Metrics && separator == TItemSeparator.isDivider ? 16 : 8);
  set separatorSize(num v) => _set('separatorSize', v.toDouble());

  /// Só no designer: quantas cópias esbatidas do modelo se mostram por baixo dele (com os registos do
  /// JsonData do TMemTable ligado, ou com os {campo} à vista). 0 = só o modelo. Na app não conta.
  int get designCount => _int('designCount', 3);
  set designCount(int v) => _set('designCount', v);

  List<TRecord>? _items;

  /// Os registos postos em código, sem DataSource: um item por mapa, com os {campo} do modelo trocados
  /// pelos valores (`lista.items = [{'nome': 'Ana'}, {'nome': 'Rui'}]`). Com DataSource, esse ganha. null
  /// (o que se vê ao pô-lo a null) = sem registos de código: conta o [itemCount].
  List<TRecord>? get items => _items;
  set items(List<TRecord>? v) {
    _items = v == null ? null : List.unmodifiable(v);
    _changed();
  }

  /// O nome de outro TItemList ou TItemGrid do formulário de onde esta lista usa o modelo de item: cada
  /// item cria os filhos de novo com o modelo dele (nunca partilha instâncias). Vazio, ou um nome que não
  /// existe, que é o desta lista ou que fecha um ciclo = o modelo desta lista.
  String get itemTemplateName => _get('itemTemplateName', '');
  set itemTemplateName(String v) => _set('itemTemplateName', v);

  /// A lista de onde vem o modelo ([itemTemplateName]), ou esta.
  TItemList get _templateOwner {
    var cur = this;
    final seen = <TItemList>{this};
    for (var hops = 0; hops < 8; hops++) {
      final name = cur.itemTemplateName.trim();
      if (name.isEmpty) return cur;
      final next = _designFind(name);
      if (next is! TItemList || !seen.add(next)) return this;
      cur = next;
    }
    return this;
  }

  /// Os filhos do modelo que se usa (os desta lista ou os da lista de [itemTemplateName]).
  List<TControl> get _templateControls => _templateOwner.controls;

  /// O modelo: cria os filhos de um item dentro de [TItemView] (escrito pelo codegen).
  void Function(TItemView item)? template;

  /// Depois de criado cada item (e trocados os {campo}): para o encher em código.
  void Function(TItemView item)? onItem;

  /// Quantos itens há agora.
  int get count {
    final ds = _link.dataSet;
    if (ds != null) return ds.recordCount;
    return _items?.length ?? math.max(0, itemCount);
  }

  /// Refaz os itens à vista (corre de novo o [template] e o [onItem] deles): para quando os dados
  /// do código mudam sem o [itemCount] mudar. Com um DataSource não é preciso: a lista segue-o.
  void refresh() => _changed();

  static const _textProps = ['caption', 'hint', 'text', 'textHint', 'labelText', 'helperText', 'subtitle', 'title'];
  static final _field = RegExp(r'\{(\w+)\}');

  /// Troca {campo} pelo valor do registo nos textos de [c] e dos filhos dele.
  static void _fill(TControl c, TRecord r) {
    for (final k in _textProps) {
      final v = c._p[k];
      if (v is String && v.contains('{')) c._p[k] = v.replaceAllMapped(_field, (m) => '${r[m[1]!] ?? ''}');
    }
    if (c is TContainer) {
      for (final k in (c as TContainer).controls) {
        _fill(k, r);
      }
    }
  }

  /// Um item vazio, o [i] (com o registo [r]): uma coluna sem margens, com o Gap e o alinhamento da lista.
  TItemView _view(int i, TRecord? r) {
    final v = TItemView._(this, i, r)
      ..padding = 0
      ..gap = gap
      ..alignItems = alignItems;
    v._owner = this; // o item fica dentro da lista (TItemView.of, o formulário), sem ser filho dela
    return v;
  }

  /// Troca os {campo} pelo registo [r] nos filhos do item [v].
  static void _fillView(TItemView v, TRecord? r) {
    if (r == null) return;
    for (final c in v.controls) {
      _fill(c, r);
    }
  }

  /// O item [i]: uma coluna nova com os filhos do modelo, os {campo} trocados e o [onItem] corrido.
  TItemView _item(int i) {
    final ds = _link.dataSet;
    final TRecord? row = ds != null ? (i < ds.recordCount ? ds.rows[i] : null) : (_items != null && i < _items!.length ? _items![i] : null);
    final v = _view(i, row);
    _templateOwner.template?.call(v);
    _fillView(v, v.record);
    onItem?.call(v);
    return v;
  }

  Widget _separator() => switch (separator) {
    TItemSeparator.isNone => const SizedBox.shrink(),
    TItemSeparator.isGap => SizedBox(height: separatorSize),
    TItemSeparator.isDivider => Divider(height: separatorSize, thickness: 1),
  };

  // ---- No designer: o modelo e as cópias de desenho ----

  /// O componente chamado [name] no formulário onde a lista está (no designer as ligações não se
  /// fazem: só se sabe o nome do ligado).
  TComponent? _designFind(String name) {
    if (name.isEmpty) return null;
    TComponent root = this;
    for (var p = root.parent; p != null; p = p.parent) {
      root = p;
    }
    return root is TContainer ? root.findComponent(name) : null;
  }

  /// O TDataSource ligado (pelo nome) e o TMemTable ligado a ele, no formulário de desenho.
  (TDataSource?, TMemTable?) _designData() {
    final src = _designFind(_designLinkName('dataSource', dataSource));
    if (src is! TDataSource) return (null, null);
    final set = _designFind(src._designLinkName('dataSet', src.dataSet));
    return (src, set is TMemTable ? set : null);
  }

  /// Os registos de desenho: os do DataSource, se já os tiver; senão os do JsonData do TMemTable
  /// ligado pelo TDataSource (vazio se o JSON não se ler: o desenho não rebenta por isso).
  List<TRecord> _designRecords() {
    final live = _link.dataSet?.rows;
    if (live != null && live.isNotEmpty) return live;
    final set = _designData().$2;
    if (set == null) return const [];
    final json = set.jsonData;
    // Lê-se uma vez por texto: as cópias refazem-se a cada tecla no inspetor.
    if (json == _designJson) return _designJsonRows;
    _designJson = json;
    try {
      _designJsonRows = TMemTable._records(json, 'O JsonData');
    } on FormatException {
      _designJsonRows = const [];
    }
    return _designJsonRows;
  }

  String? _designJson;
  List<TRecord> _designJsonRows = const [];

  /// Uma cópia de [c] (e dos filhos), criada pelo designer: as mesmas propriedades, sem ligações nem
  /// eventos. null se o designer não conhecer a classe.
  static TControl? _designCopy(TControl c, RadDesignDelegate design) {
    final k = design.createComponent(c.className);
    if (k is! TControl) return null;
    c._p.forEach((key, v) {
      if (v is TStrings) {
        k._strings(key).assign(v.items);
      } else {
        k._p[key] = v;
      }
    });
    c._langs.forEach((prop, byLang) => k._langs[prop] = Map.of(byLang));
    if (c is TContainer && k is TContainer) {
      for (final x in (c as TContainer).controls) {
        final y = _designCopy(x, design);
        if (y != null) (k as TContainer).add(y);
      }
    }
    return k;
  }

  /// O que faz refazer as cópias: a lista, os componentes do modelo (os filhos e os filhos deles) e
  /// os dados de desenho ligados.
  List<Listenable> _designListenables() {
    final data = _designData();
    final out = <Listenable>[this, if (data.$1 != null) data.$1!, if (data.$2 != null) data.$2!];
    void add(TControl c) {
      out.add(c);
      if (c is TContainer) {
        for (final k in (c as TContainer).controls) {
          add(k);
        }
      }
    }

    for (final c in controls) {
      add(c);
    }
    return out;
  }

  /// As cópias esbatidas e sem toques do modelo, por baixo dele: uma por registo de desenho (no
  /// máximo [designCount]) ou, sem registos, [designCount] com os {campo} à vista.
  Widget _designCopies(BuildContext context, RadDesignDelegate design) {
    final model = _templateControls;
    final rows = _designRecords();
    final n = math.max(0, rows.isEmpty ? designCount : math.min(designCount, rows.length));
    if (model.isEmpty || n == 0) return const SizedBox.shrink();
    final items = <Widget>[];
    for (var i = 0; i < n; i++) {
      final v = _view(i, rows.isEmpty ? null : rows[i]);
      for (final c in model) {
        final k = _designCopy(c, design);
        if (k != null) v.add(k);
      }
      _fillView(v, v.record);
      items
        ..add(_separator())
        ..add(v.build(context));
    }
    Widget body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items);
    if (maxContentWidth > 0) {
      // Como o modelo (no RadFlow): ao centro, sem passar do MaxContentWidth.
      body = Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: maxContentWidth), child: body),
      );
    }
    return IgnorePointer(
      key: ValueKey('copias-$name'),
      child: ExcludeSemantics(
        child: Opacity(
          opacity: 0.45,
          child: Padding(padding: EdgeInsets.symmetric(horizontal: padding), child: body),
        ),
      ),
    );
  }

  /// No designer: o modelo (um item) edita-se como num TFlowPanel e, por baixo, as cópias de desenho.
  Widget _designWidget(BuildContext context, RadDesignDelegate design) {
    return boxed(
      context,
      ClipRect(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RadFlow(container: this),
              _RadDesignCopies(list: this, design: design),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context);
    if (design != null) return _designWidget(context, design);
    final n = count;
    return boxed(
      context,
      LayoutBuilder(
        builder: (context, cons) {
          // Sem altura dada (dentro de algo que já rola), fica com a dos itens todos e não rola.
          final shrink = !cons.hasBoundedHeight;
          return ListView.separated(
            padding: EdgeInsets.all(padding),
            shrinkWrap: shrink,
            physics: shrink ? const NeverScrollableScrollPhysics() : null,
            itemCount: n,
            itemBuilder: (context, i) => _item(i).build(context),
            separatorBuilder: (context, i) => _separator(),
          );
        },
      ),
    );
  }

  /// Numa secção ssList de um TScrollBox: os itens na rolagem dele (a SliverList.builder), só os
  /// que se veem, com o separador; refaz-se quando a lista muda (os dados, o refresh).
  Widget _sliver(BuildContext context) => ListenableBuilder(
    listenable: this,
    builder: (context, child) => SliverPadding(
      padding: EdgeInsets.all(padding),
      sliver: SliverList.separated(
        itemCount: count,
        itemBuilder: (context, i) => _item(i).build(context),
        separatorBuilder: (context, i) => _separator(),
      ),
    ),
  );

  @override
  Widget layoutChildren(BuildContext context, List<TControl> ctrls) =>
      radFlowColumn(context, ctrls, this, bounded: false);
}

/// Grelha com modelo de item (m7-importador-100-9): como o [TItemList], mas os itens ficam numa grelha
/// preguiçosa (como o GridView.builder), só os que se veem. Os filhos são o modelo de UMA célula. As
/// colunas são [columns], ou tantas quantas couberem com [minItemWidth], ou as precisas para nenhuma
/// passar de [maxItemWidth] (o GridView.extent); as células são quadradas, com a altura [itemHeight] ou
/// com o aspeto [itemAspectRatio]; [spacing] fica entre elas na linha e [runSpacing] entre as linhas.
/// No designer, o modelo é a primeira célula e as cópias de desenho enchem as seguintes. Numa secção
/// ssGrid de um TScrollBox, as células são as da secção (com as medidas dela); numa ssList, as desta.
class TItemGrid extends TItemList {
  @override
  String get className => 'TItemGrid';

  /// Quantas colunas (sem MinItemWidth).
  int get columns => _int('columns', 2);
  set columns(int v) => _set('columns', v);

  /// A largura mínima de cada célula: cabem tantas colunas quantas couberem. 0 = as [columns].
  double get minItemWidth => _num('minItemWidth', 0);
  set minItemWidth(num v) => _set('minItemWidth', v.toDouble());

  /// A altura de cada célula. 0 = quadradas (a largura da coluna).
  double get itemHeight => _num('itemHeight', 0);
  set itemHeight(num v) => _set('itemHeight', v.toDouble());

  /// O espaço entre as células, na linha e entre as linhas.
  double get spacing => _num('spacing', 8);
  set spacing(num v) => _set('spacing', v.toDouble());

  /// O espaço entre as linhas (o mainAxisSpacing do GridView), à parte do [spacing] (o
  /// crossAxisSpacing). -1 = o [spacing].
  double get runSpacing => _num('runSpacing', -1);
  set runSpacing(num v) => _set('runSpacing', v.toDouble());

  /// A largura sobre a altura de cada célula (o childAspectRatio do GridView): 2 = duas vezes mais
  /// larga do que alta. 0 = quadradas. O [itemHeight], se escrito, manda.
  double get itemAspectRatio => _num('itemAspectRatio', 0);
  set itemAspectRatio(num v) => _set('itemAspectRatio', v.toDouble());

  /// A largura máxima de cada célula (o maxCrossAxisExtent do GridView.extent): as colunas são as
  /// precisas para nenhuma passar dela. 0 = as [columns] ou o [minItemWidth]. Ganha a esses.
  double get maxItemWidth => _num('maxItemWidth', 0);
  set maxItemWidth(num v) => _set('maxItemWidth', v.toDouble());

  /// O espaço entre as células da linha que se usa: o [spacing], nunca negativo (o Flutter não o
  /// aceita; um valor negativo escrito no inspetor conta como 0).
  double get _gap => math.max(0.0, spacing);

  /// O espaço entre as linhas que se usa: o [runSpacing], ou o [spacing] com -1 (nunca negativo).
  double get _rowGap => runSpacing < 0 ? _gap : runSpacing;

  /// O aspeto mais fino que se aceita: abaixo dele a célula ficava com milhões de píxeis de altura.
  static const double _minAspect = 0.01;

  /// O [itemAspectRatio] que se usa (0 = nenhum).
  double get _aspect => itemAspectRatio > 0 ? math.max(_minAspect, itemAspectRatio) : 0;

  /// A altura de uma célula com a largura [cw]: o [itemHeight], ou pelo [itemAspectRatio], ou
  /// quadrada.
  double _cellHeight(double cw) => itemHeight > 0
      ? itemHeight
      : _aspect > 0
      ? cw / _aspect
      : cw;

  /// Só no designer: quantas cópias esbatidas do modelo enchem as células seguintes.
  @override
  int get designCount => _int('designCount', 6);
  @override
  set designCount(int v) => _set('designCount', v);

  /// Quantas colunas numa largura [w]: com [maxItemWidth], como o
  /// SliverGridDelegateWithMaxCrossAxisExtent do Flutter; com [minItemWidth], a regra das secções
  /// ssGrid do TScrollBox; senão as [columns].
  int _columnsFor(double w) {
    if (!w.isFinite) return math.max(1, columns);
    if (maxItemWidth > 0) return math.max(1, (w / (maxItemWidth + _gap)).ceil());
    if (minItemWidth > 0) return math.max(1, ((w + _gap) / (minItemWidth + _gap)).floor());
    return math.max(1, columns);
  }

  /// A largura exata de uma coluna, com [cols] colunas numa largura [w] (a da app).
  double _cellWidthExact(double w, int cols) => math.max(0.0, (w - _gap * (cols - 1)) / cols);

  /// A largura de uma coluna arredondada para baixo (as células do designer, num Wrap, não podem
  /// passar da linha por uma fração).
  double _cellWidth(double w, int cols) => _cellWidthExact(w, cols).floorToDouble();

  SliverGridDelegate _delegate(double w) => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: _columnsFor(w),
    mainAxisSpacing: _rowGap,
    crossAxisSpacing: _gap,
    mainAxisExtent: itemHeight > 0 ? itemHeight : null,
    childAspectRatio: itemHeight <= 0 && _aspect > 0 ? _aspect : 1.0,
  );

  @override
  Widget createWidget(BuildContext context) {
    final design = RadDesign.maybeOf(context);
    if (design != null) return _designWidget(context, design);
    final n = count;
    return boxed(
      context,
      LayoutBuilder(
        builder: (context, cons) {
          // Sem altura dada (dentro de algo que já rola), fica com a dos itens todos e não rola.
          final shrink = !cons.hasBoundedHeight;
          return GridView.builder(
            padding: EdgeInsets.all(padding),
            shrinkWrap: shrink,
            physics: shrink ? const NeverScrollableScrollPhysics() : null,
            gridDelegate: _delegate(math.max(0.0, cons.maxWidth - 2 * padding)),
            itemCount: n,
            itemBuilder: (context, i) => _item(i).build(context),
          );
        },
      ),
    );
  }

  /// Numa secção ssList de um TScrollBox: as células na rolagem dele (a SliverGrid), só as que se veem.
  @override
  Widget _sliver(BuildContext context) => ListenableBuilder(
    listenable: this,
    builder: (context, child) => SliverPadding(
      padding: EdgeInsets.all(padding),
      sliver: SliverLayoutBuilder(
        builder: (context, cons) => SliverGrid(
          gridDelegate: _delegate(cons.crossAxisExtent),
          delegate: SliverChildBuilderDelegate((context, i) => _item(i).build(context), childCount: count),
        ),
      ),
    ),
  );

  /// No designer: a grelha inteira (o modelo editável e as cópias) refaz-se com as mudanças.
  @override
  Widget _designWidget(BuildContext context, RadDesignDelegate design) => boxed(
    context,
    ClipRect(
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: _RadDesignCopies(list: this, design: design),
      ),
    ),
  );

  /// O modelo na primeira célula (edita-se como num TFlowPanel) e as cópias esbatidas e sem toques
  /// nas seguintes: uma por registo de desenho (no máximo [designCount]) ou, sem registos,
  /// [designCount] com os {campo} à vista.
  @override
  Widget _designCopies(BuildContext context, RadDesignDelegate design) => LayoutBuilder(
    builder: (context, cons) {
      final w = math.max(0.0, (cons.maxWidth.isFinite ? cons.maxWidth : width) - 2 * padding);
      final cols = _columnsFor(w);
      final cw = _cellWidth(w, cols);
      // A altura com a largura exata, como na app (com a arredondada, o erro somava-se linha a
      // linha). Pelo menos 48, de propósito: o modelo nunca fica fora de alcance numa célula
      // pequena (só no designer; na app a célula tem a altura dela).
      final h = math.max(48.0, _cellHeight(_cellWidthExact(w, cols)));
      final rows = _designRecords();
      final n = _templateControls.isEmpty ? 0 : math.max(0, rows.isEmpty ? designCount : math.min(designCount, rows.length));
      // O modelo sem o Padding (esse fica à volta da grelha toda, como na app) e recortado à célula: um
      // modelo mais alto do que ela não dá a faixa de overflow.
      final cells = <Widget>[
        SizedBox(
          width: cw,
          height: h,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: 0,
              maxHeight: double.infinity,
              child: RadFlow(container: this, insets: false),
            ),
          ),
        ),
      ];
      for (var i = 0; i < n; i++) {
        final v = _view(i, rows.isEmpty ? null : rows[i]);
        for (final c in _templateControls) {
          final k = TItemList._designCopy(c, design);
          if (k != null) v.add(k);
        }
        TItemList._fillView(v, v.record);
        cells.add(IgnorePointer(
          key: ValueKey('copia-$name-$i'),
          child: ExcludeSemantics(
            child: Opacity(
              opacity: 0.45,
              child: SizedBox(width: cw, height: h, child: ClipRect(child: v.build(context))),
            ),
          ),
        ));
      }
      // Como o GridView da app: o Padding à volta da grelha, as células sem ele.
      return Padding(
        padding: EdgeInsets.all(padding),
        child: Wrap(spacing: _gap, runSpacing: _rowGap, children: cells),
      );
    },
  );
}

/// As cópias de desenho de um [TItemList]: refazem-se quando muda a lista, um componente do modelo
/// (a qualquer profundidade) ou os dados ligados, e voltam a ver o que ouvir a cada mudança (um neto
/// novo num contentor do modelo também passa a contar).
class _RadDesignCopies extends StatefulWidget {
  const _RadDesignCopies({required this.list, required this.design});
  final TItemList list;
  final RadDesignDelegate design;

  @override
  State<_RadDesignCopies> createState() => _RadDesignCopiesState();
}

class _RadDesignCopiesState extends State<_RadDesignCopies> {
  List<Listenable> _watched = const [];

  @override
  void initState() {
    super.initState();
    _watch();
  }

  @override
  void didUpdateWidget(_RadDesignCopies old) {
    super.didUpdateWidget(old);
    _watch();
  }

  void _watch() {
    for (final l in _watched) {
      l.removeListener(_changed);
    }
    _watched = widget.list._designListenables();
    for (final l in _watched) {
      l.addListener(_changed);
    }
  }

  void _changed() {
    if (!mounted) return;
    _watch();
    setState(() {});
  }

  @override
  void dispose() {
    for (final l in _watched) {
      l.removeListener(_changed);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.list._designCopies(context, widget.design);
}

/// Botões do [TDBNavigator] (os nomes vão no VisibleButtons, um por linha).
const dbNavigatorButtons =['first', 'prior', 'next', 'last', 'insert', 'delete', 'edit', 'post', 'cancel', 'refresh'];

/// Barra de navegação dos dados (como o TDBNavigator): primeiro, anterior, seguinte,
/// último, novo, apagar, editar, gravar, cancelar e ler de novo.
class TDBNavigator extends TControl {
  TDBNavigator() {
    _link = TDataLink(_changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TDBNavigator';

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  /// Os botões à vista (nomes de [dbNavigatorButtons]); vazio = todos.
  TStrings get visibleButtons => _strings('visibleButtons');

  /// Pergunta antes de apagar.
  bool get confirmDelete => _get('confirmDelete', true);
  set confirmDelete(bool v) => _set('confirmDelete', v);

  @override
  Widget createWidget(BuildContext context) {
    final ds = _link.dataSet;
    final wanted = visibleButtons.items.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();
    final names = wanted.isEmpty ? dbNavigatorButtons : dbNavigatorButtons.where(wanted.contains).toList();
    final browsing = ds != null && ds.state == TDataSetState.dsBrowse && !ds.busy;
    final editing = ds != null && (ds.state == TDataSetState.dsEdit || ds.state == TDataSetState.dsInsert);
    (IconData, String, bool, VoidCallback?) spec(String n) => switch (n) {
      'first' => (Icons.first_page, 'Primeiro', browsing && !ds.bof, () => ds?.first()),
      'prior' => (Icons.chevron_left, 'Anterior', browsing && !ds.bof, () => ds?.prior()),
      'next' => (Icons.chevron_right, 'Seguinte', browsing && !ds.eof, () => ds?.next()),
      'last' => (Icons.last_page, 'Último', browsing && !ds.eof, () => ds?.last()),
      'insert' => (Icons.add, 'Novo', browsing, () => ds?.insert()),
      'delete' => (
        Icons.delete_outline,
        'Apagar',
        browsing && ds.current != null,
        () async {
          if (confirmDelete &&
              !await confirmDlg('Apagar', 'Apagar este registo?', confirm: 'Apagar', destructive: true)) {
            return;
          }
          await ds?.delete();
        },
      ),
      'edit' => (Icons.edit_outlined, 'Editar', browsing && ds.current != null, () => ds?.edit()),
      'post' => (Icons.check, 'Gravar', editing, () => ds?.post()),
      'cancel' => (Icons.close, 'Cancelar', editing, () => ds?.cancel()),
      _ => (Icons.refresh, 'Ler de novo', browsing, () => ds?.refresh()),
    };
    return Wrap(
      spacing: 2,
      children: [
        for (final n in names)
          () {
            final (icon, tip, on, act) = spec(n);
            return IconButton(tooltip: tip, icon: Icon(icon), onPressed: on && enabled ? act : null);
          }(),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Carrossel e gráfico (com dados à mão ou de um TDataSource)
// -----------------------------------------------------------------------------

/// Um slide do [TCarousel].
class TCarouselItem {
  const TCarouselItem({required this.imageUrl, this.caption = '', this.data});
  final String imageUrl;
  final String caption;

  /// O registo de onde veio (com DataSource), ou null.
  final Object? data;
}

/// Carrossel de imagens (banners, fotografias de um evento): desliza com o dedo, pode
/// avançar sozinho (AutoPlay) e mostra pontos por baixo. As imagens vêm dos Items
/// (`endereço | legenda`, um por linha) ou de um TDataSource (ImageField, TitleField).
class TCarousel extends TControl {
  TCarousel() {
    _link = TDataLink(_changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TCarousel';

  /// Um slide por linha: `https://…/foto.jpg | Legenda` (a legenda é opcional).
  TStrings get items => _strings('items');

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get imageField => _get('imageField', '');
  set imageField(String v) => _set('imageField', v);
  String get titleField => _get('titleField', '');
  set titleField(String v) => _set('titleField', v);

  /// Largura de cada slide em pixels (0 = a largura toda; menos = vê-se o seguinte).
  int get itemExtent => _int('itemExtent', 0);
  set itemExtent(int v) => _set('itemExtent', v);

  /// Segundos entre slides a avançar sozinho (0 = só com o dedo).
  int get autoPlay => _int('autoPlay', 0);
  set autoPlay(int v) => _set('autoPlay', v);

  bool get showIndicator => _get('showIndicator', true);
  set showIndicator(bool v) => _set('showIndicator', v);

  /// Raio dos cantos de cada slide.
  int get cornerRadius => _int('cornerRadius', 12);
  set cornerRadius(int v) => _set('cornerRadius', v);

  TImageFit get fit => _get('fit', TImageFit.ifCover);
  set fit(TImageFit v) => _set('fit', v);

  /// O slide à vista (a contar de 0).
  int itemIndex = 0;

  /// Acontece quando se toca num slide: [itemIndex] e [selectedItem] dizem qual.
  TNotifyEvent? onItemClick;

  /// Acontece quando o slide à vista muda.
  TNotifyEvent? onChange;

  TCarouselItem? get selectedItem {
    final l = effectiveItems;
    return itemIndex >= 0 && itemIndex < l.length ? l[itemIndex] : null;
  }

  /// Os slides: dos dados, se houver DataSource; senão, dos Items.
  List<TCarouselItem> get effectiveItems {
    final ds = _link.dataSet;
    if (ds != null && imageField.isNotEmpty) {
      return [
        for (final r in ds.rows)
          TCarouselItem(
            imageUrl: '${r[imageField] ?? ''}',
            caption: titleField.isEmpty ? '' : '${r[titleField] ?? ''}',
            data: r,
          ),
      ];
    }
    return [
      for (final l in items.items)
        if (l.trim().isNotEmpty)
          TCarouselItem(
            imageUrl: (l.contains('|') ? l.substring(0, l.indexOf('|')) : l).trim(),
            caption: l.contains('|') ? l.substring(l.indexOf('|') + 1).trim() : '',
          ),
    ];
  }

  BoxFit get _boxFit => switch (fit) {
    TImageFit.ifContain => BoxFit.contain,
    TImageFit.ifFill => BoxFit.fill,
    TImageFit.ifFitWidth => BoxFit.fitWidth,
    TImageFit.ifNone => BoxFit.none,
    _ => BoxFit.cover,
  };

  @override
  Widget createWidget(BuildContext context) => _RadCarousel(owner: this, slides: effectiveItems);
}

class _RadCarousel extends StatefulWidget {
  const _RadCarousel({required this.owner, required this.slides});
  final TCarousel owner;
  final List<TCarouselItem> slides;

  @override
  State<_RadCarousel> createState() => _RadCarouselState();
}

class _RadCarouselState extends State<_RadCarousel> {
  PageController? _pc;
  double _fraction = 1;
  Timer? _timer;

  TCarousel get o => widget.owner;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _arm();
  }

  @override
  void didUpdateWidget(_RadCarousel old) {
    super.didUpdateWidget(old);
    _arm();
  }

  void _arm() {
    _timer?.cancel();
    final s = o.autoPlay;
    if (s <= 0 || widget.slides.length < 2 || RadDesign.maybeOf(context) != null) return;
    _timer = Timer.periodic(Duration(seconds: s), (_) {
      final pc = _pc;
      if (pc == null || !pc.hasClients) return;
      final next = (o.itemIndex + 1) % widget.slides.length;
      pc.animateToPage(next, duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc?.dispose();
    super.dispose();
  }

  PageController _controller(double fraction) {
    if (_pc == null || _fraction != fraction) {
      _pc?.dispose();
      _fraction = fraction;
      _pc = PageController(
        viewportFraction: fraction,
        initialPage: o.itemIndex.clamp(0, math.max(0, widget.slides.length - 1)),
      );
    }
    return _pc!;
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final slides = widget.slides;
    final design = RadDesign.maybeOf(context) != null;
    if (slides.isEmpty) {
      final icon = Icon(Icons.view_carousel_outlined, color: s.onSurfaceVariant, size: 36);
      final src = o._designLinkName('dataSource', o.dataSource);
      final note = TextStyle(color: s.onSurfaceVariant, fontSize: 12);
      return Container(
        decoration: BoxDecoration(
          color: s.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(o.cornerRadius.toDouble()),
        ),
        alignment: Alignment.center,
        // No designer, ligado a um DataSource sem registos: os campos da imagem e da legenda.
        child: design && src.isNotEmpty
            ? SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    icon,
                    Text('{${o.imageField.isEmpty ? 'ImageField' : o.imageField}}', style: note),
                    if (o.titleField.isNotEmpty) Text('{${o.titleField}}', style: note),
                    Text(src, style: note),
                  ],
                ),
              )
            : icon,
      );
    }
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth.isFinite && box.maxWidth > 0 ? box.maxWidth : o.width;
        final fraction = o.itemExtent <= 0 ? 1.0 : (o.itemExtent / w).clamp(0.2, 1.0);
        final pc = _controller(fraction);
        final r = BorderRadius.circular(o.cornerRadius.toDouble());
        Widget slide(int i) {
          final it = slides[i];
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: fraction < 1 ? 4 : 0),
            child: ClipRRect(
              borderRadius: r,
              child: Material(
                color: s.surfaceContainerHigh,
                child: InkWell(
                  onTap: o.onItemClick == null
                      ? null
                      : () {
                          o.itemIndex = i;
                          o.onItemClick!(o);
                        },
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // No designer, uma imagem da internet não se pede: o espaço reservado.
                      if (it.imageUrl.isNotEmpty && design && it.imageUrl.startsWith('http'))
                        RadDesign.maybeOf(context)!.webImagePlaceholder(it.imageUrl)
                      else if (it.imageUrl.isNotEmpty)
                        RadNetworkImage(url: it.imageUrl, fit: o._boxFit, semanticLabel: it.caption),
                      // No designer, um item sem legenda mostra o seu texto (o endereço da imagem).
                      // (O espaço reservado de uma imagem da internet já mostra o endereço.)
                      if (design && it.caption.isEmpty && it.imageUrl.isNotEmpty && !it.imageUrl.startsWith('http'))
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              it.imageUrl,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: s.onSurfaceVariant, fontSize: 12),
                            ),
                          ),
                        ),
                      if (it.caption.isNotEmpty)
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x00000000), Color(0xAA000000)],
                              ),
                            ),
                            child: Text(
                              it.caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: o.textStyle.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final view = PageView.builder(
          controller: pc,
          padEnds: false,
          itemCount: slides.length,
          onPageChanged: (i) {
            setState(() => o.itemIndex = i);
            o.onChange?.call(o);
          },
          itemBuilder: (_, i) => slide(i),
        );
        if (!o.showIndicator || slides.length < 2) return view;
        return Column(
          children: [
            Expanded(child: view),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == o.itemIndex ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == o.itemIndex ? s.primary : s.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Tipo de gráfico do [TChart].
enum TChartKind { ckBar, ckHorizontalBar, ckLine, ckArea, ckPie, ckDonut }

/// Como se leem os rótulos do eixo X do [TChart]: categorias pela ordem, números ou datas (o espaço
/// fica proporcional ao valor).
enum TChartAxisKind { akCategory, akNumber, akDate }

/// Onde fica a legenda do [TChart]: lpAuto é à direita na circular e em baixo quando há várias séries.
enum TLegendPosition { lpAuto, lpTop, lpBottom, lpRight }

/// Uma linha de `Series` já lida: `Título;field=campo;kind=ckLine;dash;color=clGray`.
class RadChartSeriesSpec {
  const RadChartSeriesSpec({
    required this.line,
    required this.title,
    this.field = '',
    this.kind,
    this.dash = false,
    this.color,
  });

  /// O número da linha em `Series` (a partir de 1), para os avisos.
  final int line;
  final String title;

  /// O campo do TDataSource desta série (vazio = o ValueField).
  final String field;

  /// ckBar, ckLine ou ckArea; null = o `Kind` do gráfico.
  final TChartKind? kind;
  final bool dash;

  /// null = tons à volta do SeriesColor.
  final Color? color;
}

/// Uma linha de `ReferenceLines` já lida: `h=valor;Rótulo;color=clRed;dash` ou `v=now;Hoje`.
class RadChartRefSpec {
  const RadChartRefSpec({
    required this.line,
    required this.horizontal,
    required this.at,
    this.label = '',
    this.color,
    this.dash = false,
  });

  final int line;

  /// true = `h=` (no valor do Y); false = `v=` (no valor do X).
  final bool horizontal;

  /// O valor tal como foi escrito (número, data ISO, `now` ou o rótulo de uma categoria).
  final String at;
  final String label;
  final Color? color;
  final bool dash;
}

/// O que se leu de uma lista de linhas e os avisos das que não se entendem (essas ficam de fora).
typedef RadChartParsed<T> = ({List<T> items, List<String> problems});

/// Uma série já com os valores: um por ponto, na ordem dos rótulos (null = em falta).
class RadChartSeries {
  const RadChartSeries({required this.title, required this.points, this.kind, this.dash = false, this.color});
  final String title;
  final List<(String, double?)> points;
  final TChartKind? kind;
  final bool dash;
  final Color? color;
}

Color? _chartColor(String s) {
  if (radNamedColors.containsKey(s)) return s == 'clDefault' ? null : radNamedColors[s];
  final m = RegExp(r'^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').firstMatch(s);
  if (m == null) return null;
  final v = int.parse(m.group(1)!, radix: 16);
  return Color(m.group(1)!.length == 6 ? 0xFF000000 | v : v);
}

bool _chartColorOk(String s) => s.isEmpty || radNamedColors.containsKey(s) || _chartColor(s) != null;

/// Um número finito e de tamanho razoável (até 1e15), ou null: o texto dos .rform e dos dados é
/// não confiável e NaN, Infinity ou 1e999 estragariam as contas do desenho.
double? _chartNum(Object? v) {
  final d = switch (v) {
    final num n => n.toDouble(),
    final String s => double.tryParse(s.trim().replaceAll(',', '.')),
    _ => null,
  };
  return d != null && d.isFinite && d.abs() <= 1e15 ? d : null;
}

final RegExp _chartNumberFormat = RegExp(r'^(.*?)([0#]+(?:\.[0#]+)?)(.*)$');
final RegExp _chartDateTokens = RegExp(r"'([^']*)'|yyyy|yy|MMM|MM|M|dd|d");

/// Lê as linhas de `Series` (`Título;field=campo;kind=ckLine;dash;color=clGray`). Uma linha que não
/// se entende fica de fora e vai para os problemas.
RadChartParsed<RadChartSeriesSpec> radParseChartSeries(Iterable<String> lines) {
  final items = <RadChartSeriesSpec>[];
  final problems = <String>[];
  var n = 0;
  for (final raw in lines) {
    n++;
    final text = raw.trim();
    if (text.isEmpty) continue;
    final parts = [for (final p in text.split(';')) p.trim()];
    var field = '';
    TChartKind? kind;
    var dash = false;
    Color? color;
    String? bad;
    for (final o in parts.skip(1)) {
      if (o.isEmpty) continue;
      if (o == 'dash') {
        dash = true;
        continue;
      }
      final eq = o.indexOf('=');
      final key = eq < 0 ? o : o.substring(0, eq).trim();
      final val = eq < 0 ? '' : o.substring(eq + 1).trim();
      switch (key) {
        case 'field':
          field = val;
        case 'kind':
          kind = switch (val) {
            'ckBar' => TChartKind.ckBar,
            'ckLine' => TChartKind.ckLine,
            'ckArea' => TChartKind.ckArea,
            _ => null,
          };
          if (kind == null && val.isNotEmpty) bad = 'o tipo «$val» não serve (ckBar, ckLine ou ckArea)';
        case 'color':
          if (_chartColorOk(val)) {
            color = _chartColor(val);
          } else {
            bad = 'a cor «$val» não se conhece';
          }
        default:
          bad = 'a opção «$o» não se conhece';
      }
    }
    if (bad != null) {
      problems.add('Series, linha $n: $bad (a linha fica de fora)');
      continue;
    }
    if (items.length >= _chartMaxSeries) {
      problems.add('Series, linha $n: só se desenham as primeiras $_chartMaxSeries séries (a linha fica de fora)');
      break;
    }
    items.add(RadChartSeriesSpec(line: n, title: _chartCut(parts.first), field: field, kind: kind, dash: dash, color: color));
  }
  return (items: items, problems: problems);
}

/// Lê as linhas de `ReferenceLines` (`h=valor;Rótulo;color=clRed;dash`, `v=now;Hoje`).
RadChartParsed<RadChartRefSpec> radParseChartRefs(Iterable<String> lines) {
  final items = <RadChartRefSpec>[];
  final problems = <String>[];
  var n = 0;
  for (final raw in lines) {
    n++;
    final text = raw.trim();
    if (text.isEmpty) continue;
    final parts = [for (final p in text.split(';')) p.trim()];
    final head = parts.first;
    final eq = head.indexOf('=');
    final axis = eq < 0 ? '' : head.substring(0, eq).trim();
    final at = eq < 0 ? '' : head.substring(eq + 1).trim();
    String? bad;
    if (axis != 'h' && axis != 'v') {
      bad = 'tem de começar por h= ou v=';
    } else if (at.isEmpty) {
      bad = 'falta o valor depois de $axis=';
    } else if (axis == 'h' && _chartNum(at) == null) {
      bad = 'o valor «$at» de h= não é um número';
    }
    var label = '';
    var dash = false;
    Color? color;
    var haveLabel = false;
    for (final o in parts.skip(1)) {
      if (bad != null) break;
      if (o == 'dash') {
        dash = true;
      } else if (o.startsWith('color=')) {
        final v = o.substring(6).trim();
        if (_chartColorOk(v)) {
          color = _chartColor(v);
        } else {
          bad = 'a cor «$v» não se conhece';
        }
      } else if (RegExp(r'^[A-Za-z]+=').hasMatch(o)) {
        bad = 'a opção «$o» não se conhece';
      } else if (!haveLabel && o.isNotEmpty) {
        label = o;
        haveLabel = true;
      }
    }
    if (bad != null) {
      problems.add('ReferenceLines, linha $n: $bad (a linha fica de fora)');
      continue;
    }
    if (items.length >= _chartMaxSeries) break;
    items.add(RadChartRefSpec(line: n, horizontal: axis == 'h', at: at, label: _chartCut(label), color: color, dash: dash));
  }
  return (items: items, problems: problems);
}

/// As cores do `PointColors`, por rótulo ou pela ordem da linha.
class RadPointColors {
  const RadPointColors(this._byLabel, this._byIndex);
  final Map<String, Color> _byLabel;
  final Map<int, Color> _byIndex;

  /// A cor do ponto [index] com o rótulo [label] (o rótulo conta primeiro); null = a cor de sempre.
  Color? of(int index, String label) => _byLabel[label] ?? _byIndex[index];
}

/// Lê as linhas de `PointColors`: `cor` (a n.ª linha é o n.º ponto; vazia salta) ou `rótulo=cor`.
({RadPointColors items, List<String> problems}) radParseChartPointColors(Iterable<String> lines) {
  final byLabel = <String, Color>{};
  final byIndex = <int, Color>{};
  final problems = <String>[];
  var n = 0;
  for (final raw in lines.take(_chartMaxPoints)) {
    n++;
    final text = raw.trim();
    if (text.isEmpty) continue;
    final eq = text.lastIndexOf('=');
    final value = text.substring(eq + 1).trim();
    if (!_chartColorOk(value)) {
      problems.add('PointColors, linha $n: a cor «${_chartCut(value)}» não se conhece (a linha fica de fora)');
      continue;
    }
    final color = _chartColor(value);
    if (color == null) continue;
    if (eq < 0) {
      byIndex[n - 1] = color;
    } else {
      byLabel[text.substring(0, eq).trim()] = color;
    }
  }
  return (items: RadPointColors(byLabel, byIndex), problems: problems);
}

/// Formata [v] com um formato como `0`, `0.0` ou `0.0k` (milhares) e `0.0M` (milhões); um texto antes
/// ou depois fica como está (`R$ 0`, `0 %`).
String radChartFormatNumber(double v, String fmt) {
  final m = _chartNumberFormat.firstMatch(fmt.trim().substring(0, math.min(fmt.trim().length, 64)));
  if (m == null) return _ChartPainter.fmt(v);
  final dec = math.min(20, m.group(2)!.contains('.') ? m.group(2)!.split('.').last.length : 0);
  final suffix = m.group(3)!;
  final x = suffix.startsWith('k') ? v / 1000 : (suffix.startsWith('M') ? v / 1e6 : v);
  var s = x.toStringAsFixed(dec);
  if (s.startsWith('-') && double.parse(s) == 0) s = s.substring(1);
  return '${m.group(1)}$s$suffix';
}

const _chartMonths = ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'];

/// Formata [d] com `dd`, `d`, `MM`, `M`, `MMM` (jan, fev… em português) e `yyyy` ou `yy`. O texto entre
/// plicas fica como está (`dd 'de' MMM`).
String radChartFormatDate(DateTime d, String fmt) => fmt.substring(0, math.min(fmt.length, 64)).replaceAllMapped(
  _chartDateTokens,
  (m) => switch (m[0]) {
    final String q when q.startsWith("'") => m[1]!,
    'yyyy' => '${d.year}'.padLeft(4, '0'),
    'yy' => '${d.year % 100}'.padLeft(2, '0'),
    'MMM' => _chartMonths[d.month - 1],
    'MM' => '${d.month}'.padLeft(2, '0'),
    'M' => '${d.month}',
    'dd' => '${d.day}'.padLeft(2, '0'),
    _ => '${d.day}',
  },
);

/// Gráfico simples (barras, linhas, área, circular), desenhado pelo DartRAD sem pacotes.
/// Os valores vêm dos Values (`rótulo=valor`, um por linha) ou de um TDataSource
/// (LabelField e ValueField).
class TChart extends TControl {
  TChart() {
    _link = TDataLink(_changed);
  }

  late final TDataLink _link;

  @override
  String get className => 'TChart';

  TChartKind get kind => _get('kind', TChartKind.ckBar);
  set kind(TChartKind v) => _set('kind', v);

  /// Um valor por linha: `Janeiro=12`.
  TStrings get values => _strings('values');

  String get title => _tr(_get('title', ''), 'title');
  set title(String v) => _set('title', v);

  TDataSource? get dataSource => _link.dataSource;
  set dataSource(TDataSource? v) => _link.dataSource = v;

  String get labelField => _get('labelField', '');
  set labelField(String v) => _set('labelField', v);
  String get valueField => _get('valueField', '');
  set valueField(String v) => _set('valueField', v);

  /// Escreve o valor por cima de cada barra ou ponto (na circular, a percentagem).
  bool get showValues => _get('showValues', true);
  set showValues(bool v) => _set('showValues', v);

  /// Limiar em percentagem para escrever o valor nas fatias de tarte e donut.
  static const _defaultLabelPercent = .3 * 100 / (2 * math.pi);
  double get minValueLabelPercent {
    final value = _num('minValueLabelPercent', _defaultLabelPercent);
    return value.isFinite ? value.clamp(0, 100).toDouble() : _defaultLabelPercent;
  }
  set minValueLabelPercent(double v) => _set('minValueLabelPercent', v);

  /// Mostra a legenda (rótulo e cor) na circular.
  bool get showLegend => _get('showLegend', true);
  set showLegend(bool v) => _set('showLegend', v);

  /// Cor das barras e da linha (clDefault = a cor principal do tema). A circular usa
  /// tons à volta desta cor.
  Color? get seriesColor => radResolveColor(_get<Color?>('seriesColor', null));
  set seriesColor(Color? v) => _set('seriesColor', v);

  /// Uma série por linha: `Título;field=campo;kind=ckLine;dash;color=clGray`. Vazia = a série única de
  /// sempre (Values ou ValueField, SeriesColor). Com várias, os Values levam `rótulo=v1;v2` (a 1.ª série
  /// lê o v1, a 2.ª o v2…) e o TDataSource o `field=` de cada uma.
  TStrings get series => _strings('series');

  /// Como se leem os rótulos do eixo X: categorias (pela ordem), números ou datas.
  TChartAxisKind get xAxisKind => _get('xAxisKind', TChartAxisKind.akCategory);
  set xAxisKind(TChartAxisKind v) => _set('xAxisKind', v);

  /// O formato dos rótulos do X: `dd/MM`, `MMM yyyy` nas datas; `0`, `0.0` nos números. Vazio = automático.
  String get xAxisFormat => _get('xAxisFormat', '');
  set xAxisFormat(String v) => _set('xAxisFormat', v);

  /// O intervalo do eixo Y (um número, ou vazio = automático).
  String get yAxisMin => _get('yAxisMin', '');
  set yAxisMin(String v) => _set('yAxisMin', v);
  String get yAxisMax => _get('yAxisMax', '');
  set yAxisMax(String v) => _set('yAxisMax', v);

  /// O formato dos valores no Y e por cima dos pontos: `0`, `0.0`, `0k` (milhares), `R$ 0`.
  String get yAxisFormat => _get('yAxisFormat', '');
  set yAxisFormat(String v) => _set('yAxisFormat', v);

  /// Espaço reservado à esquerda da grelha, em píxeis lógicos. Zero mede os rótulos.
  double get yAxisWidth {
    final width = _num('yAxisWidth', 0);
    return width.isFinite && width > 0 ? width : 0;
  }
  set yAxisWidth(double v) => _set('yAxisWidth', v);

  /// Uma linha de referência por linha: `h=valor;Rótulo;color=clRed;dash` ou `v=now;Hoje`.
  TStrings get referenceLines => _strings('referenceLines');

  /// Onde fica a legenda (lpAuto: à direita na circular, em baixo com várias séries).
  TLegendPosition get legendPosition => _get('legendPosition', TLegendPosition.lpAuto);
  set legendPosition(TLegendPosition v) => _set('legendPosition', v);

  /// Uma cor por barra ou fatia: `cor` (pela ordem) ou `rótulo=cor`. Só com uma série.
  TStrings get pointColors => _strings('pointColors');

  /// Um campo vazio nos Values representa uma lacuna. Zero continua a ser um ponto válido.
  bool get emptyAsGap => _get('emptyAsGap', false);
  set emptyAsGap(bool v) => _set('emptyAsGap', v);

  /// Texto da dica ao tocar num ponto. Vazio conserva a dica predefinida.
  String get tooltipFormat => _get('tooltipFormat', '');
  set tooltipFormat(String v) => _set('tooltipFormat', v);

  /// Moeda da dica, no formato locale|símbolo. Vazio conserva o formato do eixo.
  String get tooltipValueFormat => _get('tooltipValueFormat', '');
  set tooltipValueFormat(String v) => _set('tooltipValueFormat', v);

  static final _tooltipCurrency = RegExp(r'^(pt_PT|pt_BR|en)\|(\p{Sc}|[A-Z]{1,2}\$|[A-Z]{3})$', unicode: true);
  static final _tooltipToken = RegExp(r'\\n|\{[\p{L}_][\p{L}\p{M}\p{N}_]*\}', unicode: true);
  static const _tooltipMarkers = {'{serie}', '{x}', '{valor}', '{total}'};

  static Set<String> unknownTooltipMarkers(String format) => {
        for (final match in _tooltipToken.allMatches(format))
          if (match[0] != r'\n' && !_tooltipMarkers.contains(match[0])) match[0]!,
      };

  List<String> get _tooltipProblems => [
        for (final marker in unknownTooltipMarkers(tooltipFormat)) 'TooltipFormat: marcador desconhecido $marker',
      ];

  bool get _gapsInValues => emptyAsGap && _link.dataSet == null;

  /// Empilha as séries ckBar por sinal. As linhas e áreas conservam os seus valores.
  bool get stacked => _get('stacked', false);
  set stacked(bool v) => _set('stacked', v);

  /// Ao tocar, mostra o valor ou a composição da barra empilhada.
  bool get showTooltips => _get('showTooltips', false);
  set showTooltips(bool v) => _set('showTooltips', v);

  /// Acontece ao tocar numa barra, num ponto ou numa fatia: [pointSeries] e [pointIndex] dizem qual.
  TNotifyEvent? onPointClick;

  int _pointSeries = -1;
  int _pointIndex = -1;

  /// A série do último ponto tocado (a partir de 0; -1 = nenhum).
  int get pointSeries => _pointSeries;

  /// O último ponto tocado, pela ordem dos dados (a partir de 0; -1 = nenhum).
  int get pointIndex => _pointIndex;

  /// Um toque no gráfico: o ponto (se acertou num) e depois o OnClick.
  void _chartTap(_ChartHit? hit) {
    if (hit != null) {
      _pointSeries = hit.series;
      _pointIndex = hit.index;
      onPointClick?.call(this);
    }
    click();
  }

  /// Se alguma das propriedades novas está preenchida. Sem elas o gráfico desenha como sempre.
  bool get _extended =>
      (stacked && kind == TChartKind.ckBar) ||
      series.items.any((l) => l.trim().isNotEmpty) ||
      referenceLines.items.any((l) => l.trim().isNotEmpty) ||
      xAxisKind != TChartAxisKind.akCategory ||
      xAxisFormat.isNotEmpty ||
      yAxisMin.isNotEmpty ||
      yAxisMax.isNotEmpty ||
      yAxisFormat.isNotEmpty ||
      (yAxisWidth > 0 && (kind == TChartKind.ckBar || kind == TChartKind.ckLine || kind == TChartKind.ckArea)) ||
      legendPosition != TLegendPosition.lpAuto;

  /// As séries com os valores já lidos (só de leitura). Sem `Series`, uma só, com os [points].
  List<RadChartSeries> get seriesData => _seriesFrom(radParseChartSeries(series.items).items);

  List<RadChartSeries> _seriesFrom(List<RadChartSeriesSpec> specs) {
    RadChartSeries one(RadChartSeriesSpec? s, List<(String, double?)> pts) =>
        RadChartSeries(title: s?.title ?? '', points: pts, kind: s?.kind, dash: s?.dash ?? false, color: s?.color);
    if (specs.isEmpty) return [one(null, _singlePoints.toList())];
    final ds = _link.dataSet;
    if (ds != null) {
      return [
        for (final s in specs)
          one(s, [
            for (final r in ds.rows.take(_chartMaxPoints))
              (
                labelField.isEmpty ? '' : _chartCut('${r[labelField] ?? ''}'),
                (s.field.isNotEmpty || valueField.isNotEmpty) ? _chartNum(r[s.field.isNotEmpty ? s.field : valueField]) : null,
              ),
          ]),
      ];
    }
    final lines = [for (final l in values.items) if (l.trim().isNotEmpty) l].take(_chartMaxPoints).toList();
    return [
      for (var i = 0; i < specs.length; i++)
        one(specs[i], [
          for (final l in lines)
            (
              l.contains('=') ? _chartCut(l.substring(0, l.indexOf('=')).trim()) : '',
              () {
                final nums = (l.contains('=') ? l.substring(l.indexOf('=') + 1) : l).split(';');
                return i < nums.length ? _chartNum(nums[i]) : null;
              }(),
            ),
        ]),
    ];
  }

  /// Os avisos do designer: as linhas de Series e ReferenceLines que não se entendem e os campos de
  /// `field=` que não existem nos dados (só se sabe quando há registos). Aviso, não erro.
  List<String> get designProblems => [..._model().problems, ..._tooltipProblems];

  _ChartModel _model({bool sample = false}) {
    final parsedSeries = radParseChartSeries(series.items);
    final parsedRefs = radParseChartRefs(referenceLines.items);
    final problems = [...parsedSeries.problems, ...parsedRefs.problems, ...radParseChartPointColors(pointColors.items).problems];
    final ds = _link.dataSet;
    if (ds != null && ds.rows.isNotEmpty) {
      final names = ds.fieldNames;
      for (final s in parsedSeries.items) {
        if (s.field.isNotEmpty && !names.contains(s.field)) {
          problems.add('Series, linha ${s.line}: o campo «${s.field}» não existe nos dados (campos: ${names.join(', ')})');
        }
      }
    }
    if (ds != null && valueField.isEmpty) {
      for (final s in parsedSeries.items.where((s) => s.field.isEmpty)) {
        problems.add('Series, linha ${s.line}: falta o field= (e o ValueField está vazio), a série não tem valores');
      }
    }
    final kind = xAxisKind;
    var data = _seriesFrom(parsedSeries.items);
    if (sample && ds != null && ds.rows.isEmpty) data = _sampleSeries(data, kind);
    final keep = <int>[];
    final xs = <double>[];
    final first = data.first.points;
    for (var i = 0; i < first.length; i++) {
      final x = switch (kind) {
        TChartAxisKind.akCategory => i.toDouble(),
        TChartAxisKind.akNumber => _chartNum(first[i].$1),
        TChartAxisKind.akDate => _chartDate(first[i].$1),
      };
      if (x == null) continue;
      keep.add(i);
      xs.add(x);
    }
    if (keep.length < first.length) {
      problems.add(
        '${first.length - keep.length} pontos ignorados: o rótulo não é '
        '${kind == TChartAxisKind.akDate ? 'uma data (2026-12-09)' : 'um número'}'
        '${labelField.isEmpty && ds != null ? ' (o LabelField está vazio)' : ''}',
      );
    }
    final labels = [for (final i in keep) first[i].$1];
    final out = [
      for (final s in data)
        RadChartSeries(
          title: s.title,
          kind: s.kind,
          dash: s.dash,
          color: s.color,
          points: [for (final i in keep) s.points[i]],
        ),
    ];
    final refs = <_RefLine>[];
    for (final r in parsedRefs.items) {
      double? at;
      if (r.horizontal) {
        at = _chartNum(r.at);
      } else {
        at = switch (kind) {
          TChartAxisKind.akCategory => labels.contains(r.at) ? labels.indexOf(r.at).toDouble() : null,
          TChartAxisKind.akNumber => _chartNum(r.at),
          TChartAxisKind.akDate => r.at == 'now' ? _chartDate(DateTime.now().toIso8601String().substring(0, 10)) : _chartDate(r.at),
        };
        if (at == null) problems.add('ReferenceLines, linha ${r.line}: «${r.at}» não existe no eixo X (a linha fica de fora)');
      }
      if (at != null) refs.add(_RefLine(r.horizontal, at, r.label, r.color, r.dash));
    }
    return _ChartModel(out, labels, xs, refs, problems, keep);
  }

  /// Três pontos de exemplo por série, para o designer mostrar a forma (os dados só chegam a correr).
  List<RadChartSeries> _sampleSeries(List<RadChartSeries> data, TChartAxisKind kind) {
    final today = DateTime.now();
    final labels = switch (kind) {
      TChartAxisKind.akCategory => ['A', 'B', 'C'],
      TChartAxisKind.akNumber => ['1', '2', '3'],
      TChartAxisKind.akDate => [
        for (final d in [-14, -7, 0]) today.add(Duration(days: d)).toIso8601String().substring(0, 10),
      ],
    };
    const base = [40.0, 70.0, 55.0];
    return [
      for (var i = 0; i < data.length; i++)
        RadChartSeries(
          title: data[i].title,
          kind: data[i].kind,
          dash: data[i].dash,
          color: data[i].color,
          points: [for (var j = 0; j < 3; j++) (labels[j], base[j] * (1 - .25 * (i % 3)))],
        ),
    ];
  }

  /// Os pontos com valor. seriesData conserva também a posição das lacunas.
  List<(String, double)> get points => [
    for (final (label, value) in _singlePoints)
      if (value != null) (label, value),
  ];

  Iterable<(String, double?)> get _singlePoints sync* {
    final ds = _link.dataSet;
    if (ds != null && valueField.isNotEmpty) {
      for (final r in ds.rows) {
        final value = switch (r[valueField]) {
          final num n => n.toDouble(),
          final Object? o => double.tryParse('${o ?? ''}'.replaceAll(',', '.')) ?? 0.0,
        };
        yield (labelField.isEmpty ? '' : '${r[labelField] ?? ''}', value);
      }
      return;
    }
    final gaps = _gapsInValues;
    for (final line in values.items) {
      if (line.trim().isEmpty) continue;
      final eq = line.indexOf('=');
      final label = eq < 0 ? '' : line.substring(0, eq).trim();
      final field = line.substring(eq + 1).trim();
      final value = gaps && field.isEmpty ? null : double.tryParse(field.replaceAll(',', '.')) ?? 0.0;
      yield (label, value);
    }
  }

  @override
  Widget createWidget(BuildContext context) {
    final t = Theme.of(context);
    final base = seriesColor ?? t.colorScheme.primary;
    final extended = _extended;
    final pieOrBars = kind == TChartKind.ckPie || kind == TChartKind.ckDonut || kind == TChartKind.ckHorizontalBar;
    final List<(String, double?)> pts;
    var firstTitle = '';
    if (!extended) {
      pts = _singlePoints.toList();
    } else if (pieOrBars) {
      final first = seriesData.first;
      if (tooltipFormat.isNotEmpty) firstTitle = first.title;
      pts = _gapsInValues ? first.points : [for (final p in first.points) (p.$1, p.$2 ?? 0.0)];
    } else {
      pts = const [];
    }
    final pie = kind == TChartKind.ckPie || kind == TChartKind.ckDonut;
    final palette = radChartPalette(base, pts.length);
    final small = textStyle.copyWith(fontSize: (textStyle.fontSize ?? 14) * .85, color: t.colorScheme.onSurfaceVariant);
    // Com as propriedades novas, as barras, linhas e áreas passam pelo pintor de várias séries; sem elas
    // (e a circular e as barras deitadas, sempre) desenha o pintor de sempre.
    final multi = extended && !pie && kind != TChartKind.ckHorizontalBar;
    final design = RadDesign.maybeOf(context) != null;
    final model = multi || (extended && design) ? _model(sample: design) : null;
    final warnings = design ? [...?model?.problems, ..._tooltipProblems] : const <String>[];
    final byPoint = radParseChartPointColors(pointColors.items).items;
    final pointShades = [for (var i = 0; i < pts.length; i++) byPoint.of(i, pts[i].$1)];
    if (pie) {
      for (var i = 0; i < pts.length; i++) {
        palette[i] = pointShades[i] ?? palette[i];
      }
    }
    Widget chart = multi
        ? _multiChart(t, base, small, model!, design)
        : _touchable(
            t,
            small,
            design,
            (i) => i < pts.length && pts[i].$2 != null ? _tip(firstTitle, pts[i].$1, pts[i].$2!) : null,
            (hits) => CustomPaint(
              painter: _ChartPainter(
                kind: kind,
                points: pts,
                color: base,
                palette: palette,
                pointColors: pointShades,
                hits: hits,
                showValues: showValues,
                minValueLabelPercent: minValueLabelPercent,
                labelStyle: small,
                valueStyle: small.copyWith(color: t.colorScheme.onSurface, fontWeight: FontWeight.w600),
                grid: t.colorScheme.outlineVariant,
              ),
              child: const SizedBox.expand(),
            ),
          );
    final legendRows = [
      if (pie && showLegend)
        for (var i = 0; i < pts.length; i++)
          if (pts[i].$2 != null) i,
    ];
    if (legendRows.isNotEmpty) {
      chart = Row(
        children: [
          Expanded(child: chart),
          const SizedBox(width: 8),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final i in legendRows)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(color: palette[i], shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(pts[i].$1, style: small, overflow: TextOverflow.ellipsis),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Container(
      color: color,
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(title, style: textStyle.copyWith(fontWeight: FontWeight.w600)),
            ),
          Expanded(child: chart),
          for (final w in warnings.take(2))
            Text(w, maxLines: 1, overflow: TextOverflow.ellipsis, style: small.copyWith(color: t.colorScheme.error)),
        ],
      ),
    );
  }

  String _tipValue(double value) {
    final spec = tooltipValueFormat;
    final match = spec.isEmpty ? null : _tooltipCurrency.firstMatch(spec);
    if (match == null) {
      return yAxisFormat.isEmpty ? _ChartPainter.fmt(value) : radChartFormatNumber(value, yAxisFormat);
    }
    final locale = match[1]!;
    final symbol = match[2]!;
    final sign = value.isNegative ? '-' : '';
    final prefix = switch (locale) {
      'pt_PT' => sign,
      'pt_BR' => '$sign$symbol\u00a0',
      _ => '$sign$symbol',
    };
    if (value.isNaN) return 'NaN';
    if (value.isInfinite) return '$prefix∞';

    final magnitude = value.abs();
    final whole = magnitude.truncateToDouble();
    final cents = ((magnitude - whole) * 100).round();
    final digits = (BigInt.from(whole) + BigInt.from(cents ~/ 100)).toString();
    final group = switch (locale) { 'pt_PT' => '\u00a0', 'pt_BR' => '.', _ => ',' };
    final result = StringBuffer(prefix);
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) result.write(group);
      result.write(digits[i]);
    }
    result.write(locale == 'en' ? '.' : ',');
    result.write((cents % 100).toString().padLeft(2, '0'));
    if (locale == 'pt_PT') result.write('\u00a0$symbol');
    return result.toString();
  }

  /// O texto da dica de um ponto.
  String _tip(String series, String label, double value, {double? total}) {
    var x = label;
    if (xAxisKind == TChartAxisKind.akDate) {
      final d = DateTime.tryParse(label.trim());
      if (d != null) x = radChartFormatDate(d, xAxisFormat.isEmpty ? 'dd/MM/yyyy' : xAxisFormat);
    }
    final y = _tipValue(value);
    if (tooltipFormat.isNotEmpty) {
      return tooltipFormat.replaceAllMapped(_tooltipToken, (match) => switch (match[0]) {
        r'\n' => '\n',
        '{serie}' => series,
        '{x}' => x,
        '{valor}' => y,
        '{total}' => total == null ? '' : _tipValue(total),
        _ => match[0]!,
      });
    }
    final head = [if (series.isNotEmpty) series, if (x.isNotEmpty) x].join(' · ');
    return head.isEmpty ? y : '$head: $y';
  }

  /// O desenho com os toques (no designer não: lá o toque seleciona o componente). [tipOf] recebe o ponto
  /// (e a série, com várias).
  Widget _touchable(
    ThemeData t,
    TextStyle small,
    bool design,
    String? Function(int index) tipOf,
    Widget Function(List<_ChartHit> hits) paint, {
    String? Function(int series, int index)? tipOfSeries,
    bool multilineTip = false,
  }) {
    if (design) return paint([]);
    return _ChartTouch(
      paint: paint,
      tip: showTooltips ? (s, i) => tipOfSeries == null ? tipOf(i) : tipOfSeries(s, i) : null,
      multilineTip: multilineTip || tooltipFormat.isNotEmpty,
      tipStyle: small.copyWith(color: t.colorScheme.onInverseSurface),
      tipColor: t.colorScheme.inverseSurface,
      onTap: _chartTap,
    );
  }

  /// O gráfico de várias séries: o pintor e a legenda.
  Widget _multiChart(ThemeData t, Color base, TextStyle small, _ChartModel model, bool design) {
    final n = model.series.length;
    final shades = n > 1 ? radChartPalette(base, n) : [base];
    final colors = [for (var i = 0; i < n; i++) radResolveColor(model.series[i].color) ?? shades[i]];
    // As cores por ponto só com uma série: com várias, a cor diz a série.
    final byPoint = n == 1 ? radParseChartPointColors(pointColors.items).items : null;
    final plots = <_ChartPlot>[];
    final positive = stacked ? List.filled(model.labels.length, 0.0) : const <double>[];
    final negative = stacked ? List.filled(model.labels.length, 0.0) : const <double>[];
    for (var s = 0; s < n; s++) {
      final series = model.series[s];
      final seriesKind = series.kind ?? kind;
      final isStack = stacked && seriesKind == TChartKind.ckBar;
      final values = [for (final p in series.points) isStack ? _chartNum(p.$2) : p.$2];
      final starts = isStack ? List.filled(values.length, 0.0) : null;
      if (starts != null) {
        for (var i = 0; i < values.length; i++) {
          final v = values[i];
          if (v == null) continue;
          final totals = v < 0 ? negative : positive;
          starts[i] = totals[i];
          totals[i] += v;
        }
      }
      plots.add(_ChartPlot(
        values: values,
        starts: starts,
        kind: seriesKind,
        color: colors[s],
        dash: series.dash,
        pointColors: [
          for (var k = 0; k < model.labels.length; k++) byPoint?.of(model.rows[k], model.labels[k]),
        ],
      ));
    }
    String? tip(int s, int i) {
      final k = model.rows.indexOf(i);
      if (s >= n || k < 0) return null;
      if (plots[s].starts != null) {
        if (_gapsInValues && plots[s].values[k] == null) return null;
        final total = positive[k] + negative[k];
        if (tooltipFormat.isNotEmpty) {
          final value = plots[s].values[k];
          return value == null ? null : _tip(model.series[s].title, model.labels[k], value, total: total);
        }
        return [
          _tip('Total', model.labels[k], total),
          for (var j = 0; j < n; j++)
            if (plots[j].starts != null && plots[j].values[k] != null)
              '${model.series[j].title.isEmpty ? j + 1 : model.series[j].title}: ${_tipValue(plots[j].values[k]!)}',
        ].join('\n');
      }
      final v = model.series[s].points[k].$2;
      return v == null ? null : _tip(model.series[s].title, model.labels[k], v);
    }

    final paint = _touchable(t, small, design, (i) => null, tipOfSeries: tip, multilineTip: stacked, (hits) => CustomPaint(
      painter: _SeriesPainter(
        plots: plots,
        stackTops: positive,
        rows: model.rows,
        hits: hits,
        labels: model.labels,
        xs: model.xs,
        xKind: xAxisKind,
        xFormat: xAxisFormat,
        yMin: _chartNum(yAxisMin),
        yMax: _chartNum(yAxisMax),
        yFormat: yAxisFormat,
        yWidth: yAxisWidth,
        refs: model.refs,
        showValues: showValues,
        labelStyle: small,
        valueStyle: small.copyWith(color: t.colorScheme.onSurface, fontWeight: FontWeight.w600),
        grid: t.colorScheme.outlineVariant,
        refColor: t.colorScheme.onSurfaceVariant,
      ),
      child: const SizedBox.expand(),
    ));
    final lp = legendPosition;
    final named = [for (var i = 0; i < n; i++) if (model.series[i].title.isNotEmpty) i];
    final items = [
      for (final i in named)
        if (!_gapsInValues || plots[i].values.any((v) => v != null))
          (model.series[i].title, colors[i], plots[i].kind),
    ];
    // Com uma só série a legenda automática não diz nada, salvo nas barras empilhadas: aí o nome identifica a série
    // cujos segmentos estão a ser somados (e a dica mostra-o).
    final soUma = named.length < 2 && !plots.any((p) => p.starts != null);
    if (!showLegend || items.isEmpty || (soUma && lp == TLegendPosition.lpAuto)) return paint;
    Widget marker(Color c, TChartKind k) => k == TChartKind.ckBar || k == TChartKind.ckArea
        ? Container(width: 10, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)))
        : Container(width: 14, height: 3, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2)));
    Widget entry((String, Color, TChartKind) e) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        marker(e.$2, e.$3),
        const SizedBox(width: 6),
        Flexible(child: Text(e.$1, style: small, overflow: TextOverflow.ellipsis)),
      ],
    );
    if (lp == TLegendPosition.lpRight) {
      return Row(
        children: [
          Expanded(child: paint),
          const SizedBox(width: 8),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final e in items) Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: entry(e))],
              ),
            ),
          ),
        ],
      );
    }
    final legend = Padding(
      padding: EdgeInsets.only(top: lp == TLegendPosition.lpTop ? 0 : 4, bottom: lp == TLegendPosition.lpTop ? 4 : 0),
      child: Wrap(spacing: 12, runSpacing: 2, children: [for (final e in items) entry(e)]),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: lp == TLegendPosition.lpTop ? [legend, Expanded(child: paint)] : [Expanded(child: paint), legend],
    );
  }
}

/// A data (em dias desde 1970) de um texto ISO (`2026-12-09`, com ou sem hora); null se não for uma data.
double? _chartDate(String s) {
  final d = DateTime.tryParse(s.trim());
  return d == null || d.year < 1900 || d.year > 2200 ? null : d.millisecondsSinceEpoch / 86400000.0;
}

/// Os tetos do que um .rform ou os dados podem pedir ao desenho (texto não confiável).
const _chartMaxSeries = 32;
const _chartMaxPoints = 5000;
const _chartMaxText = 256;

String _chartCut(String s) => s.length <= _chartMaxText ? s : s.substring(0, _chartMaxText);

/// Uma linha de referência já resolvida: [at] é o valor no Y (horizontal) ou no X (vertical).
class _RefLine {
  const _RefLine(this.horizontal, this.at, this.label, this.color, this.dash);
  final bool horizontal;
  final double at;
  final String label;
  final Color? color;
  final bool dash;
}

/// Os dados de um desenho de várias séries: os pontos com o X já válido, alinhados com [labels] e [xs].
class _ChartModel {
  const _ChartModel(this.series, this.labels, this.xs, this.refs, this.problems, this.rows);

  /// O n.º, nos dados, de cada ponto desenhado.
  final List<int> rows;
  final List<RadChartSeries> series;
  final List<String> labels;
  final List<double> xs;
  final List<_RefLine> refs;
  final List<String> problems;
}

/// Uma série pronta a pintar.
class _ChartPlot {
  const _ChartPlot({
    required this.values,
    required this.starts,
    required this.kind,
    required this.color,
    required this.dash,
    required this.pointColors,
  });
  final List<double?> values;

  /// A base de cada segmento. Só existe para séries de barras empilhadas.
  final List<double>? starts;

  /// A cor de cada barra (null = [color]).
  final List<Color?> pointColors;
  final TChartKind kind;
  final Color color;
  final bool dash;
}

/// O pintor de várias séries (barras lado a lado, linhas e áreas, tracejados), com o eixo X de
/// categorias, números ou datas, o intervalo e o formato do Y e as linhas de referência.
class _SeriesPainter extends CustomPainter {
  _SeriesPainter({
    required this.plots,
    required this.stackTops,
    required this.labels,
    required this.xs,
    required this.xKind,
    required this.xFormat,
    required this.yMin,
    required this.yMax,
    required this.yFormat,
    required this.yWidth,
    required this.refs,
    required this.showValues,
    required this.labelStyle,
    required this.valueStyle,
    required this.grid,
    required this.refColor,
    required this.rows,
    required this.hits,
  });

  final List<int> rows;
  final List<_ChartHit> hits;

  final List<_ChartPlot> plots;
  final List<double> stackTops;
  final List<String> labels;
  final List<double> xs;
  final TChartAxisKind xKind;
  final String xFormat;
  final double? yMin;
  final double? yMax;
  final String yFormat;
  final double yWidth;
  final List<_RefLine> refs;
  final bool showValues;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final Color grid;
  final Color refColor;

  static TextPainter _tp(String s, TextStyle st, [double max = double.infinity]) => TextPainter(
    text: TextSpan(text: s, style: st),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: max);

  /// Um passo "redondo" (1, 2, 5 × 10ⁿ) para cerca de [raw].
  static double _niceStep(double raw) {
    if (raw <= 0 || !raw.isFinite) return 1;
    final p = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    final f = raw / p;
    return (f <= 1 ? 1 : (f <= 2 ? 2 : (f <= 5 ? 5 : 10))) * p;
  }

  static String _autoNum(double v, double step) {
    final dec = step >= 1 ? 0 : math.min(3, (-math.log(step) / math.ln10).ceil());
    final s = v.toStringAsFixed(dec);
    return s.startsWith('-') && double.parse(s) == 0 ? s.substring(1) : s;
  }

  static Path _dashed(Path src) {
    final out = Path();
    for (final m in src.computeMetrics()) {
      // No máximo ~2000 traços por troço, mesmo que o valor leve a linha para longe do quadro.
      final period = math.max(10.0, m.length / 2000);
      final on = period * .6;
      for (var d = 0.0; d < m.length; d += period) {
        out.addPath(m.extractPath(d, math.min(d + on, m.length)), Offset.zero);
      }
    }
    return out;
  }

  @override
  void paint(Canvas canvas, Size size) {
    hits.clear();
    double? dmin;
    double? dmax;
    for (final p in plots) {
      for (var i = 0; i < p.values.length; i++) {
        final v = p.values[i];
        if (v == null) continue;
        final end = (p.starts?[i] ?? 0.0) + v;
        dmin = dmin == null ? end : math.min(dmin, end);
        dmax = dmax == null ? end : math.max(dmax, end);
      }
    }
    if (xs.isEmpty || dmin == null || dmax == null || size.width < 8 || size.height < 8) {
      canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..color = grid
          ..style = PaintingStyle.stroke,
      );
      return;
    }
    // O Y: o intervalo dado, ou do zero ao máximo (e do mínimo se for negativo), arredondado aos passos.
    var lo = yMin ?? math.min(0.0, dmin);
    var hi = yMax ?? math.max(0.0, dmax);
    if (hi <= lo) hi = lo + 1;
    final step = _niceStep((hi - lo) / 4);
    if (yMin == null) lo = (lo / step).floor() * step;
    if (yMax == null) hi = (hi / step).ceil() * step;
    if (hi <= lo) hi = lo + step;
    String yText(double v) => yFormat.isEmpty ? _autoNum(v, step) : radChartFormatNumber(v, yFormat);
    final ticks = [for (var k = (lo / step).ceil(); k <= (hi / step + 1e-9).floor(); k++) k * step];
    // Conserva pelo menos um píxel de grelha quando o painel fica mais estreito do que o eixo.
    final fixedWidth = math.min(yWidth, size.width - 5);
    final maxLabelWidth = fixedWidth > 0 ? math.max(0.0, fixedWidth - 6) : double.infinity;
    final tickPainters = [for (final t in ticks) _tp(yText(t), labelStyle, maxLabelWidth)];
    final left = fixedWidth > 0 ? fixedWidth : tickPainters.fold<double>(0, (a, p) => math.max(a, p.width)) + 6;
    final hasLabels = xKind != TChartAxisKind.akCategory || labels.any((l) => l.isNotEmpty);
    final labelH = hasLabels ? _tp('Ag', labelStyle).height + 4 : 0.0;
    final valueH = showValues ? _tp('9', valueStyle).height + 2 : 0.0;
    final vRefH = refs.any((r) => !r.horizontal && r.label.isNotEmpty) ? _tp('Ag', valueStyle).height + 2 : 0.0;
    final top = valueH + vRefH + 2;
    final bottom = size.height - labelH;
    final right = size.width - 4;
    final plotW = math.max(1.0, right - left);
    final h = math.max(1.0, bottom - top);
    double yOf(double v) => bottom - (v - lo) / (hi - lo) * h;
    // O X: categorias em faixas iguais; números e datas com o espaço proporcional ao valor.
    final n = xs.length;
    final vx = [for (final r in refs) if (!r.horizontal) r.at];
    double xmin;
    double xmax;
    double pad;
    if (xKind == TChartAxisKind.akCategory) {
      xmin = -.5;
      xmax = math.max(n, vx.fold<double>(0, (a, v) => math.max(a, v + 1))) - .5;
      pad = 0;
    } else {
      xmin = xs.followedBy(vx).reduce(math.min);
      xmax = xs.followedBy(vx).reduce(math.max);
      if (xmax - xmin < 1e-9) {
        xmin -= 1;
        xmax += 1;
      }
      final padding = math.min(24.0, math.max(10.0, plotW * .04));
      pad = fixedWidth > 0 ? math.min(padding, (plotW - 1) / 2) : padding;
    }
    double xOf(double x) => left + pad + (x - xmin) / (xmax - xmin) * (plotW - 2 * pad);
    var slotPx = plotW / math.max(1, n);
    if (xKind != TChartAxisKind.akCategory && n > 1) {
      final sorted = [...xs]..sort();
      var gap = double.infinity;
      for (var i = 1; i < sorted.length; i++) {
        final d = sorted[i] - sorted[i - 1];
        if (d > 1e-9) gap = math.min(gap, d);
      }
      if (gap.isFinite) slotPx = gap / (xmax - xmin) * (plotW - 2 * pad);
    } else if (xKind == TChartAxisKind.akCategory) {
      slotPx = (plotW - 2 * pad) / (xmax - xmin);
    }
    // A grelha e o eixo Y.
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i < ticks.length; i++) {
      final y = yOf(ticks[i]);
      canvas.drawLine(Offset(left, y), Offset(right, y), gp);
      final tp = tickPainters[i];
      if (maxLabelWidth > 0) tp.paint(canvas, Offset(left - 6 - tp.width, y - tp.height / 2));
    }
    final y0 = yOf(lo > 0 ? lo : (hi < 0 ? hi : 0.0));
    // As séries (cortadas ao quadro do gráfico).
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(left - 1, top - 1, right + 1, bottom + 1));
    final bars = [for (final p in plots) if (p.kind == TChartKind.ckBar) p];
    final nb = bars.isNotEmpty && bars.first.starts != null ? 1 : bars.length;
    final gw = nb <= 1 ? math.min(slotPx * .62, 48.0) : math.min(slotPx * .75, 40.0 * nb);
    final bw = nb == 0 ? 0.0 : gw / nb;
    final zeroHits = <int, _ChartHit>{};
    for (final p in plots) {
      if (p.kind == TChartKind.ckBar) {
        final j = bars.indexOf(p);
        for (var i = 0; i < n; i++) {
          final v = p.values[i];
          if (v == null) continue;
          final start = p.starts?[i];
          if (start != null) {
            final x = xOf(xs[i]);
            final segment = Rect.fromPoints(Offset(x - bw / 2, yOf(start)), Offset(x + bw / 2, yOf(start + v)));
            final visible = segment.intersect(Rect.fromLTRB(left, top, right, bottom));
            final anchor = Offset(x, yOf(stackTops[i]).clamp(top, top + h).toDouble());
            if (v == 0 && start >= lo && start <= hi) {
              zeroHits.putIfAbsent(i, () => _ChartHit.area(plots.indexOf(p), rows[i], _barTouch(segment), anchor));
            } else if (!visible.isEmpty) {
              canvas.drawRect(visible, Paint()..color = p.color);
              hits.add(_ChartHit.area(plots.indexOf(p), rows[i], visible, anchor));
            }
            continue;
          }
          final x0 = xOf(xs[i]) - gw / 2 + j * bw;
          final r = Rect.fromLTRB(x0 + (nb > 1 ? .5 : 0), math.min(yOf(v), y0), x0 + bw - (nb > 1 ? .5 : 0), math.max(yOf(v), y0));
          canvas.drawRRect(
            RRect.fromRectAndCorners(r, topLeft: Radius.circular(math.min(4, bw / 2)), topRight: Radius.circular(math.min(4, bw / 2))),
            Paint()..color = p.pointColors[i] ?? p.color,
          );
          hits.add(_ChartHit.area(plots.indexOf(p), rows[i], _barTouch(r), r.topCenter));
        }
        continue;
      }
      var run = <Offset>[];
      void flush() {
        if (run.isEmpty) return;
        final path = Path()..moveTo(run.first.dx, run.first.dy);
        for (final o in run.skip(1)) {
          path.lineTo(o.dx, o.dy);
        }
        if (p.kind == TChartKind.ckArea && run.length > 1) {
          final area = Path.from(path)
            ..lineTo(run.last.dx, y0)
            ..lineTo(run.first.dx, y0)
            ..close();
          canvas.drawPath(area, Paint()..color = p.color.withValues(alpha: .22));
        }
        canvas.drawPath(
          p.dash ? _dashed(path) : path,
          Paint()
            ..color = p.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5
            ..strokeJoin = StrokeJoin.round,
        );
        if (n <= 40) {
          for (final o in run) {
            canvas.drawCircle(o, 3.5, Paint()..color = p.color);
          }
        }
        run = <Offset>[];
      }

      for (var i = 0; i < n; i++) {
        final v = p.values[i];
        if (v == null) {
          flush();
        } else {
          run.add(Offset(xOf(xs[i]), yOf(v)));
          if (v >= lo && v <= hi) hits.add(_ChartHit.point(plots.indexOf(p), rows[i], run.last));
        }
      }
      flush();
    }
    // Primeiro os segmentos visíveis. Uma barra a zero ainda se pode tocar na linha de base.
    hits.addAll(zeroHits.values);
    canvas.restore();
    // Os valores por cima dos pontos, quando há espaço.
    if (showValues && slotPx / plots.length >= 26) {
      for (final p in plots) {
        final j = p.kind == TChartKind.ckBar ? bars.indexOf(p) : 0;
        for (var i = 0; i < n; i++) {
          final v = p.values[i];
          if (v == null) continue;
          final start = p.starts?[i];
          if (start != null) {
            final lower = math.max(lo, math.min(start, start + v));
            final upper = math.min(hi, math.max(start, start + v));
            final vt = _tp(yFormat.isEmpty ? _ChartPainter.fmt(v) : radChartFormatNumber(v, yFormat), valueStyle);
            if (vt.width + 2 <= bw && vt.height + 2 <= yOf(lower) - yOf(upper)) {
              vt.paint(canvas, Offset(xOf(xs[i]) - vt.width / 2, (yOf(lower) + yOf(upper) - vt.height) / 2));
            }
            continue;
          }
          if (v < lo || v > hi) continue;
          final vt = _tp(yFormat.isEmpty ? _ChartPainter.fmt(v) : radChartFormatNumber(v, yFormat), valueStyle, slotPx * 1.5);
          final cx = p.kind == TChartKind.ckBar && nb > 1 ? xOf(xs[i]) - gw / 2 + j * bw + bw / 2 : xOf(xs[i]);
          vt.paint(canvas, Offset(cx - vt.width / 2, yOf(math.max(v, 0)) - vt.height - 2));
        }
      }
    }
    // Os rótulos do X, sem se sobreporem.
    if (hasLabels) {
      final autoDate = (xmax - xmin) > 400 ? 'MM/yyyy' : 'dd/MM';
      var lastRight = -1e9;
      for (var i = 0; i < n; i++) {
        final text = switch (xKind) {
          TChartAxisKind.akCategory => labels[i],
          TChartAxisKind.akNumber => xFormat.isEmpty ? _ChartPainter.fmt(xs[i]) : radChartFormatNumber(xs[i], xFormat),
          TChartAxisKind.akDate => radChartFormatDate(
            DateTime.fromMillisecondsSinceEpoch((xs[i] * 86400000).round()),
            xFormat.isEmpty ? autoDate : xFormat,
          ),
        };
        if (text.isEmpty) continue;
        final tp = _tp(text, labelStyle, xKind == TChartAxisKind.akCategory ? math.max(8.0, slotPx - 2) : 90);
        final l = (xOf(xs[i]) - tp.width / 2).clamp(0.0, math.max(0.0, size.width - tp.width)).toDouble();
        if (l < lastRight + 4) continue;
        tp.paint(canvas, Offset(l, bottom + 4));
        lastRight = l + tp.width;
      }
    }
    // As linhas de referência, por cima.
    for (final r in refs) {
      final c = radResolveColor(r.color) ?? refColor;
      final lp = Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      final path = Path();
      Offset? labelAt;
      final tp = r.label.isEmpty ? null : _tp(r.label, valueStyle.copyWith(color: c));
      if (r.horizontal) {
        if (r.at < lo || r.at > hi) continue;
        final y = yOf(r.at);
        path
          ..moveTo(left, y)
          ..lineTo(right, y);
        if (tp != null) labelAt = Offset(right - tp.width - 2, y - tp.height - 1);
      } else {
        final x = xOf(r.at);
        if (x < left - 1 || x > right + 1) continue;
        path
          ..moveTo(x, top)
          ..lineTo(x, bottom);
        if (tp != null) {
          final lx = (x - tp.width / 2).clamp(0.0, math.max(0.0, size.width - tp.width)).toDouble();
          labelAt = Offset(lx, math.max(0.0, top - tp.height - 1));
        }
      }
      canvas.drawPath(r.dash ? _dashed(path) : path, lp);
      if (tp != null && labelAt != null) tp.paint(canvas, labelAt);
    }
  }

  @override
  bool shouldRepaint(_SeriesPainter old) => true;
}

/// A área de toque de uma barra: um pouco maior do que ela, e uma barra quase a zero também se toca.
Rect _barTouch(Rect r) => Rect.fromLTRB(r.left - 2, math.min(r.top - 4, r.bottom - 24), r.right + 2, r.bottom + 4);

/// Onde se toca num ponto desenhado. [distance] dá null fora dele; quanto menor, mais perto: um ponto de
/// uma linha ganha à barra por baixo.
class _ChartHit {
  _ChartHit(this.series, this.index, this.anchor, this.distance);
  _ChartHit.point(this.series, this.index, this.anchor)
      : distance = ((at) => (at - anchor).distance <= _reach ? (at - anchor).distance : null);
  _ChartHit.area(this.series, this.index, Rect area, this.anchor)
      : distance = ((at) => area.contains(at) ? _reach + 1 : null);
  factory _ChartHit.slice(int index, Offset center, double inner, double outer, double start, double sweep) {
    final mid = start + sweep / 2;
    final anchor = center + Offset(math.cos(mid), math.sin(mid)) * (inner + outer) / 2;
    return _ChartHit(0, index, anchor, (at) {
      final d = at - center;
      if (d.distance < inner || d.distance > outer) return null;
      return (math.atan2(d.dy, d.dx) - start) % (2 * math.pi) <= sweep ? 0 : null;
    });
  }

  static const _reach = 18.0;

  final int series;
  final int index;

  /// Onde a dica se encosta.
  final Offset anchor;
  final double? Function(Offset at) distance;
}

/// Os toques no gráfico: escolhe o ponto, avisa [onTap] e mostra a dica. Usa um Listener, que não tira o
/// toque ao OnClick do componente.
class _ChartTouch extends StatefulWidget {
  const _ChartTouch({
    required this.paint,
    required this.tip,
    required this.multilineTip,
    required this.tipStyle,
    required this.tipColor,
    required this.onTap,
  });

  final Widget Function(List<_ChartHit> hits) paint;

  /// O texto da dica (null = sem dicas).
  final String? Function(int series, int index)? tip;
  final bool multilineTip;
  final TextStyle tipStyle;
  final Color tipColor;
  final void Function(_ChartHit? hit) onTap;

  @override
  State<_ChartTouch> createState() => _ChartTouchState();
}

class _ChartTouchState extends State<_ChartTouch> {
  final _hits = <_ChartHit>[];
  _ChartHit? _chosen;
  Offset? _down;

  void _tap(Offset at) {
    _ChartHit? best;
    var near = double.infinity;
    for (final h in _hits) {
      final d = h.distance(at);
      if (d != null && d < near) {
        best = h;
        near = d;
      }
    }
    // Tocar outra vez no mesmo ponto esconde a dica (o evento acontece na mesma).
    final same = best != null && best.series == _chosen?.series && best.index == _chosen?.index;
    setState(() => _chosen = same ? null : best);
    widget.onTap(best);
  }

  @override
  Widget build(BuildContext context) {
    final chosen = _chosen;
    final text = chosen == null ? null : widget.tip?.call(chosen.series, chosen.index);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _down = e.localPosition,
      onPointerUp: (e) {
        // Um arrasto (rolar a página) não é um toque.
        final from = _down;
        if (from != null && (e.localPosition - from).distance < kTouchSlop) _tap(e.localPosition);
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.paint(_hits),
          if (text != null)
            IgnorePointer(
              child: CustomSingleChildLayout(
                delegate: _TipLayout(chosen!.anchor),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: widget.tipColor, borderRadius: BorderRadius.circular(4)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Text(text, style: widget.tipStyle, maxLines: widget.multilineTip ? null : 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Põe a dica por cima de [anchor], sem sair do gráfico.
class _TipLayout extends SingleChildLayoutDelegate {
  const _TipLayout(this.anchor);
  final Offset anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (anchor.dx - childSize.width / 2).clamp(0.0, math.max(0.0, size.width - childSize.width)).toDouble(),
    (anchor.dy - childSize.height - 6).clamp(0.0, math.max(0.0, size.height - childSize.height)).toDouble(),
  );

  @override
  bool shouldRelayout(_TipLayout old) => old.anchor != anchor;
}

/// [n] cores à volta de [base] (mesma saturação, matizes espalhados), para a circular.
List<Color> radChartPalette(Color base, int n) {
  final h = HSLColor.fromColor(base);
  return [
    for (var i = 0; i < n; i++)
      h
          .withHue((h.hue + i * 360 / math.max(n, 1) * .85) % 360)
          .withLightness((h.lightness + (i.isOdd ? .08 : 0)).clamp(.25, .7))
          .toColor(),
  ];
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.kind,
    required this.points,
    required this.color,
    required this.palette,
    required this.pointColors,
    required this.hits,
    required this.showValues,
    required this.minValueLabelPercent,
    required this.labelStyle,
    required this.valueStyle,
    required this.grid,
  });

  final TChartKind kind;
  final List<(String, double?)> points;
  final Color color;
  final List<Color> palette;

  /// A cor de cada barra (null = [color]); as fatias já vêm na [palette].
  final List<Color?> pointColors;
  final List<_ChartHit> hits;
  final bool showValues;
  final double minValueLabelPercent;
  final TextStyle labelStyle;
  final TextStyle valueStyle;
  final Color grid;

  static String fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  TextPainter _tp(String s, TextStyle st, [double max = double.infinity]) => TextPainter(
    text: TextSpan(text: s, style: st),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: max);

  @override
  void paint(Canvas canvas, Size size) {
    hits.clear();
    if (points.isEmpty || size.width < 8 || size.height < 8) {
      final p = Paint()
        ..color = grid
        ..style = PaintingStyle.stroke;
      canvas.drawRect(Offset.zero & size, p);
      return;
    }
    switch (kind) {
      case TChartKind.ckPie:
      case TChartKind.ckDonut:
        _pie(canvas, size);
      case TChartKind.ckHorizontalBar:
        _hbars(canvas, size);
      case TChartKind.ckBar:
      case TChartKind.ckLine:
      case TChartKind.ckArea:
        _xy(canvas, size);
    }
  }

  void _pie(Canvas canvas, Size size) {
    final total = points.fold<double>(0, (a, p) => a + math.max(0.0, p.$2 ?? 0.0));
    final r = math.min(size.width, size.height) / 2;
    final c = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: c, radius: r);
    var start = -math.pi / 2;
    for (var i = 0; i < points.length; i++) {
      final v = math.max(0.0, points[i].$2 ?? 0.0);
      if (total <= 0 || v <= 0) continue;
      final sweep = v / total * 2 * math.pi;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = palette[i]);
      hits.add(_ChartHit.slice(i, c, kind == TChartKind.ckDonut ? r * .55 : 0, r, start, sweep));
      // A omissão conserva a comparação angular original, inclusive no limite exato.
      final labelVisible = minValueLabelPercent == TChart._defaultLabelPercent
          ? sweep > .3
          : v / total * 100 >= minValueLabelPercent;
      if (showValues && labelVisible) {
        final mid = start + sweep / 2;
        final at = c + Offset(math.cos(mid), math.sin(mid)) * r * (kind == TChartKind.ckDonut ? .78 : .62);
        final tp = _tp('${(v / total * 100).round()}%', valueStyle.copyWith(color: Colors.white));
        tp.paint(canvas, at - Offset(tp.width / 2, tp.height / 2));
      }
      start += sweep;
    }
    if (kind == TChartKind.ckDonut) {
      canvas.drawCircle(c, r * .55, Paint()..blendMode = BlendMode.clear);
    }
  }

  void _hbars(Canvas canvas, Size size) {
    final maxV = points.fold<double>(0, (a, p) => math.max(a, p.$2 ?? 0.0));
    final labelW = math.min(
      size.width * .35,
      points.fold<double>(0, (a, p) => math.max(a, _tp(p.$1, labelStyle).width)) + 6,
    );
    final rowH = size.height / points.length;
    final barH = math.min(rowH * .7, 28.0);
    for (var i = 0; i < points.length; i++) {
      final y = i * rowH + (rowH - barH) / 2;
      final lt = _tp(points[i].$1, labelStyle, labelW - 6);
      lt.paint(canvas, Offset(0, y + (barH - lt.height) / 2));
      final value = points[i].$2;
      if (value == null) continue;
      final vt = showValues ? _tp(fmt(value), valueStyle) : null;
      final room = size.width - labelW - (vt == null ? 0 : vt.width + 6);
      final w = maxV <= 0 ? 0.0 : math.max(0.0, value) / maxV * room;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(labelW, y, w, barH), const Radius.circular(4)),
        Paint()..color = pointColors[i] ?? color,
      );
      hits.add(_ChartHit.area(0, i, Rect.fromLTWH(0, i * rowH, size.width, rowH), Offset(labelW + w, y)));
      vt?.paint(canvas, Offset(labelW + w + 6, y + (barH - vt.height) / 2));
    }
  }

  void _xy(Canvas canvas, Size size) {
    final hasLabels = points.any((p) => p.$1.isNotEmpty);
    final labelH = hasLabels ? _tp('Ag', labelStyle).height + 4 : 0.0;
    final valueH = showValues ? _tp('9', valueStyle).height + 2 : 0.0;
    final maxV = math.max(0.0, points.fold<double>(0, (a, p) => math.max(a, p.$2 ?? 0.0)));
    final minV = math.min(0.0, points.fold<double>(0, (a, p) => math.min(a, p.$2 ?? 0.0)));
    final span = maxV - minV == 0 ? 1.0 : maxV - minV;
    final top = valueH;
    final bottom = size.height - labelH;
    final h = math.max(1.0, bottom - top);
    double yOf(double v) => bottom - (v - minV) / span * h;
    final slot = size.width / points.length;
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, yOf(0)), Offset(size.width, yOf(0)), gp);
    final runs = <List<Offset>>[];
    var run = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = slot * i + slot / 2;
      final v = points[i].$2;
      if (v == null) {
        if (run.isNotEmpty) {
          runs.add(run);
          run = <Offset>[];
        }
      } else if (kind == TChartKind.ckBar) {
        final bw = math.min(slot * .62, 48.0);
        final r = Rect.fromLTRB(x - bw / 2, math.min(yOf(v), yOf(0)), x + bw / 2, math.max(yOf(v), yOf(0)));
        canvas.drawRRect(
          RRect.fromRectAndCorners(r, topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
          Paint()..color = pointColors[i] ?? color,
        );
        hits.add(_ChartHit.area(0, i, _barTouch(r), r.topCenter));
      } else {
        final point = Offset(x, yOf(v));
        hits.add(_ChartHit.point(0, i, point));
        run.add(point);
      }
      if (hasLabels) {
        final lt = _tp(points[i].$1, labelStyle, slot - 2);
        lt.paint(canvas, Offset(x - lt.width / 2, bottom + 4));
      }
      if (showValues && v != null) {
        final vt = _tp(fmt(v), valueStyle, slot);
        vt.paint(canvas, Offset(x - vt.width / 2, yOf(math.max(v, 0)) - vt.height - 2));
      }
    }
    if (run.isNotEmpty) runs.add(run);
    for (final pts in runs) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      if (kind == TChartKind.ckArea) {
        final area = Path.from(path)
          ..lineTo(pts.last.dx, yOf(0))
          ..lineTo(pts.first.dx, yOf(0))
          ..close();
        canvas.drawPath(area, Paint()..color = color.withValues(alpha: .22));
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      );
      for (final p in pts) {
        canvas.drawCircle(p, 3.5, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(_ChartPainter o) =>
      !listEquals(o.pointColors, pointColors) ||
      o.kind != kind ||
      o.color != color ||
      o.showValues != showValues ||
      o.minValueLabelPercent != minValueLabelPercent ||
      o.labelStyle != labelStyle ||
      o.points.length != points.length ||
      !Iterable.generate(points.length).every((i) => o.points[i] == points[i]);
}

// -----------------------------------------------------------------------------
// Página "System"
// -----------------------------------------------------------------------------

/// Ações do formulário, comuns ao teclado e às chamadas dos botões.
class TActionList extends TComponent {
  @override
  String get className => 'TActionList';

  TStrings get items => _strings('items');
  bool get enabled => _get('enabled', true);
  set enabled(bool v) => _set('enabled', v);
  TNotifyEvent? onExecute;
  int _last = -1;
  int get itemIndex => _last < items.count ? _last : -1;
  String get actionName => itemIndex < 0 ? '' : _entry(itemIndex).$1;

  (String, String) _entry(int index) {
    final line = items[index];
    final sep = line.indexOf('=');
    if (sep < 0) return (line.trim(), '');
    return (line.substring(0, sep).trim(), line.substring(sep + 1).trim());
  }

  bool execute(int index) {
    if (!enabled || index < 0 || index >= items.count || _entry(index).$1.isEmpty) return false;
    _last = index;
    onExecute?.call(this);
    return true;
  }
}

class TTimer extends TComponent {
  @override
  String get className => 'TTimer';

  int get interval => _int('interval', 1000);
  set interval(int v) {
    _set('interval', v);
    _restart();
  }

  bool get enabled => _get('enabled', true);
  set enabled(bool v) {
    _set('enabled', v);
    _restart();
  }

  TNotifyEvent? onTimer;

  Timer? _timer;
  bool _active = false;

  @override
  void loaded() {
    _active = true;
    _restart();
  }

  @override
  void destroying() {
    _active = false;
    _timer?.cancel();
    _timer = null;
  }

  void _restart() {
    _timer?.cancel();
    _timer = null;
    if (_active && enabled && interval > 0) {
      _timer = Timer.periodic(Duration(milliseconds: interval), (_) => onTimer?.call(this));
    }
  }
}

/// Caixa de escolha de cor (como o TColorDialog do Delphi). Não visual.
///
///   if (await colorDialog1.execute()) {
///     panel1.color = colorDialog1.color;
///   }
class TColorDialog extends TComponent {
  @override
  String get className => 'TColorDialog';

  /// A cor escolhida; ao abrir, a caixa começa nela. Preto se não se disser outra.
  Color get color => radResolveColor(_get<Color?>('color', null)) ?? clBlack;
  set color(Color? v) => _set('color', v);

  /// Título da caixa ('' = "Cor").
  String get title => _get('title', '');
  set title(String v) => _set('title', v);

  /// Texto do botão que confirma.
  String get okCaption => _get('okCaption', 'OK');
  set okCaption(String v) => _set('okCaption', v);

  /// Texto do botão que desiste.
  String get cancelCaption => _get('cancelCaption', 'Cancelar');
  set cancelCaption(String v) => _set('cancelCaption', v);

  /// Abre a caixa. Devolve true se o utilizador escolheu uma cor (fica em [color]);
  /// false se cancelou, e então [color] fica como estava.
  Future<bool> execute() async {
    final ctx = radNavigatorKey.currentContext;
    if (ctx == null) return false;
    final r = await showDialog<Color>(
      context: ctx,
      builder: (c) =>
          _RadColorPicker(title: title.isEmpty ? 'Cor' : title, initial: color, ok: okCaption, cancel: cancelCaption),
    );
    if (r == null) return false;
    color = r;
    return true;
  }
}

/// As amostras da caixa de cor: 8 tons em 5 intensidades e uma linha de cinzentos.
final List<Color> _radColorSwatches = [
  for (final sv in const [(0.30, 1.0), (0.60, 1.0), (1.0, 1.0), (1.0, 0.70), (1.0, 0.45)])
    for (final h in const [0.0, 30.0, 60.0, 120.0, 180.0, 210.0, 270.0, 320.0])
      HSVColor.fromAHSV(1, h, sv.$1, sv.$2).toColor(),
  for (final g in const [0x00, 0x40, 0x60, 0x80, 0xA0, 0xC0, 0xE0, 0xFF]) Color.fromARGB(255, g, g, g),
];

String _radColorHex(Color c) {
  final argb = c.toARGB32();
  final s = argb.toRadixString(16).padLeft(8, '0').toUpperCase();
  return '#${s.startsWith('FF') ? s.substring(2) : s}';
}

/// '#RRGGBB', 'RRGGBB' ou '#AARRGGBB'; null se não for uma cor.
Color? _radParseHex(String text) {
  var s = text.trim();
  if (s.startsWith('#')) s = s.substring(1);
  if (!RegExp(r'^([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$').hasMatch(s)) return null;
  if (s.length == 6) s = 'FF$s';
  return Color(int.parse(s, radix: 16));
}

class _RadColorPicker extends StatefulWidget {
  const _RadColorPicker({required this.title, required this.initial, required this.ok, required this.cancel});
  final String title;
  final Color initial;
  final String ok;
  final String cancel;

  @override
  State<_RadColorPicker> createState() => _RadColorPickerState();
}

class _RadColorPickerState extends State<_RadColorPicker> {
  late Color? _color = widget.initial;
  late final TextEditingController _hex = TextEditingController(text: _radColorHex(widget.initial));
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _hex.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Escolha por amostra ou deslizante: o hexadecimal acompanha.
  void _pick(Color c) {
    setState(() => _color = c);
    _hex.text = _radColorHex(c);
  }

  Widget _swatch(Color c, ColorScheme s) {
    final hex = _radColorHex(c).substring(1);
    final on = _color?.toARGB32() == c.toARGB32();
    final dark = c.computeLuminance() < 0.5;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: AspectRatio(
          aspectRatio: 1,
          child: Semantics(
            label: '#$hex',
            button: true,
            selected: on,
            child: InkWell(
              key: ValueKey('color-swatch-$hex'),
              onTap: () => _pick(c),
              customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
              child: Ink(
                decoration: BoxDecoration(
                  color: c,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: on ? s.primary : s.outlineVariant, width: on ? 2 : 1),
                ),
                child: on
                    ? FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: Icon(Icons.check, color: dark ? Colors.white : Colors.black),
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _slider(String label, int value, Color Function(int v) withValue, {required bool compact}) {
    return Row(
      children: [
        SizedBox(width: 14, child: Text(label)),
        Expanded(
          child: SizedBox(
            height: compact ? 32 : null,
            child: Slider(
              key: ValueKey('color-slider-$label'),
              value: value.toDouble(),
              max: 255,
              onChanged: (v) => _pick(withValue(v.round())),
            ),
          ),
        ),
        SizedBox(width: 30, child: Text('$value', textAlign: TextAlign.end)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final c = _color;
    // Os deslizantes ficam na última cor válida enquanto se escreve um hexadecimal por acabar.
    final base = c ?? widget.initial;
    final a = (base.a * 255).round(), r = (base.r * 255).round();
    final g = (base.g * 255).round(), b = (base.b * 255).round();
    // Numa janela baixa e larga (uma app de secretária pequena, um telemóvel deitado) as
    // amostras ficam à esquerda e os deslizantes à direita, para se ver tudo sem rolar.
    final screen = MediaQuery.sizeOf(context);
    final wide = screen.height < 520 && screen.width >= 480;
    final swatches = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < _radColorSwatches.length; i += 8)
          Row(children: [for (final x in _radColorSwatches.skip(i).take(8)) _swatch(x, s)]),
      ],
    );
    final controls = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _slider('R', r, (v) => Color.fromARGB(a, v, g, b), compact: wide),
        _slider('G', g, (v) => Color.fromARGB(a, r, v, b), compact: wide),
        _slider('B', b, (v) => Color.fromARGB(a, r, g, v), compact: wide),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('color-hex'),
                controller: _hex,
                decoration: const InputDecoration(labelText: '#RRGGBB', isDense: true),
                onChanged: (v) => setState(() => _color = _radParseHex(v)),
                onSubmitted: (_) {
                  if (_color != null) Navigator.pop(context, _color);
                },
              ),
            ),
            const SizedBox(width: 12),
            Container(
              key: const ValueKey('color-preview'),
              width: 48,
              height: 40,
              decoration: BoxDecoration(
                color: c,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: s.outlineVariant),
              ),
              child: c == null ? Icon(Icons.block, size: 18, color: s.outline) : null,
            ),
          ],
        ),
      ],
    );
    return AlertDialog(
      title: Text(widget.title),
      insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: wide ? 8 : 24),
      content: SizedBox(
        width: wide ? 440 : 300,
        // Se mesmo assim não couber, rola; a barra fica sempre à vista para se saber que há mais.
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: true,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.only(right: 12),
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 176, child: swatches),
                      const SizedBox(width: 16),
                      Expanded(child: controls),
                    ],
                  )
                : Column(mainAxisSize: MainAxisSize.min, children: [swatches, const SizedBox(height: 8), controls]),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.cancel)),
        FilledButton(onPressed: c == null ? null : () => Navigator.pop(context, c), child: Text(widget.ok)),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// TRadioGroup, TPageControl / TTabSheet, TStringGrid
// -----------------------------------------------------------------------------

class TRadioGroup extends TControl with TAutoHeight {
  @override
  String get className => 'TRadioGroup';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);
  TStrings get items => _strings('items');
  int get itemIndex => _int('itemIndex', -1);
  set itemIndex(int v) => _set('itemIndex', v);
  int get columns => _int('columns', 1);
  set columns(int v) => _set('columns', v);

  /// Texto da opção escolhida ('' se nenhuma).
  String get text => (itemIndex >= 0 && itemIndex < items.count) ? items[itemIndex] : '';

  @override
  Widget createWidget(BuildContext context) {
    final n = items.count;
    final cols = math.max(1, columns);
    final rows = math.max(1, (n / cols).ceil());
    // A moldura com o título (desenhada por cima, sem receber cliques).
    final frame = Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _GroupBoxPainter(
            caption,
            textStyle.copyWith(color: fontColor ?? Theme.of(context).colorScheme.onSurface),
          ),
        ),
      ),
    );
    // As opções estão por colunas: a 1.ª coluna tem as primeiras `rows` opções.
    void pick(int i) {
      itemIndex = i;
      click();
    }

    // Cada opção é um "rádio" para o leitor de ecrã (só uma escolhida no grupo).
    Widget option(int i, {required bool wrap}) => Semantics(
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: i == itemIndex,
      enabled: enabled,
      label: items[i],
      onTap: enabled ? () => pick(i) : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => pick(i) : null,
          child: Row(
            children: [
              _radioMark(i == itemIndex),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  items[i],
                  style: textStyle,
                  maxLines: wrap ? null : 1,
                  overflow: wrap ? null : TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, outer) {
        if (!outer.hasBoundedHeight) {
          // Num contentor que flui (AutoSize): linhas que crescem com a letra.
          return Container(
            color: color,
            child: Stack(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(8, fontSize + 8, 8, 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var r = 0; r < rows; r++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              for (var c = 0; c < cols; c++)
                                Expanded(child: c * rows + r < n ? option(c * rows + r, wrap: true) : const SizedBox()),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                frame,
              ],
            ),
          );
        }
        return Container(
          color: color,
          child: Stack(
            children: [
              frame,
              Positioned.fill(
                top: fontSize + 6,
                left: 8,
                right: 8,
                bottom: 4,
                child: LayoutBuilder(
                  builder: (context, cons) {
                    final cw = cons.maxWidth / cols, rh = cons.maxHeight / rows;
                    return Stack(
                      children: [
                        for (var i = 0; i < n; i++)
                          Positioned(
                            left: (i ~/ rows) * cw,
                            top: (i % rows) * rh,
                            width: cw,
                            height: rh,
                            child: option(i, wrap: false),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Assistente com um título e uma descrição por passo.
class TStepper extends TControl {
  @override
  String get className => 'TStepper';

  TStrings get items => _strings('items');
  TStrings get descriptions => _strings('descriptions');
  int get itemIndex => items.isEmpty ? 0 : _int('itemIndex', 0).clamp(0, items.count - 1);
  set itemIndex(int v) => _set('itemIndex', v);
  TNotifyEvent? onChange;
  TNotifyEvent? onFinish;

  void _go(int index) {
    if (!enabled || index == itemIndex || index < 0 || index >= items.count) return;
    itemIndex = index;
    onChange?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    if (items.isEmpty) return Container(color: color);
    final current = itemIndex;
    final last = current == items.count - 1;
    final labels = MaterialLocalizations.of(context);
    return Container(
      color: color,
      child: Stepper(
        key: ValueKey(items.count),
        currentStep: current,
        onStepTapped: enabled ? _go : null,
        onStepCancel: enabled && current > 0 ? () => _go(current - 1) : null,
        onStepContinue: !enabled ? null : () {
          if (last) {
            onFinish?.call(this);
          } else {
            _go(current + 1);
          }
        },
        controlsBuilder: (context, details) => Wrap(children: [
          IconButton(
            tooltip: labels.backButtonTooltip,
            onPressed: details.onStepCancel,
            icon: const Icon(Icons.arrow_back),
          ),
          IconButton(
            tooltip: last ? labels.okButtonLabel : labels.continueButtonLabel,
            onPressed: details.onStepContinue,
            icon: Icon(last ? Icons.done : Icons.arrow_forward),
          ),
        ]),
        steps: [
          for (var i = 0; i < items.count; i++)
            Step(
              title: Text(_tr(items[i]), overflow: TextOverflow.ellipsis),
              isActive: i <= current,
              state: i < current ? StepState.complete : StepState.indexed,
              content: i < descriptions.count ? Text(_tr(descriptions[i])) : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }
}

class TPageControl extends TWinControl {
  @override
  String get className => 'TPageControl';

  static const tabHeight = 28.0;

  int get activePageIndex => _int('activePageIndex', 0);
  set activePageIndex(int v) => _set('activePageIndex', v);

  /// Largura máxima da barra das abas; com menos largura do que o componente fica ao centro.
  /// 0 = a barra ocupa a largura toda.
  double get tabBarMaxWidth => _num('tabBarMaxWidth', 0);
  set tabBarMaxWidth(num v) => _set('tabBarMaxWidth', v.toDouble());

  /// Margem à esquerda e à direita da barra das abas, em píxeis (as páginas não mudam). Conta
  /// antes do [tabBarMaxWidth]: com margem 20 e máximo 552, a barra tem 360 num ecrã de 400.
  double get tabBarMargin => _num('tabBarMargin', 0);
  set tabBarMargin(num v) => _set('tabBarMargin', v.toDouble());

  /// Altura das abas, em píxeis (48 com Medidas fiéis ao Flutter, 28 sem a opção).
  double get tabBarHeight => _num('tabBarHeight', _useM3Metrics ? 48 : tabHeight);
  set tabBarHeight(num v) => _set('tabBarHeight', v.toDouble());

  /// Espaço por cima e por baixo da barra das abas, em píxeis.
  double get tabBarMarginTop => _num('tabBarMarginTop', 0);
  set tabBarMarginTop(num v) => _set('tabBarMarginTop', v.toDouble());
  double get tabBarMarginBottom => _num('tabBarMarginBottom', 0);
  set tabBarMarginBottom(num v) => _set('tabBarMarginBottom', v.toDouble());

  /// Posição do ícone em relação ao texto da aba.
  TTabIconPosition get tabIconPosition => _get('tabIconPosition', TTabIconPosition.tipLeft);
  set tabIconPosition(TTabIconPosition v) => _set('tabIconPosition', v);

  double get _tabHeight => tabIconPosition == TTabIconPosition.tipTop ? math.max(72.0, tabBarHeight) : tabBarHeight;

  /// A altura da faixa das abas: as abas mais as margens de cima e de baixo.
  double get tabStripHeight => _tabHeight + tabBarMarginTop + tabBarMarginBottom;

  /// As abas repartem a largura da barra por igual (como a TabBar do Flutter). Desligado,
  /// cada aba tem a largura do seu texto e ficam encostadas à esquerda.
  bool get tabsFill => _get('tabsFill', false);
  set tabsFill(bool v) => _set('tabsFill', v);

  /// Só a faixa das abas, sem a página por baixo (a TabBar solta do Flutter, sem TabBarView, ou o
  /// TTabControl da VCL): as abas mudam o ActivePageIndex e correm o OnChange, e o código mostra o
  /// resto. As páginas só dão o Caption e o Icon de cada aba.
  bool get tabsOnly => _get('tabsOnly', false);
  set tabsOnly(bool v) => _set('tabsOnly', v);

  /// Como se desenham as abas: [TTabStyle.tsUnderline] (por omissão), [TTabStyle.tsPill] ou
  /// [TTabStyle.tsSegmented]. No estilo clássico as abas são sempre as do Windows.
  TTabStyle get tabStyle => _get('tabStyle', TTabStyle.tsUnderline);
  set tabStyle(TTabStyle v) => _set('tabStyle', v);

  List<TTabSheet> get pages => [
    for (final c in components)
      if (c is TTabSheet) c,
  ];

  TTabSheet? get activePage {
    final p = pages;
    if (p.isEmpty) return null;
    return p[activePageIndex.clamp(0, p.length - 1)];
  }

  set activePage(TTabSheet? p) {
    final i = p == null ? -1 : pages.indexOf(p);
    if (i >= 0) activePageIndex = i;
  }

  TNotifyEvent? onChange;

  @override
  Widget createWidget(BuildContext context) {
    final ps = pages;
    final idx = ps.isEmpty ? -1 : activePageIndex.clamp(0, ps.length - 1);
    final scheme = Theme.of(context).colorScheme;
    final primary = scheme.primary;
    final fill = tabsFill;
    final estilo = radClassic ? TTabStyle.tsUnderline : tabStyle;
    final pilula = estilo == TTabStyle.tsPill;
    Widget tab(int i) {
      final sel = i == idx;
      final cor = switch (estilo) {
        TTabStyle.tsUnderline => sel ? primary : fontColor,
        TTabStyle.tsPill => fontColor ?? (sel ? scheme.onSurface : scheme.onSurfaceVariant),
        TTabStyle.tsSegmented => fontColor ?? (sel ? scheme.onSecondaryContainer : scheme.onSurface),
      };
      final style = textStyle.copyWith(
        fontWeight: sel && !radClassic ? (pilula ? FontWeight.w700 : FontWeight.w600) : null,
        color: radClassic ? (fontColor ?? clBlack) : cor,
      );
      // Com as abas a repartirem a largura, um texto que não cabe acaba em reticências.
      final text = Text(ps[i].caption, maxLines: 1, overflow: fill ? TextOverflow.ellipsis : null, style: style);
      final ic = ps[i].icon;
      Widget label = text;
      if (ic != null) {
        final top = tabIconPosition == TTabIconPosition.tipTop;
        final size = ps[i].iconSize;
        final icon = Icon(ic, size: size > 0 ? size : (top ? 24 : 18), color: style.color);
        if (ps[i].caption.isEmpty) {
          label = icon;
        } else if (top) {
          label = Column(mainAxisSize: MainAxisSize.min, children: [icon, const SizedBox(height: 10), text]);
        } else {
          label = Row(mainAxisSize: MainAxisSize.min, children: [
            icon,
            const SizedBox(width: 6),
            fill ? Flexible(child: text) : text,
          ]);
        }
      }
      final body = radClassic
          ? Padding(
              padding: EdgeInsets.only(top: sel ? 0 : 3),
              child: CustomPaint(
                foregroundPainter: const _TabPainter(),
                child: Container(
                  color: clClassicFace,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  alignment: Alignment.center,
                  child: label,
                ),
              ),
            )
          : estilo == TTabStyle.tsUnderline
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: sel ? primary : Colors.transparent, width: 2)),
                  ),
                  child: label,
                )
              : AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: !sel
                        ? Colors.transparent
                        : (pilula
                            ? (scheme.brightness == Brightness.dark
                                ? scheme.surfaceContainerHighest
                                : scheme.surfaceContainerLowest)
                            : scheme.secondaryContainer),
                    borderRadius: BorderRadius.circular(pilula ? 12 : 8),
                    boxShadow: sel && pilula
                        ? const [BoxShadow(color: Color(0x14000000), blurRadius: 4, offset: Offset(0, 1))]
                        : null,
                  ),
                  child: label,
                );
      return _radPlaced(
        (c) => ps[i]._tabPlace = c,
        // O leitor de ecrã ouve um botão, escolhido ou não, num grupo em que só um está escolhido.
        Semantics(
          button: true,
          selected: sel,
          inMutuallyExclusiveGroup: true,
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (i == activePageIndex) return;
            activePageIndex = i;
            RadDesign.maybeOf(context)?.userChanged(this, 'activePageIndex');
            onChange?.call(this);
          },
          child: body,
        ),
        ),
      );
    }

    // TabsFill: as abas repartem a largura por igual (a TabBar do Flutter). Sem ele, cada uma
    // tem a largura do texto e a fila desliza se não couber.
    Widget bar = fill
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (var i = 0; i < ps.length; i++) Expanded(child: tab(i))],
          )
        : ListView(
            scrollDirection: Axis.horizontal,
            // A sombra da pílula escolhida passa um pouco da faixa: sem corte.
            clipBehavior: estilo == TTabStyle.tsUnderline ? Clip.hardEdge : Clip.none,
            children: [for (var i = 0; i < ps.length; i++) tab(i)],
          );
    // TabStyle em pílula ou segmentado: as abas numa faixa (a de uma app real: raio 16 e 4 px por dentro).
    if (estilo != TTabStyle.tsUnderline) {
      bar = DecoratedBox(
        decoration: BoxDecoration(
          color: pilula ? scheme.surfaceContainer : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(pilula ? 16 : 10),
          border: pilula ? null : Border.all(color: scheme.outlineVariant),
        ),
        child: Padding(padding: const EdgeInsets.all(4), child: bar),
      );
    }
    // TabBarMaxWidth: a barra não passa desta largura e fica ao centro.
    if (tabBarMaxWidth > 0) {
      bar = Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: tabBarMaxWidth),
          child: bar,
        ),
      );
    }
    if (tabBarMargin > 0) {
      bar = Padding(
        padding: EdgeInsets.symmetric(horizontal: tabBarMargin),
        child: bar,
      );
    }
    final strip = Padding(
      padding: EdgeInsets.only(top: tabBarMarginTop, bottom: tabBarMarginBottom),
      // Em pílula ou segmentado a faixa tem 4 px por dentro: pelo menos 40 px, para a pílula ficar com 32.
      child: SizedBox(
        height: estilo == TTabStyle.tsUnderline ? _tabHeight : math.max(_tabHeight, 40.0),
        child: bar,
      ),
    );
    if (tabsOnly) {
      return Align(alignment: Alignment.topCenter, child: strip);
    }
    final page = idx < 0 ? const SizedBox.expand() : ps[idx].build(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        strip,
        Expanded(
          child: radClassic
              ? radBevel(color: color ?? clClassicFace, child: page)
              : Container(
                  padding: const EdgeInsets.all(1),
                  decoration: BoxDecoration(
                    color: color,
                    border: Border.all(color: const Color(0xFFB0B4BA)),
                  ),
                  child: page,
                ),
        ),
      ],
    );
  }
}

class _TabPainter extends CustomPainter {
  const _TabPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..strokeWidth = 1;
    p.color = _cl3DLight;
    canvas.drawLine(Offset(.5, size.height), const Offset(.5, 1.5), p);
    canvas.drawLine(const Offset(1.5, .5), Offset(size.width - 2, .5), p);
    p.color = _cl3DDkShadow;
    canvas.drawLine(Offset(size.width - .5, 1.5), Offset(size.width - .5, size.height), p);
    p.color = _cl3DShadow;
    canvas.drawLine(Offset(size.width - 1.5, 1), Offset(size.width - 1.5, size.height), p);
  }

  @override
  bool shouldRepaint(_TabPainter oldDelegate) => false;
}

/// Página de um TPageControl. A posição e o tamanho vêm do TPageControl.
class TTabSheet extends TWinControl {
  @override
  String get className => 'TTabSheet';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  /// O maior tamanho de ícone de aba que se aceita (um valor maior fica neste; o .rform do utilizador não é de confiança).
  static const maxIconSize = 128.0;

  /// Tamanho do ícone da aba. Zero usa a medida da posição escolhida; acima de [maxIconSize] fica em [maxIconSize]
  /// (um Infinity ou um número enorme não estraga o layout); NaN ou negativo valem zero.
  double get iconSize {
    final v = _num('iconSize', 0);
    return v.isNaN || v < 0 ? 0 : (v > maxIconSize ? maxIconSize : v);
  }

  set iconSize(num v) => _set('iconSize', v.toDouble());

  /// Ícone do separador (sozinho quando o Caption está vazio).
  IconData? get icon => _get<IconData?>('icon', null);
  set icon(IconData? v) => _set('icon', v);

  @override
  double get designWidth {
    final p = parent;
    return p is TPageControl ? p.width - 4 : width;
  }

  @override
  double get designHeight {
    final p = parent;
    return p is TPageControl ? p.height - p.tabStripHeight - 4 : height;
  }

  /// Onde está o separador desta página na fila do TPageControl (para a automação).
  BuildContext? _tabPlace;

  /// Mostra esta página no TPageControl.
  void activate() {
    final p = parent;
    if (p is TPageControl) p.activePage = this;
  }

  @override
  Widget createWidget(BuildContext context) => Container(
    color: color,
    child: RadLayout(container: this),
  );
}

/// Cabeçalho independente da grelha ou da lista que o acompanha.
class THeaderControl extends TControl {
  @override
  String get className => 'THeaderControl';

  TStrings get sections => _strings('sections');
  double get sectionWidth => _num('sectionWidth', 120);
  set sectionWidth(num v) => _set('sectionWidth', v.toDouble());
  bool get resizable => _get('resizable', true);
  set resizable(bool v) => _set('resizable', v);
  TNotifyEvent? onSectionClick;
  TNotifyEvent? onSectionResize;
  final _widths = <int, double>{};
  int _last = -1;
  int get itemIndex => _last < sections.count ? _last : -1;
  double widthOf(int index) => _widths[index] ?? sectionWidth.clamp(32.0, 4096.0);

  void _resize(int i, double change) {
    final old = widthOf(i);
    final next = (old + change).clamp(32.0, 4096.0);
    if (old == next) return;
    _widths[i] = next;
    _last = i;
    _changed();
    onSectionResize?.call(this);
  }

  @override
  Widget createWidget(BuildContext context) {
    final direction = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    final drag = resizable && enabled;
    return Container(
      color: color ?? Theme.of(context).colorScheme.surfaceContainer,
      child: ListView.builder(
        primary: false, scrollDirection: Axis.horizontal, padding: EdgeInsets.zero,
        itemCount: sections.count,
        itemBuilder: (context, i) => SizedBox(
          width: widthOf(i),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: !enabled ? null : () {
                  _last = i;
                  onSectionClick?.call(this);
                },
                child: Center(child: Text(_tr(sections[i]), style: textStyle, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ),
            ),
            MouseRegion(
              cursor: drag ? SystemMouseCursors.resizeColumn : MouseCursor.defer,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: drag ? (d) => _resize(i, direction * d.delta.dx) : null,
                child: const VerticalDivider(width: 14),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class TStringGrid extends TControl {
  @override
  String get className => 'TStringGrid';

  int get colCount => _int('colCount', 5);
  set colCount(int v) => _set('colCount', v);
  int get rowCount => _int('rowCount', 5);
  set rowCount(int v) => _set('rowCount', v);
  int get fixedCols => _int('fixedCols', 1);
  set fixedCols(int v) => _set('fixedCols', v);
  int get fixedRows => _int('fixedRows', 1);
  set fixedRows(int v) => _set('fixedRows', v);
  double get defaultColWidth => _num('defaultColWidth', 64);
  set defaultColWidth(num v) => _set('defaultColWidth', v.toDouble());
  double get defaultRowHeight => _num('defaultRowHeight', 24);
  set defaultRowHeight(num v) => _set('defaultRowHeight', v.toDouble());

  /// Permite escrever nas células (como goEditing).
  bool get editing => _get('editing', false);
  set editing(bool v) => _set('editing', v);

  /// Célula selecionada.
  int get col => _int('col', fixedCols);
  set col(int v) => _set('col', v);
  int get row => _int('row', fixedRows);
  set row(int v) => _set('row', v);

  /// Conteúdo, uma linha por fila, células separadas por ';'.
  TStrings get rows => _strings('rows');

  TNotifyEvent? onSelectCell;
  TNotifyEvent? onChange;

  /// Texto da célula (coluna, linha) — Cells[ACol, ARow] no Delphi.
  String cell(int c, int r) {
    if (r < 0 || r >= rows.count) return '';
    final parts = rows[r].split(';');
    return c >= 0 && c < parts.length ? parts[c] : '';
  }

  void setCell(int c, int r, String v) {
    if (cell(c, r) == v) return;
    rows.beginUpdate();
    while (rows.count <= r) {
      rows.add('');
    }
    final parts = rows[r].split(';');
    while (parts.length <= c) {
      parts.add('');
    }
    parts[c] = v.replaceAll(';', ',');
    rows[r] = parts.join(';');
    rows.endUpdate();
  }

  /// Limpa todas as células que não são fixas.
  void clearCells() {
    rows.beginUpdate();
    for (var r = fixedRows; r < rows.count; r++) {
      final parts = rows[r].split(';');
      for (var c = fixedCols; c < parts.length; c++) {
        parts[c] = '';
      }
      rows[r] = parts.join(';');
    }
    rows.endUpdate();
  }

  final TextEditingController _edit = TextEditingController();
  (int, int)? _editing;

  @override
  Widget createWidget(BuildContext context) {
    final cw = defaultColWidth, rh = defaultRowHeight;
    final scheme = Theme.of(context).colorScheme;
    final fixedBg = radClassic ? clClassicFace : scheme.surfaceContainerHighest;
    final lines = radClassic ? clSilver : scheme.outlineVariant;
    final hl = radClassic ? clClassicHighlight : clHighlight;

    Widget cellW(int c, int r) {
      final fixed = c < fixedCols || r < fixedRows;
      final sel = !fixed && c == col && r == row;
      final text = cell(c, r);
      Widget content;
      if (sel && editing && RadDesign.maybeOf(context) == null) {
        if (_editing != (c, r)) {
          _editing = (c, r);
          _edit.text = text;
        }
        content = TextField(
          controller: _edit,
          autofocus: true,
          style: textStyle,
          decoration: const InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(horizontal: 3),
          ),
          onChanged: (v) {
            setCell(c, r, v);
            onChange?.call(this);
          },
        );
      } else {
        content = Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.clip,
          style: textStyle.copyWith(
            color: sel && !editing ? clWhite : fontColor,
            fontWeight: fixed && !radClassic ? FontWeight.w600 : null,
          ),
        );
      }
      Widget box = Container(
        width: cw,
        height: rh,
        padding: const EdgeInsets.symmetric(horizontal: 3),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: fixed ? fixedBg : (sel && !editing ? hl : (color ?? clWindow)),
          border: Border(
            right: BorderSide(color: lines),
            bottom: BorderSide(color: lines),
          ),
        ),
        child: content,
      );
      if (fixed && radClassic) {
        box = CustomPaint(foregroundPainter: const _BevelPainter(thin: true), child: box);
      }
      if (!fixed) {
        box = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (c == col && r == row) return;
            _p['col'] = c;
            _p['row'] = r;
            _changed();
            onSelectCell?.call(this);
          },
          child: box,
        );
      }
      return box;
    }

    final grid = SingleChildScrollView(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var r = 0; r < rowCount; r++)
              Row(mainAxisSize: MainAxisSize.min, children: [for (var c = 0; c < colCount; c++) cellW(c, r)]),
          ],
        ),
      ),
    );
    if (radClassic) return radBevel(sunken: true, color: color ?? clWindow, child: grid);
    return Container(
      decoration: BoxDecoration(
        color: color ?? clWindow,
        border: Border.all(color: const Color(0xFF9AA0A6)),
      ),
      child: grid,
    );
  }
}

// -----------------------------------------------------------------------------
// TMainMenu / TMenuItem
// -----------------------------------------------------------------------------

class TMenuItem extends TComponent with TContainer {
  @override
  String get className => 'TMenuItem';

  /// Aspeto no TPopupMenu. Sem medidas próprias conserva a coluna original de 24 px.
  String get subtitle => _tx('subtitle', _get('subtitle', ''));
  set subtitle(String v) => _set('subtitle', v);
  double get itemHeight => _num('itemHeight', 36);
  set itemHeight(num v) => _set('itemHeight', v.toDouble());
  double get iconSize => _num('iconSize', 0);
  set iconSize(num v) => _set('iconSize', v.toDouble());
  double get iconGap => _num('iconGap', -1);
  set iconGap(num v) => _set('iconGap', v.toDouble());
  double get fontSize => _num('fontSize', 0);
  set fontSize(num v) => _set('fontSize', v.toDouble());

  /// Texto; '&' antes de uma letra marca a tecla Alt; '-' é um separador.
  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  /// Atalho de teclado, ex.: 'Ctrl+S', 'Ctrl+Shift+N', 'F5'.
  String get shortCut => _get('shortCut', '');
  set shortCut(String v) => _set('shortCut', v);

  /// Ícone Material à esquerda do texto (null = sem ícone). Num item marcado (Checked)
  /// aparece o visto no lugar dele.
  IconData? get icon => _get<IconData?>('icon', null);
  set icon(IconData? v) => _set('icon', v);
  bool get checked => _get('checked', false);
  set checked(bool v) => _set('checked', v);
  bool get enabled => _get('enabled', true);
  set enabled(bool v) => _set('enabled', v);
  bool get visible => _get('visible', true);
  set visible(bool v) => _set('visible', v);

  TNotifyEvent? onClick;
  void click() => onClick?.call(this);

  List<TMenuItem> get items => [
    for (final c in components)
      if (c is TMenuItem) c,
  ];

  @override
  double get designWidth => 0;
  @override
  double get designHeight => 0;
}

class TMainMenu extends TComponent with TContainer {
  @override
  String get className => 'TMainMenu';

  List<TMenuItem> get items => [
    for (final c in components)
      if (c is TMenuItem) c,
  ];

  @override
  double get designWidth => 0;
  @override
  double get designHeight => 0;
}

/// Menu de contexto (como o TPopupMenu do Delphi): os itens são TMenuItem, feitos no editor
/// de menus. Liga-se a um controlo pela propriedade PopupMenu e abre com o clique direito
/// do rato ou com um toque longo; em código, `popupMenu1.popup(x, y)`.
class TPopupMenu extends TComponent with TContainer {
  @override
  String get className => 'TPopupMenu';

  List<TMenuItem> get items => [
    for (final c in components)
      if (c is TMenuItem) c,
  ];

  /// Corre antes de o menu abrir: o sítio para ligar, desligar ou esconder itens conforme
  /// o [popupComponent].
  TNotifyEvent? onPopup;

  /// O controlo que abriu o menu da última vez (null se foi aberto com [popup]).
  TComponent? popupComponent;

  /// Abre o menu no ponto ([x], [y]) do ecrã. O Future completa quando o menu fecha.
  Future<void> popup(num x, num y) => _popupFor(null, null, Offset(x.toDouble(), y.toDouble()));

  /// Abre o menu por baixo de [control], alinhado à esquerda dele (é o que faz um botão com
  /// DropDownMenu). O [control] tem de estar no ecrã; se não estiver, não abre.
  Future<void> popupAt(TControl control) async {
    final ctx = control._anchor;
    final box = ctx != null && ctx.mounted ? ctx.findRenderObject() : null;
    if (ctx == null || box is! RenderBox || !box.attached || !box.hasSize) return;
    final overlay = Navigator.of(ctx).overlay?.context.findRenderObject();
    final at = box.localToGlobal(Offset(0, box.size.height), ancestor: overlay is RenderBox ? overlay : null);
    // Com a largura do controlo: na metade direita do ecrã o menu alinha pela direita dele
    // (como o PopupMenuButton do Flutter), e não foge para a esquerda do botão.
    await _popupFor(control, ctx, at, width: box.size.width);
  }

  Future<void> _popupFor(TComponent? source, BuildContext? context, Offset at, {double width = 0}) async {
    final ctx = context != null && context.mounted ? context : radNavigatorKey.currentState?.overlay?.context;
    if (ctx == null) return;
    popupComponent = source;
    onPopup?.call(this);
    if (!ctx.mounted) return;
    await _showItems(ctx, at & Size(width, 0), items);
  }

  /// Mostra [list] em [at]; escolher um item com subitens abre-os no mesmo sítio.
  Future<void> _showItems(BuildContext ctx, Rect at, List<TMenuItem> list) async {
    final shown = [
      for (final it in list)
        if (it.visible) it,
    ];
    if (shown.isEmpty) return;
    final overlay = Navigator.of(ctx).overlay?.context.findRenderObject();
    final area = overlay is RenderBox && overlay.hasSize ? overlay.size : MediaQuery.sizeOf(ctx);
    final picked = await showMenu<TMenuItem>(
      context: ctx,
      position: RelativeRect.fromRect(at, Offset.zero & area),
      items: [
        for (final it in shown)
          if (it.caption.trim() == '-')
            const PopupMenuDivider(height: 9)
          else
            PopupMenuItem<TMenuItem>(
              value: it,
              enabled: it.enabled,
              height: it.itemHeight > 0 ? it.itemHeight : 36,
              child: Builder(
                builder: (context) {
                  // Para a automação tocar no item pelo nome enquanto o menu está aberto.
                  if (radDriveAvailable) it._place = context;
                  final symbol = it.checked ? Icons.check : it.icon;
                  final size = it.iconSize > 0 ? it.iconSize : (it.checked ? 16.0 : 18.0);
                  final icon = symbol == null ? null : Icon(symbol, size: size);
                  final label = Text(_menuLabel(it.caption), style: it.fontSize > 0 ? TextStyle(fontSize: it.fontSize) : null);
                  return Row(
                    children: [
                      if (it.iconGap < 0)
                        SizedBox(width: math.max(24.0, size), child: icon)
                      else if (icon != null) ...[
                        icon,
                        SizedBox(width: it.iconGap),
                      ],
                      Expanded(
                        child: it.subtitle.isEmpty
                            ? label
                            : Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  label,
                                  Text(it.subtitle, style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                      ),
                      if (it.items.isNotEmpty)
                        const Icon(Icons.arrow_right, size: 18)
                      else if (it.shortCut.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 24),
                          child: Opacity(opacity: 0.6, child: Text(it.shortCut)),
                        ),
                    ],
                  );
                },
              ),
            ),
      ],
    );
    if (picked == null) return;
    if (picked.items.isNotEmpty) {
      if (ctx.mounted) await _showItems(ctx, at, picked.items);
      return;
    }
    picked.click();
  }

  @override
  double get designWidth => 0;
  @override
  double get designHeight => 0;
}

String _menuLabel(String caption) => caption.replaceAll('&&', '\u0000').replaceAll('&', '').replaceAll('\u0000', '&');

const _namedKeys = <String, LogicalKeyboardKey>{
  'del': LogicalKeyboardKey.delete,
  'delete': LogicalKeyboardKey.delete,
  'ins': LogicalKeyboardKey.insert,
  'insert': LogicalKeyboardKey.insert,
  'enter': LogicalKeyboardKey.enter,
  'esc': LogicalKeyboardKey.escape,
  'escape': LogicalKeyboardKey.escape,
  'home': LogicalKeyboardKey.home,
  'end': LogicalKeyboardKey.end,
  'pgup': LogicalKeyboardKey.pageUp,
  'pgdn': LogicalKeyboardKey.pageDown,
  'space': LogicalKeyboardKey.space,
  'tab': LogicalKeyboardKey.tab,
  'backspace': LogicalKeyboardKey.backspace,
  'f1': LogicalKeyboardKey.f1,
  'f2': LogicalKeyboardKey.f2,
  'f3': LogicalKeyboardKey.f3,
  'f4': LogicalKeyboardKey.f4,
  'f5': LogicalKeyboardKey.f5,
  'f6': LogicalKeyboardKey.f6,
  'f7': LogicalKeyboardKey.f7,
  'f8': LogicalKeyboardKey.f8,
  'f9': LogicalKeyboardKey.f9,
  'f10': LogicalKeyboardKey.f10,
  'f11': LogicalKeyboardKey.f11,
  'f12': LogicalKeyboardKey.f12,
};

/// 'Ctrl+Shift+S' → atalho Flutter (null se não for válido).
SingleActivator? radParseShortCut(String s) {
  if (s.trim().isEmpty) return null;
  var ctrl = false, shift = false, alt = false;
  LogicalKeyboardKey? key;
  for (final part in s.split('+')) {
    final p = part.trim().toLowerCase();
    if (p == 'ctrl' || p == 'control') {
      ctrl = true;
    } else if (p == 'shift') {
      shift = true;
    } else if (p == 'alt') {
      alt = true;
    } else if (_namedKeys.containsKey(p)) {
      key = _namedKeys[p];
    } else if (p.length == 1 && RegExp(r'[a-z0-9]').hasMatch(p)) {
      key = LogicalKeyboardKey(p.codeUnitAt(0));
    } else {
      return null;
    }
  }
  return key == null ? null : SingleActivator(key, control: ctrl, shift: shift, alt: alt);
}

/// Barra de menus de um TMainMenu (usada pelo formulário e pelo designer).
class RadMenuBar extends StatelessWidget {
  const RadMenuBar({super.key, required this.menu});
  final TMainMenu menu;
  static const height = 32.0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([menu, ...menu.allComponents]),
    builder: (context, _) {
      final design = RadDesign.maybeOf(context);
      const itemStyle = ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, height - 2)),
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 10)),
      );
      // [pad]: algum irmão tem ícone, e os outros guardam o lugar dele para os textos alinharem.
      Widget node(TMenuItem it, {bool pad = false}) {
        if (it.caption.trim() == '-') return const Divider(height: 1);
        final label = Text(_menuLabel(it.caption));
        final kids = [
          for (final k in it.items)
            if (design != null || k.visible) k,
        ];
        final Widget? lead = it.checked && kids.isEmpty
            ? const Icon(Icons.check, size: 16)
            : it.icon != null
            ? Icon(it.icon, size: 16)
            : (pad ? const SizedBox(width: 16) : null);
        if (kids.isNotEmpty) {
          final kidsPad = kids.any((k) => k.icon != null);
          return SubmenuButton(
            style: itemStyle,
            leadingIcon: lead,
            menuChildren: [for (final k in kids) node(k, pad: kidsPad)],
            child: label,
          );
        }
        return MenuItemButton(
          style: itemStyle,
          onPressed: design != null
              ? () => design.select(it)
              : it.enabled
              ? it.click
              : null,
          shortcut: radParseShortCut(it.shortCut),
          leadingIcon: lead,
          child: label,
        );
      }

      final tops = [
        for (final t in menu.items)
          if (design != null || t.visible) t,
      ];
      return Container(
        height: height,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: radClassic ? clClassicFace : Theme.of(context).colorScheme.surfaceContainerLow,
          border: const Border(bottom: BorderSide(color: Color(0x22000000))),
        ),
        child: tops.isEmpty
            ? (design == null
                  ? const SizedBox()
                  : const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Text(
                        '(menu vazio: duplo clique no MainMenu para o editar)',
                        style: TextStyle(fontSize: 12, color: Color(0xFF808080)),
                      ),
                    ))
            : MenuBar(
                style: const MenuStyle(
                  backgroundColor: WidgetStatePropertyAll(Colors.transparent),
                  elevation: WidgetStatePropertyAll(0),
                  padding: WidgetStatePropertyAll(EdgeInsets.zero),
                  shape: WidgetStatePropertyAll(RoundedRectangleBorder()),
                ),
                children: [for (final t in tops) node(t)],
              ),
      );
    },
  );
}

// -----------------------------------------------------------------------------
// TForm
// -----------------------------------------------------------------------------

class TForm extends TComponent with TContainer {
  /// Opção do projeto aplicada por formulário, sem interferir com outras janelas.
  bool get m3Metrics => _get('m3Metrics', false);
  set m3Metrics(bool value) => _set('m3Metrics', value);

  @override
  String get className => 'TForm';

  String get caption => _tr(_get('caption', ''));
  set caption(String v) => _setCaption(v);

  /// Largura e altura da área do formulário (sem a barra de título).
  double get width => _num('width', 480);
  set width(num v) => _set('width', v.toDouble());
  double get height => _num('height', 360);
  set height(num v) => _set('height', v.toDouble());

  Color? get color => radResolveColor(_get<Color?>('color', null));
  set color(Color? v) => _set('color', v);
  bool get titleBar => _get('titleBar', true);
  set titleBar(bool v) => _set('titleBar', v);

  /// A barra compacta dos formulários antigos continua com 44 px. Com as medidas do Flutter,
  /// a altura da AppBar do Material só se aplica na ausência de TitleBarHeight.
  double get titleBarHeight => _num(
    'titleBarHeight',
    m3Metrics && !radClassic && pageStyle == TPageStyle.psMaterial ? kToolbarHeight : 44,
  );
  set titleBarHeight(num v) => _set('titleBarHeight', v.toDouble());

  /// Título grande do Material 3 (o SliverAppBar.medium e o .large do Flutter): a barra fica
  /// com 64 px e o Caption aparece em grande no topo do conteúdo; ao deslizar, o título grande
  /// sai do ecrã e o da barra aparece. ltMedium abre com 112 px, ltLarge com 152. Sem conteúdo
  /// que deslize fica aberto. Não se aplica ao tema clássico nem aos diálogos.
  TLargeTitle get largeTitle => _get('largeTitle', TLargeTitle.ltNone);
  set largeTitle(TLargeTitle v) => _set('largeTitle', v);

  /// O estilo da página: psMaterial (a omissão: Scaffold e AppBar) ou psCupertino, a página do iOS
  /// (o CupertinoPageScaffold com a CupertinoNavigationBar: o Caption ao meio, o botão da esquerda
  /// e as ações da barra nos lados, o "voltar" do iOS quando há para onde voltar). O corpo é o mesmo.
  /// Com psCupertino não há título grande (LargeTitle), menu principal na barra nem tema clássico.
  TPageStyle get pageStyle => _get('pageStyle', TPageStyle.psMaterial);
  set pageStyle(TPageStyle v) => _set('pageStyle', v);

  /// Com psCupertino, o título grande da barra do iOS (a CupertinoNavigationBar.large: 96 px, os 44 da barra e os 52
  /// do título, que não encolhe). Falso por omissão: a barra tem 44 px. Não conta com psMaterial.
  bool get iosLargeTitle => _get('iosLargeTitle', false);
  set iosLargeTitle(bool v) => _set('iosLargeTitle', v);

  /// Se o ecrã for mais baixo que o formulário, deixa fazer scroll.
  bool get autoScroll => _get('autoScroll', true);
  set autoScroll(bool v) => _set('autoScroll', v);

  /// Só conta no [showModal]: o diálogo fica com a altura do conteúdo (como um AlertDialog do
  /// Flutter) em vez do Height do desenho, e o Caption aparece como título de diálogo, sem
  /// barra. Os filhos alTop ficam em cima e os alBottom em baixo, cada um com a sua altura; o
  /// filho alClient fica ao meio com a altura do conteúdo e desliza quando o diálogo não cabe
  /// no ecrã. Desligado (o habitual), o showModal usa o Width e o Height do desenho.
  bool get dialogAutoHeight => _get('dialogAutoHeight', false);
  set dialogAutoHeight(bool v) => _set('dialogAutoHeight', v);

  /// Só com DialogAutoHeight: o diálogo fica com a largura do conteúdo (como um AlertDialog do
  /// Flutter), entre 280 e 560 (o máximo do Material 3), em vez do Width do desenho. Os controlos que
  /// se adaptam à largura (TMemo, TCheckBox…) não a aumentam (ver _RadContentWidth).
  bool get dialogContentWidth => _get('dialogContentWidth', false);
  set dialogContentWidth(bool v) => _set('dialogContentWidth', v);

  /// Os parâmetros da rota que abriu este formulário (os `:nome` do caminho e os da query; ver
  /// [Application.openRoute]). Vazio se não abriu por uma rota.
  Map<String, String> routeParams = const {};

  TNotifyEvent? onCreate;
  TNotifyEvent? onShow;
  TNotifyEvent? onClose;

  /// Pergunta se o formulário pode fechar (como o OnCloseQuery do Delphi): corre
  /// no close() e no Voltar do sistema. Para impedir, põe `canClose = false`
  /// (pode ser depois de um `await messageDlg('Sair sem guardar?')`).
  TNotifyEvent? onCloseQuery;

  /// Resposta ao OnCloseQuery (começa sempre a true).
  bool canClose = true;

  Future<bool> _queryClose() async {
    canClose = true;
    final Function? f = onCloseQuery;
    if (f == null) return true;
    _askingClose = true;
    try {
      final Object? r = f(this);
      if (r is Future) await r;
    } finally {
      _askingClose = false;
    }
    return canClose;
  }

  /// Se o OnCloseQuery está a correr: um close() chamado de dentro dele fecha já, sem voltar a
  /// perguntar (voltava a chamar o OnCloseQuery, sem fim).
  bool _askingClose = false;

  /// Corre quando a língua muda com o formulário aberto (Application.locale ou o locale
  /// do MaterialApp): o sítio para refazer os textos montados em código (os componentes
  /// com CaptionKey já mudam sozinhos).
  TNotifyEvent? onLocaleChange;

  /// A língua da última vez (Application.locale | locale efetivo do Localizations).
  String? _localeKey;

  /// Vê se a língua mudou desde a última vez e, se mudou, corre o OnLocaleChange (uma vez
  /// por mudança, venha ela de onde vier). Na primeira vez só guarda.
  void _checkLocale() {
    if (Application._refreshDeferred) return;
    final ctx = _ctx;
    final eff = ctx != null && ctx.mounted ? Localizations.maybeLocaleOf(ctx) : null;
    final k = '${Application.locale}|$eff';
    final first = _localeKey == null;
    if (k == _localeKey) return;
    _localeKey = k;
    if (first) return;
    onLocaleChange?.call(this);
    // As molduras (TFrame) que estão no formulário também refazem os textos.
    for (final c in allComponents.toList()) {
      if (c is TFrame) c.onLocaleChange?.call(c);
      c.localeChanged();
    }
  }

  /// Resultado de showModal (o valor passado a close).
  Object? modalResult;

  /// O menu principal do formulário (o primeiro TMainMenu).
  TMainMenu? get mainMenu {
    for (final c in components) {
      if (c is TMainMenu) return c;
    }
    return null;
  }

  @override
  double get designWidth => width;
  @override
  double get designHeight => height;

  BuildContext? _ctx;

  /// As chaves dos Scaffold das páginas abertas deste formulário (o mesmo formulário pode estar em
  /// duas): o [TDrawer] abre e fecha a gaveta da que está à frente.
  final List<GlobalKey<ScaffoldState>> _scaffoldKeys = [];
  bool _created = false;

  /// Contexto Flutter do formulário (quando está visível).
  BuildContext get context =>
      _ctx ?? radNavigatorKey.currentContext ?? (throw StateError('O formulário $name ainda não está no ecrã.'));

  void _attach(BuildContext ctx) {
    _streamsClosed = false;
    _ctx = ctx;
    Application._openForms.add(this);
    for (final c in allComponents) {
      c.loaded();
    }
  }

  /// Corre o OnCreate uma vez. É chamado no primeiro didChangeDependencies do
  /// TFormView (logo a seguir ao initState, antes do primeiro desenho): aí o código
  /// do OnCreate já pode usar Theme.of(context), AppLocalizations.of(context),
  /// context.read/watch… (no initState o Flutter não deixa). Diálogos e navegação
  /// continuam a ser para o OnShow ou para depois de um await.
  void _runCreate() {
    if (_created) return;
    _created = true;
    Application._holdRefresh(() => onCreate?.call(this));
  }

  void _detach(BuildContext ctx) {
    Application._openForms.remove(this);
    try {
      onClose?.call(this);
    } finally {
      // O que o formulário ouvia (listenTo e listenStream) larga-se sozinho ao fechar, depois do OnClose
      // (mesmo que ele lance), e uma falha num não impede o outro.
      try {
        _stopAllListening();
      } finally {
        _cancelAllStreams();
      }
    }
    for (final c in allComponents) {
      c.destroying();
    }
    if (identical(_ctx, ctx)) _ctx = null;
  }

  /// Os pares (o Listenable, o que se chama) que o formulário ouve com [listenTo].
  final List<(Listenable, VoidCallback)> _listening = [];

  void _stopAllListening() {
    for (final (l, cb) in _listening) {
      l.removeListener(cb);
    }
    _listening.clear();
  }

  /// Um formulário descartado sem passar pelo close() (quem o tinha deita-o fora) também larga o que ouvia.
  @override
  void dispose() {
    try {
      try {
        _stopAllListening();
      } finally {
        _cancelAllStreams();
      }
    } finally {
      super.dispose(); // corre sempre, mesmo que largar o que se ouvia falhe
    }
  }

  /// As subscrições que o formulário tem em [listenStream].
  final List<StreamSubscription<Object?>> _streams = [];

  /// Depois de fechado ou descartado, o formulário já não aceita subscrições novas (um callback tardio
  /// não deixa uma a chamar o onData de um formulário morto); voltar a abri-lo volta a aceitá-las.
  bool _streamsClosed = false;

  void _cancelAllStreams() {
    _streamsClosed = true;
    final todas = List.of(_streams);
    _streams.clear();
    for (final sub in todas) {
      unawaited(_cancelQuietly(sub));
    }
  }

  static Future<void> _cancelQuietly(StreamSubscription<Object?> sub) async {
    try {
      await sub.cancel();
    } on Object catch (e) {
      debugPrint('DartRAD: não foi possível cancelar uma subscrição: $e');
    }
  }

  /// Subscreve [stream] enquanto o formulário está aberto: a cada valor chama [onData]. Ao fechar o
  /// formulário (ou se for descartado) a subscrição é cancelada sozinha, depois do OnClose. Um erro do
  /// [onData] (síncrono ou de um Future que devolva) e um erro do próprio Stream não rebentam a app nem
  /// cancelam a subscrição: ficam na consola. É a irmã do [listenTo] para Streams, sem depender de
  /// nenhum pacote de estado. Devolve a subscrição (para a pausar, ou para [stopListeningStream], que a
  /// tira também da lista do formulário; um `cancel()` direto também serve, só fica registada até ao fecho).
  /// Num formulário já fechado ou descartado devolve uma subscrição já cancelada e diz-o na consola.
  ///
  ///   listenStream(cliente.mensagens, (m) { memoMensagens.add(m); });
  StreamSubscription<T> listenStream<T>(Stream<T> stream, FutureOr<void> Function(T value) onData) {
    if (_streamsClosed) {
      debugPrint('DartRAD: $name.listenStream: o formulário já fechou; a subscrição foi ignorada.');
      // Uma subscrição já cancelada, sem escutar o Stream de quem chamou (escutá-lo abria a ligação só
      // para a fechar).
      final morta = Stream<T>.empty().listen(null);
      unawaited(_cancelQuietly(morta));
      return morta;
    }
    late final StreamSubscription<T> sub;
    sub = stream.listen(
      (v) {
        try {
          final r = onData(v);
          if (r is Future) {
            unawaited(r.then<void>((_) {}, onError: (Object e) => debugPrint('DartRAD: $name.listenStream: $e')));
          }
        } on Object catch (e) {
          debugPrint('DartRAD: $name.listenStream: $e');
        }
      },
      onError: (Object e) => debugPrint('DartRAD: $name.listenStream: o Stream deu erro: $e'),
      onDone: () => _streams.remove(sub),
      cancelOnError: false,
    );
    _streams.add(sub);
    return sub;
  }

  /// Cancela uma subscrição de [listenStream] antes de o formulário fechar.
  Future<void> stopListeningStream(StreamSubscription<Object?> subscription) {
    _streams.remove(subscription);
    return _cancelQuietly(subscription);
  }

  /// Passa a ouvir [listenable] enquanto o formulário está aberto: a cada aviso chama [changed] (sem
  /// ele, o formulário redesenha-se). Com [replacing] (o que se ouvia antes, se for outro objeto), deixa
  /// de ouvir esse. Chamar outra vez com o mesmo par não junta outro ouvinte: pode estar no
  /// _updateTexts, que corre muitas vezes. Ao fechar, larga todos sozinho. Devolve [listenable].
  ///
  ///   _listenable = listenTo(settings, _settingsChanged, _listenable);
  Listenable listenTo(Listenable listenable, [VoidCallback? changed, Listenable? replacing]) {
    final cb = changed ?? _changed;
    if (replacing != null && !identical(replacing, listenable)) stopListening(replacing, changed);
    for (final (l, c) in _listening) {
      if (identical(l, listenable) && c == cb) return listenable;
    }
    listenable.addListener(cb);
    _listening.add((listenable, cb));
    return listenable;
  }

  /// Deixa de ouvir [listenable] (com o mesmo [changed] que se deu ao [listenTo]).
  void stopListening(Listenable listenable, [VoidCallback? changed]) {
    final cb = changed ?? _changed;
    _listening.removeWhere((e) {
      if (!identical(e.$1, listenable) || e.$2 != cb) return false;
      listenable.removeListener(cb);
      return true;
    });
  }

  /// Abre o formulário por cima do atual.
  Future<void> show() async {
    await radNavigatorKey.currentState?.push(MaterialPageRoute<void>(builder: (_) => TFormView(form: this)));
  }

  /// Abre o formulário numa janela modal e devolve o valor passado a close.
  Future<Object?> showModal() async {
    final ctx = radNavigatorKey.currentContext;
    if (ctx == null) return null;
    modalResult = null;
    final r = await showDialog<Object?>(context: ctx, builder: (_) => _dialog());
    return r ?? modalResult;
  }

  /// As larguras do AlertDialog do Material 3 (o mínimo do Flutter e o máximo do guia).
  static const double _dialogMinWidth = 280, _dialogMaxWidth = 560;

  /// A janela do showModal: o Dialog do Material 3 com o formulário dentro, à largura dele.
  Widget _dialog() => Dialog(
    clipBehavior: Clip.antiAlias,
    child: dialogAutoHeight && dialogContentWidth
        ? ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _dialogMinWidth, maxWidth: _dialogMaxWidth),
            child: _RadContentWidth(child: TFormView(form: this, dialog: true)),
          )
        : dialogAutoHeight
        ? SizedBox(
            width: width,
            child: TFormView(form: this, dialog: true),
          )
        : SizedBox(
            width: width,
            height: height + (titleBar ? titleBarHeight : 0),
            child: TFormView(form: this),
          ),
  );

  /// Se o formulário está no ecrã (como o mounted de um State do Flutter):
  /// depois de um await, confirma-o antes de mexer nos componentes.
  bool get mounted => _ctx?.mounted ?? false;

  /// TickerProvider para as animações feitas em código (AnimationController, TabController):
  /// `AnimationController(vsync: vsync, duration: …)`. Liberta os controladores no OnClose.
  TickerProvider get vsync => const _RadTickerProvider();

  /// O formulário como widget, para o usar numa app Flutter feita fora do DartRAD:
  ///   Navigator.push(context, MaterialPageRoute(builder: (_) => TFormHome().widget()));
  /// Nessa app, põe `navigatorKey: radNavigatorKey` no MaterialApp para o
  /// showMessage, o show() e o close() funcionarem.
  /// Um formulário em modo de diálogo (DialogAutoHeight) devolve a mesma janela que o showModal
  /// abre, ao centro (como um AlertDialog posto numa página), sem o fundo escurecido.
  Widget widget() => dialogAutoHeight ? _dialog() : TFormView(form: this);

  /// O que fica por fora da página do formulário, na árvore em execução: por omissão nada. Uma
  /// unidade sobrepõe-no para pôr à volta o que dá objetos aos descendentes (o BlocProvider, o
  /// MultiProvider ou o StoreProvider de um ecrã importado, com o código original):
  ///
  ///   @override
  ///   Widget buildAround(BuildContext context, Widget page) =>
  ///       BlocProvider(create: (_) => CounterCubit(), child: page);
  ///
  /// Fica por cima do contexto do formulário: o OnCreate, os eventos (`context.read<T>()`) e os
  /// TWidgetHost encontram-no. O designer não o usa (desenha só a página).
  Widget buildAround(BuildContext context, Widget page) => page;

  /// Abre [other] NO LUGAR deste formulário (este fecha; não fica nada por baixo).
  /// Ex.: depois do login, `await login.replaceWith(TFormStudies());`.
  Future<void> replaceWith(TForm other) async {
    final ctx = _ctx;
    final nav = ctx != null && ctx.mounted ? Navigator.maybeOf(ctx) : radNavigatorKey.currentState;
    if (nav == null) return;
    final route = ctx != null && ctx.mounted ? ModalRoute.of(ctx) : null;
    final page = MaterialPageRoute<void>(builder: (_) => TFormView(form: other));
    if (route != null && route.isCurrent && nav.canPop()) {
      await nav.pushReplacement(page);
    } else {
      await nav.push(page);
    }
  }

  /// Mostrado dentro de um TFormHost: aí o close() não fecha nada (quem manda é
  /// a concha).
  bool _embedded = false;

  /// Fecha o formulário (e devolve [result] a quem chamou showModal). Fecha já,
  /// por isso close(); TOutro().show(); funciona (ou usa replaceWith).
  void close([Object? result]) {
    modalResult = result;
    if (_embedded) return;
    if (onCloseQuery != null && !_askingClose) {
      // Pergunta primeiro (o OnCloseQuery pode esperar por uma resposta do utilizador).
      unawaited(
        _queryClose().then((ok) {
          if (ok) _closeNow(result);
        }),
      );
      return;
    }
    _closeNow(result);
  }

  void _closeNow(Object? result) {
    final ctx = _ctx;
    final mounted = ctx != null && ctx.mounted;
    final nav = mounted ? Navigator.maybeOf(ctx) : radNavigatorKey.currentState;
    if (nav == null) return;
    final route = mounted ? ModalRoute.of(ctx) : null;
    if (route != null && route.isCurrent) {
      if (nav.canPop()) nav.pop(result);
    } else if (route != null && route.isActive) {
      nav.removeRoute(route, result); // não está no topo: tira-o de onde estiver
    } else {
      nav.maybePop(result);
    }
  }
}

/// Mostra um TForm como página Flutter, com o [TForm.buildAround] por fora.
class TFormView extends StatelessWidget {
  const TFormView({super.key, required this.form, this.dialog = false});
  final TForm form;

  /// Desenhado como diálogo com a altura do conteúdo (o showModal de um formulário com
  /// DialogAutoHeight): sem Scaffold nem barra, e a altura é a que os filhos pedem.
  final bool dialog;

  @override
  Widget build(BuildContext context) => form.buildAround(context, _TFormPage(form: form, dialog: dialog));
}

/// A página do formulário (o contexto dele, o OnCreate, a barra e o corpo), por dentro do
/// [TForm.buildAround].
class _TFormPage extends StatefulWidget {
  const _TFormPage({required this.form, required this.dialog});
  final TForm form;
  final bool dialog;

  @override
  State<_TFormPage> createState() => _TFormViewState();
}

/// Só para botões diretamente no persistentFooterButtons, nunca para um grupo
/// de ações nem para um painel que ficou no corpo do formulário.
class _RadFooterButton extends InheritedWidget {
  const _RadFooterButton({required super.key, required super.child});

  @override
  bool updateShouldNotify(_RadFooterButton oldWidget) => false;
}

/// A lista de botões também muda ao esconder um filho ou ao juntar outro ao painel.
class _RadFooterPage extends StatefulWidget {
  const _RadFooterPage(this.panel, this.builder);
  final TFlowPanel panel;
  final WidgetBuilder builder;

  @override
  State<_RadFooterPage> createState() => _RadFooterPageState();
}

class _RadFooterPageState extends State<_RadFooterPage> with _RadWatchesChildren<_RadFooterPage> {
  @override
  TContainer get watchedContainer => widget.panel;

  @override
  Widget build(BuildContext context) => widget.builder(context);
}

class _TFormViewState extends State<_TFormPage> {
  /// Com TForm.LargeTitle: se o título grande já saiu do ecrã (o da barra aparece).
  bool _collapsed = false;

  /// A chave do Scaffold desta página (só com TDrawer), registada no formulário enquanto a página
  /// está aberta.
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _setCollapsed(bool v) {
    if (v != _collapsed && mounted) setState(() => _collapsed = v);
  }

  /// O TScrollBox que leva o título grande: o primeiro que enche o formulário (alClient), também
  /// dentro de painéis que o enchem (uma moldura com margens ou largura máxima à volta da lista).
  static TScrollBox? _largeTitleScroller(BuildContext context, List<TControl> controls) {
    for (final c in controls) {
      // Um escondido pela largura da janela também não conta (o par largo/estreito).
      if (c.align != TAlign.alClient || !c._showsIn(context)) continue;
      if (c is TScrollBox) return c;
      if (c is TPanel) {
        final inner = _largeTitleScroller(context, c.controls);
        if (inner != null) return inner;
      }
    }
    return null;
  }

  /// O corpo do formulário com o título grande: no topo do que desliza (o formulário, se não
  /// couber no ecrã, ou o TScrollBox que o enche), ou fixo por cima se nada desliza.
  Widget _largeBody(TForm f, BoxConstraints cons, Widget layout) {
    final extent = _largeTitleExtent(f.largeTitle);
    final header = _RadLargeTitleHeader(caption: f.caption, kind: f.largeTitle);
    Widget listen(Widget child) => NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0 && n.metrics.axis == Axis.vertical) _setCollapsed(n.metrics.pixels >= extent);
        return false;
      },
      child: child,
    );
    Widget scrollForm() => listen(
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            SizedBox(width: cons.maxWidth, height: f.height, child: layout),
          ],
        ),
      ),
    );
    final scrolls = f.autoScroll && cons.hasBoundedHeight;
    if (scrolls && cons.maxHeight < f.height) return scrollForm();
    final scroller = _largeTitleScroller(context, f.controls);
    if (scroller != null) {
      return listen(_RadLargeTitle(scroller: scroller, caption: f.caption, kind: f.largeTitle, child: layout));
    }
    if (scrolls && cons.maxHeight - extent < f.height) return scrollForm();
    // Nada desliza: o título grande fica aberto.
    if (_collapsed) WidgetsBinding.instance.addPostFrameCallback((_) => _setCollapsed(false));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(child: layout),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    widget.form._scaffoldKeys.add(_scaffoldKey);
    widget.form._attach(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.form.onShow?.call(widget.form);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.form._runCreate();
    // A língua efetiva pode ter mudado (o locale do MaterialApp): depois de redesenhar, o
    // formulário vê e refaz os textos (OnLocaleChange). O Localizations fica como dependência.
    Localizations.maybeLocaleOf(context);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.form._checkLocale();
    });
  }

  @override
  void dispose() {
    widget.form._scaffoldKeys.remove(_scaffoldKey);
    widget.form._detach(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.form,
    builder: (context, _) {
      _radScheme = Theme.of(context).colorScheme;
      final f = widget.form;
      if (widget.dialog) return _guard(f, _dialogBody(context, f));
      final large = f.titleBar && !radClassic && f.largeTitle != TLargeTitle.ltNone;
      // As ações da barra: os TIconButton e os TButton com InTitleBar, pela ordem da árvore.
      final bar = [
        for (final c in f.allComponents)
          if (c is TTitleBarAction && c._inBar) c,
      ];
      // O botão da esquerda: o primeiro (TIconButton ou TButton) com TitleBarSide = tsLeading (ganha
      // ao de voltar).
      final lead = bar.where((b) => b.titleBarSide == TTitleBarSide.tsLeading).firstOrNull;
      final right = [
        for (final b in bar)
          if (!identical(b, lead)) b,
      ];
      final actions = right.isEmpty ? null : [for (final b in right) b._barAction()];
      // A AppBar já põe o menu do fim quando não há ações. Só a gaveta do início
      // disputa com o "voltar" o lugar do primeiro botão.
      final drawers = TDrawer._forForm(f);
      final back = drawers.start != null && lead == null && (ModalRoute.of(context)?.canPop ?? false);
      final leading = lead?._barAction() ?? (back ? const BackButton() : null);
      // Na página do iOS, o "voltar" é o da barra do iOS (sem o BackButton do Material); a gaveta abre
      // pelo botão da esquerda (open()) ou pelo gesto da borda.
      if (f.pageStyle == TPageStyle.psCupertino && !radClassic) {
        return _guard(f, _cupertino(f, lead?._barAction(), actions, drawers));
      }
      final footer = f.pageStyle == TPageStyle.psMaterial
          ? f.controls.whereType<TFlowPanel>().where((p) => p.footer != TFlowFooter.ffNone).firstOrNull
          : null;
      List<Widget>? buttons(BuildContext context) {
        if (footer == null || !footer._showsIn(context)) return null;
        Widget item(TControl c) {
          final child = _radSized(c, context, width: radFlowWidth(c), height: radFlowHeight(c));
          return c is TButton ? _RadFooterButton(key: ObjectKey(c), child: child) : child;
        }

        final items = [
          for (final c in footer.controls)
            if (c._showsIn(context)) item(c),
        ];
        return items.isEmpty ? null : items;
      }

      // A chave do Scaffold é desta página (o mesmo formulário pode estar em duas ao mesmo tempo).
      Widget page(BuildContext context) => _guard(
        f,
        Scaffold(
          key: drawers.start == null && drawers.end == null ? null : _scaffoldKey,
          persistentFooterButtons: buttons(context),
          persistentFooterAlignment: footer?.footer == TFlowFooter.ffCenter
              ? AlignmentDirectional.center
              : AlignmentDirectional.centerEnd,
          drawer: drawers.start?._drawer(),
          endDrawer: drawers.end?._drawer(),
          backgroundColor: f.color ?? radFormBackground(Theme.of(context)),
          appBar: !f.titleBar
              ? null
              : radClassic
              ? AppBar(
                  title: Text(
                    f.caption,
                    style: const TextStyle(color: clWhite, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  toolbarHeight: f.titleBarHeight,
                  leading: leading,
                  actions: actions,
                  iconTheme: const IconThemeData(color: clWhite),
                  backgroundColor: clClassicHighlight,
                  flexibleSpace: const SizedBox.expand(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [clClassicHighlight, Color(0xFFA6CAF0)]),
                      ),
                    ),
                  ),
                )
              : large
              // Título grande: a barra tem 64 px e o título dela só aparece quando o grande,
              // que vai no conteúdo, já saiu do ecrã (como no SliverAppBar.large do Flutter).
              // A cor de "conteúdo por baixo" também só vem aí: a meio, a barra e o título
              // grande continuam da mesma cor (o SliverAppBar diz-lho pelas mesmas definições).
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(_kLargeTitleBar),
                  child: FlexibleSpaceBar.createSettings(
                    currentExtent: _kLargeTitleBar,
                    isScrolledUnder: _collapsed,
                    child: AppBar(
                      title: AnimatedOpacity(
                        opacity: _collapsed ? 1 : 0,
                        duration: const Duration(milliseconds: 500),
                        curve: const Cubic(0.2, 0.0, 0.0, 1.0),
                        child: Text(f.caption),
                      ),
                      toolbarHeight: _kLargeTitleBar,
                      leading: leading,
                      actions: actions,
                    ),
                  ),
                )
              : AppBar(title: Text(f.caption), toolbarHeight: f.titleBarHeight, leading: leading, actions: actions),
          body: _withMenu(
            f,
            SafeArea(
              child: LayoutBuilder(
                builder: (context, cons) {
                  final layout = RadLayout._body(f, footer);
                  if (large) return _largeBody(f, cons, layout);
                  if (f.autoScroll && cons.hasBoundedHeight && cons.maxHeight < f.height) {
                    return SingleChildScrollView(
                      child: SizedBox(width: cons.maxWidth, height: f.height, child: layout),
                    );
                  }
                  return layout;
                },
              ),
            ),
          ),
        ),
      );
      return footer == null ? page(context) : _RadFooterPage(footer, page);
    },
  );

  /// Com «Medidas fiéis ao Flutter» (m3Metrics), o corpo da página iOS herda o estilo de texto do CupertinoApp (17, sem
  /// altura de linha) e não o bodyMedium do Scaffold do Material (14 × 1,43). Sem a opção, fica como estava.
  Widget _iosText(TForm f, Widget body) => !f.m3Metrics || radClassic
      ? body
      : Builder(
          builder: (context) => DefaultTextStyle(style: CupertinoTheme.of(context).textTheme.textStyle, child: body),
        );

  /// A página do iOS (PageStyle = psCupertino): o CupertinoPageScaffold com a CupertinoNavigationBar
  /// (o Caption ao meio, o botão da esquerda e as ações nos lados; o "voltar" vem sozinho). Vai dentro
  /// de um Scaffold sem barra, da mesma cor: os controlos do Material precisam dele (a camada
  /// Material, as SnackBar do showSnackBar), e sem barra ele não muda nenhuma medida.
  Widget _cupertino(TForm f, Widget? leading, List<Widget>? actions, ({TDrawer? start, TDrawer? end}) drawers) {
    final background = f.color ?? radFormBackground(Theme.of(context));
    return Scaffold(
      // A gaveta vai no Scaffold de fora, com a chave desta página (como no Material).
      key: drawers.start == null && drawers.end == null ? null : _scaffoldKey,
      drawer: drawers.start?._drawer(),
      endDrawer: drawers.end?._drawer(),
      backgroundColor: background,
      body: CupertinoPageScaffold(
        backgroundColor: background,
        navigationBar: !f.titleBar
            ? null
            : f.iosLargeTitle
            ? CupertinoNavigationBar.large(
                transitionBetweenRoutes: false,
                largeTitle: Text(f.caption),
                leading: leading == null ? null : Row(mainAxisSize: MainAxisSize.min, children: [leading]),
                trailing: actions == null ? null : Row(mainAxisSize: MainAxisSize.min, children: actions),
              )
            : CupertinoNavigationBar(
                // Sem o voo da barra entre páginas (Hero): com a MaterialPageRoute ficava misturado
                // com a transição, e reconstruía os botões da barra num sítio temporário.
                transitionBetweenRoutes: false,
                middle: Text(f.caption),
                // Numa Row que encolhe, como as ações: sozinho, o botão enchia o espaço da esquerda.
                leading: leading == null ? null : Row(mainAxisSize: MainAxisSize.min, children: [leading]),
                trailing: actions == null ? null : Row(mainAxisSize: MainAxisSize.min, children: actions),
              ),
        // O menu principal e os atalhos de teclado (dos menus e dos TPopupMenu), como no Material.
        // Com a barra (translúcida, como a do Flutter), o corpo começa no topo da página, por baixo
        // dela: o SafeArea não tira o topo, e a altura da barra fica no MediaQuery.padding, que um
        // TScrollBox usa como margem de cima (como o ListView, ver _RadUnderBar).
        child: _iosText(
          f,
          _withMenu(
          f,
          SafeArea(
            top: !f.titleBar,
            child: _RadUnderBar(
              active: f.titleBar,
              child: LayoutBuilder(
                builder: (context, cons) {
                  final layout = RadLayout(container: f);
                  if (f.autoScroll && cons.hasBoundedHeight && cons.maxHeight < f.height) {
                    return SingleChildScrollView(child: SizedBox(width: cons.maxWidth, height: f.height, child: layout));
                  }
                  return layout;
                },
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  /// O formulário como diálogo com a altura do conteúdo: título, filhos alTop, o meio (que
  /// desliza se o diálogo não couber no ecrã) e filhos alBottom.
  Widget _dialogBody(BuildContext context, TForm f) => ListenableBuilder(
    listenable: Listenable.merge(f.controls),
    builder: (context, _) {
      final ctrls = [
        for (final c in f.controls)
          if (c._showsIn(context)) c,
      ];
      final tops = [
        for (final c in ctrls)
          if (c.align == TAlign.alTop) c,
      ]..sort((a, b) => a.top.compareTo(b.top));
      final bottoms = [
        for (final c in ctrls)
          if (c.align == TAlign.alBottom) c,
      ]..sort((a, b) => a.top.compareTo(b.top));
      final rest = [
        for (final c in ctrls)
          if (c.align != TAlign.alTop && c.align != TAlign.alBottom) c,
      ];
      Widget docked(TControl c) => SizedBox(key: ObjectKey(c), height: radFlowHeight(c), child: c.build(context));
      Widget? middle;
      final only = rest.length == 1 && rest.single.align == TAlign.alClient ? rest.single : null;
      if (only is TScrollBox) {
        // Já desliza sozinho, e sem altura imposta fica com a do conteúdo.
        middle = only.build(context);
      } else if (only != null && radFlowHeight(only) == null) {
        middle = SingleChildScrollView(child: only.build(context));
      } else if (rest.isNotEmpty) {
        // Posições absolutas: a altura é o fundo do filho mais baixo.
        var h = 0.0;
        for (final c in rest) {
          h = math.max(h, c.align == TAlign.alNone ? c.top + c.height : c.height);
        }
        final delegate = _RadLayoutDelegate(rest, Size(f.width, h));
        final children = [for (final c in rest) LayoutId(id: c, child: c.build(context))];
        final measureFields = f.m3Metrics && rest.any((c) => c is TEdit && c._measureInLayout);
        middle = SingleChildScrollView(
          child: measureFields
              ? _DialogFields(delegate: delegate, children: children)
              : SizedBox(height: h, child: CustomMultiChildLayout(delegate: delegate, children: children)),
        );
      }
      final Widget body = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (f.titleBar && f.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Text(f.caption, style: Theme.of(context).textTheme.headlineSmall),
            ),
          for (final c in tops) docked(c),
          if (middle != null) Flexible(child: middle),
          for (final c in bottoms) docked(c),
        ],
      );
      final bg = f.color;
      return bg == null ? body : ColoredBox(color: bg, child: body);
    },
  );

  /// Com OnCloseQuery, o Voltar do sistema (botão, gesto, tecla) pergunta antes de
  /// fechar, como o CanClose do Delphi. Dentro de um TFormHost não se aplica.
  Widget _guard(TForm f, Widget page) {
    if (f.onCloseQuery == null || f._embedded) return page;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await f._queryClose() && mounted) Navigator.of(context).pop(result);
      },
      child: page,
    );
  }

  /// Põe a barra de menus por cima e liga os atalhos de teclado dos itens.
  Widget _withMenu(TForm f, Widget body) {
    final lists = f.allComponents.whereType<TActionList>().toList();
    if (lists.isEmpty) return _bindCommands(f, body, lists);
    return ListenableBuilder(
      listenable: Listenable.merge(lists),
      builder: (context, child) => _bindCommands(f, child!, lists),
      child: body,
    );
  }

  Widget _bindCommands(TForm f, Widget body, List<TActionList> lists) {
    final menu = f.mainMenu;
    final popups = [
      for (final c in f.allComponents)
        if (c is TPopupMenu) c,
    ];
    if (menu == null && popups.isEmpty && lists.isEmpty) return body;
    final bindings = <ShortcutActivator, VoidCallback>{};
    // Os atalhos já definidos nos menus mantêm prioridade.
    for (final list in lists) {
      if (!list.enabled) continue;
      for (var i = 0; i < list.items.count; i++) {
        final (name, keys) = list._entry(i);
        if (name.isEmpty) continue;
        final shortcut = radParseShortCut(keys);
        if (shortcut != null) bindings[shortcut] = () => list.execute(i);
      }
    }
    void collect(TMenuItem it) {
      final a = radParseShortCut(it.shortCut);
      if (a != null && it.items.isEmpty) {
        bindings[a] = () {
          if (it.enabled && it.visible) it.click();
        };
      }
      for (final k in it.items) {
        collect(k);
      }
    }

    // Os atalhos dos menus de contexto valem no formulário todo (como no Delphi); o menu
    // principal ganha se o atalho for o mesmo.
    for (final it in [for (final p in popups) ...p.items, ...?menu?.items]) {
      collect(it);
    }
    if (menu == null && bindings.isEmpty) return body;
    return CallbackShortcuts(
      bindings: bindings,
      child: Focus(
        autofocus: true,
        child: menu == null
            ? body
            : Column(
                children: [
                  RadMenuBar(menu: menu),
                  Expanded(child: body),
                ],
              ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Application
// -----------------------------------------------------------------------------

final GlobalKey<NavigatorState> radNavigatorKey = GlobalKey<NavigatorState>();

/// A área de toque que um ThemeData do Flutter sem nada dado tem em [platform] (padded no
/// telemóvel, shrinkWrap no computador): a dos componentes com FlutterMetrics.
MaterialTapTargetSize _radFlutterTapTarget(TargetPlatform platform) => switch (platform) {
  TargetPlatform.android || TargetPlatform.fuchsia || TargetPlatform.iOS => MaterialTapTargetSize.padded,
  _ => MaterialTapTargetSize.shrinkWrap,
};

/// O tema com a densidade e a área de toque que o Flutter dá por omissão na plataforma, em vez
/// das compactas do tema do DartRAD: para os componentes com FlutterMetrics.
ThemeData _radFlutterDensity(ThemeData t) => t.copyWith(
  visualDensity: VisualDensity.defaultDensityForPlatform(t.platform),
  materialTapTargetSize: _radFlutterTapTarget(t.platform),
);

/// O canto dos campos e dos botões compactos do DartRAD: o do tema do projeto, ou os 4 de sempre.
double get _radCorner => radClassic ? 4 : (Application.controlRadius ?? 4);

/// O tema da aplicação. No estilo Material vem da cor principal, da fonte e do
/// modo (claro/escuro) definidos em [Application]; [Application.lightTheme] e
/// [Application.darkTheme], se definidos, substituem-no por inteiro.
ThemeData radTheme({Brightness brightness = Brightness.light}) {
  if (radClassic) {
    return ThemeData(
      useMaterial3: true,
      colorSchemeSeed: clClassicHighlight,
      visualDensity: VisualDensity.compact,
      fontFamily: 'Tahoma',
      scaffoldBackgroundColor: clClassicFace,
      textSelectionTheme: const TextSelectionThemeData(cursorColor: clBlack, selectionColor: Color(0x660A246A)),
    );
  }
  final custom = brightness == Brightness.dark ? Application.darkTheme : Application.lightTheme;
  if (custom != null) return custom;
  var scheme = ColorScheme.fromSeed(
    seedColor: Application.seedColor ?? clHighlight,
    secondary: Application.secondaryColor,
    tertiary: Application.tertiaryColor,
    error: Application.errorColor,
    brightness: brightness,
  );
  final roles = brightness == Brightness.dark ? Application.darkColors : Application.lightColors;
  if (roles != null) scheme = roles(scheme);
  return _radShapes(
    ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: Application.fontFamily,
      visualDensity: Application.density ?? VisualDensity.compact,
    ),
  );
}

/// [t] com os cantos de [Application.controlRadius], [Application.cardRadius] e
/// [Application.dialogRadius]; sem nenhum, [t] tal e qual.
ThemeData _radShapes(ThemeData t) {
  RoundedRectangleBorder? shape(double? r) =>
      r == null ? null : RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
  final control = Application.controlRadius;
  final controls = shape(control), cards = shape(Application.cardRadius), dialogs = shape(Application.dialogRadius);
  if (controls == null && cards == null && dialogs == null) return t;
  var theme = t;
  if (controls != null) {
    theme = theme.copyWith(
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: controls)),
      elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(shape: controls)),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(shape: controls)),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: controls)),
      chipTheme: theme.chipTheme.copyWith(shape: controls),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(control!)),
      ),
    );
  }
  if (cards != null) theme = theme.copyWith(cardTheme: CardThemeData(shape: cards));
  if (dialogs != null) theme = theme.copyWith(dialogTheme: DialogThemeData(shape: dialogs));
  return theme;
}

/// Modo do tema: o do sistema operativo, sempre claro ou sempre escuro.
enum TThemeMode { tmSystem, tmLight, tmDark }

/// Uma rota do mapa do projeto: o caminho, à maneira do go_router ('/livros/:id'), e o formulário que
/// abre, criado com os parâmetros (os do caminho e os da query). [name] é o das rotas nomeadas.
class TRoute {
  TRoute(this.path, this.form, {this.name = ''}) : _segments = _radRouteUri(path)?.$2;
  final String path;
  final TForm Function(Map<String, String> params) form;
  final String name;

  /// Os segmentos do caminho; null se o caminho não se lê (a rota nunca casa).
  final List<String>? _segments;
}

/// Uma rota que casou com um caminho, e os parâmetros que tirou dele (não se mexem).
class TRouteMatch {
  TRouteMatch(this.route, Map<String, String> params) : params = Map.unmodifiable(params);
  final TRoute route;
  final Map<String, String> params;
}

/// O caminho [location] lido: o Uri e os segmentos já descodificados (os %XX), sem as barras das
/// pontas; null se não se lê. Aceita-o com ou sem a barra do início (várias contam como uma, e não
/// como o nome de um servidor) e com a query.
(Uri, List<String>)? _radRouteUri(String location) {
  final uri = Uri.tryParse('/${location.replaceFirst(RegExp('^/+'), '')}');
  if (uri == null) return null;
  final segs = [...uri.pathSegments];
  while (segs.isNotEmpty && segs.last.isEmpty) {
    segs.removeLast();
  }
  return (uri, segs);
}

/// O caminho de um endereço direto na web ([base], o Uri.base): o caminho com a query, ou a rota
/// depois do `#` (a estratégia de endereços por omissão do Flutter web, `/#/livros/3`). null na raiz.
String? radDeepLink(Uri base) {
  final f = base.fragment;
  final String path;
  if (f.startsWith('/')) {
    path = f;
  } else {
    path = base.hasQuery ? '${base.path}?${base.query}' : base.path;
  }
  final semRaiz = path.split('?').first;
  return semRaiz.isEmpty || semRaiz == '/' ? null : path;
}

/// O mapa de rotas do projeto (o [Application.routes]): casa um caminho com a rota dele.
class TRouteMap {
  TRouteMap(List<TRoute> routes) : routes = List.unmodifiable(routes);
  final List<TRoute> routes;

  /// A rota de [location] e os parâmetros (os `:nome` do caminho e os da query; os do caminho
  /// ganham). Como no go_router, ganha a primeira que casa, pela ordem do mapa. null se nenhuma.
  TRouteMatch? match(String location) {
    final lido = _radRouteUri(location);
    if (lido == null) return null;
    final (uri, segs) = lido;
    for (final r in routes) {
      final pattern = r._segments;
      if (pattern == null || pattern.length != segs.length) continue;
      final params = <String, String>{};
      var ok = true;
      for (var i = 0; i < pattern.length && ok; i++) {
        final s = pattern[i];
        if (s.startsWith(':')) {
          ok = segs[i].isNotEmpty;
          params[s.substring(1)] = segs[i];
        } else {
          ok = s == segs[i];
        }
      }
      if (ok) return TRouteMatch(r, {...uri.queryParameters, ...params});
    }
    return null;
  }

  /// O caminho da rota com o nome [name], os [params] e a [query] (como o goNamed); null se não houver
  /// a rota ou faltar um parâmetro. Os segmentos vão codificados.
  String? pathFor(String name, Map<String, String> params, {Map<String, String> query = const {}}) {
    if (name.isEmpty) return null;
    for (final r in routes) {
      final segs = r._segments;
      if (r.name != name || segs == null) continue;
      final out = <String>[];
      for (final s in segs) {
        if (!s.startsWith(':')) {
          out.add(Uri.encodeComponent(s));
          continue;
        }
        final v = params[s.substring(1)];
        if (v == null || v.isEmpty) return null;
        out.add(Uri.encodeComponent(v));
      }
      final encoded = Uri(queryParameters: query).query;
      final q = query.isEmpty ? '' : '?$encoded';
      return '/${out.join('/')}$q';
    }
    return null;
  }
}

class Application {
  static String title = 'DartRAD';
  static TForm? mainForm;

  static String? _dataDir;

  /// A pasta dos dados da app (onde fica o FileName de um TMemTable sem pasta): por omissão a de
  /// [radDefaultDataDir] para o [title] (no Windows, `%APPDATA%\<título>`). Põe outra para mudar;
  /// null volta à de omissão. Na web não há pasta ('').
  static String get dataDir {
    if (_dataDir case final d?) return d;
    if (kIsWeb) return '';
    return radDefaultDataDir(
      title: title,
      os: io.Platform.operatingSystem,
      env: io.Platform.environment,
      temp: io.Directory.systemTemp.path,
    );
  }

  static set dataDir(String? v) => _dataDir = v;

  /// Muda sempre que um ajuste da aplicação muda (tema, língua, escala de
  /// letra...): a aplicação volta a desenhar-se com o valor novo.
  static final ValueNotifier<int> changes = ValueNotifier(0);

  /// Volta a desenhar a aplicação (por ex. depois de mudar o que [translate] devolve).
  static void refresh() {
    if (_refreshHeld) {
      _refreshPending = true;
      return;
    }
    changes.value++;
  }

  // O OnCreate corre a meio da construção da app (no didChangeDependencies do TFormView):
  // aí o Flutter não deixa redesenhar a raiz e o pedido perdia-se (a app abria com o tema
  // do sistema). Enquanto o OnCreate corre, o refresh fica guardado e faz-se no fim do frame.
  static bool _refreshHeld = false;
  static bool _refreshPending = false;

  /// Há um refresh do OnCreate ainda por desenhar: os formulários não tomam nota da língua.
  static bool _refreshDeferred = false;

  static void _holdRefresh(void Function() body) {
    if (_refreshHeld) return body();
    _refreshHeld = true;
    try {
      body();
    } finally {
      _refreshHeld = false;
      if (_refreshPending) {
        _refreshPending = false;
        _refreshDeferred = true;
        final binding = WidgetsBinding.instance;
        binding.addPostFrameCallback((_) {
          refresh();
          // Só no frame seguinte, já desenhado com a língua nova, os formulários tomam nota dela:
          // assim uma língua posta no OnCreate não conta como mudança (OnLocaleChange).
          binding.addPostFrameCallback((_) {
            _refreshDeferred = false;
            for (final f in List.of(_openForms)) {
              f._checkLocale();
            }
          });
          binding.ensureVisualUpdate();
        });
      }
    }
  }

  // ---- Tema -----------------------------------------------------------------
  // Os valores das Opções do projeto vêm no main.dart gerado; o código pode
  // mudá-los depois (por ex. no ecrã de definições) e a aplicação acompanha.

  static Color? _seedColor, _secondaryColor, _tertiaryColor, _errorColor;
  static String? _fontFamily;
  static ThemeData? _lightTheme, _darkTheme;
  static TThemeMode _themeMode = TThemeMode.tmSystem;
  static double _textScale = 1;

  /// Cor principal: o tema todo (botões, realces, cores clPrimary…) nasce dela.
  static Color? get seedColor => _seedColor;
  static set seedColor(Color? v) => _update(() => _seedColor = v);

  /// Cor secundária (opcional).
  static Color? get secondaryColor => _secondaryColor;
  static set secondaryColor(Color? v) => _update(() => _secondaryColor = v);

  /// Cor terciária (opcional; clTertiary).
  static Color? get tertiaryColor => _tertiaryColor;
  static set tertiaryColor(Color? v) => _update(() => _tertiaryColor = v);

  /// Cor de erro (opcional; clError). Sem ela, o vermelho do Material.
  static Color? get errorColor => _errorColor;
  static set errorColor(Color? v) => _update(() => _errorColor = v);

  /// Fonte do texto (uma família registada no pubspec; null = a do sistema).
  static String? get fontFamily => _fontFamily;
  static set fontFamily(String? v) => _update(() => _fontFamily = v);

  /// Tema claro feito à mão (substitui o que nasce de [seedColor]).
  static ThemeData? get lightTheme => _lightTheme;
  static set lightTheme(ThemeData? v) => _update(() => _lightTheme = v);

  /// Tema escuro feito à mão.
  static ThemeData? get darkTheme => _darkTheme;
  static set darkTheme(ThemeData? v) => _update(() => _darkTheme = v);

  static ColorScheme Function(ColorScheme)? _lightColors, _darkColors;
  static double? _controlRadius, _cardRadius, _dialogRadius;
  static VisualDensity? _density;

  /// Os papéis que se mudam no esquema claro (sobre o que nasce de [seedColor]):
  /// `Application.lightColors = (c) => c.copyWith(primary: clNavy);`
  static ColorScheme Function(ColorScheme)? get lightColors => _lightColors;
  static set lightColors(ColorScheme Function(ColorScheme)? v) => _update(() => _lightColors = v);

  /// Os papéis que se mudam no esquema escuro.
  static ColorScheme Function(ColorScheme)? get darkColors => _darkColors;
  static set darkColors(ColorScheme Function(ColorScheme)? v) => _update(() => _darkColors = v);

  /// Os cantos dos botões, campos e chips (null = os do Material).
  static double? get controlRadius => _controlRadius;
  static set controlRadius(double? v) => _update(() => _controlRadius = v);

  /// Os cantos dos cartões.
  static double? get cardRadius => _cardRadius;
  static set cardRadius(double? v) => _update(() => _cardRadius = v);

  /// Os cantos das caixas de diálogo.
  static double? get dialogRadius => _dialogRadius;
  static set dialogRadius(double? v) => _update(() => _dialogRadius = v);

  /// A densidade dos controlos (null = a compacta do DartRAD).
  static VisualDensity? get density => _density;
  static set density(VisualDensity? v) => _update(() => _density = v);

  /// Claro, escuro ou o do sistema.
  static TThemeMode get themeMode => _themeMode;
  static set themeMode(TThemeMode v) => _update(() => _themeMode = v);

  /// Escala da letra da aplicação (1 = normal). Multiplica a do sistema.
  static double get textScale => _textScale;
  static set textScale(double v) => _update(() => _textScale = v);

  // ---- Línguas --------------------------------------------------------------

  static List<LocalizationsDelegate<dynamic>> _delegates = const [];
  static List<Locale> _locales = const [];
  static Locale? _locale;

  /// Os delegates de tradução (os Global* do Flutter e os da aplicação).
  static List<LocalizationsDelegate<dynamic>> get localizationsDelegates => _delegates;
  static set localizationsDelegates(List<LocalizationsDelegate<dynamic>> v) => _update(() => _delegates = v);

  /// As línguas que a aplicação suporta.
  static List<Locale> get supportedLocales => _locales;
  static set supportedLocales(List<Locale> v) => _update(() => _locales = v);

  /// A língua escolhida (null = a do sistema).
  static Locale? get locale => _locale;
  static set locale(Locale? v) {
    if (v == _locale) return;
    _update(() => _locale = v);
    // Depois de redesenhar com a língua nova, os formulários abertos refazem os textos.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final f in List.of(_openForms)) {
        f._checkLocale();
      }
    });
  }

  /// Os formulários que estão no ecrã (para o OnLocaleChange).
  static final Set<TForm> _openForms = {};

  /// Traduz uma chave (a CaptionKey dos componentes). Devolve null se não
  /// conhecer a chave; aí fica o Caption escrito no inspetor.
  static String? Function(String key)? translate;

  // ---- Outros ganchos -------------------------------------------------------

  /// Imagens da internet (TImage, TListView, TBlocksView): devolve o endereço a
  /// usar (por ex. um URL assinado do Supabase). null = usar o endereço tal como está.
  static Future<String> Function(String url)? resolveImageUrl;

  /// Cabeçalhos HTTP para as imagens da internet (por ex. apikey e Authorization).
  static Map<String, String>? Function(String url)? imageHeaders;

  /// Carrega as imagens da internet em BYTES, por código teu (por ex. um servidor de
  /// demonstração dentro da app, ou um cache próprio). Devolve null para o DartRAD as
  /// ir buscar normalmente (com [resolveImageUrl] e [imageHeaders]).
  static Future<Uint8List?> Function(String url)? imageLoader;

  /// Embrulha toda a aplicação (por ex. com providers). Recebe o conteúdo já pronto.
  static TransitionBuilder? builder;

  /// Os esquemas de endereço que o openUrl do TLinks abre por omissão (o http fica de fora: a ligação
  /// sem cifra tem de ser pedida).
  static const Set<String> defaultUrlSchemes = {'https', 'mailto', 'tel', 'geo'};

  /// Os esquemas que o openUrl do TLinks aceita (sem diferença de maiúsculas). Para mais, por ex. no
  /// arranque: `Application.urlSchemes = {...Application.defaultUrlSchemes, 'whatsapp'};`
  /// O http vai sem cifra (pode ser lido e mudado pelo caminho): só para a rede local ou desenvolvimento.
  /// Os esquemas que correm código ou abrem ficheiros (javascript, file, data, intent, content…) nunca
  /// abrem, mesmo que estejam aqui (radBlockedUrlSchemes, na unidade de links).
  static Set<String> urlSchemes = {...defaultUrlSchemes};

  /// Abre um ecrã a partir de um caminho ('/devocional/12'): ligações diretas
  /// (na web) e notificações. Quem decide o formulário é o teu código.
  static void Function(String path)? onRoute;

  /// O mapa de rotas do projeto (o rotas.json, gerado em lib/rad/rotas.g.dart): que formulário abre
  /// cada caminho. Conta quando a app não tem um [onRoute] seu.
  static TRouteMap? routes;

  /// Pede para abrir o caminho [path]: com um [onRoute], é ele que decide (o router da app continua a
  /// mandar); sem ele, abre o formulário da rota de [routes] que casar, com os parâmetros no
  /// [TForm.routeParams] (empilhado por cima, como o push; o Voltar regressa). Devolve se alguém tratou
  /// o caminho: com um [onRoute], sempre (é ele que decide); sem ele, só se uma rota casou e a app já
  /// está no ecrã (antes do runApp não há onde o abrir). Se o formulário rebentar ao ser criado, o
  /// erro chega a quem chamou.
  static bool openRoute(String path) {
    final handler = onRoute;
    if (handler != null) {
      handler(path);
      return true;
    }
    final m = routes?.match(path);
    if (m == null || radNavigatorKey.currentState == null) return false;
    unawaited(m.route.form(m.params).show());
    return true;
  }

  static void _update(void Function() set) {
    set();
    refresh();
  }

  /// Arranca a aplicação com o formulário principal. [args] são os argumentos da linha de
  /// comandos (os do `main`): fora de uma build de release, `--dartrad-drive guiao.json`
  /// corre um guião de automação (ver [radDrive]).
  static void run({
    required String title,
    required TForm Function() mainForm,
    TRadStyle style = TRadStyle.rsMaterial,
    List<String> args = const [],
  }) {
    WidgetsFlutterBinding.ensureInitialized();
    if (radDriveAvailable) radDrive(args);
    radStyle = style;
    Application.title = title;
    final f = mainForm();
    Application.mainForm = f;
    runApp(RadApp(title: title, form: f));
    // Na web, um endereço direto (exemplo.app/avisos/3?aba=2, ou /#/avisos/3) vai para o
    // openRoute, com a query (depois do 1.º frame: aí o Navigator já existe). Com a app servida numa
    // subpasta (um base href), o caminho leva-a: o onRoute da app ou o mapa têm de a contar.
    if (kIsWeb) {
      final path = radDeepLink(Uri.base);
      if (path != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => openRoute(path));
      }
    }
  }

  /// Fecha a aplicação (no Windows, Linux e macOS fecha a janela).
  static Future<void> terminate() async {
    final desktop =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.windows ||
            defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (desktop) {
      await ServicesBinding.instance.exitApplication(ui.AppExitType.required);
    } else {
      await SystemNavigator.pop();
    }
  }
}

/// A aplicação (MaterialApp) com o formulário principal: segue o tema, a
/// língua e a escala de letra de [Application]. É o que [Application.run] mostra.
class RadApp extends StatelessWidget {
  const RadApp({super.key, required this.title, required this.form});
  final String title;
  final TForm form;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: Application.changes,
    builder: (context, _, __) => MaterialApp(
      navigatorKey: radNavigatorKey,
      title: title,
      debugShowCheckedModeBanner: false,
      theme: radTheme(),
      darkTheme: radClassic ? null : radTheme(brightness: Brightness.dark),
      themeMode: switch (Application.themeMode) {
        TThemeMode.tmSystem => ThemeMode.system,
        TThemeMode.tmLight => ThemeMode.light,
        TThemeMode.tmDark => ThemeMode.dark,
      },
      locale: Application.locale,
      localizationsDelegates: Application.localizationsDelegates.isEmpty ? null : Application.localizationsDelegates,
      supportedLocales: Application.supportedLocales.isEmpty
          ? const [Locale('en', 'US')]
          : Application.supportedLocales,
      builder: (context, child) {
        var w = child ?? const SizedBox.shrink();
        final scale = Application.textScale;
        if (scale != 1) {
          final mq = MediaQuery.of(context);
          w = MediaQuery(
            data: mq.copyWith(textScaler: TextScaler.linear(mq.textScaler.scale(1) * scale)),
            child: w,
          );
        }
        w = Application.builder?.call(context, w) ?? w;
        // Para as capturas da automação (--dartrad-drive): apanham tudo o que a app desenha.
        if (radDriveAvailable && RadDrive._active) w = RepaintBoundary(key: RadDrive._shotKey, child: w);
        return w;
      },
      home: TFormView(form: form),
    ),
  );
}

// -----------------------------------------------------------------------------
// Rotinas ao estilo Delphi
// -----------------------------------------------------------------------------

/// Mensagem curta em baixo do ecrã que desaparece sozinha (SnackBar), para
/// confirmações ("Guardado", "Link copiado"). Com [action], mostra um botão
/// (por ex. "Desfazer") que chama [onAction].
void showSnackBar(String msg, {String? action, void Function()? onAction, int seconds = 4}) {
  final ctx = radNavigatorKey.currentContext;
  if (ctx == null) return;
  final m = ScaffoldMessenger.maybeOf(ctx);
  m?.hideCurrentSnackBar();
  m?.showSnackBar(
    SnackBar(
      content: Text(msg),
      duration: Duration(seconds: seconds),
      behavior: SnackBarBehavior.floating,
      action: action == null ? null : SnackBarAction(label: action, onPressed: onAction ?? () {}),
    ),
  );
}

// O AlertDialog do Flutter dá o mínimo de 280, mas deixa a largura máxima
// ao critério da aplicação. Respeitar as dimensões que a aplicação já escolheu.
BoxConstraints? _alertBounds(BuildContext context) {
  // Só com «Medidas Material 3»: os projetos antigos ficam como estavam.
  if (radClassic || !(Application.mainForm?.m3Metrics ?? false) || !Theme.of(context).useMaterial3) return null;
  return DialogTheme.of(context).constraints ??
      const BoxConstraints(minWidth: TForm._dialogMinWidth, maxWidth: TForm._dialogMaxWidth);
}

/// Mostra uma mensagem com um botão OK (ShowMessage).
Future<void> showMessage(String msg) async {
  final ctx = radNavigatorKey.currentContext;
  if (ctx == null) return;
  await showDialog<void>(
    context: ctx,
    builder: (c) => AlertDialog(
      constraints: _alertBounds(c),
      title: Text(Application.title),
      content: Text(msg),
      actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK'))],
    ),
  );
}

/// Pergunta antes de uma ação importante (por ex. apagar). Com [destructive], o
/// botão de confirmar fica na cor de erro. Devolve true se confirmar.
Future<bool> confirmDlg(
  String title,
  String message, {
  String confirm = 'Confirmar',
  String cancel = 'Cancelar',
  bool destructive = false,
}) async {
  final ctx = radNavigatorKey.currentContext;
  if (ctx == null) return false;
  final r = await showDialog<bool>(
    context: ctx,
    builder: (c) {
      final s = Theme.of(c).colorScheme;
      return AlertDialog(
        constraints: _alertBounds(c),
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(cancel)),
          FilledButton(
            style: destructive ? FilledButton.styleFrom(backgroundColor: s.error, foregroundColor: s.onError) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(confirm),
          ),
        ],
      );
    },
  );
  return r ?? false;
}

/// Pergunta Sim/Não. Devolve true se a resposta for Sim.
Future<bool> messageDlg(String msg, {String yes = 'Sim', String no = 'Não'}) async {
  final ctx = radNavigatorKey.currentContext;
  if (ctx == null) return false;
  final r = await showDialog<bool>(
    context: ctx,
    builder: (c) => AlertDialog(
      constraints: _alertBounds(c),
      title: Text(Application.title),
      content: Text(msg),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(no)),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(yes)),
      ],
    ),
  );
  return r ?? false;
}

/// Pede um texto (InputBox). Devolve [defaultValue] se cancelar.
Future<String> inputBox(String caption, String prompt, [String defaultValue = '']) async {
  final ctx = radNavigatorKey.currentContext;
  if (ctx == null) return defaultValue;
  final tc = TextEditingController(text: defaultValue);
  final r = await showDialog<String>(
    context: ctx,
    builder: (c) => AlertDialog(
      constraints: _alertBounds(c),
      title: Text(caption),
      content: TextField(
        controller: tc,
        autofocus: true,
        decoration: InputDecoration(labelText: prompt),
        onSubmitted: (v) => Navigator.pop(c, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(c, tc.text), child: const Text('OK')),
      ],
    ),
  );
  return r ?? defaultValue;
}

bool _radLicenseRegistered = false;

/// O texto da licença do runtime do DartRAD (MIT), IGUAL, byte a byte, ao
/// LICENSE-RUNTIME.txt que o IDE escreve em lib/rad de cada projeto (o test/runner_rc_test.dart confere-o).
/// É texto legal: o titular tem de lá estar, e é o único sítio do runtime onde o contacto dele pode aparecer.
const radRuntimeLicenseText = r'''
LICENÇA DO DARTRAD RUNTIME (LICENÇA MIT)
SPDX-License-Identifier: MIT

Copyright (c) 2026 VBC SoftSuite. Contacto: contact@vbcsoftsuite.com
Tradução informativa: em caso de diferença, vale o texto em inglês, mais abaixo.

O "Runtime" são os ficheiros com o aviso de direitos, que o DartRAD IDE copia para os projetos (pasta
lib/rad).

É concedida permissão, gratuitamente, a qualquer pessoa que obtenha uma cópia deste software e dos
ficheiros de documentação associados (o "Software"), para lidar com o Software sem restrições,
incluindo, sem limitação, os direitos de usar, copiar, alterar, juntar, publicar, distribuir,
sublicenciar e/ou vender cópias do Software, e de permitir que as pessoas a quem o Software é
fornecido o façam, nas condições seguintes:

O aviso de direitos de autor acima e este aviso de permissão têm de ir em todas as cópias ou partes
substanciais do Software.

O SOFTWARE É FORNECIDO "TAL COMO ESTÁ", SEM QUALQUER GARANTIA, EXPRESSA OU IMPLÍCITA, INCLUINDO,
SEM LIMITAÇÃO, AS GARANTIAS DE COMERCIALIZAÇÃO, DE ADEQUAÇÃO A UM FIM ESPECÍFICO E DE NÃO
VIOLAÇÃO. EM CASO ALGUM OS AUTORES OU TITULARES DOS DIREITOS RESPONDEM POR QUALQUER RECLAMAÇÃO,
DANOS OU OUTRA RESPONSABILIDADE, POR CONTRATO, ATO ILÍCITO OU OUTRA CAUSA, DECORRENTE DO SOFTWARE
OU DO SEU USO OU DE OUTRAS OPERAÇÕES COM ELE.

--------------------------------------------------------------------------------------------------

DARTRAD RUNTIME LICENSE (MIT LICENSE)
SPDX-License-Identifier: MIT

Copyright (c) 2026 VBC SoftSuite. Contact: contact@vbcsoftsuite.com

The "Runtime" means the files carrying the copyright notice, which DartRAD IDE copies into projects
(the lib/rad folder).

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and
associated documentation files (the "Software"), to deal in the Software without restriction,
including without limitation the rights to use, copy, modify, merge, publish, distribute,
sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or
substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT
NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT
OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
''';

/// Põe a licença do runtime do DartRAD na lista de licenças da app (as do Flutter, do Dart e dos pacotes
/// já lá estão). Corre uma só vez; o [showLicenses] chama-a.
void registerDartRadLicense() {
  if (_radLicenseRegistered) return;
  _radLicenseRegistered = true;
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['DartRAD runtime'], radRuntimeLicenseText);
  });
}

/// Abre a página de licenças da aplicação (as do Flutter, do Dart, dos pacotes e a do runtime do DartRAD),
/// por cima do formulário atual; acaba quando a fecham. O [name] é, por omissão, o [Application.title].
Future<void> showLicenses({String? name, String? version, String? legalese}) async {
  final ctx = radNavigatorKey.currentContext;
  if (ctx == null) return;
  registerDartRadLicense();
  await Navigator.of(ctx).push<void>(
    MaterialPageRoute<void>(
      builder: (_) => LicensePage(
        applicationName: name ?? Application.title,
        applicationVersion: version,
        applicationLegalese: legalese,
      ),
    ),
  );
}

/// O texto sem acentos e em minúsculas, para a pesquisa do [pickDlg].
String _foldSearch(String s) {
  const from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

/// Pede uma escolha numa lista. Um toque numa linha escolhe e fecha; devolve o item escolhido, ou null
/// se cancelar (o botão, Esc ou tocar fora). [label] dá o texto de cada linha (por omissão toString),
/// [selected] fica com visto, e [search] liga a pesquisa por cima (sem acentos nem maiúsculas; por
/// omissão só com mais de 12 itens).
Future<T?> pickDlg<T>(
  String title,
  List<T> items, {
  String Function(T item)? label,
  T? selected,
  String cancel = 'Cancelar',
  String emptyText = 'Sem opções',
  bool? search,
}) async {
  final ctx = radNavigatorKey.currentContext;
  if (ctx == null) return null;
  return showDialog<T>(
    context: ctx,
    builder: (c) => _PickDialog<T>(
      title: title,
      items: items,
      label: label ?? (i) => '$i',
      selected: selected,
      cancel: cancel,
      emptyText: emptyText,
      search: search ?? items.length > 12,
    ),
  );
}

class _PickDialog<T> extends StatefulWidget {
  const _PickDialog({
    required this.title,
    required this.items,
    required this.label,
    required this.selected,
    required this.cancel,
    required this.emptyText,
    required this.search,
  });
  final String title;
  final List<T> items;
  final String Function(T) label;
  final T? selected;
  final String cancel;
  final String emptyText;
  final bool search;

  @override
  State<_PickDialog<T>> createState() => _PickDialogState<T>();
}

class _PickDialogState<T> extends State<_PickDialog<T>> {
  static const _rowHeight = 48.0;
  String _query = '';

  // Abre com o item marcado à vista (as linhas têm todas a mesma altura).
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: () {
      final at = widget.selected == null ? -1 : widget.items.indexWhere((e) => e == widget.selected);
      return at <= 0 ? 0.0 : (at - 2) * _rowHeight;
    }().clamp(0.0, double.infinity),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<T> get _shown {
    final q = _foldSearch(_query.trim());
    if (q.isEmpty) return widget.items;
    return [
      for (final i in widget.items)
        if (_foldSearch(widget.label(i)).contains(q)) i,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.6;
    return AlertDialog(
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, minWidth: 280),
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.search)
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(prefixIcon: Icon(Icons.search), isDense: true),
                  onChanged: (v) => setState(() => _query = v),
                  // Enter escolhe o primeiro resultado, mas só com texto escrito (um Enter distraído com a
                  // caixa vazia não escolhe o primeiro item da lista inteira).
                  onSubmitted: (_) {
                    final now = _shown;
                    if (_query.trim().isNotEmpty && now.isNotEmpty) Navigator.pop(context, now.first);
                  },
                ),
              if (shown.isEmpty)
                Padding(padding: const EdgeInsets.all(16), child: Text(widget.emptyText))
              else
                Flexible(
                  child: ListView.builder(
                    controller: _scroll,
                    shrinkWrap: true,
                    itemExtent: _rowHeight,
                    itemCount: shown.length,
                    itemBuilder: (c, n) {
                      final i = shown[n];
                      return ListTile(
                        dense: true,
                        title: Text(widget.label(i)),
                        trailing: i == widget.selected ? const Icon(Icons.check) : null,
                        onTap: () => Navigator.pop(context, i),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(widget.cancel))],
    );
  }
}

DateTime now() => DateTime.now();

String _two(int v) => v.toString().padLeft(2, '0');

String timeToStr(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';

String dateToStr(DateTime t) => '${_two(t.day)}/${_two(t.month)}/${t.year}';

/// Os nomes dos meses e dos dias da semana de uma língua, e os padrões dos atalhos (TDateFormats.long,
/// TDateFormats.weekday e TDateFormats.short). Tabelas à mão: o runtime não depende do pacote intl.
class _DateNames {
  const _DateNames(this.months, this.monthsShort, this.days, this.daysShort, this.longPattern, this.weekdayPattern);
  final List<String> months;
  final List<String> monthsShort;
  final List<String> days; // de segunda a domingo (como DateTime.weekday - 1)
  final List<String> daysShort;
  final String longPattern;
  final String weekdayPattern;
}

const _dateNamesPt = _DateNames(
  ['janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho',
    'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'],
  ['jan', 'fev', 'mar', 'abr', 'mai', 'jun', 'jul', 'ago', 'set', 'out', 'nov', 'dez'],
  ['segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado', 'domingo'],
  ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'],
  "d 'de' MMMM 'de' y",
  "EEEE, d 'de' MMMM",
);

const _dateNamesEn = _DateNames(
  ['January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'],
  ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
  ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'],
  ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  'MMMM d, y',
  'EEEE, MMMM d',
);

const _dateNamesEs = _DateNames(
  ['enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
    'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'],
  ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'],
  ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'],
  ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'],
  "d 'de' MMMM 'de' y",
  "EEEE, d 'de' MMMM",
);

const _dateNamesFr = _DateNames(
  ['janvier', 'février', 'mars', 'avril', 'mai', 'juin',
    'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'],
  ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'],
  ['lundi', 'mardi', 'mercredi', 'jeudi', 'vendredi', 'samedi', 'dimanche'],
  ['lun.', 'mar.', 'mer.', 'jeu.', 'ven.', 'sam.', 'dim.'],
  'd MMMM y',
  'EEEE d MMMM',
);

/// As tabelas da língua [locale]: a da aplicação ([Application.locale]) quando não se dá nenhuma; sem
/// língua nenhuma, português; uma língua sem tabela cai em inglês. O país não conta.
_DateNames _dateNamesFor(Locale? locale) {
  final lang = (locale ?? Application.locale)?.languageCode;
  return switch (lang) {
    null || 'pt' => _dateNamesPt,
    'es' => _dateNamesEs,
    'fr' => _dateNamesFr,
    _ => _dateNamesEn,
  };
}

/// Um campo do padrão de [formatDateTime]: a letra [c] repetida [len] vezes; null se não for um campo que
/// se conheça (o padrão deixa-o como está).
String? _dateField(DateTime t, _DateNames n, String c, int len) {
  switch (c) {
    case 'd':
      return len == 1 ? '${t.day}' : len == 2 ? _two(t.day) : null;
    case 'M':
      return switch (len) {
        1 => '${t.month}',
        2 => _two(t.month),
        3 => n.monthsShort[t.month - 1],
        4 => n.months[t.month - 1],
        _ => null,
      };
    case 'E':
      return len <= 3 ? n.daysShort[t.weekday - 1] : (len == 4 ? n.days[t.weekday - 1] : null);
    case 'y':
      return len == 2 ? _two(t.year % 100) : '${t.year}';
    case 'H':
      return len == 1 ? '${t.hour}' : len == 2 ? _two(t.hour) : null;
    case 'm':
      return len == 1 ? '${t.minute}' : len == 2 ? _two(t.minute) : null;
    case 's':
      return len == 1 ? '${t.second}' : len == 2 ? _two(t.second) : null;
  }
  return null;
}

final _dateLetter = RegExp('[a-zA-Z]');

/// Os nomes prontos para o padrão de [formatDateTime] (e para a propriedade DateFormat dos rótulos): a data
/// por extenso, com o dia da semana e curta. Constantes de uma classe, e não funções de topo: o runtime não
/// exporta nomes genéricos que um projeto possa já ter (um projeto real tem a sua formatDate).
class TDateFormats {
  const TDateFormats._();

  /// A data por extenso na língua: «8 de novembro de 2026», «November 8, 2026».
  static const long = 'dateLong';

  /// Com o dia da semana e a primeira letra maiúscula: «Quarta-feira, 9 de dezembro».
  static const weekday = 'dateWithWeekday';

  /// O dia e o mês curto em maiúsculas: «8 NOV».
  static const short = 'dateShort';
}

/// A data [t] segundo o [pattern] (o FormatDateTime do Delphi): um dos [TDateFormats], ou `d`, `dd`, `M`, `MM`,
/// `MMM` (mês curto), `MMMM` (por extenso), `E` (dia da semana curto), `EEEE` (por extenso), `y`, `yy`, `H`,
/// `HH`, `m`/`mm`, `s`/`ss`; o texto entre plicas sai tal e qual (duas plicas dão uma) e o que não se
/// reconhece também. Sem [pattern], a data por extenso. A língua é a dada, ou a da aplicação (em português
/// se a aplicação não tiver).
String formatDateTime(DateTime t, [String? pattern, Locale? locale]) {
  final n = _dateNamesFor(locale);
  switch (pattern) {
    case null || TDateFormats.long:
      return _formatDatePattern(t, n.longPattern, n);
    case TDateFormats.weekday:
      return _capitalized(_formatDatePattern(t, n.weekdayPattern, n));
    case TDateFormats.short:
      return _formatDatePattern(t, 'd MMM', n).toUpperCase();
  }
  return _formatDatePattern(t, pattern, n);
}

String _formatDatePattern(DateTime t, String p, _DateNames n) {
  final out = StringBuffer();
  var i = 0;
  while (i < p.length) {
    final c = p[i];
    if (c == "'") {
      if (i + 1 < p.length && p[i + 1] == "'") {
        out.write("'");
        i += 2;
        continue;
      }
      // Um literal: até à plica que fecha (duas seguidas, lá dentro, dão uma); sem ela, até ao fim.
      var j = i + 1;
      while (j < p.length) {
        if (p[j] == "'") {
          if (j + 1 < p.length && p[j + 1] == "'") {
            out.write("'");
            j += 2;
            continue;
          }
          break;
        }
        out.write(p[j]);
        j++;
      }
      i = j + 1;
      continue;
    }
    if (_dateLetter.hasMatch(c)) {
      var j = i;
      while (j < p.length && p[j] == c) {
        j++;
      }
      out.write(_dateField(t, n, c, j - i) ?? p.substring(i, j));
      i = j;
      continue;
    }
    out.write(c);
    i++;
  }
  return out.toString();
}

String _capitalized(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

String intToStr(int v) => v.toString();

int strToInt(String s) => int.parse(s.trim());

int strToIntDef(String s, int def) => int.tryParse(s.trim()) ?? def;

String floatToStr(num v) => v.toString();

double strToFloat(String s) => double.parse(s.trim().replaceAll(',', '.'));

double strToFloatDef(String s, double def) => double.tryParse(s.trim().replaceAll(',', '.')) ?? def;

/// TickerProvider simples para os formulários (TForm.vsync).
class _RadTickerProvider implements TickerProvider {
  const _RadTickerProvider();

  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick, debugLabel: 'DartRAD');
}

// -----------------------------------------------------------------------------
// Automação: app.exe --dartrad-drive guiao.json (só fora de release)
// -----------------------------------------------------------------------------

/// Se esta build tem a automação: true em depuração e em profile, false em release, onde o
/// compilador tira todo o código que está atrás desta constante.
const bool radDriveAvailable = !kReleaseMode;

/// Procura `--dartrad-drive <guião>` (ou `--dartrad-drive=<guião>`) em [args] e, se lá
/// estiver, corre o guião sobre a aplicação e fecha-a no fim com o código de saída: 0 (tudo
/// passou), 1 (um passo falhou) ou 2 (guião ilegível ou inválido). O [Application.run] já
/// chama isto; numa app com `main` próprio, chama `radDrive(args)` antes do `runApp`.
/// Não faz nada numa build de release nem na web.
void radDrive(List<String> args) {
  if (!radDriveAvailable || kIsWeb) return;
  String? file;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--dartrad-drive') file = i + 1 < args.length ? args[i + 1] : '';
    if (args[i].startsWith('--dartrad-drive=')) file = args[i].substring('--dartrad-drive='.length);
  }
  if (file == null) return;
  RadDrive._active = true;
  unawaited(_radDriveFile(file));
}

final List<Future<void> Function()> _radDriveCloseHooks = [];

/// Regista [hook] para correr quando o guião `--dartrad-drive` acaba, antes de o processo sair: é
/// onde um leitor de som ou de vídeo se pára e se liberta (cortado de repente, o plugin do Windows
/// deixa o processo sair com 127). Devolve a função que o tira da lista (para o que for destruído
/// antes). Fora da automação, ou numa build de release, não guarda nada.
void Function() radDriveOnClose(Future<void> Function() hook) {
  if (!radDriveAvailable || kIsWeb) return () {};
  _radDriveCloseHooks.add(hook);
  return () => _radDriveCloseHooks.remove(hook);
}

/// Corre os ganchos de [radDriveOnClose] pela ordem de registo, cada um com o seu [timeout] e todos
/// juntos dentro de [total]; um que falha ou não acaba fica no [log] (começa por `FECHO`) e os
/// seguintes correm na mesma (esgotado o [total], só se esperam 0 ms por cada). A lista fica vazia
/// no fim.
Future<void> radDriveRunCloseHooks({
  required void Function(String line) log,
  Duration timeout = const Duration(seconds: 2),
  Duration total = const Duration(seconds: 5),
}) async {
  final hooks = List.of(_radDriveCloseHooks);
  _radDriveCloseHooks.clear();
  final clock = Stopwatch()..start();
  for (final hook in hooks) {
    final left = total - clock.elapsed;
    final wait = left <= Duration.zero ? Duration.zero : (left < timeout ? left : timeout);
    try {
      await hook().timeout(wait);
    } on TimeoutException {
      log('FECHO um gancho passou o limite de ${wait.inMilliseconds} ms e foi deixado');
    } catch (e) {
      log('FECHO um gancho falhou: $e');
    }
  }
}

Future<void> _radDriveFile(String path) async {
  final file = io.File(path).absolute;
  final sep = io.Platform.pathSeparator;
  final dir = file.parent.path;
  final fileName = file.uri.pathSegments.isEmpty ? 'guiao' : file.uri.pathSegments.last;
  final dot = fileName.lastIndexOf('.');
  final base = dot > 0 ? fileName.substring(0, dot) : fileName;
  // As linhas vão para o stdout e para <guião>.log: o stdout de uma app de janela nem
  // sempre chega a quem a lançou.
  final logFile = io.File('$dir$sep$base.log');
  try {
    logFile.writeAsStringSync('');
  } catch (_) {}
  void log(String line) {
    // ignore: avoid_print
    print(line);
    try {
      logFile.writeAsStringSync('$line\n', mode: io.FileMode.append, flush: true);
    } catch (_) {}
  }

  var code = 2;
  try {
    final String script;
    try {
      script = file.readAsStringSync();
    } catch (e) {
      log('INVALIDO não consigo ler o guião "$path": $e');
      return;
    }
    code = await RadDrive(
      script: script,
      log: log,
      save: (rel, png) async {
        final out = io.File('$dir$sep${rel.replaceAll('/', sep)}');
        out.parent.createSync(recursive: true);
        out.writeAsBytesSync(png, flush: true);
      },
      failShot: '$base.falha.png',
      resize: _radDriveResize,
      onHang: () {
        log('FIM falhou: passou o limite total em tempo de relógio');
        unawaited(radDriveRunCloseHooks(log: log).whenComplete(() => io.exit(1)));
      },
    ).run();
  } finally {
    await radDriveRunCloseHooks(log: log);
    io.exit(code);
  }
}

/// Guarda onde [child] fica na árvore do Flutter (para a automação clicar em itens que não
/// são controlos: destinos da barra de navegação, separadores). Em release devolve [child].
Widget _radPlaced(void Function(BuildContext context) keep, Widget child) => !radDriveAvailable
    ? child
    : Builder(
        builder: (context) {
          keep(context);
          return child;
        },
      );

/// O PowerShell do Windows pelo caminho completo (%SystemRoot%\System32\WindowsPowerShell\v1.0):
/// chamado só pelo nome, o Windows procurava-o também na pasta atual, que pode ser a de um
/// projeto vindo de fora. Fora do Windows, o nome.
String radWindowsPowerShell() {
  if (!io.Platform.isWindows) return 'powershell';
  var root = r'C:\Windows';
  for (final k in const ['SystemRoot', 'windir']) {
    final v = io.Platform.environment[k];
    // Só uma pasta local (não de rede) que tenha mesmo o System32\cmd.exe.
    if (v != null &&
        v.length > 2 &&
        v[1] == ':' &&
        io.File('$v\\System32\\cmd.exe').existsSync()) {
      root = v;
      break;
    }
  }
  return '$root\\System32\\WindowsPowerShell\\v1.0\\powershell.exe';
}

/// Muda a área da janela do Windows onde a app desenha para [w] × [h] píxeis lógicos, com o
/// user32 chamado pelo PowerShell (sem plugin nem dart:ffi, que não compila para a web).
Future<String?> _radDriveResize(double w, double h) async {
  if (!io.Platform.isWindows) return 'resize só existe no Windows';
  final dpr = WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
  final tw = (w * dpr).round(), th = (h * dpr).round();
  const cs =
      'using System;using System.Runtime.InteropServices;public class RadWin{'
      '[StructLayout(LayoutKind.Sequential)]public struct RECT{public int L,T,R,B;}'
      '[DllImport("user32.dll")]public static extern bool GetWindowRect(IntPtr h,out RECT r);'
      '[DllImport("user32.dll")]public static extern bool GetClientRect(IntPtr h,out RECT r);'
      '[DllImport("user32.dll")]public static extern bool SetWindowPos(IntPtr h,IntPtr a,int x,int y,int w,int g,uint f);'
      '[DllImport("user32.dll")]public static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);}';
  // A moldura (janela menos área de desenho) mantém-se; 0x16 = não mover, não mudar a ordem, não ativar.
  final ps =
      "Add-Type -TypeDefinition '$cs';"
      'try{[void][RadWin]::SetThreadDpiAwarenessContext([IntPtr](-4))}catch{};'
      '\$h=(Get-Process -Id ${io.pid}).MainWindowHandle;if(\$h -eq 0){exit 3};'
      '\$o=New-Object RadWin+RECT;\$c=New-Object RadWin+RECT;'
      '[void][RadWin]::GetWindowRect(\$h,[ref]\$o);[void][RadWin]::GetClientRect(\$h,[ref]\$c);'
      'if(-not [RadWin]::SetWindowPos(\$h,[IntPtr]::Zero,0,0,$tw+(\$o.R-\$o.L)-\$c.R,$th+(\$o.B-\$o.T)-\$c.B,0x16)){exit 4}';
  final utf16 = <int>[
    for (final u in ps.codeUnits) ...[u & 0xff, u >> 8],
  ];
  try {
    final r = await io.Process.run(radWindowsPowerShell(), [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-EncodedCommand',
      base64Encode(utf16),
    ]);
    if (r.exitCode == 0) return null;
    return 'não consegui mudar o tamanho da janela (o PowerShell saiu com ${r.exitCode})';
  } catch (e) {
    return 'não consegui mudar o tamanho da janela: $e';
  }
}

class _DriveFail implements Exception {
  _DriveFail(this.message);
  final String message;
}

/// Atrito 6 (1.2): a recusa de uma chave que a app não declarou. A frase é fixa e não repete a chave.
class TAssetNotDeclared implements Exception {
  const TAssetNotDeclared();
  String get message => 'Ficheiro não declarado na app.';
  @override
  String toString() => message;
}

/// O ficheiro da app passa do teto (5 MB de dados, 25 MB de áudio e fontes).
class TAssetTooBig implements Exception {
  const TAssetTooBig();
  String get message => 'O ficheiro da app é grande demais.';
  @override
  String toString() => message;
}

/// Os ficheiros da app que não são imagens (áudio, dados, documentos, fontes), como `assets/data/a.json`.
/// O main.dart gerado chama [declare] com a lista fechada do projeto; [text] e [bytes] só servem chaves dessa
/// lista (confere-se a chave antes de qualquer leitura), nunca um caminho que o utilizador da app escreva.
///
///   final dados = jsonDecode(await TAssets.text('assets/data/horarios.json'));
class TAssets {
  TAssets._();

  static Set<String> _declared = const {};

  /// A forma de uma chave: `assets/<pasta>/<até 3 níveis>` só com letras, dígitos, `.`, `_` e `-`.
  static final RegExp _shape = RegExp(r'^assets/(audio|data|fonts|docs)(/[A-Za-z0-9_-][A-Za-z0-9._-]{0,63}){1,3}$');

  static const int maxTextBytes = 5 * 1024 * 1024;
  static const int maxBinaryBytes = 25 * 1024 * 1024;

  /// Fixa a lista fechada (troca a anterior); o que não tem a forma de uma chave é ignorado. É público: quem
  /// o chama no código da própria app pode alargar a lista (fronteira do programador; o main.dart gerado só
  /// declara o que o projeto lista).
  static void declare(List<String> keys) {
    _declared = Set.unmodifiable({for (final k in keys) if (_shape.hasMatch(k)) k});
  }

  static bool isDeclared(String key) => _shape.hasMatch(key) && _declared.contains(key);

  static Future<ByteData> _load(String key, AssetBundle? bundle, int cap) async {
    if (!isDeclared(key)) throw const TAssetNotDeclared();
    final data = await (bundle ?? rootBundle).load(key);
    if (data.lengthInBytes > cap) throw const TAssetTooBig();
    return data;
  }

  /// O texto (utf-8) de um ficheiro declarado, até [maxTextBytes]. Utf-8 inválido dá [FormatException]. O teto
  /// confere-se depois de o pacote carregar o ficheiro (já está em memória): limita o que a app recebe, não a leitura.
  static Future<String> text(String key, {AssetBundle? bundle}) async {
    final d = await _load(key, bundle, maxTextBytes);
    return utf8.decode(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
  }

  /// Os bytes de um ficheiro declarado: até 25 MB em áudio e fontes, 5 MB nos restantes.
  static Future<Uint8List> bytes(String key, {AssetBundle? bundle}) async {
    final binary = RegExp(r'\.(ttf|otf|mp3|wav|ogg|m4a)$', caseSensitive: false).hasMatch(key);
    final d = await _load(key, bundle, binary ? maxBinaryBytes : maxTextBytes);
    return Uint8List.fromList(d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes));
  }
}

/// O motor da automação: corre um guião (JSON) sobre a aplicação que está no ecrã. Quem o
/// usa é o [radDrive]; fica público para se poder correr em testes.
///
/// O guião é uma lista de passos, ou `{"timeout": ms, "steps": [...]}`. Cada passo é um
/// objeto com uma ação: `{"click": "Button1"}`, `{"type": {"Edit1": "texto"}}`,
/// `{"wait": 500}`, `{"waitFor": "Label1"}`, `{"expect": {"Label1.caption": "Olá"}}`,
/// `{"screenshot": "ecra.png"}`, `{"dialog": "OK"}`, `{"resize": [360, 800]}`, `{"close": true}`;
/// `waitFor`, `expect`, `dialog` e `resize` aceitam `"timeout"` em milissegundos. Um nome sem
/// formulário procura-se no formulário de cima e depois nos outros abertos; `Form2.Button1`
/// escolhe o formulário.
class RadDrive {
  RadDrive({
    required this.script,
    required this.log,
    required this.save,
    this.failShot = 'falha.png',
    this.onHang,
    this.resize,
    Future<void> Function(Duration d)? pause,
    Future<Uint8List?> Function()? capture,
  }) : _pause = pause ?? Future<void>.delayed,
       _capture = capture ?? _captureApp;

  /// O texto do guião (JSON).
  final String script;

  /// Recebe uma linha por passo (`ok 1 click Button1`, `FALHOU 2 …`) e a linha final.
  final void Function(String line) log;

  /// Grava uma captura (PNG) em [path], relativo à pasta do guião.
  final Future<void> Function(String path, Uint8List png) save;

  /// Nome da captura tirada quando um passo falha.
  final String failShot;

  /// Chamado se o guião passar do limite total em tempo de relógio (a app está presa).
  final void Function()? onHang;

  /// Muda a área da janela onde a app desenha para [width] × [height] (píxeis lógicos).
  /// Devolve null se pediu ao sistema, ou o motivo por que não consegue.
  final Future<String?> Function(double width, double height)? resize;

  final Future<void> Function(Duration d) _pause;
  final Future<Uint8List?> Function() _capture;

  static bool _active = false;
  static final GlobalKey _shotKey = GlobalKey(debugLabel: 'dartrad-drive');
  static int _pointer = 9000;

  static const _ops = [
    'click',
    'type',
    'scroll',
    'wait',
    'waitFor',
    'expect',
    'screenshot',
    'dialog',
    'resize',
    'select',
    'menu',
    'close',
  ];

  /// Limite por omissão de waitFor (ms) e limite total do guião (ms).
  static const int defaultWait = 5000, defaultTotal = 120000;

  int _elapsed = 0;
  int _total = defaultTotal;

  /// Corre o guião. Devolve 0 (tudo passou), 1 (um passo falhou) ou 2 (guião inválido).
  Future<int> run() async {
    final List<({String op, Object? arg, int? timeout})> steps;
    try {
      steps = _parse();
    } on FormatException catch (e) {
      log('INVALIDO ${e.message}');
      return 2;
    }
    _active = true;
    final hang = onHang == null ? null : Timer(Duration(milliseconds: _total + 15000), onHang!);
    try {
      for (var i = 0; i < steps.length; i++) {
        final s = steps[i];
        final what = '${i + 1} ${s.op}${_describe(s.op, s.arg)}';
        try {
          if (i == 0) await _settle(); // o primeiro desenho da app
          await _step(s.op, s.arg, s.timeout);
          log('ok $what');
        } catch (e) {
          // Um expect com várias falhas traz uma por linha.
          '${e is _DriveFail ? e.message : e}'
              .split('\n')
              .asMap()
              .forEach((n, l) => log(n == 0 ? 'FALHOU $what: $l' : l));
          try {
            final png = await _capture();
            if (png != null) await save(failShot, png);
          } catch (_) {}
          log('FIM falhou');
          return 1;
        }
        if (s.op == 'close') break;
      }
      log('FIM ok');
      return 0;
    } finally {
      hang?.cancel();
    }
  }

  String _describe(String op, Object? arg) => switch (op) {
    'close' => '',
    'type' || 'expect' || 'scroll' || 'select' => ' ${(arg as Map).keys.join(', ')}',
    'resize' => ' ${(arg as List).map(_show).join(' × ')}',
    _ => ' $arg',
  };

  // ---- Ler e validar o guião (antes de correr seja o que for) ----------------

  List<({String op, Object? arg, int? timeout})> _parse() {
    final Object? json;
    try {
      json = jsonDecode(script);
    } on FormatException catch (e) {
      throw FormatException('o guião não é JSON válido: ${e.message}');
    }
    Object? list = json;
    if (json is Map && json['steps'] is List) {
      list = json['steps'];
      final t = json['timeout'];
      if (t != null) {
        if (t is! num || t <= 0) throw const FormatException('"timeout" do guião: um número de milissegundos');
        _total = t.toInt();
      }
    }
    if (list is! List) {
      throw const FormatException('o guião tem de ser uma lista de passos, ou {"timeout": ms, "steps": [...]}');
    }
    final out = <({String op, Object? arg, int? timeout})>[];
    for (var i = 0; i < list.length; i++) {
      Never bad(String why) => throw FormatException('passo ${i + 1}: $why');
      final s = list[i];
      if (s is! Map) bad('tem de ser um objeto, por exemplo {"click": "Button1"}');
      final keys = [
        for (final k in s.keys)
          if (k != 'timeout') '$k',
      ];
      if (keys.length != 1 || !_ops.contains(keys.single)) {
        bad('tem de ter uma só ação (${_ops.join(', ')}); tem: ${keys.join(', ')}');
      }
      final op = keys.single;
      final arg = s[op];
      final t = s['timeout'];
      if (t != null && (t is! num || t < 0)) bad('"timeout": um número de milissegundos');
      bool texts(Object? m) => m is Map && m.isNotEmpty && m.keys.every((k) => k is String && k.isNotEmpty);
      switch (op) {
        case 'click' || 'waitFor' || 'dialog' || 'menu':
          if (arg is! String || arg.isEmpty) bad('"$op" pede um texto (o nome)');
        case 'select':
          if (!texts(arg) || !(arg as Map).values.every((v) => (v is String && v.isNotEmpty) || (v is int && v >= 0))) {
            bad('"select" pede {"Nome": "texto da opção"} ou {"Nome": posição a contar de 0}');
          }
        case 'wait':
          if (arg is! num || arg < 0) bad('"wait" pede um número de milissegundos');
        case 'close':
          if (arg != true) bad('"close" pede true');
        case 'type':
          if (!texts(arg) || !(arg as Map).values.every((v) => v is String)) {
            bad('"type" pede {"Nome": "texto"}');
          }
        case 'scroll':
          if (!texts(arg) || !(arg as Map).values.every((v) => v is num)) {
            bad('"scroll" pede {"Nome": píxeis} (positivo desce, negativo sobe)');
          }
        case 'expect':
          if (!texts(arg) || !(arg as Map).keys.every((k) => (k as String).indexOf('.') > 0 && !k.endsWith('.'))) {
            bad('"expect" pede {"Nome.propriedade": valor}');
          }
        case 'resize':
          if (arg is! List || arg.length != 2 || !arg.every((v) => v is num && v > 0)) {
            bad('"resize" pede [largura, altura] em píxeis');
          }
        case 'screenshot':
          final parts = arg is String ? arg.split(RegExp(r'[/\\]')) : const <String>[];
          if (arg is! String ||
              arg.isEmpty ||
              arg.contains(':') ||
              parts.first.isEmpty ||
              parts.any((x) => x == '..' || x.isEmpty)) {
            bad('"screenshot" pede um caminho dentro da pasta do guião (sem caminhos absolutos nem "..")');
          }
      }
      out.add((op: op, arg: arg, timeout: (t as num?)?.toInt()));
    }
    return out;
  }

  // ---- Os passos -------------------------------------------------------------

  Future<void> _step(String op, Object? arg, int? timeout) async {
    switch (op) {
      case 'click':
        await _click(arg as String);
      case 'type':
        for (final e in (arg as Map).entries) {
          await _type(e.key as String, e.value as String);
        }
      case 'scroll':
        for (final e in (arg as Map).entries) {
          await _scroll(e.key as String, (e.value as num).toDouble());
        }
      case 'select':
        for (final e in (arg as Map).entries) {
          await _select(e.key as String, e.value as Object);
        }
      case 'menu':
        await _menu(arg as String);
      case 'wait':
        await _wait((arg as num).toInt());
      case 'waitFor':
        await _retry(timeout ?? defaultWait, () async => _box(_find(arg as String), arg));
      case 'expect':
        await _retry(timeout ?? 0, () async {
          // Verifica todas e diz todas as que falharam.
          final bad = <String>[];
          for (final e in (arg as Map).entries) {
            try {
              _expect(e.key as String, e.value);
            } on _DriveFail catch (x) {
              bad.add(x.message);
            }
          }
          if (bad.length == 1) throw _DriveFail(bad.single);
          if (bad.isNotEmpty) throw _DriveFail('${bad.length} falharam\n  ${bad.join('\n  ')}');
        });
      case 'screenshot':
        final png = await _capture();
        if (png == null) throw _DriveFail('não consegui tirar a captura');
        await save((arg as String).replaceAll(r'\', '/'), png);
      case 'dialog':
        await _retry(timeout ?? defaultWait, () => _dialog(arg as String));
      case 'resize':
        final w = ((arg as List)[0] as num).toDouble(), h = (arg[1] as num).toDouble();
        final why = resize == null ? 'aqui não há como mudar o tamanho da janela (só no Windows)' : await resize!(w, h);
        if (why != null) throw _DriveFail(why);
        // Espera que a app tenha mesmo esse tamanho (o sistema pode não deixar: há larguras mínimas).
        final start = _elapsed;
        while (true) {
          final v = WidgetsBinding.instance.platformDispatcher.views.first;
          final now = v.physicalSize / v.devicePixelRatio;
          if ((now.width - w).abs() <= 1.5 && (now.height - h).abs() <= 1.5) break;
          if (_elapsed - start >= (timeout ?? defaultWait)) {
            throw _DriveFail('a janela ficou com ${now.width.round()} × ${now.height.round()}');
          }
          await _wait(50);
        }
        await _settle();
      case 'close':
        break;
    }
  }

  /// Espera [ms] (conta para o limite total).
  Future<void> _wait(int ms) async {
    if (_elapsed + ms > _total) {
      _elapsed = _total;
      throw _DriveFail('passou o limite total de $_total ms');
    }
    _elapsed += ms;
    await _pause(Duration(milliseconds: ms));
  }

  /// Espera que a app acabe de desenhar (animações, mudanças de página), até 1 s.
  Future<void> _settle() async {
    for (var i = 0; i < 20; i++) {
      await _wait(50);
      if (!WidgetsBinding.instance.hasScheduledFrame) return;
    }
  }

  /// Tenta [body] até dar certo ou passarem [timeout] ms.
  Future<void> _retry(int timeout, Future<void> Function() body) async {
    final start = _elapsed;
    while (true) {
      try {
        return await body();
      } on _DriveFail catch (e) {
        if (timeout == 0) rethrow;
        if (_elapsed - start >= timeout) throw _DriveFail('passaram $timeout ms: ${e.message}');
      }
      await _wait(50);
    }
  }

  /// O componente com o nome [name]. `Form2.Button1` escolhe o formulário; só `Button1`
  /// procura no formulário de cima e depois nos outros abertos (o que hospeda este num
  /// TFormHost, os de baixo), onde tem de haver um só.
  TComponent _find(String name) {
    final forms = Application._openForms.toList();
    bool same(String a, String b) => a.toLowerCase() == b.toLowerCase();
    String label(TForm f) => f.name.isEmpty ? '(sem nome)' : f.name;
    final dot = name.indexOf('.');
    if (dot > 0) {
      for (final f in forms.reversed) {
        if (same(f.name, name.substring(0, dot))) {
          final c = f.findComponent(name.substring(dot + 1));
          if (c != null) return c;
          break;
        }
      }
    } else if (forms.isNotEmpty) {
      final top = forms.last.findComponent(name);
      if (top != null) return top;
      final others = <TForm, TComponent>{};
      for (final f in forms.take(forms.length - 1)) {
        final c = f.findComponent(name);
        if (c != null) others[f] = c;
      }
      if (others.length == 1) return others.values.single;
      if (others.length > 1) {
        throw _DriveFail(
          '"$name" existe em mais de um formulário; escreve ${others.keys.map((f) => '${label(f)}.$name').join(' ou ')}',
        );
      }
      for (final f in forms.reversed) {
        if (same(f.name, name)) return f;
      }
    }
    final open = forms.isEmpty ? '(nenhum)' : forms.map(label).join(', ');
    throw _DriveFail('não encontro "$name"; formulários abertos: $open');
  }

  /// O sítio do componente no ecrã (falha se não estiver lá: escondido, noutra página…). Com
  /// [tap], o sítio onde se toca: numa página de um TPageControl é o separador dela.
  (BuildContext, RenderBox) _box(TComponent c, String name, {bool tap = false}) {
    final ctx = tap && c is TTabSheet ? c._tabPlace : (c is TForm ? c._ctx : c._place);
    final ro = ctx != null && ctx.mounted ? ctx.findRenderObject() : null;
    if (ctx == null || ro is! RenderBox || !ro.attached || !ro.hasSize || ro.size.isEmpty) {
      throw _DriveFail('"$name" não está no ecrã (escondido, noutra página ou não é visual)');
    }
    return (ctx, ro);
  }

  /// Um toque verdadeiro (ponteiro em baixo e em cima) no centro de [box]. Falha se o toque
  /// não lhe chegar, como falharia uma pessoa.
  Future<void> _tap(RenderBox box, String name) async {
    final pos = _reach(box, name);
    final id = ++_pointer;
    WidgetsBinding.instance.handlePointerEvent(PointerDownEvent(pointer: id, position: pos));
    await _wait(50);
    WidgetsBinding.instance.handlePointerEvent(PointerUpEvent(pointer: id, position: pos));
    await _settle();
  }

  /// O centro de [box] no ecrã (ou o do conteúdo, se o componente encolher e não encher a
  /// caixa), se um toque lá chegar a ele; senão falha (tapado por uma caixa aberta, desligado
  /// ou fora do ecrã), como falharia uma pessoa.
  Offset _reach(RenderBox box, String name) {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    bool reaches(Object target) {
      for (RenderObject? r = target is RenderObject ? target : null; r != null; r = r.parent) {
        if (identical(r, box)) return true;
      }
      return false;
    }

    Offset centre(RenderBox b) => MatrixUtils.transformRect(b.getTransformTo(null), Offset.zero & b.size).center;
    bool hits(Offset pos) {
      final hit = HitTestResult();
      WidgetsBinding.instance.hitTestInView(hit, pos, view.viewId);
      return hit.path.any((e) => reaches(e.target));
    }

    final pos = centre(box);
    if (hits(pos)) return pos;
    // Um componente que encolhe ao conteúdo (TSegmentedButton, TChip) não enche a caixa: o
    // toque vai ao centro do conteúdo, a primeira caixa mais pequena lá dentro.
    for (final inner in _innerBoxes(box)) {
      final p = centre(inner);
      if (hits(p)) return p;
    }
    throw _DriveFail(
      'o toque em (${pos.dx.round()}, ${pos.dy.round()}) não chega a $name: está tapado, desligado ou fora do ecrã',
    );
  }

  /// As caixas de dentro de [box] que não o enchem, das de fora para as de dentro, até
  /// [_innerDepth] níveis. Só desce enquanto cada caixa tem uma filha só: num Row ou num Stack
  /// pára, para não tocar numa parte (o avatar, o botão de apagar, o fundo) em vez do todo.
  static const _innerDepth = 12;
  List<RenderBox> _innerBoxes(RenderBox box) {
    final found = <RenderBox>[];
    RenderObject? r = box;
    for (var i = 0; i < _innerDepth && r != null; i++) {
      final kids = <RenderObject>[];
      r.visitChildren(kids.add);
      if (kids.length != 1) break;
      r = kids.single;
      if (r is RenderBox && r.hasSize && !r.size.isEmpty && r.size != box.size) found.add(r);
    }
    return found;
  }

  /// Roda a roda do rato [dy] píxeis (positivo desce) com o cursor no meio do componente [name]:
  /// o mesmo evento que o Windows manda, por isso desliza quem estiver por baixo do cursor.
  Future<void> _scroll(String name, double dy) async {
    final (_, box) = _box(_find(name), name);
    final pos = MatrixUtils.transformRect(box.getTransformTo(null), Offset.zero & box.size).center;
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final hit = HitTestResult();
    WidgetsBinding.instance.hitTestInView(hit, pos, view.viewId);
    if (hit.path.isEmpty) throw _DriveFail('a roda em (${pos.dx.round()}, ${pos.dy.round()}) não chega a "$name"');
    WidgetsBinding.instance.handlePointerEvent(
      PointerScrollEvent(
        kind: PointerDeviceKind.mouse,
        device: ++_pointer,
        position: pos,
        scrollDelta: Offset(0, dy),
        viewId: view.viewId,
      ),
    );
    await _settle();
  }

  Future<void> _click(String name) async {
    final (ctx, _) = _box(_find(name), name, tap: true);
    // Dentro de uma área que desliza, traz o componente para a vista (só se for preciso).
    if (Scrollable.maybeOf(ctx) != null) {
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        await Scrollable.ensureVisible(ctx, alignmentPolicy: policy);
      }
      await _settle();
    }
    await _tap(_box(_find(name), name, tap: true).$2, '"$name"');
  }

  /// Escolhe o item de menu [name] (de um TMainMenu ou de um TPopupMenu): corre o OnClick dele,
  /// como quem o escolhe. Falha se ele, ou um item acima dele, estiver escondido ou desligado.
  Future<void> _menu(String name) async {
    final c = _find(name);
    if (c is! TMenuItem) throw _DriveFail('"$name" não é um item de menu (é ${c.className})');
    if (c.caption == '-') throw _DriveFail('"$name" é um separador');
    if (c.items.isNotEmpty) throw _DriveFail('"$name" tem subitens: abre-se, não se escolhe (escolhe um deles)');
    TComponent? root = c;
    while (root is TMenuItem) {
      root = root.parent;
    }
    // Uma caixa ou outro formulário por cima tapa o menu, como tapa um toque.
    final form = _formOf(root);
    final ctx = form?._ctx;
    if (ctx != null && ctx.mounted && ModalRoute.of(ctx)?.isCurrent == false) {
      throw _DriveFail('o menu de "$name" está tapado por uma caixa ou por outro formulário');
    }
    // Como ao abrir o menu: o OnPopup corre antes (e pode ligar, desligar ou esconder itens).
    if (root is TPopupMenu) root.onPopup?.call(root);
    for (TComponent? o = c; o is TMenuItem; o = o.parent) {
      final what = identical(o, c) ? '"$name"' : '"$name" está dentro de "${o.name.isEmpty ? o.caption : o.name}", que';
      if (!o.visible) throw _DriveFail('$what está escondido');
      if (!o.enabled) throw _DriveFail('$what está desligado');
    }
    c.click();
    await _settle();
  }

  /// O formulário onde [c] está (subindo pelos pais), ou null.
  static TForm? _formOf(TComponent? c) {
    for (TComponent? o = c; o != null; o = o.parent) {
      if (o is TForm) return o;
    }
    return null;
  }

  /// Escolhe em [name] a opção [which]: o texto dela (sem diferença de maiúsculas, se só uma
  /// servir) ou a posição, a contar de 0. Com os mesmos eventos que o toque de uma pessoa.
  Future<void> _select(String name, Object which) async {
    final c = _find(name);
    _box(c, name); // tem de estar no ecrã
    final labels = switch (c) {
      TListView() => [for (final it in c.effectiveItems) it.title],
      TListBox() => c.items.items,
      TComboBox() => c.items.items,
      TRadioGroup() => c.items.items,
      TSegmentedButton() => c.items.items,
      _ => throw _DriveFail(
        '"$name" (${c.className}) não tem itens para escolher: o "select" serve para TListView, TListBox, '
        'TComboBox, TRadioGroup e TSegmentedButton',
      ),
    };
    if (c is TControl && !c.enabled) throw _DriveFail('"$name" está desligado');
    _reach(_box(c, name).$2, '"$name"'); // uma caixa aberta por cima tapa-o, como a um toque
    final i = _option(labels, which, name);
    switch (c) {
      case TListView():
        if (!c.hasTapAction) throw _DriveFail('"$name" não reage a toques (não tem OnItemClick)');
        if (!c.effectiveItems[i].enabled) throw _DriveFail('a opção "${labels[i]}" de "$name" está desligada');
        c.itemTapped(i);
      case TListBox():
        c.itemIndex = i;
        c.click();
      case TRadioGroup():
        c.itemIndex = i;
        c.click();
      case TComboBox():
        if (c.itemIndex != i) {
          c.itemIndex = i;
          c.onChange?.call(c);
        }
      case TSegmentedButton():
        c._choose(i);
    }
    await _settle();
  }

  /// A posição de [which] em [labels]: o número dado, o texto igual, ou o único igual sem
  /// diferença de maiúsculas.
  int _option(List<String> labels, Object which, String name) {
    String some() => labels.take(12).map((l) => '"$l"').join(', ') + (labels.length > 12 ? '…' : '');
    if (which is int) {
      if (which < labels.length) return which;
      throw _DriveFail('"$name" não tem a posição $which (tem ${labels.length}: ${some()})');
    }
    final text = '$which';
    final exact = labels.indexOf(text);
    if (exact >= 0) return exact;
    final loose = [
      for (var i = 0; i < labels.length; i++)
        if (labels[i].toLowerCase() == text.toLowerCase()) i,
    ];
    if (loose.length == 1) return loose.single;
    throw _DriveFail('"$name" não tem a opção "$text"; tem: ${labels.isEmpty ? '(nenhuma)' : some()}');
  }

  Future<void> _type(String name, String text) async {
    await _click(name); // dá-lhe o foco, como quem toca na caixa
    final (ctx, _) = _box(_find(name), name);
    EditableTextState? editor;
    void visit(Element e) {
      if (editor != null) return;
      if (e is StatefulElement && e.state is EditableTextState) {
        editor = e.state as EditableTextState;
        return;
      }
      e.visitChildren(visit);
    }

    (ctx as Element).visitChildren(visit);
    final ed = editor;
    if (ed == null) throw _DriveFail('"$name" não é uma caixa de texto');
    // O mesmo caminho do teclado: passa pelos formatadores e corre o OnChange.
    ed.updateEditingValue(
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );
    await _settle();
  }

  void _expect(String key, Object? expected) {
    final dot = key.lastIndexOf('.');
    final name = key.substring(0, dot), prop = key.substring(dot + 1);
    final actual = _show(_read(_find(name), name, prop));
    final want = _show(expected);
    if (actual != want) throw _DriveFail('$key devia ser ${jsonEncode(want)}, está ${jsonEncode(actual)}');
  }

  /// Lê uma propriedade pelo nome: as mais usadas pelos seus getters (com os valores por
  /// omissão e a tradução), as outras se já tiverem sido mudadas.
  Object? _read(TComponent c, String name, String prop) {
    final dynamic d = c;
    final p = prop.toLowerCase();
    try {
      switch (p) {
        case 'caption':
          return d.caption;
        case 'text':
          return d.text;
        case 'checked':
          return d.checked;
        case 'visible':
          return d.visible;
        case 'enabled':
          return d.enabled;
        case 'itemindex':
          return d.itemIndex;
        case 'position':
          return d.position;
        case 'activepageindex':
          return d.activePageIndex;
        case 'datetext':
          return d.dateText;
        case 'timetext':
          return d.timeText;
        case 'hint':
          return d.hint;
        case 'count':
          // Quantos itens mostra: os de uma lista (Items), as linhas de um TMemo.
          if (c is TListView) return c.effectiveItems.length;
          final Object? list = c is TMemo ? c.lines : d.items;
          return list is TStrings ? list.count : (list as Iterable).length;
        case 'name':
          return c.name;
      }
    } on NoSuchMethodError {
      throw _DriveFail('"$name" (${c.className}) não tem a propriedade $prop');
    }
    for (final e in c._p.entries) {
      if (e.key.toLowerCase() == p) return e.value;
    }
    throw _DriveFail(
      'não sei ler $name.$prop: leio caption, text, checked, visible, enabled, itemIndex, position, hint, '
      'count, activePageIndex, dateText, timeText, name e as propriedades que já foram mudadas',
    );
  }

  /// Um valor como texto, para comparar: 3.0 e 3 são iguais, uma cor é #AARRGGBB.
  static String _show(Object? v) {
    if (v == null) return '';
    if (v is num && v.isFinite && v == v.roundToDouble()) return '${v.round()}';
    if (v is Color) return '#${v.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';
    if (v is Enum) return v.name;
    return '$v';
  }

  /// Clica no botão com o texto [text] da caixa aberta (showMessage, confirmDlg,
  /// TColorDialog…): as caixas do runtime não têm nomes de componente.
  Future<void> _dialog(String text) async {
    final want = text.trim().toLowerCase();
    Element? found;
    void visit(Element e) {
      final w = e.widget;
      if (w is Text &&
          (w.data ?? '').trim().toLowerCase() == want &&
          e.findAncestorWidgetOfExactType<Dialog>() != null) {
        found = e; // fica o último: o da caixa de cima
      }
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    final ro = found?.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) {
      throw _DriveFail('não há nenhuma caixa aberta com o botão "$text"');
    }
    await _tap(ro, 'o botão "$text"');
  }

  /// A imagem (PNG) do que a app está a desenhar: só o conteúdo Flutter, sem a moldura da
  /// janela nem as caixas do sistema.
  static Future<Uint8List?> _captureApp() async {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final ro = _shotKey.currentContext?.findRenderObject();
    ui.Image? image;
    if (ro is RenderRepaintBoundary) {
      image = await ro.toImage(pixelRatio: view.devicePixelRatio);
    } else {
      // App com MaterialApp próprio (sem o RadApp): só em depuração.
      final rv = RendererBinding.instance.renderViews.first;
      final layer = rv.debugLayer;
      if (layer is OffsetLayer) {
        image = await layer.toImage(
          Offset.zero & (view.physicalSize / view.devicePixelRatio),
          pixelRatio: view.devicePixelRatio,
        );
      }
    }
    final data = await image?.toByteData(format: ui.ImageByteFormat.png);
    image?.dispose();
    return data?.buffer.asUint8List();
  }
}
