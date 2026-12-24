// Ajuda ▸ Procurar atualizações… (m6-plataformas-1-3-2): o que o menu diz em cada resultado, e o que
// faz com um setup conferido: guarda a versão aceite e corre o setup (que fecha o IDE). Sem rede: a
// procura, o aviso e o correr são trocados por versões de teste.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/procurar_atualizacoes.dart';
import 'package:dartrad_studio/ui/atualizacoes_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _conteudo = [1, 2, 3, 4, 5];

/// Um manifesto verificado de 1.0.1+13 e um setup no disco que confere com ele.
Future<(Manifesto, SetupVerificado)> _setup(Directory tmp) async {
  final chave = await Ed25519().newKeyPair();
  final sha = (await Sha256().hash(_conteudo)).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  final bytes = utf8.encode(jsonEncode({
    'tipo': 'dartrad-update',
    'plataforma': 'windows-x64',
    'canal': 'estavel',
    'versao': '1.0.1',
    'build': 13,
    'url': 'https://vbcsoftsuite.com/descargas/DartRAD_Studio_1.0.1_setup.exe',
    'tamanho': _conteudo.length,
    'sha256': sha,
    'emitidoEm': '2026-12-07T10:00:00Z',
    'validoAte': '2026-12-21T10:00:00Z',
    'notas': {'pt': 'Correções.', 'en': 'Fixes.'},
  }));
  final assinatura = await Ed25519().sign([...utf8.encode(kPrefixoAssinatura), ...bytes], keyPair: chave);
  final m = await verificarManifesto(
    jsonEncode({'manifesto': base64Encode(bytes), 'assinatura': base64Encode(assinatura.bytes)}),
    (await chave.extractPublicKey()).bytes,
    agora: DateTime.utc(2026, 12, 8),
    instalada: VersaoApp.ler('1.0.0+12'),
  );
  final f = File(p.join(tmp.path, m.nomeFicheiro))..writeAsBytesSync(_conteudo);
  final (setup, motivo) = await conferirSetup(f, m);
  if (setup == null) throw StateError(motivo ?? 'setup');
  return (m, setup);
}

void main() {
  late Directory tmp;
  late StudioController ctl;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dartrad_atualizacoes_menu_');
    ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  });
  tearDown(() {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  EstadoAtualizacoes estado() => EstadoAtualizacoes.ler(de: File(p.join(tmp.path, 'atualizacoes.json')));

  Future<void> abrir(
    WidgetTester t,
    Procurador procurar, {
    EstadoAtualizacoes? est,
    AvisoAtualizacao? avisar,
    List<SetupVerificado>? corridos,
    ConferirSetup? conferir,
  }) async {
    await t.pumpWidget(MaterialApp(
      home: Builder(
        builder: (c) => TextButton(
          onPressed: () => procurarAtualizacoesNoMenu(
            c,
            ctl,
            procurar: procurar,
            estado: est ?? estado(),
            avisar: avisar ?? (_, _, _) async => null,
            correr: (s) async => corridos?.add(s),
            // Por omissão, o setup confere outra vez (o real lê o disco: está no teste à parte).
            conferir: conferir ?? (f, m) async => (null, 'por conferir'),
          ),
          child: const Text('procurar'),
        ),
      ),
    ));
    await t.tap(find.text('procurar'));
    await t.pumpAndSettle();
  }

  testWidgets('sem chave: diz que as atualizações ainda não estão ligadas', (t) async {
    await abrir(t, (_) async => const SemChave());
    expect(find.byKey(const ValueKey('atualizacoes-resultado')), findsOneWidget);
    expect(find.textContaining('ainda não estão ligadas'), findsOneWidget);
  });

  testWidgets('em dia: diz que é a versão mais recente', (t) async {
    await abrir(t, (_) async => const EmDia());
    expect(find.textContaining('Tens a versão mais recente'), findsOneWidget);
  });

  testWidgets('falha: mostra o motivo', (t) async {
    await abrir(t, (_) async => const ProcuraFalhou('o servidor respondeu HTTP 404'));
    expect(find.textContaining('HTTP 404'), findsOneWidget);
  });

  testWidgets('a procura recebe a maior versão já aceite', (t) async {
    final est = estado()..aceitar(VersaoApp.ler('1.0.1+13'));
    VersaoApp? recebida;
    await abrir(t, (maior) async {
      recebida = maior;
      return const EmDia();
    }, est: est);
    expect(recebida, VersaoApp.ler('1.0.1+13'));
  });

  testWidgets('versão nova recusada no aviso: não guarda nem corre nada', (t) async {
    final (m, _) = (await t.runAsync(() => _setup(tmp)))!;
    final corridos = <SetupVerificado>[];
    final est = estado();
    await abrir(t, (_) async => HaVersaoNova(m), est: est, corridos: corridos);
    expect(corridos, isEmpty);
    expect(est.maiorAceite, isNull);
  });

  testWidgets('setup conferido: guarda a versão aceite e corre o setup', (t) async {
    final (m, setup) = (await t.runAsync(() => _setup(tmp)))!;
    final corridos = <SetupVerificado>[];
    VersaoApp? instaladaNoAviso;
    final conferidos = <(File, Manifesto)>[];
    await abrir(
      t,
      (_) async => HaVersaoNova(m),
      avisar: (_, mm, instalada) async {
        instaladaNoAviso = instalada;
        return setup;
      },
      corridos: corridos,
      conferir: (f, mm) async {
        conferidos.add((f, mm));
        return (setup, null);
      },
    );
    expect(instaladaNoAviso, kIdeInstalada);
    expect(conferidos, [(setup.ficheiro, setup.manifesto)], reason: 'confere outra vez antes de correr');
    expect(corridos, [setup]);
    expect(estado().maiorAceite, VersaoApp.ler('1.0.1+13'), reason: 'gravado em atualizacoes.json');
  });

  testWidgets('o setup mudou no disco depois do aviso: não corre e diz porquê', (t) async {
    final (m, setup) = (await t.runAsync(() => _setup(tmp)))!;
    final corridos = <SetupVerificado>[];
    await abrir(
      t,
      (_) async => HaVersaoNova(m),
      avisar: (_, _, _) async => setup,
      corridos: corridos,
      conferir: (_, _) async => (null, 'o SHA-256 não confere'),
    );
    expect(corridos, isEmpty);
    expect(find.textContaining('o SHA-256 não confere'), findsOneWidget);
  });

  test('o conferir por omissão é o conferirSetup: um ficheiro trocado no disco é recusado', () async {
    final (m, setup) = await _setup(tmp);
    final (ok, _) = await conferirSetupAntesDeCorrer(setup.ficheiro, m);
    expect(ok, isNotNull);
    setup.ficheiro.writeAsBytesSync([9, 9, 9, 9, 9]);
    final (troca, motivo) = await conferirSetupAntesDeCorrer(setup.ficheiro, m);
    expect(troca, isNull);
    expect(motivo, contains('SHA-256'));
  });
}
