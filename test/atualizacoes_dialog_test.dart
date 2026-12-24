// A interface das atualizações (m6-plataformas-1-3-2, parte 2b): o aviso com as novidades, e a
// descarga só depois de o utilizador clicar em aceitar; o setup só sai do diálogo conferido.
// A descarga verdadeira (descarregarSetup) prova-se contra um servidor local, sem internet.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:dartrad_studio/core/atualizacoes_descarga.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/atualizacoes_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _conteudo = [1, 2, 3, 4, 5];

Future<Manifesto> _manifesto({List<int> conteudo = _conteudo}) async {
  final chave = await Ed25519().newKeyPair();
  final sha = (await Sha256().hash(conteudo)).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  final bytes = utf8.encode(jsonEncode({
    'tipo': 'dartrad-update',
    'plataforma': 'windows-x64',
    'canal': 'estavel',
    'versao': '1.0.1',
    'build': 13,
    'url': 'https://vbcsoftsuite.com/descargas/DartRAD_Studio_1.0.1_setup.exe',
    'tamanho': conteudo.length,
    'sha256': sha,
    'emitidoEm': '2026-12-07T10:00:00Z',
    'validoAte': '2026-12-21T10:00:00Z',
    'notas': {'pt': 'Correções no inspetor.', 'en': 'Inspector fixes.'},
  }));
  final assinatura = await Ed25519().sign([...utf8.encode(kPrefixoAssinatura), ...bytes], keyPair: chave);
  return verificarManifesto(
    jsonEncode({'manifesto': base64Encode(bytes), 'assinatura': base64Encode(assinatura.bytes)}),
    (await chave.extractPublicKey()).bytes,
    agora: DateTime.utc(2026, 12, 8),
    instalada: VersaoApp.ler('1.0.0+12'),
  );
}

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_atualizacao_ui_'));
  tearDown(() {
    ideLanguage.value = 'pt';
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  /// Abre o diálogo e guarda o que ele devolve em [resultado].
  Future<void> abrir(WidgetTester t, Manifesto m, Descarregador descarregar, List<SetupVerificado?> resultado) async {
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () async => resultado.add(await showAtualizacaoDialog(c, m, VersaoApp.ler('1.0.0+12'), descarregar: descarregar)),
          child: const Text('abrir'),
        ),
      ),
    ));
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  testWidgets('o aviso mostra as versões e as novidades, e não descarrega nada', (t) async {
    final m = (await t.runAsync(_manifesto))!;
    var chamadas = 0;
    await abrir(t, m, (_, _) async {
      chamadas++;
      return File('x');
    }, []);
    expect(find.text('Há uma versão nova do DartRAD IDE'), findsOneWidget);
    expect(find.textContaining('1.0.0+12'), findsOneWidget);
    expect(find.textContaining('1.0.1+13'), findsOneWidget);
    expect(find.text('Correções no inspetor.'), findsOneWidget);
    expect(find.text('Aceitar e descarregar'), findsOneWidget);
    expect(chamadas, 0, reason: 'nada se descarrega antes de aceitar');
  });

  testWidgets('"Agora não" fecha sem descarregar e devolve null', (t) async {
    final m = (await t.runAsync(_manifesto))!;
    var chamadas = 0;
    final resultado = <SetupVerificado?>[];
    await abrir(t, m, (_, _) async {
      chamadas++;
      return File('x');
    }, resultado);
    await t.tap(find.text('Agora não'));
    await t.pumpAndSettle();
    expect(resultado, [null]);
    expect(chamadas, 0);
  });

  testWidgets('aceitar descarrega uma vez, confere e devolve o setup verificado', (t) async {
    final m = (await t.runAsync(_manifesto))!;
    var chamadas = 0;
    final resultado = <SetupVerificado?>[];
    await abrir(t, m, (man, progresso) async {
      chamadas++;
      progresso(5);
      return File(p.join(tmp.path, man.nomeFicheiro))..writeAsBytesSync(_conteudo);
    }, resultado);
    // A descarga e o SHA-256 leem o disco de verdade: correm fora do relógio falso dos testes.
    await t.runAsync(() async {
      await t.tap(find.text('Aceitar e descarregar'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(chamadas, 1);
    expect(resultado.single?.manifesto, same(m));
  });

  testWidgets('um setup que não confere não sai do diálogo: mostra o motivo e apaga o ficheiro', (t) async {
    final m = (await t.runAsync(_manifesto))!;
    final resultado = <SetupVerificado?>[];
    late File gravado;
    await abrir(t, m, (man, _) async => gravado = File(p.join(tmp.path, man.nomeFicheiro))..writeAsBytesSync([9, 9, 9, 9, 9]), resultado);
    // A descarga e o SHA-256 leem o disco de verdade: correm fora do relógio falso dos testes.
    await t.runAsync(() async {
      await t.tap(find.text('Aceitar e descarregar'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pumpAndSettle();
    expect(find.text('A atualização não foi feita'), findsOneWidget);
    expect(find.textContaining('SHA-256'), findsOneWidget);
    expect(gravado.existsSync(), isFalse);
    await t.tap(find.text('Fechar'));
    await t.pumpAndSettle();
    expect(resultado, [null]);
  });

  testWidgets('uma descarga que falha mostra o motivo', (t) async {
    final m = (await t.runAsync(_manifesto))!;
    await abrir(t, m, (_, _) async => throw const DescargaFalhada('HTTP 404'), []);
    await t.tap(find.text('Aceitar e descarregar'));
    await t.pumpAndSettle();
    expect(find.text('A atualização não foi feita'), findsOneWidget);
    expect(find.textContaining('HTTP 404'), findsOneWidget);
  });

  testWidgets('em inglês: textos e novidades em inglês', (t) async {
    ideLanguage.value = 'en';
    final m = (await t.runAsync(_manifesto))!;
    await abrir(t, m, (_, _) async => File('x'), []);
    expect(find.text('A new version of DartRAD IDE is available'), findsOneWidget);
    expect(find.text('Inspector fixes.'), findsOneWidget);
    expect(find.text('Accept and download'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
  });

  group('descarregarSetup, contra um servidor local', () {
    late HttpServer servidor;
    late Uri base;
    HttpOverrides? antes;
    setUp(() async {
      // Os testes de widget trocam o HttpClient por um que responde 400 a tudo; aqui quer-se o verdadeiro.
      antes = HttpOverrides.current;
      HttpOverrides.global = null;
      servidor = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      base = Uri.parse('http://127.0.0.1:${servidor.port}');
      servidor.listen((r) async {
        switch (r.uri.path) {
          case '/setup.exe':
            r.response.add(_conteudo);
          case '/grande.exe':
            r.response.add(List.filled(50, 1));
          case '/salto':
            r.response
              ..statusCode = HttpStatus.found
              ..headers.set('location', 'http://evil.example/setup.exe');
          default:
            r.response.statusCode = HttpStatus.notFound;
        }
        await r.response.close();
      });
    });
    tearDown(() async {
      await servidor.close(force: true);
      HttpOverrides.global = antes;
    });
    bool soLocal(Uri u) => u.host == '127.0.0.1';

    test('grava o setup numa pasta nova, com o nome dado, e conta o progresso', () async {
      final recebidos = <int>[];
      final f = await descarregarSetup(base.resolve('/setup.exe'), 'DartRAD_teste.exe', 5, recebidos.add, permitido: soLocal);
      addTearDown(() => f.parent.deleteSync(recursive: true));
      expect(f.readAsBytesSync(), _conteudo);
      expect(p.basename(f.path), 'DartRAD_teste.exe');
      expect(recebidos.last, 5);
    });

    test('um endereço não permitido é recusado sem pedido', () async {
      await expectLater(descarregarSetup(base.resolve('/setup.exe'), 'x.exe', 5, (_) {}), throwsA(isA<DescargaFalhada>()));
    });

    test('um redireccionamento para fora é recusado', () async {
      await expectLater(descarregarSetup(base.resolve('/salto'), 'x.exe', 5, (_) {}, permitido: soLocal), throwsA(isA<DescargaFalhada>()));
    });

    test('mais bytes do que o anunciado param a descarga', () async {
      await expectLater(descarregarSetup(base.resolve('/grande.exe'), 'x.exe', 5, (_) {}, permitido: soLocal), throwsA(isA<DescargaFalhada>()));
    });

    test('um erro HTTP é recusado', () async {
      await expectLater(descarregarSetup(base.resolve('/nada'), 'x.exe', 5, (_) {}, permitido: soLocal), throwsA(isA<DescargaFalhada>()));
    });
  });
}
