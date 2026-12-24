// Os ícones próprios dos componentes (m6-plataformas-1-3-3: fatia 1, as páginas Standard e Data; fatia
// 2, as páginas Additional, Layout e System, os filhos TMenuItem, TNavItem e TTabSheet, e o TForm).
// Pictogramas nossos, desenhados com traços numa grelha de 24 × 24, em duas cores: o traço (a cor do
// ícone) e o realce (a do tema). Sem letras de fonte, para não dependerem dela. Um tipo sem
// pictograma usa o ícone do Material de antes (o radIcons).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'registry_ui.dart';

/// Desenha um pictograma na grelha de 24 × 24: [g] tem o traço e o realce.
typedef _Glyph = void Function(_Pen g);

/// O lápis de um pictograma: formas na grelha de 24 × 24, a traço ou a cheio, na cor do traço ou na do
/// realce.
class _Pen {
  _Pen(this.canvas, this.ink, this.accent);
  final Canvas canvas;
  final Color ink;
  final Color accent;

  Paint _paint(bool accent, bool fill) => Paint()
    ..color = accent ? this.accent : ink
    ..style = fill ? PaintingStyle.fill : PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  void rect(double x, double y, double w, double h, {double r = 1.5, bool accent = false, bool fill = false}) =>
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)), _paint(accent, fill));

  void line(double x1, double y1, double x2, double y2, {bool accent = false}) =>
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _paint(accent, false));

  void circle(double cx, double cy, double r, {bool accent = false, bool fill = false}) =>
      canvas.drawCircle(Offset(cx, cy), r, _paint(accent, fill));

  void poly(List<double> xy, {bool close = false, bool accent = false, bool fill = false}) {
    final path = Path()..moveTo(xy[0], xy[1]);
    for (var i = 2; i < xy.length; i += 2) {
      path.lineTo(xy[i], xy[i + 1]);
    }
    if (close) path.close();
    canvas.drawPath(path, _paint(accent, fill));
  }

  /// Linhas de texto, de [x] a [x2], nas alturas [ys].
  void lines(double x, double x2, List<double> ys, {bool accent = false}) {
    for (final y in ys) {
      line(x, y, x2, y, accent: accent);
    }
  }

  /// Um cilindro pequeno (dados) com o canto superior esquerdo em ([x], [y]) e largura [w], no realce.
  void db(double x, double y, double w) {
    final h = w * 1.1, ry = w * 0.22;
    final p = _paint(true, true);
    canvas.drawRect(Rect.fromLTWH(x, y + ry, w, h - ry), p);
    canvas.drawOval(Rect.fromLTWH(x, y + h - ry, w, ry * 2), p);
    canvas.drawOval(Rect.fromLTWH(x, y, w, ry * 2), Paint()..color = ink.withValues(alpha: 0.35));
  }

  /// Uma grelha (tabela) de [x], [y], [w] × [h], com a linha de cabeçalho no realce.
  void grid(double x, double y, double w, double h) {
    rect(x, y, w, h * 0.3, r: 1, accent: true, fill: true);
    rect(x, y, w, h);
    line(x, y + h * 0.65, x + w, y + h * 0.65);
    line(x + w / 3, y + h * 0.3, x + w / 3, y + h);
    line(x + 2 * w / 3, y + h * 0.3, x + 2 * w / 3, y + h);
  }

  /// O "A" do texto, de traços.
  void letterA(double x, double y, double w, double h) {
    poly([x, y + h, x + w / 2, y, x + w, y + h]);
    line(x + w * 0.22, y + h * 0.66, x + w * 0.78, y + h * 0.66, accent: true);
  }

  /// Um campo de texto com o cursor.
  void field(double x, double y, double w, double h) {
    rect(x, y, w, h);
    line(x + 3.5, y + 2.5, x + 3.5, y + h - 2.5, accent: true);
  }
}

/// Os pictogramas, por tipo.
final Map<String, _Glyph> _glyphs = {
  // ---- Standard ----
  'TMainMenu': (g) {
    g.rect(3, 4, 18, 4, accent: true, fill: true);
    g.rect(5, 9, 10, 11);
    g.lines(7.5, 12.5, [12.5, 16]);
  },
  'TPopupMenu': (g) {
    g.rect(6, 4, 14, 16);
    g.lines(9, 17, [8.5, 12, 15.5]);
    g.poly([3, 3, 3, 9, 5, 7.5, 6.5, 10], accent: true);
  },
  'TStatusBar': (g) {
    g.rect(3, 5, 18, 14);
    g.line(3, 14, 21, 14, accent: true);
    g.line(10, 14, 10, 19);
    g.line(15, 14, 15, 19);
  },
  'TLabel': (g) => g.letterA(6, 5, 12, 14),
  'TActionList': (g) {
    g.lines(12, 21, [5, 12, 19]);
    g.poly([7, 3, 2, 13, 6, 13, 4, 21, 10, 10, 6, 10], close: true, accent: true, fill: true);
  },
  'TButton': (g) {
    g.rect(3, 7, 18, 10, r: 3);
    g.line(8, 12, 16, 12, accent: true);
  },
  'TIcon': (g) {
    final pts = <double>[];
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? 8.5 : 3.8;
      pts
        ..add(12 + r * math.cos(a))
        ..add(12.5 + r * math.sin(a));
    }
    g.poly(pts, close: true);
    g.circle(12, 12.5, 1.8, accent: true, fill: true);
  },
  'TIconButton': (g) {
    g.circle(12, 12, 8.5);
    g.line(12, 8, 12, 16, accent: true);
    g.line(8, 12, 16, 12, accent: true);
  },
  'TMaskEdit': (g) {
    g.rect(2, 6, 20, 12);
    g.line(5, 14, 9, 14, accent: true);
    g.line(11, 12, 13, 12);
    g.line(15, 14, 19, 14, accent: true);
  },
  'TEdit': (g) => g.field(3, 8, 18, 8),
  'TMemo': (g) {
    g.rect(3, 4, 18, 16);
    g.lines(6, 18, [8, 11, 14]);
    g.line(6, 17, 12, 17, accent: true);
  },
  'TCalendar': (g) {
    g.rect(3, 5, 18, 16);
    g.line(3, 10, 21, 10);
    g.line(7, 3, 7, 7);
    g.line(17, 3, 17, 7);
    g.rect(11, 13, 4, 4, accent: true);
  },
  'TDateEdit': (g) {
    g.rect(4, 6, 16, 14);
    g.line(4, 10, 20, 10);
    g.line(8, 4, 8, 7.5);
    g.line(16, 4, 16, 7.5);
    g.rect(13, 13, 4, 4, r: 0.8, accent: true, fill: true);
  },
  'TTimeEdit': (g) {
    g.circle(12, 12, 8.5);
    g.line(12, 12, 12, 7, accent: true);
    g.line(12, 12, 15.5, 14, accent: true);
  },
  'TCheckGroup': (g) {
    for (final y in [4.0, 14.0]) {
      g.rect(3, y, 6, 6, r: 1);
      g.line(13, y + 3, 21, y + 3);
    }
    g.poly([5, 6, 7, 8, 11, 3], accent: true);
  },
  'TCheckBox': (g) {
    g.rect(4, 4, 16, 16, r: 3);
    g.poly([8, 12, 11, 15, 16.5, 9], accent: true);
  },
  'TListTile': (g) {
    g.rect(3, 6, 18, 12, r: 2);
    g.circle(8, 12, 2.5, accent: true, fill: true);
    g.line(12, 10, 18, 10);
    g.line(12, 14, 16, 14);
  },
  'TComboBox': (g) {
    g.rect(3, 8, 18, 8);
    g.line(14, 9, 14, 15);
    g.poly([15.8, 11, 19.2, 11, 17.5, 13.5], close: true, accent: true, fill: true);
  },
  'TListBox': (g) {
    g.rect(4, 3, 16, 18);
    g.rect(5.5, 9.5, 13, 3.4, r: 0.8, accent: true, fill: true);
    g.lines(7, 17, [7, 15.5, 18.5]);
  },
  'TSplitter': (g) {
    g.rect(3, 4, 18, 16);
    g.line(10, 4, 10, 20, accent: true);
    g.line(13, 4, 13, 20, accent: true);
  },
  'TPanel': (g) {
    g.rect(3, 5, 18, 14);
    g.rect(6, 8, 12, 8, accent: true);
  },
  'TAnimatedPanel': (g) {
    g.rect(7, 4, 14, 16, r: 2);
    g.line(2, 9, 5, 9);
    g.line(3, 13, 5, 13);
    g.line(4, 17, 5, 17);
    g.poly([12, 8, 17.5, 12, 12, 16, 12, 8], accent: true);
  },
  'TRadioGroup': (g) {
    g.circle(7, 8, 2.6, accent: true, fill: true);
    g.circle(7, 16, 2.6);
    g.line(11, 8, 19, 8);
    g.line(11, 16, 19, 16);
  },
  'TGroupBox': (g) {
    g.poly([11.5, 7, 21, 7, 21, 20, 3, 20, 3, 7, 4.5, 7]);
    g.line(6.5, 7, 9.5, 7, accent: true);
    g.rect(6, 11, 12, 6, r: 1);
  },
  // ---- Data ----
  'TMemTable': (g) => g.grid(3, 5, 18, 14),
  'TDataSource': (g) {
    g.circle(8, 12, 4.5);
    g.line(12.5, 12, 18, 12, accent: true);
    g.poly([15.5, 9.5, 18.5, 12, 15.5, 14.5], accent: true);
    g.line(20.5, 8, 20.5, 16);
  },
  'TDBText': (g) {
    g.letterA(3, 4, 11, 13);
    g.db(14, 12, 7);
  },
  'TDBEdit': (g) {
    g.field(2, 5, 16, 8);
    g.db(14, 12, 7);
  },
  'TDBImage': (g) {
    g.rect(2, 4, 16, 13);
    g.circle(6, 8, 1.5);
    g.poly([3, 16, 9, 10, 13, 14]);
    g.db(14, 12, 7);
  },
  'TDBRadioGroup': (g) {
    g.circle(5, 6, 2.5);
    g.circle(5, 6, 1, accent: true, fill: true);
    g.circle(5, 15, 2.5);
    g.line(10, 6, 20, 6);
    g.line(10, 15, 12, 15);
    g.db(14, 12, 7);
  },
  'TDBDateEdit': (g) {
    g.rect(2, 5, 16, 13);
    g.line(2, 10, 18, 10);
    g.line(6, 3, 6, 7);
    g.line(14, 3, 14, 7);
    g.db(14, 12, 7);
  },
  'TDBCheckBox': (g) {
    g.rect(3, 6, 9, 9, r: 2);
    g.poly([5, 10.5, 7, 12.5, 10.5, 8], accent: true);
    g.db(14, 12, 7);
  },
  'TEditableRows': (g) {
    g.rect(3, 4, 18, 16);
    g.line(3, 9, 21, 9);
    g.line(3, 14, 21, 14);
    g.line(12, 4, 12, 20);
    g.line(15, 17, 19, 17, accent: true);
  },
  'TDBMemo': (g) {
    g.line(3, 6, 14, 6);
    g.line(3, 10, 12, 10);
    g.line(3, 14, 13, 14);
    g.db(14, 12, 7);
  },
  'TDBComboBox': (g) {
    g.field(2, 5, 16, 8);
    g.poly([13, 8, 15, 10, 17, 8]);
    g.db(14, 12, 7);
  },
  'TDBLookupComboBox': (g) {
    g.field(2, 5, 16, 8);
    g.circle(8, 9, 2, accent: true);
    g.line(9.4, 10.4, 11.5, 12.5, accent: true);
    g.db(14, 12, 7);
  },
  'TDBListView': (g) {
    g.rect(3, 3, 13, 18);
    g.lines(5.5, 13.5, [7, 11, 15]);
    g.db(14, 12, 7);
  },
  'TDBGrid': (g) {
    g.grid(2, 3, 15, 13);
    g.db(14, 12, 7);
  },
  'TItemList': (g) {
    g.rect(4, 3, 16, 5, accent: true);
    g.rect(4, 10, 16, 5);
    g.rect(4, 17, 16, 4);
  },
  'TItemGrid': (g) {
    g.rect(3, 3, 8, 8, r: 1.5, accent: true);
    g.rect(13, 3, 8, 8, r: 1.5);
    g.rect(3, 13, 8, 8, r: 1.5);
    g.rect(13, 13, 8, 8, r: 1.5);
  },
  'TDBNavigator': (g) {
    g.rect(2, 8, 20, 8, r: 2);
    g.poly([9, 10, 5.5, 12, 9, 14], close: true, accent: true, fill: true);
    g.poly([15, 10, 18.5, 12, 15, 14], close: true, accent: true, fill: true);
  },
  'TRESTClient': (g) {
    g.circle(12, 12, 8.5);
    g.canvas.drawOval(
        const Rect.fromLTWH(8.5, 3.5, 7, 17),
        Paint()
          ..color = g.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4);
    g.line(3.5, 12, 20.5, 12);
  },
  'TRESTRequest': (g) {
    g.line(8, 19, 8, 5);
    g.poly([5, 8, 8, 5, 11, 8]);
    g.line(16, 5, 16, 19, accent: true);
    g.poly([13, 16, 16, 19, 19, 16], accent: true);
  },
  'TSupabaseConnection': (g) =>
      g.poly([13.5, 2.5, 5.5, 13.5, 11.5, 13.5, 10.5, 21.5, 18.5, 10.5, 12.5, 10.5], close: true, accent: true, fill: true),
  'TSupabaseTable': (g) {
    g.grid(2, 3, 15, 13);
    g.poly([18, 11, 14, 17, 17, 17, 16, 22, 21, 15.5, 18, 15.5], close: true, accent: true, fill: true);
  },
  'TSupabaseStorage': (g) {
    g.rect(3, 12, 18, 9, r: 2);
    g.line(12, 15, 12, 4, accent: true);
    g.poly([8, 8, 12, 4, 16, 8], accent: true);
  },
  // ---- Additional (fatia 2) ----
  'TSwitch': (g) {
    g.rect(3, 8, 18, 8, r: 4);
    g.circle(16, 12, 2.8, accent: true, fill: true);
  },
  'TProgressBar': (g) {
    g.rect(3, 10, 11, 4, r: 2, accent: true, fill: true);
    g.rect(3, 10, 18, 4, r: 2);
  },
  'TActivityIndicator': (g) {
    g.circle(12, 12, 8);
    g.poly([12, 4, 17.7, 6.3, 20, 12], accent: true);
    g.circle(20, 12, 1.6, accent: true, fill: true);
  },
  'TRichLabel': (g) {
    g.line(4, 7, 20, 7);
    g.line(4, 12, 11, 12, accent: true);
    g.line(13, 12, 20, 12);
    g.line(4, 17, 15, 17);
  },
  'TRadioButton': (g) {
    g.circle(8, 12, 4.5);
    g.circle(8, 12, 2, accent: true, fill: true);
    g.line(15, 12, 21, 12);
  },
  'TNumberBox': (g) {
    g.rect(2.5, 7, 19, 10, r: 2);
    g.line(6, 12, 9, 12, accent: true);
    g.line(15, 12, 18, 12, accent: true);
    g.line(16.5, 10.5, 16.5, 13.5, accent: true);
  },
  'TSecretEdit': (g) {
    g.rect(3, 9, 18, 9, r: 2);
    g.circle(8, 13.5, 1.1, accent: true, fill: true);
    g.circle(12, 13.5, 1.1, accent: true, fill: true);
    g.circle(16, 13.5, 1.1, accent: true, fill: true);
  },
  'TBlocksEditor': (g) {
    g.rect(3, 4, 18, 6, r: 1.5);
    g.rect(3, 13, 18, 7, r: 1.5, accent: true);
    g.line(6, 7, 14, 7);
    g.line(6, 16.5, 15, 16.5, accent: true);
  },
  'TRichEdit': (g) {
    g.rect(3, 4, 18, 16);
    g.line(6, 8, 9, 8, accent: true);
    g.line(6, 12, 18, 12);
    g.line(6, 16, 14, 16);
  },
  'TSearchBox': (g) {
    g.rect(2.5, 6.5, 19, 11, r: 5.5);
    g.circle(9.5, 11.5, 2.6, accent: true);
    g.line(11.4, 13.4, 13.6, 15.6, accent: true);
    g.line(15.5, 12, 18.5, 12);
  },
  'TDivider': (g) {
    g.line(3, 12, 21, 12, accent: true);
    g.line(6, 6, 18, 6);
    g.line(6, 18, 18, 18);
  },
  'TRating': (g) {
    // É a mesma meia estrela do ícone de reserva, com o contorno na cor do tema.
    g.poly([12, 2, 12, 17.5, 6, 21, 7, 14, 2, 9, 9, 8], close: true, accent: true, fill: true);
    g.poly([12, 2, 15, 8, 22, 9, 17, 14, 18, 21, 12, 17.5, 6, 21, 7, 14, 2, 9, 9, 8], close: true);
  },
  'TTrackBar': (g) {
    g.line(3, 12, 21, 12);
    g.line(3, 12, 10, 12, accent: true);
    g.circle(10, 12, 2.8, accent: true, fill: true);
  },
  'TPaintBox': (g) {
    g.poly([12, 4, 3, 4, 3, 21, 20, 21, 20, 12]);
    g.poly([10, 12, 19, 3, 21, 5, 13, 15], close: true, accent: true);
    g.poly([10, 12, 7, 14, 6, 18, 11, 17, 13, 15], close: true, accent: true, fill: true);
  },
  'TImage': (g) {
    g.rect(3, 5, 18, 14);
    g.poly([5, 17, 10, 11, 13, 14, 16, 10.5, 19.5, 17], accent: true);
    g.circle(8, 9, 1.6);
  },
  'TStepper': (g) {
    g.line(6, 5, 6, 19);
    g.circle(6, 5, 2, accent: true, fill: true);
    g.circle(6, 19, 2);
    g.line(11, 5, 21, 5);
    g.line(11, 19, 21, 19);
  },
  'TPageControl': (g) {
    g.rect(3, 4, 6, 4.5, r: 1, accent: true, fill: true);
    g.rect(10, 4, 6, 4.5, r: 1);
    g.rect(3, 8.5, 18, 11.5);
  },
  'THeaderControl': (g) {
    g.rect(3, 5, 18, 14);
    g.line(3, 10, 21, 10, accent: true);
    g.line(9, 5, 9, 19);
    g.line(15, 5, 15, 19);
  },
  'TStringGrid': (g) {
    g.rect(3, 5, 5, 14, r: 1, accent: true, fill: true);
    g.rect(3, 5, 18, 14);
    g.line(3, 9.7, 21, 9.7);
    g.line(3, 14.3, 21, 14.3);
    g.line(13.5, 5, 13.5, 19);
  },
  'TChip': (g) {
    g.rect(3, 8, 18, 8, r: 4);
    g.circle(7.5, 12, 1.8, accent: true, fill: true);
    g.line(11, 12, 17, 12);
  },
  'TSegmentedButton': (g) {
    g.rect(2, 8, 7, 8, r: 3, accent: true, fill: true);
    g.rect(2, 8, 20, 8, r: 4);
    g.line(9, 8, 9, 16);
    g.line(15.5, 8, 15.5, 16);
  },
  'TCarousel': (g) {
    g.rect(7, 4, 10, 14);
    g.rect(2, 6, 3.5, 10, r: 1);
    g.rect(18.5, 6, 3.5, 10, r: 1);
    g.circle(9.5, 21, 1, accent: true, fill: true);
    g.circle(12, 21, 1);
    g.circle(14.5, 21, 1);
  },
  'TChart': (g) {
    g.rect(5, 13, 3, 6.5, r: 0.5, accent: true, fill: true);
    g.rect(10.5, 7, 3, 12.5, r: 0.5, accent: true, fill: true);
    g.rect(16, 10.5, 3, 9, r: 0.5, accent: true, fill: true);
    g.line(3, 20, 21, 20);
  },
  'TMapView': (g) {
    g.poly([7.2, 12.5, 12, 21, 16.8, 12.5]);
    g.circle(12, 9.5, 5.5);
    g.circle(12, 9.5, 1.9, accent: true, fill: true);
  },
  'TAudioPlayer': (g) {
    g.circle(12, 12, 8.5);
    g.poly([10, 8.5, 16, 12, 10, 15.5], close: true, accent: true, fill: true);
  },
  'TListView': (g) {
    g.rect(3, 3, 18, 18);
    for (final y in [7.5, 12.0, 16.5]) {
      g.circle(6.5, y, 1.2, accent: true, fill: true);
      g.line(9.5, y, 18, y);
    }
  },
  'TBlocksView': (g) {
    g.rect(3, 3, 8, 8, accent: true, fill: true);
    g.rect(13, 3, 8, 8);
    g.rect(3, 13, 8, 8);
    g.rect(13, 13, 8, 8);
  },
  'TWidgetHost': (g) {
    g.poly([9, 6, 4, 12, 9, 18]);
    g.poly([15, 6, 20, 12, 15, 18], accent: true);
    g.line(13, 5, 11, 19);
  },
  // ---- Layout (fatia 2) ----
  'TNavigationRail': (g) {
    g.rect(3, 3, 7, 18);
    g.circle(6.5, 7, 1.6, accent: true, fill: true);
    g.circle(6.5, 12, 1.6);
    g.circle(6.5, 17, 1.6);
    g.line(13, 6, 21, 6);
    g.line(13, 10, 18, 10);
  },
  'TNavigationBar': (g) {
    g.rect(3, 14, 18, 7);
    g.circle(7, 17.5, 1.6);
    g.circle(12, 17.5, 1.6, accent: true, fill: true);
    g.circle(17, 17.5, 1.6);
    g.line(6, 6, 18, 6);
    g.line(6, 9.5, 14, 9.5);
  },
  'TFormHost': (g) {
    g.rect(3, 4, 18, 16);
    g.line(3, 7.5, 21, 7.5);
    g.rect(6, 10, 12, 7.5, accent: true);
  },
  'TToolBar': (g) {
    g.rect(2, 6, 20, 12);
    g.circle(7, 12, 1.6, accent: true, fill: true);
    g.circle(12, 12, 1.6);
    g.circle(17, 12, 1.6);
  },
  'TFlowPanel': (g) {
    g.rect(3, 3, 18, 18);
    g.rect(6, 6, 12, 3.5, r: 1, accent: true, fill: true);
    g.rect(6, 11, 12, 3.5, r: 1);
    g.rect(6, 16, 8, 2.5, r: 1);
  },
  'TGridPanel': (g) {
    g.rect(4.5, 4.5, 6, 6, r: 1, accent: true, fill: true);
    g.rect(3, 3, 18, 18);
    g.line(12, 3, 12, 21);
    g.line(3, 12, 21, 12);
  },
  'TPageScroller': (g) {
    g.rect(8, 5, 8, 14);
    g.line(5, 9, 2, 12, accent: true);
    g.line(2, 12, 5, 15, accent: true);
    g.line(19, 9, 22, 12, accent: true);
    g.line(22, 12, 19, 15, accent: true);
  },
  'TScrollBox': (g) {
    g.rect(3, 3, 14.5, 18);
    g.line(20.5, 3, 20.5, 21);
    g.line(20.5, 6, 20.5, 11.5, accent: true);
    g.lines(6, 14.5, [8, 12, 16]);
  },
  'TScrollHeader': (g) {
    g.rect(3, 3, 18, 7, r: 1.5, accent: true, fill: true);
    g.rect(3, 3, 18, 18);
    g.lines(6, 18, [14]);
    g.lines(6, 15, [17.5]);
  },
  'TScrollSection': (g) {
    g.line(3, 5, 21, 5, accent: true);
    g.rect(3, 8, 18, 8);
    g.line(3, 19, 21, 19, accent: true);
  },
  'TLayerPanel': (g) {
    g.rect(3, 9, 13, 12);
    g.rect(8, 3, 13, 12, accent: true);
  },
  'TLayoutBox': (g) {
    g.rect(3, 4, 18, 16);
    g.line(6.5, 12, 17.5, 12, accent: true);
    g.poly([8.5, 9.5, 6, 12, 8.5, 14.5], accent: true);
    g.poly([15.5, 9.5, 18, 12, 15.5, 14.5], accent: true);
  },
  'TTreeView': (g) {
    g.rect(3, 4, 5, 4, r: 1);
    g.line(5.5, 8, 5.5, 18);
    g.line(5.5, 12, 11, 12);
    g.line(5.5, 18, 11, 18);
    g.rect(11, 10, 9, 4, r: 1, accent: true);
    g.rect(11, 16, 9, 4, r: 1);
  },
  'TDialog': (g) {
    g.rect(4, 5, 16, 14, r: 2.5);
    g.line(7, 9, 14, 9);
    g.line(7, 12, 17, 12);
    g.rect(12.5, 14.5, 5, 2.5, r: 1, accent: true, fill: true);
  },
  'TBottomSheet': (g) {
    g.rect(3, 4, 18, 16, r: 2);
    g.rect(4.5, 11, 15, 8, r: 2, accent: true);
    g.line(10, 13, 14, 13, accent: true);
  },
  'TDrawer': (g) {
    g.rect(3, 3, 8, 18, r: 1, accent: true, fill: true);
    g.rect(3, 3, 18, 18);
    g.lines(14, 18.5, [8, 12, 16]);
  },
  'TListSection': (g) {
    g.line(5, 3, 13, 3, accent: true);
    g.rect(3, 6, 18, 14, r: 3);
    g.line(4, 13, 20, 13);
    g.line(7, 9.5, 16, 9.5, accent: true);
    g.line(7, 16.5, 14, 16.5, accent: true);
  },
  'TExpander': (g) {
    g.rect(3, 4, 18, 6);
    g.poly([15, 6, 17, 8, 19, 6], accent: true);
    g.rect(3, 12, 18, 8);
  },
  // ---- System (fatia 2) ----
  'TTimer': (g) {
    g.circle(12, 13.5, 7.5);
    g.line(12, 13.5, 12, 9.5, accent: true);
    g.line(12, 13.5, 14.8, 15.2, accent: true);
    g.line(10, 3.5, 14, 3.5);
    g.line(12, 3.5, 12, 6);
  },
  'TTextos': (g) {
    g.rect(3, 4, 12, 9);
    g.lines(5.5, 12.5, [7.5, 10]);
    g.rect(9, 11, 12, 9, accent: true);
    g.lines(11.5, 18.5, [14.5, 17], accent: true);
  },
  'TOpenDialog': (g) {
    g.poly([3, 7, 3, 19, 21, 19, 21, 9, 11, 9, 9, 7], close: true);
    g.line(3, 12, 21, 12, accent: true);
  },
  'TSaveDialog': (g) {
    g.poly([3, 7, 3, 19, 21, 19, 21, 9, 11, 9, 9, 7], close: true);
    g.line(12, 11, 12, 16, accent: true);
    g.poly([9.5, 14, 12, 16.5, 14.5, 14], accent: true);
  },
  'TSelectDirectoryDialog': (g) {
    g.poly([3, 7, 3, 19, 21, 19, 21, 9, 11, 9, 9, 7], close: true);
    g.circle(12, 14, 2, accent: true, fill: true);
  },
  // Abrir links e partilhar: o símbolo de partilha (três nós ligados).
  'TLinks': (g) {
    g.line(8.4, 10.6, 15.6, 6.4, accent: true);
    g.line(8.4, 13.4, 15.6, 17.6, accent: true);
    g.circle(6, 12, 2.6);
    g.circle(18, 5.5, 2.6);
    g.circle(18, 18.5, 2.6);
  },
  'TColorDialog': (g) {
    g.circle(12, 12, 8.5);
    g.circle(8, 10, 1.7, accent: true, fill: true);
    g.circle(12, 7.5, 1.7, accent: true, fill: true);
    g.circle(16, 10, 1.7, accent: true, fill: true);
    g.circle(14.5, 15.5, 1.7, fill: true);
  },
  'TWindowTitle': (g) {
    g.rect(3, 7, 18, 9, accent: true);
    g.line(6, 11.5, 14, 11.5);
    g.line(17, 10, 19, 13, accent: true);
    g.line(19, 10, 17, 13, accent: true);
  },
  'TAudioRecorder': (g) {
    g.rect(9, 3, 6, 11, r: 3);
    g.poly([6, 11, 6.8, 14, 9.5, 16.3, 12, 16.8, 14.5, 16.3, 17.2, 14, 18, 11]);
    g.line(12, 17, 12, 21);
    g.circle(19, 5, 2, accent: true, fill: true);
  },
  // ---- Os filhos (o inspetor mostra-os) e o formulário ----
  'TMenuItem': (g) {
    g.rect(4, 8, 16, 8, r: 1);
    g.line(7, 12, 13.5, 12);
    g.poly([15.5, 10, 17.5, 12, 15.5, 14], accent: true);
  },
  'TNavItem': (g) {
    g.circle(12, 9, 3.5);
    g.line(8, 17, 16, 17, accent: true);
  },
  'TTabSheet': (g) {
    g.rect(3, 5, 8, 4.5, r: 1, accent: true, fill: true);
    g.rect(3, 9, 18, 11);
  },
  'TForm': (g) {
    g.rect(3, 4, 18, 4, r: 1.5, accent: true, fill: true);
    g.rect(3, 4, 18, 16);
    g.lines(6, 15, [12, 15.5]);
  },
};

/// Os tipos que têm pictograma próprio.
Iterable<String> get radGlyphTypes => _glyphs.keys;

/// Se [type] tem pictograma próprio (senão usa-se o ícone do Material).
bool hasRadGlyph(String type) => _glyphs.containsKey(type);

/// O ícone de um componente: o pictograma próprio, ou o ícone do Material de antes. [color] é o traço
/// (por omissão, a cor do IconTheme) e [accent] o realce (por omissão, o primary do tema).
class RadComponentIcon extends StatelessWidget {
  const RadComponentIcon(this.type, {super.key, this.size = 18, this.color, this.accent});

  final String type;
  final double size;
  final Color? color;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    final glyph = _glyphs[type];
    if (glyph == null) return Icon(radIcons[type] ?? Icons.widgets_outlined, size: size, color: ink);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _GlyphPainter(glyph, ink, accent ?? Theme.of(context).colorScheme.primary)),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.ink, this.accent);
  final _Glyph glyph;
  final Color ink;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.shortestSide / 24);
    glyph(_Pen(canvas, ink, accent));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.glyph != glyph || old.ink != ink || old.accent != accent;
}
