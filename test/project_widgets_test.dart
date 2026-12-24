// O catálogo dos widgets do projeto (m7-importador-100-11, parte de runtime e IDE): as classes públicas
// da app que estendem StatelessWidget ou StatefulWidget, com a assinatura do construtor público sem nome
// lida por parse (sem tipos resolvidos e sem correr nada da app): o nome, o tipo, se é obrigatório e a
// omissão de cada parâmetro. É "utilizável" quando os obrigatórios são todos de tipos literais. Os
// construtores com nome ficam para depois.
import 'dart:io';

import 'package:dartrad_studio/core/project_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _cartao = '''
import 'package:flutter/material.dart';

/// Um cartão com um título e um valor.
class ChartCard extends StatelessWidget {
  const ChartCard({
    super.key,
    required this.title,
    this.value = 0,
    this.visible = true,
    this.color = Colors.red,
    this.align = MainAxisAlignment.center,
    this.count,
    this.subtitle,
  });

  final String title;
  final double value;
  final bool visible;
  final Color color;
  final MainAxisAlignment align;
  final int? count;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => Text(title);
}

class CelNum extends StatefulWidget {
  const CelNum(this.numero, [this.casas = 2]);
  final int numero;
  final int casas;
  @override
  State<CelNum> createState() => _CelNumState();
}

class _CelNumState extends State<CelNum> {
  @override
  Widget build(BuildContext context) => Text('\${widget.numero}');
}

class Lista extends StatelessWidget {
  const Lista({super.key, required this.itens, String titulo = 'Itens'});
  final List<String> itens;
  @override
  Widget build(BuildContext context) => const SizedBox();
}

class _Privado extends StatelessWidget {
  const _Privado();
  @override
  Widget build(BuildContext context) => const SizedBox();
}

abstract class Base extends StatelessWidget {
  const Base({super.key});
}

class SoNomeado extends StatelessWidget {
  const SoNomeado.grande({super.key});
  @override
  Widget build(BuildContext context) => const SizedBox();
}

class ConstrutorPrivado extends StatelessWidget {
  const ConstrutorPrivado._();
  @override
  Widget build(BuildContext context) => const SizedBox();
}

class NaoWidget {
  const NaoWidget({required this.x});
  final String x;
}
''';

ProjectWidget _w(List<ProjectWidget> ws, String name) => ws.firstWhere((w) => w.className == name);
ProjectWidgetParam _p(ProjectWidget w, String name) => w.params.firstWhere((x) => x.name == name);

void main() {
  final ws = projectWidgetsIn(_cartao, importUri: 'package:loja/widgets/cartao.dart');

  test('só as classes públicas de widget com construtor público sem nome (nada de nomeados ou privados)', () {
    expect(ws.map((w) => w.className), unorderedEquals(['ChartCard', 'CelNum', 'Lista']));
    expect(_w(ws, 'ChartCard').importUri, 'package:loja/widgets/cartao.dart');
  });

  test('a assinatura: nome, tipo (também de this.x pelo campo), obrigatório e omissão; sem o key', () {
    final c = _w(ws, 'ChartCard');
    expect(c.params.map((x) => x.name), ['title', 'value', 'visible', 'color', 'align', 'count', 'subtitle']);
    final title = _p(c, 'title');
    expect((title.type, title.kind, title.required, title.named, title.defaultSource),
        ('String', ProjectParamKind.string, true, true, null));
    expect((_p(c, 'value').kind, _p(c, 'value').defaultSource, _p(c, 'value').required), (ProjectParamKind.number, '0', false));
    expect(_p(c, 'visible').kind, ProjectParamKind.boolean);
    expect((_p(c, 'color').kind, _p(c, 'color').defaultSource), (ProjectParamKind.color, 'Colors.red'));
    expect((_p(c, 'align').kind, _p(c, 'align').enumType), (ProjectParamKind.enumValue, 'MainAxisAlignment'));
    expect((_p(c, 'count').type, _p(c, 'count').kind, _p(c, 'count').nullable), ('int?', ProjectParamKind.integer, true));
    expect(c.usable, isTrue);
  });

  test('parâmetros posicionais (obrigatórios e opcionais) e StatefulWidget', () {
    final n = _w(ws, 'CelNum');
    expect((_p(n, 'numero').named, _p(n, 'numero').required, _p(n, 'numero').kind), (false, true, ProjectParamKind.integer));
    expect((_p(n, 'casas').named, _p(n, 'casas').required, _p(n, 'casas').defaultSource), (false, false, '2'));
    expect(n.usable, isTrue);
  });

  test('um tipo que não é literal (uma lista) fica como "outro": nada se adivinha; obrigatório, não é utilizável', () {
    final l = _w(ws, 'Lista');
    expect(_p(l, 'itens').kind, ProjectParamKind.other);
    expect((_p(l, 'titulo').kind, _p(l, 'titulo').defaultSource), (ProjectParamKind.string, "'Itens'"));
    expect(l.usable, isFalse);
  });

  test('um "part of" não se importa: os widgets dele contam no ficheiro principal', () {
    expect(projectWidgetsIn("part of 'principal.dart';\nclass A extends StatelessWidget { const A(); }",
        importUri: 'package:loja/parte.dart'), isEmpty);
  });

  test('um ficheiro que não se analisa não deita nada abaixo', () {
    expect(() => projectWidgetsIn('class X extends StatelessWidget { const X(', importUri: 'package:a/x.dart'),
        returnsNormally);
  });

  group('no disco', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('project_widgets_');
      File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('name: loja\n');
      File(p.join(dir.path, 'lib', 'widgets', 'cartao.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync(_cartao);
      File(p.join(dir.path, 'lib', 'gerado.g.dart'))
          .writeAsStringSync('class Gerado extends StatelessWidget { const Gerado(); }');
      File(p.join(dir.path, 'lib', 'enorme.dart'))
          .writeAsStringSync('class Enorme extends StatelessWidget { const Enorme(); }\n${'// x\n' * 200000}');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('percorre o lib/: o import package:<nome do pubspec>/…, sem gerados nem ficheiros enormes', () {
      final all = scanProjectWidgets(dir.path);
      expect(all.map((w) => w.className), ['CelNum', 'ChartCard', 'Lista'], reason: 'por ordem de nome');
      expect(all.first.importUri, 'package:loja/widgets/cartao.dart');
    });

    test('uma pasta do lib/ que é um link não se segue', () {
      final fora = Directory.systemTemp.createTempSync('project_widgets_fora_');
      addTearDown(() => fora.deleteSync(recursive: true));
      File(p.join(fora.path, 'fora.dart')).writeAsStringSync('class Fora extends StatelessWidget { const Fora(); }');
      try {
        Link(p.join(dir.path, 'lib', 'ligado')).createSync(fora.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar links nesta máquina');
        return;
      }
      expect(scanProjectWidgets(dir.path).map((w) => w.className), isNot(contains('Fora')));
    });

    test('o name: do pubspec lê-se também entre aspas e com um comentário', () {
      File(p.join(dir.path, 'pubspec.yaml')).writeAsStringSync('name: "loja" # a app\n');
      expect(scanProjectWidgets(dir.path).first.importUri, 'package:loja/widgets/cartao.dart');
    });

    test('sem pubspec ou sem lib/: catálogo vazio', () {
      final vazio = Directory.systemTemp.createTempSync('project_widgets_vazio_');
      addTearDown(() => vazio.deleteSync(recursive: true));
      expect(scanProjectWidgets(vazio.path), isEmpty);
    });
  });
}
