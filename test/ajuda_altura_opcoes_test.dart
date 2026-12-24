// m5-ide-1-4-37: a Ajuda do TCheckBox e do TRadioButton diz de onde vem a altura desde a m5-ide-1-4-3:
// 48 px com as Medidas fiéis ao Flutter, 25 sem elas, e a medida gravada vale sempre.
import 'dart:io';

import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pt = 'Um Height ou um Width gravado vale sempre, mesmo 25. Com a opção ligada, um componente largado da paleta traz só o Width gravado; o Height só se grava quando o mudas.';
  const en = 'A saved Height or Width always applies, even 25. With this setting on, a component dropped from the palette only has its Width saved; the Height is only saved when you change it.';

  for (final type in ['TCheckBox', 'TRadioButton']) {
    test('$type: a dica do inspetor e a referência dizem de onde vem a altura (pt e en)', () {
      expect(
        propHelp(type, 'AutoSize'),
        allOf(contains('48 px com Medidas fiéis ao Flutter'), contains('25 px com a opção desligada'), contains(pt)),
      );
      expect(
        propHelp(type, 'AutoSize', lang: 'en'),
        allOf(contains('48 px with Flutter-faithful sizing'), contains('25 px with it turned off'), contains(en)),
      );
      expect(File('Docs/ajuda/referencia/$type.md').readAsStringSync(), contains(pt));
      expect(File('Docs/ajuda/en/referencia/$type.md').readAsStringSync(), contains(en));
    });
  }

  // A altura vem sempre do flutterPaletteHeights (a lista da paleta): se ela mudar e a Ajuda não, isto falha.
  for (final (lang, dir, frase) in [
    ('pt', 'Docs/ajuda/referencia', 'com as Medidas fiéis ao Flutter, altura '),
    ('en', 'Docs/ajuda/en/referencia', 'with Flutter-faithful sizing, height '),
  ]) {
    test('o tamanho ao criar diz a altura do Flutter nos componentes da lista, e só neles ($lang)', () {
      const alturas = CompModel.flutterPaletteHeights;
      expect(alturas, isNotEmpty);
      final pages = referencePages(lang: lang);
      expect(pages.keys, containsAll(alturas.keys));
      for (final id in pages.keys) {
        for (final (origem, texto) in [
          ('gerada', referenceMarkdown(id, lang: lang)!),
          ('gravada', File('$dir/$id.md').readAsStringSync()),
        ]) {
          final h = alturas[id];
          if (h == null) {
            expect(texto, isNot(contains(frase)), reason: '$id ($origem)');
          } else {
            final m = metaOf(id);
            expect(texto, contains('${m.width.round()} × ${m.height.round()}; $frase$h)'), reason: '$id ($origem)');
          }
        }
      }
    });
  }
}
