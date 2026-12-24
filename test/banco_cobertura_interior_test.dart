// A «cobertura com interior» do banco (DECISÃO do Líder, 10/12): ao lado da cobertura do banco,
// conta também o interior dos widgets da própria app que um host chama e que o banco não vê
// (reports/cobertura-interior-hosts.md). Só muda a saída: a cobertura do banco e a regra do
// portão ficam como estão.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/banco_importacao.dart' show buildSummary, renderMarkdown;
import '../tool/cobertura_interior.dart';
import '../tool/cobertura_interior_base.dart';

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('cobertura_interior'));
  tearDown(() => tmp.deleteSync(recursive: true));

  void write(String rel, String code) => (File(p.join(tmp.path, rel))..createSync(recursive: true)).writeAsStringSync(code);

  test('conta o interior dos widgets da app num host (privados, aninhados), não o dos ecrãs', () {
    write('lib/forms/form_painel.dart', r'''
class TFormPainel extends TFormPainelBase {
  void formCreate() {
    hostA.builder = (context) => Column(children: [_Cartao(child: Text('a')), EcraB(), Laco()]);
    hostB.builder = (context) => Text('só do Flutter');
  }
}

class _Cartao extends StatelessWidget {
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.all(8), child: Column(children: [Text('x'), _Interno()]));
}

class _Interno extends StatelessWidget {
  Widget build(BuildContext context) => Icon(Icons.add);
}
''');
    write('lib/src/ecra_b.dart', r'''
class EcraB extends StatefulWidget {}
class _EcraBState extends State<EcraB> {
  Widget build(BuildContext context) => Scaffold(body: Text('um ecrã que tem formulário próprio'));
}
class Laco extends StatelessWidget {
  Widget build(BuildContext context) => Row(children: [Laco()]);
}
''');
    write('lib/rad/dartrad.dart', 'class TWidgetHost extends StatelessWidget {}');

    final m = interiorHosts(Directory(p.join(tmp.path, 'lib')), {'EcraB'});
    // _Cartao: Padding + Column + Text (3) + _Interno (Icon 1, mais 1 por ser privado) + 1 por ser privado = 6.
    // Laco: Row e a chamada a Laco lá dentro (2, como o banco os contaria), e a recursão não entra
    // outra vez; a chamada a Laco no host já o banco conta (pública).
    expect(m['nosPorContar'], 8);
    expect(m['hostsComWidgetsDaApp'], 1);
    expect(m['chamadasAEcras'], 1);
    final h = (m['hosts']! as List).single as Map;
    expect(h['host'], 'hostA');
    expect(h['porContar'], 8);
  });

  test('dois widgets que se chamam um ao outro: o número não depende da ordem dos hosts', () {
    const widgets = r'''
class Aa extends StatelessWidget {
  Widget build(BuildContext context) => Column(children: [Text('a'), Bb()]);
}
class Bb extends StatelessWidget {
  Widget build(BuildContext context) => Row(children: [Icon(Icons.add), Aa()]);
}
''';
    int porContar(String hosts) {
      write('lib/forms/form_x.dart', 'class TFormX extends TFormXBase {\n  void formCreate() {\n$hosts  }\n}\n$widgets');
      return interiorHosts(Directory(p.join(tmp.path, 'lib')), const {})['nosPorContar']! as int;
    }

    // Aa: Column, Text, Bb (3) + Bb: Row, Icon, Aa (3), com o Aa cortado à segunda = 6; o mesmo para Bb.
    final ab = porContar('    hostA.builder = (context) => Aa();\n    hostB.builder = (context) => Bb();\n');
    final ba = porContar('    hostB.builder = (context) => Bb();\n    hostA.builder = (context) => Aa();\n');
    expect(ab, 12);
    expect(ba, ab);
  });

  test('um widget com estado copiado em dois ficheiros (a cópia das classes privadas): conta uma vez', () {
    const cls = r'''
class _Foo extends StatefulWidget {}
class _FooState extends State<_Foo> {
  Widget build(BuildContext context) => Column(children: [Text('a'), Text('b')]);
}
''';
    write('lib/forms/form_foo.dart', '''
class TFormFoo extends TFormFooBase {
  void formCreate() {
    hostA.builder = (context) => Padding(child: _Foo());
    hostB.builder = (context) => _Foo.compacto();
  }
}
$cls''');
    write('lib/src/foo.dart', cls);
    final m = interiorHosts(Directory(p.join(tmp.path, 'lib')), const {});
    // Column + Text + Text (3) + 1 pela chamada privada, em cada host (o _Foo.compacto() também).
    expect([for (final h in (m['hosts']! as List).cast<Map>()) h['porContar']], [4, 4]);
  });

  test('um grupo grande de widgets que se chamam todos uns aos outros: pára no teto, sem número e com nota', () {
    // 12 widgets, cada um chama os outros 11: sem teto eram ~11! visitas e o banco pendurava-se.
    const n = 12;
    final widgets = StringBuffer();
    for (var i = 0; i < n; i++) {
      final others = [for (var j = 0; j < n; j++) if (j != i) 'W$j()'].join(', ');
      widgets.writeln('class W$i extends StatelessWidget {\n  Widget build(BuildContext context) => Column(children: [$others]);\n}');
    }
    write('lib/forms/form_ciclo.dart', '''
class TFormCiclo extends TFormCicloBase {
  void formCreate() {
    hostA.builder = (context) => W0();
  }
}
$widgets''');
    final sw = Stopwatch()..start();
    final m = interiorHosts(Directory(p.join(tmp.path, 'lib')), const {});
    expect(sw.elapsed, lessThan(const Duration(seconds: 30)));
    expect(m['nosPorContar'], isNull);
    expect(m['nota'], contains('teto'));
    // No resumo, o projeto e o total ficam sem número (—), não com um número errado.
    final s = buildSummary([
      {
        'nome': 'ciclo',
        'ecras': [
          {
            'convertidos': 1,
            'hosts': 1,
            'nosEmHosts': 1,
            'componentes': <String, int>{},
            'hostsDetalhe': <Map<String, Object?>>[],
            'todos': <String>[],
          },
        ],
        'interior': m,
      },
    ], flutterClasses: const {});
    expect(((s['tabela']! as List).single as Map)['coberturaComInterior'], isNull);
    expect((s['totaisHosts']! as Map)['coberturaComInterior'], isNull);
  });

  test('o teto é por projeto: um grupo pequeno em ciclo ainda dá número', () {
    write('lib/forms/form_ciclo.dart', '''
class TFormCiclo extends TFormCicloBase {
  void formCreate() {
    hostA.builder = (context) => W0();
  }
}
class W0 extends StatelessWidget {
  Widget build(BuildContext context) => Column(children: [W1(), W2()]);
}
class W1 extends StatelessWidget {
  Widget build(BuildContext context) => Column(children: [W0(), W2()]);
}
class W2 extends StatelessWidget {
  Widget build(BuildContext context) => Column(children: [W0(), W1()]);
}
''');
    expect(interiorHosts(Directory(p.join(tmp.path, 'lib')), const {})['nosPorContar'], isNotNull);
    expect(interiorHosts(Directory(p.join(tmp.path, 'lib')), const {}, maxVisits: 3)['nosPorContar'], isNull);
  });

  test('o resumo dá as duas coberturas, por projeto e no total; sem a medida, fica —', () {
    Map<String, Object?> proj(String nome, int conv, int nos, int? porContar) => {
      'nome': nome,
      'ecras': [
        {
          'convertidos': conv,
          'hosts': 1,
          'nosEmHosts': nos,
          'componentes': <String, int>{},
          'hostsDetalhe': <Map<String, Object?>>[],
          'todos': <String>[],
        },
      ],
      if (porContar != null) 'interior': {'nosPorContar': porContar, 'hostsComWidgetsDaApp': 1, 'chamadasAEcras': 0},
    };
    final s = buildSummary([proj('a', 60, 20, 20), proj('b', 30, 10, 0)], flutterClasses: const {});
    final t = (s['tabela']! as List).cast<Map<String, Object?>>();
    expect(t[0]['coberturaPorNos'], 0.75); // a do banco, como hoje
    expect(t[0]['coberturaComInterior'], 0.6);
    expect(t[1]['coberturaComInterior'], 0.75);
    final total = (s['totaisHosts']! as Map)['coberturaComInterior'];
    expect(total, closeTo(90 / 140, 1e-9));
    final md = renderMarkdown(s);
    expect(md, contains('Cob. com interior'));
    expect(md, contains('60,0 %'));
    expect(md, contains('64,3 %'));

    final semMedida = buildSummary([proj('a', 60, 20, null)], flutterClasses: const {});
    expect(((semMedida['tabela']! as List).single as Map)['coberturaComInterior'], isNull);
    expect((semMedida['totaisHosts']! as Map)['coberturaComInterior'], isNull);
  });

  test('fonte incompleta: diz o que falta', () {
    expect(interiorSourceGaps({'projetos': {'tenda': {'comInterior': 77.8}}}), [
      'falta a cobertura com interior de pvcraft_autos_app',
      'falta a cobertura com interior de compass_app_app',
    ]);
  });

  test('uma descida da cobertura com interior conta; uma subida e o arredondamento não', () {
    // (um total, mesmo que venha, não conta: o do portão é o de todos os projetos; lote 43)
    final saved = {'total': 70.4, 'projetos': {'tenda': {'comInterior': 77.8}, 'pvcraft_autos_app': {'comInterior': 51.5}}};
    final now = {'total': 23.7, 'projetos': {'tenda': {'comInterior': 76.9}, 'pvcraft_autos_app': {'comInterior': 52.0}}};
    expect(interiorDrops(saved, now), ['tenda: cobertura com interior: 77,8 % → 76,9 %']);
  });

  test('os números saem do resumo do banco, com uma casa', () {
    final s = buildSummary([
      {
        'nome': 'tenda',
        'ecras': [
          {
            'convertidos': 60,
            'hosts': 1,
            'nosEmHosts': 20,
            'componentes': <String, int>{},
            'hostsDetalhe': <Map<String, Object?>>[],
            'todos': <String>[],
          },
        ],
        'interior': {'nosPorContar': 10, 'hostsComWidgetsDaApp': 1, 'chamadasAEcras': 0},
      },
      {
        'nome': 'gallery',
        'ecras': [
          {
            'convertidos': 5,
            'hosts': 1,
            'nosEmHosts': 90,
            'componentes': <String, int>{},
            'hostsDetalhe': <Map<String, Object?>>[],
            'todos': <String>[],
          },
        ],
        'interior': {'nosPorContar': 50, 'hostsComWidgetsDaApp': 1, 'chamadasAEcras': 0},
      },
    ], flutterClasses: const {});
    final n = interiorNumbers(s, source: 'teste');
    expect(n['fonte'], 'teste');
    expect(n.containsKey('total'), isFalse);
    expect((n['projetos']! as Map).keys, ['tenda']);
    expect(((n['projetos']! as Map)['tenda'] as Map)['comInterior'], isA<double>());
  });
}
