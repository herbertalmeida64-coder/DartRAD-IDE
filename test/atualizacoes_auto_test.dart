// Atualizações automáticas (1.0.2): a definição atualizacoesAutomaticas (ligada por omissão), a procura ao
// arrancar (uma vez por dia, em silêncio quando não há nada, falha ou falta a chave) e o aviso discreto
// que só abre o aviso do Setup. Sem rede: a procura é trocada por uma de teste.
import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/atualizacoes_auto.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/procurar_atualizacoes.dart';
import 'package:dartrad_studio/ui/atualizacoes_menu.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _chave = List<int>.filled(32, 7);
final _agora = DateTime.utc(2026, 12, 11, 9);

/// Um manifesto verdadeiro de 1.0.2+14, assinado com uma chave que nasce aqui (sem rede).
Future<Manifesto> _manifesto() async {
  final chave = await Ed25519().newKeyPair();
  final bytes = utf8.encode(jsonEncode({
    'tipo': 'dartrad-update',
    'plataforma': 'windows-x64',
    'canal': 'estavel',
    'versao': '1.0.2',
    'build': 14,
    'url': 'https://vbcsoftsuite.com/descargas/DartRAD_IDE_1.0.2_setup.exe',
    'tamanho': 5,
    'sha256': 'a' * 64,
    'emitidoEm': '2026-12-10T10:00:00Z',
    'validoAte': '2026-12-24T10:00:00Z',
    'notas': {'pt': 'Correções.', 'en': 'Fixes.'},
  }));
  final assinatura = await Ed25519().sign([...utf8.encode(kPrefixoAssinatura), ...bytes], keyPair: chave);
  return verificarManifesto(
    jsonEncode({'manifesto': base64Encode(bytes), 'assinatura': base64Encode(assinatura.bytes)}),
    (await chave.extractPublicKey()).bytes,
    agora: _agora,
    instalada: VersaoApp.ler('1.0.0+12'),
  );
}

void main() {
  late Directory tmp;
  late EstadoAtualizacoes estado;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dartrad_atualizacoes_auto_');
    estado = EstadoAtualizacoes.ler(de: File(p.join(tmp.path, 'atualizacoes.json')));
  });
  tearDown(() {
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  group('a definição', () {
    test('está ligada por omissão e sem a chave no ficheiro', () {
      expect(StudioSettings().atualizacoesAutomaticas, isTrue);
      final f = File(p.join(tmp.path, 'settings.json'))..writeAsStringSync('{"theme":"dark"}');
      expect(StudioSettings.load(from: f).atualizacoesAutomaticas, isTrue);
    });

    test('desligada, grava-se e volta desligada', () {
      final f = File(p.join(tmp.path, 'settings.json'));
      final s = StudioSettings.load(from: f);
      expect(s.atualizacoesAutomaticas, isTrue);
      s.atualizacoesAutomaticas = false;
      // load() aponta o save ao ficheiro do utilizador: grava-se o JSON pelo mesmo caminho com a pasta de teste.
      useDartradDataDir(tmp.path);
      addTearDown(() => useDartradDataDir(null));
      s.save();
      expect(jsonDecode(f.readAsStringSync())['atualizacoesAutomaticas'], isFalse);
      expect(StudioSettings.load(from: f).atualizacoesAutomaticas, isFalse);
    });
  });

  group('procuraAutomatica', () {
    var pedidos = 0;
    Future<ResultadoProcura> Function(VersaoApp?) com(ResultadoProcura r) => (_) async {
          pedidos++;
          return r;
        };
    setUp(() => pedidos = 0);

    test('ligada e com chave: procura e devolve a versão nova', () async {
      final m = await _manifesto();
      final r = await procuraAutomatica(
          ligada: true, estado: estado, agora: _agora, chave: _chave, procurar: com(HaVersaoNova(m)));
      expect(r, same(m));
      expect(pedidos, 1);
    });

    test('desligada: não vai ao site', () async {
      final r = await procuraAutomatica(
          ligada: false, estado: estado, agora: _agora, chave: _chave, procurar: com(const EmDia()));
      expect(r, isNull);
      expect(pedidos, 0);
      expect(estado.ultimaProcura, isNull);
    });

    test('sem chave pública: calada, não vai ao site e não gasta o dia', () async {
      final r = await procuraAutomatica(
          ligada: true, estado: estado, agora: _agora, chave: const [], procurar: com(const SemChave()));
      expect(r, isNull);
      expect(pedidos, 0);
      expect(estado.ultimaProcura, isNull);
    });

    test('uma vez por dia: a segunda procura no mesmo dia não vai ao site; passado um dia, vai', () async {
      final m = await _manifesto();
      Future<Manifesto?> procurar(DateTime agora) => procuraAutomatica(
          ligada: true,
          estado: EstadoAtualizacoes.ler(de: File(p.join(tmp.path, 'atualizacoes.json'))),
          agora: agora,
          chave: _chave,
          procurar: com(HaVersaoNova(m)));
      expect(await procurar(_agora), isNotNull);
      expect(await procurar(_agora.add(const Duration(hours: 23))), isNull);
      expect(pedidos, 1);
      expect(await procurar(_agora.add(const Duration(hours: 24))), isNotNull);
      expect(pedidos, 2);
    });

    test('a hora da última procura guarda-se em atualizacoes.json, ao lado da versão aceite', () async {
      estado.aceitar(VersaoApp.ler('1.0.1+13'));
      await procuraAutomatica(ligada: true, estado: estado, agora: _agora, chave: _chave, procurar: com(const EmDia()));
      final lido = EstadoAtualizacoes.ler(de: File(p.join(tmp.path, 'atualizacoes.json')));
      expect(lido.ultimaProcura, _agora);
      expect(lido.maiorAceite, VersaoApp.ler('1.0.1+13'));
    });

    test('um relógio que recuou (última procura no futuro) não bloqueia a procura', () async {
      estado.registarProcura(_agora.add(const Duration(days: 30)));
      final r = await procuraAutomatica(
          ligada: true, estado: estado, agora: _agora, chave: _chave, procurar: com(const EmDia()));
      expect(r, isNull);
      expect(pedidos, 1);
    });

    test('se a hora não se grava (atualizacoes.json não se escreve), não procura: senão era a cada arranque', () async {
      // Uma pasta no lugar do ficheiro: a escrita falha.
      final dir = Directory(p.join(tmp.path, 'bloqueado.json'))..createSync();
      final mau = EstadoAtualizacoes.ler(de: File(dir.path));
      final r = await procuraAutomatica(
          ligada: true, estado: mau, agora: _agora, chave: _chave, procurar: com(const EmDia()));
      expect(r, isNull);
      expect(pedidos, 0);
    });

    test('só procura num arranque normal: não na captura, no guião nem com DARTRAD_SEM_ATUALIZACOES', () {
      expect(procuraAutomaticaPermitida(captura: false, guiao: false, env: const {}), isTrue);
      expect(procuraAutomaticaPermitida(captura: true, guiao: false, env: const {}), isFalse);
      expect(procuraAutomaticaPermitida(captura: false, guiao: true, env: const {}), isFalse);
      expect(procuraAutomaticaPermitida(captura: false, guiao: false, env: const {kVariavelSemProcuraAutomatica: '1'}), isFalse);
      expect(procuraAutomaticaPermitida(captura: false, guiao: false, env: const {kVariavelSemProcuraAutomatica: ''}), isTrue);
    });

    test('em dia: calada', () async {
      expect(
          await procuraAutomatica(
              ligada: true, estado: estado, agora: _agora, chave: _chave, procurar: com(const EmDia())),
          isNull);
    });

    test('falha, ou exceção: calada, e a falha também conta como a procura do dia', () async {
      expect(
          await procuraAutomatica(
              ligada: true, estado: estado, agora: _agora, chave: _chave, procurar: com(const ProcuraFalhou('sem rede'))),
          isNull);
      expect(estado.ultimaProcura, _agora);
      final outro = EstadoAtualizacoes.ler(de: File(p.join(tmp.path, 'outro.json')));
      expect(
          await procuraAutomatica(
              ligada: true,
              estado: outro,
              agora: _agora,
              chave: _chave,
              procurar: (_) async => throw const SocketException('caiu')),
          isNull);
    });
  });

  group('o aviso ao arrancar', () {
    late StudioController ctl;
    setUp(() => ctl = StudioController(settings: StudioSettings(), runtimeSource: ''));

    Future<void> abrir(
      WidgetTester t, {
      bool ligada = true,
      List<int>? chave,
      required Future<ResultadoProcura> Function(VersaoApp?) procurar,
      List<Manifesto>? avisados,
    }) async {
      ctl.settings.atualizacoesAutomaticas = ligada;
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) => TextButton(
              onPressed: () => procurarAtualizacoesAoArrancar(
                c,
                ctl,
                estado: estado,
                agora: () => _agora,
                procurar: procurar,
                chave: chave ?? _chave,
                avisar: (_, m, _) async {
                  avisados?.add(m);
                  return null;
                },
              ),
              child: const Text('arrancar'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('arrancar'));
      await t.pumpAndSettle();
    }

    final aviso = find.byKey(const ValueKey('atualizacoes-aviso-discreto'));

    testWidgets('versão nova: só um aviso discreto; o aviso do Setup só abre em «Ver»', (t) async {
      final m = await t.runAsync(_manifesto);
      final avisados = <Manifesto>[];
      await abrir(t, procurar: (_) async => HaVersaoNova(m!), avisados: avisados);
      expect(aviso, findsOneWidget);
      expect(avisados, isEmpty, reason: 'nada abre sem o utilizador querer');
      await t.tap(find.text('Ver'));
      await t.pumpAndSettle();
      expect(avisados, [m]);
    });

    testWidgets('desligada, em dia, falha ou sem chave: não aparece nada', (t) async {
      final m = await t.runAsync(_manifesto);
      await abrir(t, ligada: false, procurar: (_) async => HaVersaoNova(m!));
      expect(aviso, findsNothing);
      await abrir(t, procurar: (_) async => const EmDia());
      expect(aviso, findsNothing);
      await abrir(t, procurar: (_) async => const ProcuraFalhou('sem rede'));
      expect(aviso, findsNothing);
      await abrir(t, chave: const [], procurar: (_) async => HaVersaoNova(m!));
      expect(aviso, findsNothing);
    });
  });
}
