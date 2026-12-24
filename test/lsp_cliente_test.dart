// m5-ide-1-2-2, fatia 1: o transporte JSON-RPC e o cliente do servidor de linguagem, contra um
// servidor falso (test/lsp_falso.dart). O teste com o servidor real está em
// test/lsp_servidor_real_test.dart e só corre no completo.
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/jsonrpc_transporte.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'lsp_falso.dart';

/// Os pids a que se pediu para matar a árvore (o taskkill verdadeiro nunca corre nos testes).
final treeKills = <int>[];

/// Um cliente ligado a processos falsos; cada arranque cria um novo, guardado na lista.
(DartLanguageClient, List<FakeLspProcess>) fakeClient({
  bool ignoreExit = false,
  Map<String, Object?>? renameEdit,
  Duration grace = const Duration(milliseconds: 50),
}) {
  final started = <FakeLspProcess>[];
  final c = DartLanguageClient(
    dartExecutable: 'dart',
    stopGrace: grace,
    killTree: (pid) async => treeKills.add(pid),
    starter: (exe, args, {workingDirectory}) async {
      final f = FakeLspProcess(ignoreExit: ignoreExit, renameEdit: renameEdit);
      started.add(f);
      return f;
    },
  );
  return (c, started);
}

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('transporte', () {
    test('o enquadramento aceita mensagens partidas a meio e várias de uma vez', () {
      final a = encodeFrame({'id': 1, 'result': 'á'});
      final b = encodeFrame({'method': 'x'});
      final d = FrameDecoder();
      expect(d.add(a.sublist(0, 7)), isEmpty);
      expect(d.add([...a.sublist(7), ...b.sublist(0, 30)]), [
        {'id': 1, 'result': 'á'},
      ]);
      expect(d.add(b.sublist(30)), [
        {'method': 'x'},
      ]);
    });

    test('pedido e resposta, erro do outro lado, notificação e pedido do outro lado', () async {
      final toServer = StreamController<List<int>>();
      final toClient = StreamController<List<int>>();
      final rpc = JsonRpcTransport(toClient.stream, toServer)..onRequest = (r) => 'ok:${r.method}';
      final fromClient = <Map<String, Object?>>[];
      final dec = FrameDecoder();
      toServer.stream.listen((b) {
        for (final m in dec.add(b)) {
          fromClient.add(m);
          if (m['method'] == 'soma') toClient.add(encodeFrame({'id': m['id'], 'result': 3}));
          if (m['method'] == 'falha') {
            toClient.add(
              encodeFrame({
                'id': m['id'],
                'error': {'code': -32601, 'message': 'não há'},
              }),
            );
          }
        }
      });
      final notes = <String>[];
      rpc.notifications.listen((n) => notes.add(n.method));

      expect(await rpc.request('soma', [1, 2]), 3);
      await expectLater(rpc.request('falha'), throwsA(isA<JsonRpcError>().having((e) => e.code, 'code', -32601)));
      toClient.add(encodeFrame({'method': 'aviso'}));
      toClient.add(encodeFrame({'id': 9, 'method': 'pergunta'}));
      await settle();
      expect(notes, ['aviso']);
      expect(fromClient.last, {'jsonrpc': '2.0', 'id': 9, 'result': 'ok:pergunta'});
    });

    test('sem resposta no prazo dá TimeoutException; ao fechar, os pendentes falham com JsonRpcClosed', () async {
      final toClient = StreamController<List<int>>();
      final rpc = JsonRpcTransport(
        toClient.stream,
        StreamController<List<int>>(),
        timeout: const Duration(milliseconds: 30),
      );
      await expectLater(rpc.request('lento'), throwsA(isA<TimeoutException>()));
      final pending = rpc.request('outro', null, const Duration(seconds: 5));
      await toClient.close();
      await expectLater(pending, throwsA(isA<JsonRpcClosed>()));
      expect(rpc.isClosed, isTrue);
      await expectLater(rpc.request('depois'), throwsA(isA<JsonRpcClosed>()));
    });
  });

  group('cliente: ciclo de vida', () {
    test('arranca com initialize e initialized e para com shutdown e exit', () async {
      final (c, started) = fakeClient();
      await c.start('/proj');
      expect(c.state, LspState.ready);
      await c.stop();
      final f = started.single;
      expect(f.methods, ['initialize', 'initialized', 'shutdown', 'exit']);
      expect(f.exited, isTrue);
      expect(f.killed, isFalse);
      expect(c.state, LspState.off);
    });

    test('condição 1: um só servidor de cada vez; ao trocar de projeto, o anterior para primeiro', () async {
      final (c, started) = fakeClient();
      await c.start('/a');
      await c.start('/b');
      expect(started, hasLength(2));
      expect(started[0].exited, isTrue, reason: 'o servidor do projeto anterior não pode ficar órfão');
      expect(started[0].methods, containsAllInOrder(['shutdown', 'exit']));
      expect(started[1].exited, isFalse);
      expect(c.root, '/b');
      await c.dispose();
      expect(started[1].exited, isTrue);
    });

    test('condição 1: se não sair com o exit, é morto ao fim do prazo (sem órfão)', () async {
      final (c, started) = fakeClient(ignoreExit: true);
      await c.start('/a');
      await c.dispose();
      expect(started.single.killed, isTrue);
      expect(started.single.exited, isTrue);
      expect(treeKills, contains(started.single.pid), reason: 'mata também os processos filhos');
    });

    test('condição 1: um stop pedido durante o arranque espera por ele e para o que arrancou', () async {
      final (c, started) = fakeClient();
      final starting = c.start('/a');
      final stopping = c.stop(); // antes de o processo existir
      await Future.wait([starting, stopping]);
      expect(started, hasLength(1));
      expect(started.single.exited, isTrue, reason: 'nada fica órfão');
      expect(c.state, LspState.off);
    });

    test('condição 1: dois arranques seguidos sem esperar deixam um só servidor vivo', () async {
      final (c, started) = fakeClient();
      await Future.wait([c.start('/a'), c.start('/b')]);
      expect(started, hasLength(2));
      expect(started[0].exited, isTrue);
      expect(started[1].exited, isFalse);
      expect(c.root, '/b');
      await c.dispose();
    });

    test('condição 3: escrever depois de o processo cair não lança erro', () async {
      final (c, started) = fakeClient();
      await c.start('/a');
      c.openDocument('/a/lib/x.dart', 'a');
      started.single.crash();
      c.changeDocument('/a/lib/x.dart', 'ab');
      await settle();
      await c.dispose();
    });

    test('condição 3: uma queda rearranca uma vez; a segunda deixa-o desligado até o religarem', () async {
      final (c, started) = fakeClient();
      final warnings = <LspWarning>[];
      c.onWarning = (w, _) => warnings.add(w);
      await c.start('/a');
      started.last.crash();
      await settle();
      expect(started, hasLength(2));
      expect(c.state, LspState.ready);
      expect(warnings, [LspWarning.restarting]);

      started.last.crash();
      await settle();
      expect(started, hasLength(2), reason: 'à segunda queda não rearranca');
      expect(c.state, LspState.crashed);
      expect(warnings.last, LspWarning.disabled);

      await c.start('/a'); // o utilizador volta a ligar
      expect(c.state, LspState.ready);
      expect(started, hasLength(3));
      await c.dispose();
    });

    test('sem SDK (o processo não arranca), fica desligado com aviso', () async {
      final c = DartLanguageClient(
        dartExecutable: 'dart',
        killTree: (_) async {},
        starter: (e, a, {workingDirectory}) => throw const ProcessException('dart', [], 'não existe'),
      );
      final warnings = <(LspWarning, String)>[];
      c.onWarning = (w, d) => warnings.add((w, d));
      await c.start('/a');
      expect(c.state, LspState.off);
      expect(warnings.single, (LspWarning.notStarted, 'não existe'));
    });
  });

  group('cliente: diagnósticos e documentos', () {
    test('publishDiagnostics guarda por ficheiro e uma lista vazia limpa', () async {
      final (c, started) = fakeClient();
      await c.start('/a');
      final file = p.join(Directory.systemTemp.path, 'a', 'lib', 'x.dart');
      started.single.notifyClient('textDocument/publishDiagnostics', {
        'uri': Uri.file(file).toString(),
        'diagnostics': [
          {
            'range': {
              'start': {'line': 2, 'character': 4},
              'end': {'line': 2, 'character': 9},
            },
            'message': 'Undefined name',
            'severity': 1,
            'code': 'undefined_identifier',
          },
        ],
      });
      await settle();
      final d = c.diagnosticsOf(file).single;
      expect((d.line, d.column, d.endColumn, d.isError, d.code), (2, 4, 9, true, 'undefined_identifier'));
      started.single.notifyClient('textDocument/publishDiagnostics', {
        'uri': Uri.file(file).toString(),
        'diagnostics': <Object>[],
      });
      await settle();
      expect(c.diagnosticsOf(file), isEmpty);
      await c.dispose();
    });

    test('didOpen, didChange com versão a subir e didClose', () async {
      final (c, started) = fakeClient();
      await c.start('/a');
      c
        ..openDocument('/a/lib/x.dart', 'a')
        ..changeDocument('/a/lib/x.dart', 'ab')
        ..closeDocument('/a/lib/x.dart');
      await settle();
      final f = started.single;
      expect(f.methods.sublist(2), ['textDocument/didOpen', 'textDocument/didChange', 'textDocument/didClose']);
      final change = f.received.firstWhere((m) => m['method'] == 'textDocument/didChange');
      expect(((change['params']! as Map)['textDocument'] as Map)['version'], 2);
      await c.dispose();
    });
  });

  group('mudar o nome', () {
    test('willRenameFiles devolve as edições por ficheiro', () async {
      final root = p.join(Directory.systemTemp.path, 'proj_lsp');
      final other = p.join(root, 'lib', 'main.dart');
      final (c, _) = fakeClient(
        renameEdit: {
          'changes': {
            Uri.file(other).toString(): [
              {
                'range': {
                  'start': {'line': 0, 'character': 8},
                  'end': {'line': 0, 'character': 14},
                },
                'newText': 'b.dart',
              },
            ],
          },
        },
      );
      await c.start(root);
      final edits = await c.willRename(p.join(root, 'lib', 'a.dart'), p.join(root, 'lib', 'b.dart'));
      expect(edits!.keys, [p.normalize(other)]);
      expect(applyTextEdits("import 'a.dart';\n", edits.values.single), "import 'b.dart';\n");
      await c.dispose();
    });

    test('sem servidor pronto, willRename devolve null (muda-se o nome como hoje)', () async {
      final (c, _) = fakeClient();
      expect(await c.willRename('/a/x.dart', '/a/y.dart'), isNull);
    });

    test('condição 4: só se aplicam as edições dentro da pasta do projeto', () {
      final root = p.join(Directory.systemTemp.path, 'proj_lsp');
      const e = [LspTextEdit(0, 0, 0, 0, 'x')];
      final r = editsInsideProject(root, {
        p.join(root, 'lib', 'a.dart'): e,
        p.join(Directory.systemTemp.path, 'outro', 'b.dart'): e,
        p.join(root, '..', 'fora.dart'): e,
        p.join('${root}_irmao', 'c.dart'): e,
      });
      expect(r.inside.keys, [p.join(root, 'lib', 'a.dart')]);
      expect(r.refused, hasLength(3));
    });

    test('documentChanges também conta; URIs que não são file: ignoram-se', () {
      final f = p.join(Directory.systemTemp.path, 'x.dart');
      final m = workspaceEditFiles({
        'documentChanges': [
          {
            'textDocument': {'uri': Uri.file(f).toString(), 'version': 3},
            'edits': [
              {
                'range': {
                  'start': {'line': 1, 'character': 0},
                  'end': {'line': 1, 'character': 1},
                },
                'newText': 'Z',
              },
            ],
          },
          {'kind': 'rename', 'oldUri': 'file:///a', 'newUri': 'file:///b'},
        ],
        'changes': {
          'untitled:1': [<String, Object?>{}],
        },
      });
      expect(m.keys, [p.normalize(f)]);
      expect(applyTextEdits('a\nb\nc', m.values.single), 'a\nZ\nc');
    });

    test('com a mesma posição, as inserções ficam pela ordem da lista; o CR do fim de linha não conta', () {
      const same = [LspTextEdit(0, 1, 0, 1, 'X'), LspTextEdit(0, 1, 0, 1, 'Y')];
      expect(applyTextEdits('ab', same), 'aXYb');
      expect(applyTextEdits('ab\r\ncd', const [LspTextEdit(0, 9, 0, 9, '!')]), 'ab!\r\ncd');
    });

    test('condição 4: uma junção dentro do projeto que aponte para fora conta como fora', () {
      final tmp = Directory.systemTemp.createTempSync('lsp_juncao_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final root = Directory(p.join(tmp.path, 'proj'))..createSync();
      final outside = Directory(p.join(tmp.path, 'fora'))..createSync();
      try {
        Link(p.join(root.path, 'ligacao')).createSync(outside.path);
      } on FileSystemException {
        markTestSkipped('sem permissão para criar ligações');
        return;
      }
      const e = [LspTextEdit(0, 0, 0, 0, 'x')];
      final r = editsInsideProject(root.path, {
        p.join(root.path, 'ligacao', 'x.dart'): e,
        p.join(root.path.toUpperCase(), 'lib', 'a.dart'): e,
      });
      expect(r.refused, [p.join(root.path, 'ligacao', 'x.dart')]);
      expect(r.inside, hasLength(1), reason: 'no Windows, maiúsculas e minúsculas no caminho são o mesmo');
    }, testOn: 'windows');

    test('diagnósticos: o servidor pode devolver a letra da unidade noutra caixa', () async {
      final (c, started) = fakeClient();
      await c.start('/a');
      final file = p.join(Directory.systemTemp.path, 'a', 'x.dart');
      final other = Platform.isWindows ? file[0].toLowerCase() + file.substring(1) : file;
      started.single.notifyClient('textDocument/publishDiagnostics', {
        'uri': Uri.file(other).toString(),
        'diagnostics': [
          {
            'range': {
              'start': {'line': 0, 'character': 0},
              'end': {'line': 0, 'character': 1},
            },
            'message': 'm',
          },
        ],
      });
      await settle();
      expect(c.diagnosticsOf(file), hasLength(1));
      await c.dispose();
    });

    test('várias edições na mesma linha aplicam-se pelas posições do texto original', () {
      const edits = [LspTextEdit(0, 0, 0, 1, 'XX'), LspTextEdit(0, 2, 0, 3, 'Y')];
      expect(applyTextEdits('abc', edits), 'XXbY');
    });
  });
}
