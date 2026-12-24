// m5-ide-1-2-5 (F2 e Ctrl+.), 1.º passo: o prepareRename e o rename do cliente, e a recusa das
// operações de ficheiro (condição 3: o F2 de uma classe não muda o nome do ficheiro), com o
// servidor falso.
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:flutter_test/flutter_test.dart';

import 'lsp_falso.dart';

Future<DartLanguageClient> client({Object? prepare, Object? rename}) async {
  final c = DartLanguageClient(
    dartExecutable: 'dart',
    stopGrace: const Duration(milliseconds: 50),
    killTree: (_) async {},
    starter: (e, a, {workingDirectory}) async => FakeLspProcess(prepareRenameResult: prepare, renameResult: rename),
  );
  await c.start('/a');
  return c;
}

Map<String, Object?> range(int l, int a, int b) => {
  'start': {'line': l, 'character': a},
  'end': {'line': l, 'character': b},
};

void main() {
  test('prepareRename: o intervalo e o nome; recusado (null) não abre nada', () async {
    final ok = await client(prepare: {'range': range(3, 6, 11), 'placeholder': 'total'});
    final r = await ok.prepareRename('/a/lib/x.dart', 3, 8);
    expect((r!.line, r.column, r.endColumn, r.text), (3, 6, 11, 'total'));
    await ok.dispose();
    final no = await client();
    expect(await no.prepareRename('/a/lib/x.dart', 0, 0), isNull);
    await no.dispose();
  });

  test('rename devolve o WorkspaceEdit do servidor', () async {
    final edit = {
      'changes': {
        'file:///a/lib/x.dart': [
          {'range': range(3, 6, 11), 'newText': 'soma'},
        ],
      },
    };
    final c = await client(rename: edit);
    expect(await c.rename('/a/lib/x.dart', 3, 8, 'soma'), edit);
    await c.dispose();
  });

  test('condição 3: um WorkspaceEdit com operações de ficheiro reconhece-se (e recusa-se inteiro)', () {
    expect(
      workspaceEditHasFileOps({
        'documentChanges': [
          {
            'textDocument': {'uri': 'file:///a/lib/x.dart', 'version': 1},
            'edits': <Object>[],
          },
          {'kind': 'rename', 'oldUri': 'file:///a/lib/a.dart', 'newUri': 'file:///a/lib/b.dart'},
        ],
      }),
      isTrue,
    );
    expect(
      workspaceEditHasFileOps({
        'documentChanges': [
          {
            'textDocument': {'uri': 'file:///a/lib/x.dart', 'version': 1},
            'edits': <Object>[],
          },
        ],
      }),
      isFalse,
    );
    expect(workspaceEditHasFileOps({'changes': <String, Object>{}}), isFalse);
  });
}
