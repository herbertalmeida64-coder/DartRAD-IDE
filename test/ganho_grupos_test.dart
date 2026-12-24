// O ganho provável por grupo no resumo dos corpora (DECISÃO do Líder: a meta da m4-importador-1-1-4 passa a
// ser por nós). Os números da base 10c9678 são os da contagem do Coordenador (fila 7,5; apps 11,6; Flutter
// 6,1; estado 4,7; assíncronos 1,6; código solto 0,2; total 31,7).
// Para os números não dependerem da versão do Flutter desta máquina, as classes do SDK que contam são as
// cabeças das raízes da base que estavam no SDK (tiradas do SDK, em test/fixtures/classes_sdk_10c9678.json);
// a leitura do SDK real tem o seu teste, que salta numa máquina sem ele.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/banco_importacao.dart' show buildSummary, renderMarkdown;
import '../tool/ganho_grupos.dart';

void main() {
  final sdk = {
    ...(jsonDecode(File('test/fixtures/classes_sdk_10c9678.json').readAsStringSync()) as List).cast<String>(),
  };

  test('as classes públicas do SDK do Flutter saem do SDK desta máquina', () {
    final real = flutterSdkClasses();
    expect(real, containsAll(['Stack', 'LayoutBuilder', 'BlockSemantics', 'FutureBuilder', 'Container']));
    expect(real, isNot(contains('Consumer')), reason: 'o Consumer é do provider');
    expect(real, isNot(contains('BlocBuilder')), reason: 'do flutter_bloc, não do SDK');
    expect(real.any((c) => c.startsWith('_')), isFalse, reason: 'só as públicas');
  }, skip: flutterRootGuess() == null ? 'sem o SDK do Flutter nesta máquina' : false);

  test('um SDK que não existe ou não se lê dá um conjunto vazio, sem lançar', () async {
    final tmp = await Directory.systemTemp.createTemp('sdk_partido');
    addTearDown(() => tmp.delete(recursive: true));
    expect(flutterSdkClasses(tmp.path), isEmpty);
    final src = Directory('${tmp.path}/packages/flutter/lib/src')..createSync(recursive: true);
    File('${src.path}/mau.dart').writeAsBytesSync([0x63, 0x6c, 0x61, 0x73, 0x73, 0x20, 0xff, 0xfe, 0x0a]);
    File('${src.path}/bom.dart').writeAsStringSync('class Boa {}\nclass _Privada {}\n');
    expect(flutterSdkClasses(tmp.path), {'Boa'});
  });

  test('cada raiz no seu grupo', () {
    expect(grupoDaRaiz('<variável>', sdk), 'solto');
    expect(grupoDaRaiz('GridView.builder', sdk), 'fila');
    expect(grupoDaRaiz('Stack', sdk), 'fila');
    expect(grupoDaRaiz('BlocBuilder', sdk), 'estado');
    expect(grupoDaRaiz('Consumer', sdk), 'estado', reason: 'do provider');
    expect(grupoDaRaiz('BlockSemantics', sdk), 'flutter', reason: 'começa por Bloc mas é do SDK');
    expect(grupoDaRaiz('StreamBuilder', sdk), 'assincronos');
    expect(grupoDaRaiz('ListView.separated', sdk), 'flutter', reason: 'o nome antes do primeiro ponto');
    expect(grupoDaRaiz('ColorBox', sdk), 'apps');
  });

  test('a base 10c9678 dá os números do Coordenador', () {
    final raizes = (jsonDecode(File('test/fixtures/hosts_por_raiz_10c9678.json').readAsStringSync()) as List)
        .cast<Map<String, Object?>>();
    expect(ganhoPorGrupo(raizes, sdk), {
      'fila': 7.5,
      'estado': 4.7,
      'assincronos': 1.6,
      'flutter': 6.1,
      'apps': 11.6,
      'solto': 0.2,
      'total': 31.7,
    });
  });

  test('o resumo.md tem a tabela dos seis grupos, e avisa sem o SDK', () {
    final vazio = buildSummary(const [], flutterClasses: sdk);
    expect(vazio['ganhoPorGrupo'], isA<Map<String, double>>(), reason: 'o resumo.json traz os grupos');
    expect(vazio['classesSdk'], sdk.length);
    final md = renderMarkdown({
      ...vazio,
      'ganhoPorGrupo': const {'fila': 7.5, 'estado': 4.7, 'assincronos': 1.6, 'flutter': 6.1, 'apps': 11.6,
        'solto': 0.2, 'total': 31.7},
    });
    expect(md, contains('## Ganho provável por grupo'));
    expect(md, contains('| Fila do Importador (LayoutBuilder, Builder, Stack, AlertDialog, ValueListenableBuilder, '));
    expect(md, contains('| 7.5 |'));
    expect(md, contains('| **Total** | **31.7** |'));
    expect(md, isNot(contains('o SDK do Flutter não foi encontrado')));
    final semSdk = renderMarkdown(buildSummary(const [], flutterClasses: const {}));
    expect(semSdk, contains('o SDK do Flutter não foi encontrado'));
  });
}
