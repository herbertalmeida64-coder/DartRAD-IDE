// O dartLiteral nunca escreve o que vem de um .rform alheio tal e qual: um enum, uma cor, um ícone,
// os anchors ou um número hostis caem no valor por omissão, com uma nota a rever (o LOW da Segurança).
import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

const _rev = '/* REVER:';
const _nota = ' /* REVER: valor inválido no .rform, trocado pelo valor por omissão */';

CompModel _rform(String json) => CompModel.fromJson(Map<String, Object?>.from(jsonDecode(json) as Map));

String _gera(Map<String, Object?> panel, {Map<String, Object?>? tile}) {
  final form = _rform(jsonEncode({
    'type': 'TForm',
    'name': 'Form1',
    'props': <String, Object?>{},
    'children': [
      {'type': 'TPanel', 'name': 'Painel', 'props': panel, 'children': <Object?>[]},
      if (tile != null) {'type': 'TListTile', 'name': 'Linha', 'props': tile, 'children': <Object?>[]},
    ],
  }));
  return generateFormBase(form);
}

void main() {
  const mau = 'acTopRight; x()';

  test('um enum que não é do tipo cai no valor por omissão, com a nota', () {
    final code = _gera({'GradientKind': mau});
    expect(code, isNot(contains('x()')));
    expect(code, isNot(contains('acTopRight')));
    expect(code, contains('gradientKind = TGradientKind.gkLinear $_rev'));
  });

  test('um enum conhecido de outro tipo também cai (só vale o do próprio tipo)', () {
    final code = _gera({'GradientKind': 'acTopRight'});
    expect(code, isNot(contains('TGradientKind.acTopRight')));
    expect(code, contains('TGradientKind.gkLinear $_rev'));
  });

  test('um enum válido sai limpo, sem nota', () {
    final code = _gera({'GradientKind': 'gkRadial'});
    expect(code, contains('gradientKind = TGradientKind.gkRadial;'));
    expect(code, isNot(contains(_rev)));
  });

  test('uma cor com código a mais cai no valor por omissão, com a nota', () {
    final code = _gera({'Color': '#FF0000; x()'});
    expect(code, isNot(contains('x()')));
    expect(code, contains(_rev));
    for (final c in ['#12345', '12345', '#1234567', '#GG0000', '#FF0000\n', '']) {
      expect(dartLiteral(const PropDesc('Color', PType.color, def: 'clDefault'), c),
          c.isEmpty ? equals('clDefault') : allOf(startsWith('clDefault'), contains(_rev)),
          reason: 'cor "$c"');
    }
  });

  test('as cores boas passam: nome, #RRGGBB e #AARRGGBB, sem nota', () {
    const d = PropDesc('Color', PType.color, def: 'clDefault');
    expect(dartLiteral(d, 'clRed'), 'clRed');
    expect(dartLiteral(d, '#e9cf4e'), 'const Color(0xFFE9CF4E)');
    expect(dartLiteral(d, '80E9CF4E'), 'const Color(0x80E9CF4E)');
  });

  test('um ícone com código a mais cai em null, com a nota; um bom passa', () {
    final code = _gera({}, tile: {'Icon': mau});
    expect(code, isNot(contains('x()')));
    expect(code, contains('icon = null $_rev'));
    const d = PropDesc('Icon', PType.icon, def: '');
    expect(dartLiteral(d, 'notifications'), 'Icons.notifications');
    expect(dartLiteral(d, ''), 'null');
    expect(dartLiteral(d, '1abc'), contains(_rev));
  });

  test('os anchors com código a mais caem em {} ou no padrão, com a nota; os bons passam', () {
    final code = _gera({'Anchors': ['akLeft', mau]});
    expect(code, isNot(contains('x()')));
    expect(code, contains(_rev));
    final bom = _gera({'Anchors': ['akLeft', 'akRight']});
    expect(bom, contains('{TAnchorKind.akLeft, TAnchorKind.akRight}'));
    expect(bom, isNot(contains(_rev)));
  });

  test('um número infinito ou NaN (1e400 no .rform) cai no valor por omissão, com a nota', () {
    for (final raw in ['1e400', '-1e400']) {
      final form = _rform('{"type":"TForm","name":"Form1","props":{},"children":['
          '{"type":"TPanel","name":"Painel","props":{"Width":$raw,"Elevation":$raw},"children":[]}]}');
      final code = generateFormBase(form);
      expect(code, isNot(contains('Infinity')), reason: raw);
      expect(code, contains(_rev), reason: raw);
    }
    const n = PropDesc('X', PType.number, def: 3);
    const i = PropDesc('Y', PType.integer, def: 7);
    expect(dartLiteral(n, double.nan), startsWith('3 $_rev'));
    expect(dartLiteral(i, double.infinity), startsWith('7 $_rev'));
    expect(dartLiteral(n, 2.5), '2.5');
    expect(dartLiteral(i, 12), '12');
  });

  test('tipos trocados (um número num enum, uma lista numa cor) não rebentam', () {
    const e = PropDesc('K', PType.enumeration, def: 'gkLinear', enumType: 'TGradientKind');
    expect(dartLiteral(e, 42), contains(_rev));
    expect(dartLiteral(const PropDesc('C', PType.color, def: 'clDefault'), [1]), contains(_rev));
    expect(dartLiteral(const PropDesc('A', PType.anchors, def: ['akLeft']), [1, 2]), contains(_rev));
    expect(dartLiteral(const PropDesc('S', PType.string), 5), contains(_rev));
    expect(dartLiteral(const PropDesc('N', PType.number, def: 3), '5'), startsWith('3 $_rev'));
    expect(dartLiteral(const PropDesc('N', PType.integer, def: 7), [1]), startsWith('7 $_rev'));
    // anchors fora do enum e componentes com código a mais.
    expect(dartLiteral(const PropDesc('A', PType.anchors, def: ['akLeft']), ['foo']), startsWith('{TAnchorKind.akLeft}'));
    expect(dartLiteral(const PropDesc('P', PType.component), 'menu1'), 'menu1');
    expect(dartLiteral(const PropDesc('P', PType.component), 'a; maliciosa(); b'), 'null$_nota');
    expect(dartLiteral(const PropDesc('S', PType.picture), {'a': 1}), contains(_rev));
    expect(dartLiteral(const PropDesc('L', PType.strings), [1, 'a']), contains(_rev));
    expect(dartLiteral(const PropDesc('L', PType.strings), ['a', 'b']), "['a', 'b']");
    expect(dartLiteral(const PropDesc('I', PType.icons), [1]), contains(_rev));
    expect(dartLiteral(const PropDesc('I', PType.icons), ['home', '']), '[Icons.home, null]');
    expect(dartLiteral(const PropDesc('I', PType.icons), [mau]), contains('null /* REVER'));
  });

  test('todos os enums do meta têm o valor por omissão na lista (o ramo do "primeiro" não se usa)', () {
    for (final e in radMeta.entries) {
      for (final p in e.value.props.where((p) => p.type == PType.enumeration)) {
        expect(radEnumNames[p.enumType], contains(p.def), reason: '${e.key}.${p.key}');
      }
    }
  });
}
