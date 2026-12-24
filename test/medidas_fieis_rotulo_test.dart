// Decisão do Líder (17/12) para a m5-ide-1-3-65: a opção m3Metrics (a chave interna não muda) passa a chamar-se,
// no IDE, «Medidas fiéis ao Flutter (Material 3 e iOS)» e a Ajuda diz o que muda em cada estilo.
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/l10n/ide_en.dart';
import 'package:flutter_test/flutter_test.dart';

String _read(String path) => File(path).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  const rotulo = 'Medidas fiéis ao Flutter (Material 3 e iOS)';
  const rotuloEn = 'Flutter-faithful sizing (Material 3 and iOS)';

  test('o rótulo e a descrição da opção têm inglês, e o rótulo antigo já não existe', () {
    expect(ideStringsEn[rotulo], rotuloEn);
    expect(ideStringsEn.containsKey('Medidas Material 3'), isFalse);
    final descricao = ideStringsEn.keys.where((k) => k.startsWith('Muda o aspeto das abas')).single;
    expect(descricao, contains('texto das páginas iOS'));
    expect(ideStringsEn[descricao], contains('iOS'));
  });

  test('o diálogo usa o rótulo novo', () {
    final dialogs = _read('lib/ui/dialogs.dart');
    expect(dialogs, contains("tr('$rotulo')"));
    expect(dialogs, isNot(contains("tr('Medidas Material 3')")));
  });

  test('o capítulo do tema e as Novidades dizem o que a opção muda no Material e no iOS (pt e en)', () {
    for (final f in ['Docs/ajuda/09-tema-linguas-arranque.md', 'Docs/ajuda/novidades.md']) {
      final t = _read(f);
      expect(t, contains('**$rotulo**'), reason: f);
      expect(t, contains('iOS'), reason: f);
      expect(t, contains('Material'), reason: f);
      expect(t, isNot(contains('**Medidas Material 3**')), reason: f);
    }
    for (final f in ['Docs/ajuda/en/09-tema-linguas-arranque.md', 'Docs/ajuda/en/novidades.md']) {
      final t = _read(f);
      expect(t, contains('**$rotuloEn**'), reason: f);
      expect(t, contains('iOS'), reason: f);
      expect(t, isNot(contains('Material 3 sizing')), reason: f);
    }
  });

  test('as páginas de referência afetadas usam o nome novo da opção e os ficheiros estão iguais ao gerado', () {
    for (final id in ['TButton', 'TComboBox', 'TPageControl']) {
      final pt = referenceMarkdown(id)!;
      final en = referenceMarkdown(id, lang: 'en')!;
      expect(pt, contains('Medidas fiéis ao Flutter'), reason: id);
      expect(pt, isNot(contains('Medidas Material 3')), reason: id);
      expect(en, contains('Flutter-faithful sizing'), reason: id);
      expect(en, isNot(contains('Material 3 sizing')), reason: id);
      expect(_read('Docs/ajuda/referencia/$id.md'), pt);
      expect(_read('Docs/ajuda/en/referencia/$id.md'), en);
    }
  });
}
