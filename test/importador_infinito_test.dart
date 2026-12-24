// O infinito na importação (DECISÃO do Líder, 10/12): com os tipos resolvidos, `width:
// double.infinity` chegava à propriedade Width como Infinity, e a gravação do finamp falhava
// ("Converting object to an encodable object failed: Infinity"). Duas camadas: na conversão, o
// infinito quer dizer «ocupar o pai» e passa ao equivalente do componente; na gravação, nenhum
// número não finito chega ao JSON (a propriedade cai, com uma nota a rever).
import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

/// O ecrã do finamp reduzido (o ArtistTypeSelectionRow: `SizedBox(height: 48, width:
/// double.infinity, child: Row(…))` numa coluna), mais uma caixa infinita dentro de uma linha.
const _screen = r"""
import 'package:flutter/material.dart';

class Barra extends StatelessWidget {
  const Barra({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SizedBox(height: 48, width: double.infinity, child: Row(children: [Text('a'), Text('b')])),
          Row(children: [SizedBox(width: 10, height: double.infinity, child: Text('c'))]),
        ],
      ),
    );
  }
}
""";

/// Os tipos como o analyzer os dá: cada `double.infinity` é a constante Infinity.
ResolvedTypes _resolved() => ResolvedTypes(
  const {'0:0': 'dynamic'},
  const {},
  const {},
  {
    for (final m in RegExp(r'double\.infinity').allMatches(_screen)) '${m.start}:${m.end}': double.infinity,
  },
);

Iterable<CompModel> _all(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _all(k);
  }
}

bool _finite(Object? v) => switch (v) {
  double d => d.isFinite,
  Map m => m.values.every(_finite),
  List l => l.every(_finite),
  _ => true,
};

void main() {
  for (final (nome, resolved) in [('com os tipos', _resolved()), ('sem os tipos', ResolvedTypes.empty)]) {
    test('o infinito ocupa o pai ($nome): o finamp reduzido grava-se', () {
      final form = importFlutterSource(_screen, sourceImport: '../barra.dart', resolved: resolved).screens.single.form;
      expect(() => encodeForm(form), returnsNormally, reason: 'o JSON nunca recebe Infinity');
      for (final c in _all(form)) {
        expect(c.props.values.every(_finite), isTrue, reason: '${c.name}: ${c.props}');
      }
      // A caixa de 48 numa coluna: a largura infinita é esticar-se na coluna (AlignSelf asStretch).
      final barra = _all(form).firstWhere((c) => c.props['Height'] == 48);
      expect(barra.props['AlignSelf'], 'asStretch');
      expect(barra.props.containsKey('Width'), isFalse);
      // A caixa numa linha com a altura infinita: esticar-se na linha (o eixo de lado).
      final c = _all(form).firstWhere((c) => c.props['Width'] == 10);
      expect(c.props['AlignSelf'], 'asStretch');
      expect(c.props.containsKey('Height'), isFalse);
    });
  }

  test('na linha, a largura infinita é a fração 1 da largura (WidthFactor); na coluna, a altura (HeightFactor)', () {
    const src = r"""
import 'package:flutter/material.dart';

class Duas extends StatelessWidget {
  const Duas({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Row(children: [SizedBox(width: double.infinity, height: 20, child: Text('a'))]),
          SizedBox(width: 30, height: double.infinity, child: Text('b')),
        ],
      ),
    );
  }
}
""";
    final form = importFlutterSource(src, sourceImport: '../duas.dart').screens.single.form;
    final a = _all(form).firstWhere((c) => c.props['Height'] == 20);
    expect(a.props['WidthFactor'], 1);
    final b = _all(form).firstWhere((c) => c.props['Width'] == 30);
    expect(b.props['HeightFactor'], 1);
  });

  test('BoxConstraints com o infinito: maxWidth infinito é «sem limite» (nada fica), com e sem os tipos', () {
    const src = r"""
import 'package:flutter/material.dart';

class Limite extends StatelessWidget {
  const Limite({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: double.infinity, minHeight: double.infinity),
          child: Column(children: [Text('a')]),
        ),
      ),
    );
  }
}
""";
    final typed = ResolvedTypes(const {'0:0': 'dynamic'}, const {}, const {}, {
      for (final m in RegExp(r'double\.infinity').allMatches(src)) '${m.start}:${m.end}': double.infinity,
    });
    for (final r in [typed, ResolvedTypes.empty]) {
      final form = importFlutterSource(src, sourceImport: '../limite.dart', resolved: r).screens.single.form;
      expect(() => encodeForm(form), returnsNormally);
      for (final c in _all(form)) {
        expect(c.props.containsKey('MaxContentWidth'), isFalse, reason: '${c.name}: ${c.props}');
        expect(c.props.containsKey('MinHeight'), isFalse, reason: '${c.name}: ${c.props}');
      }
    }
  });

  test('a gravação: um número não finito numa propriedade cai, com uma nota a rever, e o projeto grava-se', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_infinito');
    addTearDown(() => tmp.delete(recursive: true));
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: inf_app\n');
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    final form = CompModel(
      type: 'TForm',
      name: 'FormInf',
      children: [
        CompModel(type: 'TPanel', name: 'Caixa', props: {'Width': double.infinity, 'Height': double.nan, 'Left': 4}),
        CompModel(type: 'TPanel', name: 'Outra', props: {'Margem': {'top': double.negativeInfinity}}),
      ],
    );
    proj.forms.add('FormInf');
    final warnings = <String>[];
    await io.saveProject(proj, [...forms, (root: form, code: '// unidade')], log: (l, isError) {
      if (isError) warnings.add(l);
    });
    final saved = decodeForm(File(proj.formFile('FormInf')).readAsStringSync());
    final caixa = saved.find('Caixa')!;
    expect(caixa.props.containsKey('Width'), isFalse);
    expect(caixa.props.containsKey('Height'), isFalse);
    expect(caixa.props['Left'], 4, reason: 'as outras propriedades ficam');
    expect(saved.find('Outra')!.props.containsKey('Margem'), isFalse);
    expect(warnings, hasLength(3));
    expect(warnings.first, contains('A rever'));
    expect(warnings.first, contains('FormInf.Caixa.Width'));
  });

  test('o encodeForm (todas as escritas: a gravação, os .rform da reimportação, o assistente) nunca recebe um não finito, nem nos flows', () {
    final form = CompModel(
      type: 'TForm',
      name: 'FormFluxo',
      flows: {'OnShow': {'passos': [{'espera': double.infinity}]}},
      children: [
        CompModel(type: 'TButton', name: 'B', props: {'Width': double.nan, 'Caption': 'ok'}, flows: {'OnClick': {'x': 1}}),
      ],
    );
    final dropped = <String>[];
    final text = encodeForm(form, onDropped: dropped.add);
    expect(dropped, ['FormFluxo.flows.OnShow', 'FormFluxo.B.Width']);
    final back = decodeForm(text);
    expect(back.flows.containsKey('OnShow'), isFalse);
    expect(back.find('B')!.props['Caption'], 'ok');
    expect(back.find('B')!.flows['OnClick'], {'x': 1}, reason: 'o flow finito fica');
    expect(form.flows.containsKey('OnShow'), isTrue, reason: 'o encodeForm não muda o modelo');
    expect(() => encodeForm(form), returnsNormally, reason: 'sem quem ouça, grava na mesma');
  });

  test('a gravação de um formulário com um infinito num flow não falha', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_infinito_fluxo');
    addTearDown(() => tmp.delete(recursive: true));
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: inf_fluxo\n');
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    final form = CompModel(
      type: 'TForm',
      name: 'FormFluxo',
      children: [CompModel(type: 'TButton', name: 'B', flows: {'OnClick': {'espera': double.infinity}})],
    );
    proj.forms.add('FormFluxo');
    final warnings = <String>[];
    await io.saveProject(proj, [...forms, (root: form, code: '// unidade')], log: (l, isError) {
      if (isError) warnings.add(l);
    });
    final saved = decodeForm(File(proj.formFile('FormFluxo')).readAsStringSync());
    expect(saved.find('B')!.flows.containsKey('OnClick'), isFalse);
    expect(warnings.single, contains('FormFluxo.B.flows.OnClick'));
  });

  test('o inspetor (e o assistente, e o editor de fluxos) só aceitam números finitos', () {
    expect(parseFiniteNumber('Infinity'), isNull);
    expect(parseFiniteNumber('-Infinity'), isNull);
    expect(parseFiniteNumber('NaN'), isNull);
    expect(parseFiniteNumber(' 1,5 '), 1.5);
    expect(parseFiniteNumber('12'), 12);
    expect(parseFiniteNumber('abc'), isNull);
  });

  testWidgets('escrever Infinity numa propriedade numérica: recusado, e o desfazer e o refazer não falham', (tester) async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final form = newFormModel('Form1');
    final b = CompModel(type: 'TButton', name: 'Button1', props: {'Width': 80});
    form.children.add(b..parent = form);
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1', style: 'material');
    ctl.loadInMemory(proj, [(root: form, code: '// unidade')]);
    final width = b.meta.prop('Width')!;
    expect(() => ctl.setProp(b, width, double.infinity), returnsNormally);
    expect(b.props['Width'], 80, reason: 'o infinito é recusado: a largura fica');
    expect(() => ctl.setPropAll('Width', double.nan), returnsNormally);
    expect(() => ctl.setProp(b, width, 50), returnsNormally, reason: 'o instantâneo do desfazer grava-se');
    expect(ctl.undo, returnsNormally);
    expect(ctl.undo, returnsNormally);
    expect(ctl.redo, returnsNormally);
    expect(ctl.active!.root.toJson().toString(), isNot(contains('Infinity')));
  });

  test('o toJson do CompModel é o único, e seguro: o encodeForm e o controller usam-no', () {
    final c = CompModel(type: 'TPanel', name: 'P', props: {'Width': double.infinity, 'Left': 1}, flows: {'OnClick': {'x': double.nan}});
    final dropped = <String>[];
    final j = c.toJson(onDropped: dropped.add);
    expect(j['props'], {'Left': 1});
    expect(j.containsKey('flows'), isFalse);
    expect(dropped, ['P.Width', 'P.flows.OnClick']);
    expect(c.props['Width'], double.infinity, reason: 'o modelo não muda');
  });

  test('a lista dos números não finitos de um formulário (e tira-os)', () {
    final form = CompModel(
      type: 'TForm',
      name: 'F',
      props: {'Caption': 'x', 'Escala': double.infinity},
      children: [CompModel(type: 'TLabel', name: 'L', props: {'FontSize': 12.0})],
    );
    expect(dropNonFiniteProps(form), ['F.Escala']);
    expect(form.props.containsKey('Escala'), isFalse);
    expect(dropNonFiniteProps(form), isEmpty);
  });
}
