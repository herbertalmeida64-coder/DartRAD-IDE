// m4-importador-1-3-28: no material_ui (color_scheme.0 e dynamic_content_color.0), cada ColorGroup é um
// Card com uma Column de ColorChip, e cada ColorChip é um `ColoredBox(Padding(Row([Expanded(Text)])))`.
// No Flutter a Row (mainAxisSize max) enche a largura da coluna, e o Card com ela: 392 px a 400×1000 e
// 1272 px a 1280×900. O cartão em código ficava com os 360 de omissão, ao centro da coluna da página
// (que não estica): o Card e as faixas mediam 352 px e os 34 textos ficavam deslocados x +20 / x +460
// (FormColorScheme, FormColorSchemeVariantColumn e FormColorScheme2: 358 defeitos em fa245501).
// O cartão de uma classe cujo build enche a largura (uma Row, também dentro dos widgets da lista que
// recebe como argumento) passa a encher a coluna (alTop), como os cartões com uma linha no topo.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

/// O original do material_ui, tal como está no corpus (com o cabeçalho de licença).
String _original(String nome) => File('test/fixtures/material_ui/$nome.txt').readAsStringSync().replaceAll('\r\n', '\n');

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

/// O ecrã [form] do original [nome] (num ficheiro só, o ColorSchemeView do dynamic_content_color.0 é
/// o FormColorScheme; no projeto, o FormColorScheme2).
ImportedScreen _ecra(String nome, String form) => importFlutterSource(_original(nome)).screens.firstWhere(
      (s) => s.form.name == form,
      orElse: () => fail('sem o $form em $nome'),
    );

/// Os cartões ColorGroup do ecrã: os do formulário ou, quando estão num cartão em código (o
/// ColorSchemeView do FormColorSchemeVariantColumn), as linhas do código que os criam.
({List<CompModel> noForm, List<String> noCodigo}) _cartoes(ImportedScreen s) => (
      noForm: _todos(s.form).where((c) => c.name.startsWith('CartaoColorGroup')).toList(),
      noCodigo: s.code.split('\n').where((l) => RegExp(r'final cartaoColorGroup\d* = TFlowPanel\(\)').hasMatch(l)).toList(),
    );

void main() {
  for (final (nome, form, n) in const [
    ('color_scheme.0.dart', 'FormColorScheme', 9),
    ('color_scheme.0.dart', 'FormColorSchemeVariantColumn', 9),
    ('dynamic_content_color.0.dart', 'FormColorScheme', 6),
  ]) {
    test('$form ($nome): os $n cartões ColorGroup enchem a largura da coluna', () {
      final (:noForm, :noCodigo) = _cartoes(_ecra(nome, form));
      expect(noForm.length + noCodigo.length, n, reason: 'os ColorGroup do ColorSchemeView');
      for (final c in noForm) {
        expect(c.props['Align'], 'alTop', reason: '${c.name}: ${c.props}');
        expect(c.parent?.props['Direction'], isNot('fdRow'), reason: '${c.name} está numa coluna');
      }
      for (final l in noCodigo) {
        expect(l, contains('..align = TAlign.alTop'), reason: l.trim());
      }
    });
  }

  test('um cartão sem linha (o build só com um Text) continua com a largura de omissão', () {
    const fonte = '''
import 'package:flutter/material.dart';

class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key});
  final String texto;
  @override
  Widget build(BuildContext context) => Card(child: Text(texto));
}

class Pagina extends StatelessWidget {
  const Pagina({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [Etiqueta('a'), Etiqueta('b')]));
  }
}
''';
    final s = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormPagina');
    final cartoes = _todos(s.form).where((c) => c.name.startsWith('CartaoEtiqueta')).toList();
    expect(cartoes, hasLength(2));
    for (final c in cartoes) {
      expect(c.props['Align'], isNull, reason: '${c.name}: ${c.props}');
    }
  });

  test('um cartão cuja lista recebida tem widgets com uma Row enche a largura', () {
    const fonte = '''
import 'package:flutter/material.dart';

class Faixa extends StatelessWidget {
  const Faixa(this.texto, {super.key});
  final String texto;
  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.red,
      child: Row(children: [Expanded(child: Text(texto))]),
    );
  }
}

class Grupo extends StatelessWidget {
  const Grupo({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(child: Column(children: children));
}

class Pagina extends StatelessWidget {
  const Pagina({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [Grupo(children: [Faixa('a'), Faixa('b')])]),
    );
  }
}
''';
    final s = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormPagina');
    final cartoes = _todos(s.form).where((c) => c.name.startsWith('CartaoGrupo')).toList();
    expect(cartoes, hasLength(1));
    expect(cartoes.single.props['Align'], 'alTop', reason: '${cartoes.single.props}');
  });
}
