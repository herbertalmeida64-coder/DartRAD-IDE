// m5-ide-1-3-61: o TAssets (texto e bytes dos ficheiros que a app leva) tem página na referência da Ajuda,
// em português e em inglês, ligada no índice e igual ao gerado em Docs/.
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/insight.dart';
import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  for (final lang in referenceLanguages) {
    final dir = lang == 'en' ? 'Docs/ajuda/en/referencia' : 'Docs/ajuda/referencia';

    group('TAssets na referência ($lang)', () {
      test('é uma página da referência, com título e palavras-chave', () {
        expect(referencePages(lang: lang).keys, contains('TAssets'));
        final md = referenceMarkdown('TAssets', lang: lang)!;
        expect(md, startsWith('# TAssets'));
        expect(md, contains(lang == 'en' ? 'Keywords: TAssets' : 'Palavras-chave: TAssets'));
      });

      test('documenta text, bytes, isDeclared e declare, os limites e a chave em falta', () {
        final md = referenceMarkdown('TAssets', lang: lang)!;
        for (final m in ['`text(chave)`', '`bytes(chave)`', '`isDeclared(chave)`', '`declare(chaves)`']) {
          expect(md, contains(m), reason: m);
        }
        expect(md, contains('`Future<String>`'));
        expect(md, contains('`Future<Uint8List>`'));
        expect(md, contains('assets/data/horarios.json'));
        expect(md, contains('`Ficheiro não declarado na app.`'));
        for (final limite in ['5 MB', '25 MB']) {
          expect(md, contains(limite), reason: limite);
        }
        expect(md, contains(lang == 'en' ? '## Example' : '## Exemplo'));
        expect(md, contains("await TAssets.text('assets/data/horarios.json')"));
      });

      test('o índice liga a página e o ficheiro em Docs está igual ao gerado', () {
        expect(referenceMarkdown('indice', lang: lang), contains('(TAssets.md)'));
        expect(_read('$dir/indice.md'), contains('(TAssets.md)'));
        expect(File('$dir/TAssets.md').existsSync(), isTrue, reason: 'corre tool/gerar_ajuda.dart');
        expect(_read('$dir/TAssets.md'), referenceMarkdown('TAssets', lang: lang));
        expect(_read('$dir/indice.md'), referenceMarkdown('indice', lang: lang));
      });
    });
  }

  test('o Code Insight conhece o TAssets e os seus métodos estáticos', () {
    final nomes = membersOf('TAssets').map((m) => m.name).toSet();
    expect(nomes, containsAll(['text', 'bytes', 'isDeclared', 'declare']));
    expect(membersOf('TAssets').firstWhere((m) => m.name == 'text').type, 'Future<String>');
    expect(membersOf('TAssets').firstWhere((m) => m.name == 'bytes').type, 'Future<Uint8List>');
    // Fora do TAssets não passa a haver estes membros nem os do Control.
    expect(nomes, isNot(contains('click')));
  });
}
