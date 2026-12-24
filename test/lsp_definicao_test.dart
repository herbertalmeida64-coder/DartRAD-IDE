// m5-ide-1-2-2, fatia 2: ir para a definição e o hover, contra o servidor falso.
import 'dart:io';

import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'lsp_falso.dart';

Map<String, Object?> range(int line, int col) => {
  'start': {'line': line, 'character': col},
  'end': {'line': line, 'character': col + 3},
};

Future<(DartLanguageClient, FakeLspProcess)> client({Object? definition, Object? hover}) async {
  late FakeLspProcess f;
  final c = DartLanguageClient(
    dartExecutable: 'dart',
    stopGrace: const Duration(milliseconds: 50),
    killTree: (_) async {},
    starter: (exe, args, {workingDirectory}) async =>
        f = FakeLspProcess(definitionResult: definition, hoverResult: hover),
  );
  await c.start('/a');
  return (c, f);
}

void main() {
  final file = p.join(Directory.systemTemp.path, 'proj', 'lib', 'a.dart');
  final uri = Uri.file(file).toString();

  group('definição: os três formatos da resposta', () {
    test('Location', () {
      final l = parseLocations({'uri': uri, 'range': range(4, 2)}).single;
      expect((l.path, l.line, l.column), (p.normalize(file), 4, 2));
    });

    test('Location[] e LocationLink[] (o nome, não o corpo todo)', () {
      expect(
        parseLocations([
          {'uri': uri, 'range': range(1, 0)},
          {'uri': uri, 'range': range(2, 0)},
        ]).map((l) => l.line),
        [1, 2],
      );
      final link = parseLocations([
        {'targetUri': uri, 'targetRange': range(10, 0), 'targetSelectionRange': range(11, 6)},
      ]).single;
      expect((link.line, link.column), (11, 6));
    });

    test('sem resposta ou com lixo, nada', () {
      expect(parseLocations(null), isEmpty);
      expect(parseLocations([<String, Object?>{}, 'x']), isEmpty);
      expect(parseLocations({'uri': 'dart:core', 'range': range(0, 0)}), isEmpty);
    });
  });

  group('hover: texto simples', () {
    test('MarkupContent em Markdown perde as cercas e as ênfases', () {
      final t = hoverText({
        'contents': {'kind': 'markdown', 'value': '```dart\nint soma(int a, int b)\n```\n\n**Soma** os dois `int`.\n'},
      });
      expect(t, 'int soma(int a, int b)\n\nSoma os dois int.');
    });

    test('MarkedString, listas e o corte a 12 linhas', () {
      expect(hoverText({'contents': 'só texto'}), 'só texto');
      expect(
        hoverText({
          'contents': [
            {'language': 'dart', 'value': 'class A'},
            'Uma classe.',
          ],
        }),
        'class A\n\nUma classe.',
      );
      final long = hoverText({'contents': List.generate(20, (i) => 'l$i').join('\n')})!;
      expect(long.split('\n'), hasLength(13));
      expect(long.split('\n').last, '…');
    });

    test('sem nada a dizer, null', () {
      expect(hoverText(null), isNull);
      expect(hoverText({'contents': '  \n '}), isNull);
    });
  });

  test('a posição de um offset (linha e coluna a contar de 0)', () {
    expect(positionOf('ab\ncd', 4), (line: 1, column: 1));
    expect(positionOf('ab', 99), (line: 0, column: 2));
    expect(positionOf('', 0), (line: 0, column: 0));
  });

  group('cliente', () {
    test('definition e hover pedem na posição certa e devolvem o convertido', () async {
      final (c, f) = await client(
        definition: {'uri': uri, 'range': range(7, 4)},
        hover: {
          'contents': {'kind': 'plaintext', 'value': 'int x'},
        },
      );
      final d = await c.definition(file, 3, 9);
      expect(d.single.line, 7);
      expect(await c.hover(file, 3, 9), 'int x');
      final req = f.received.firstWhere((m) => m['method'] == 'textDocument/definition');
      expect((req['params']! as Map)['position'], {'line': 3, 'character': 9});
      await c.dispose();
    });

    test('sem servidor pronto, vazio e null (o editor não espera)', () async {
      final c = DartLanguageClient(dartExecutable: 'dart', killTree: (_) async {});
      expect(await c.definition(file, 0, 0), isEmpty);
      expect(await c.hover(file, 0, 0), isNull);
    });
  });
}
