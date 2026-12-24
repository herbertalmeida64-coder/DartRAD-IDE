// Ajuda: referência gerada atualizada, ligações do manual válidas, pesquisa e janela.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/help_docs.dart';
import 'package:dartrad_studio/core/help_reference.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/ui/help_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Map<String, String> _manual([String dir = 'Docs/ajuda']) => {
      for (final f in Directory(dir).listSync().whereType<File>().where((f) => f.path.endsWith('.md')))
        p.basenameWithoutExtension(f.path): f.readAsStringSync(),
    };

/// O texto de uma página sem os blocos de código nem o código em linha (que ficam iguais
/// nas duas línguas: nomes de componentes, valores, exemplos).
String _prose(String md) =>
    md.replaceAll(RegExp(r'```.*?```', dotAll: true), '').replaceAll(RegExp(r'`[^`\n]*`'), '');

final _portuguese = RegExp('[ãõçáàâéêíóôúÃÕÇÁÀÂÉÊÍÓÔÚ]');

void main() {
  test('Docs/ajuda/referencia está igual ao gerado (corre tool/gerar_ajuda.dart)', () {
    for (final id in referencePages().keys) {
      final f = File('Docs/ajuda/referencia/$id.md');
      expect(f.existsSync(), isTrue, reason: '$id.md em falta');
      expect(f.readAsStringSync().replaceAll('\r\n', '\n'), referenceMarkdown(id), reason: '$id.md desatualizado');
    }
  });

  test('a referência em inglês (Docs/ajuda/en/referencia) está igual ao gerado', () {
    expect(referencePages(lang: 'en').keys, referencePages().keys);
    for (final id in referencePages().keys) {
      final f = File('Docs/ajuda/en/referencia/$id.md');
      expect(f.existsSync(), isTrue, reason: 'en/$id.md em falta (corre tool/gerar_ajuda.dart)');
      expect(f.readAsStringSync().replaceAll('\r\n', '\n'), referenceMarkdown(id, lang: 'en'),
          reason: 'en/$id.md desatualizado');
    }
  });

  test('a referência em inglês não tem texto em português', () {
    final left = <String>[];
    for (final id in referencePages().keys) {
      final md = referenceMarkdown(id, lang: 'en')!;
      expect(md, contains('Keywords:'), reason: id);
      for (final line in _prose(md).split('\n')) {
        if (_portuguese.hasMatch(line)) left.add('$id: $line');
      }
    }
    expect(left, isEmpty, reason: left.take(20).join('\n'));
  });

  test('o manual em inglês tem as mesmas páginas, com ligações válidas e palavras-chave', () {
    final pt = _manual(), en = _manual('Docs/ajuda/en');
    expect(en.keys.toSet(), pt.keys.toSet());
    final lib = HelpLibrary(en, lang: 'en');
    final link = RegExp(r'\]\(([^)]+)\)');
    final broken = <String>[];
    final left = <String>[];
    for (final page in lib.pages) {
      for (final m in link.allMatches(page.markdown)) {
        final href = m.group(1)!;
        if (href.contains('://')) continue;
        if (lib.resolve(page.id, href) == null) broken.add('${page.id} → $href');
      }
    }
    expect(broken, isEmpty);
    for (final page in lib.pages.where((p) => !p.isReference)) {
      expect(page.keywords, isNotEmpty, reason: 'en/${page.id} sem Keywords');
      expect(page.markdown, isNot(contains('Palavras-chave:')), reason: 'en/${page.id}');
      for (final line in _prose(page.markdown).split('\n')) {
        // "Português" é o nome da língua nas opções do IDE.
        if (_portuguese.hasMatch(line.replaceAll('Português', ''))) left.add('${page.id}: $line');
      }
    }
    expect(left, isEmpty, reason: left.take(20).join('\n'));
    String top(String q) => lib.search(q).first.page.id;
    expect(top('TExpander'), 'referencia/TExpander');
    expect(top('keyboard shortcuts'), 'atalhos');
  });

  test('a Ajuda carrega as páginas da língua pedida e cai no português se faltarem', () async {
    final all = _FakeBundle({
      'Docs/ajuda/faq.md': '# Perguntas\n\nPalavras-chave: faq.\n',
      'Docs/ajuda/atalhos.md': '# Atalhos\n\nPalavras-chave: teclas.\n',
      'Docs/ajuda/en/faq.md': '# Questions\n\nKeywords: faq.\n',
      'Docs/ajuda/referencia/TEdit.md': '# não conta\n',
    });
    final en = await loadHelpLibrary(all, 'en');
    expect(en.lang, 'en');
    expect(en.page('faq')!.title, 'Questions');
    expect(en.page('faq')!.keywords, 'faq.');
    expect(en.page('atalhos')!.title, 'Atalhos'); // ainda sem tradução
    expect(en.page('referencia/TEdit')!.markdown, contains('Keywords:'));
    final pt = await loadHelpLibrary(all, 'pt');
    expect(pt.lang, 'pt');
    expect(pt.page('faq')!.title, 'Perguntas');
    expect(pt.page('referencia/TEdit')!.markdown, contains('Palavras-chave:'));
    // Sem nenhuma página nessa língua, a Ajuda fica toda em português (e a janela avisa).
    final none = await loadHelpLibrary(_FakeBundle({'Docs/ajuda/faq.md': '# Perguntas\n'}), 'en');
    expect(none.lang, 'pt');
  });

  test('todos os componentes têm página, com propriedades e palavras-chave', () {
    for (final c in radComponents) {
      final md = referenceMarkdown(c.type)!;
      expect(md, startsWith('# ${c.type}'));
      expect(md, contains('Palavras-chave:'));
    }
  });

  test('as ligações entre páginas do manual apontam para páginas que existem', () {
    final lib = HelpLibrary(_manual());
    final link = RegExp(r'\]\(([^)]+)\)');
    final broken = <String>[];
    for (final page in lib.pages) {
      for (final m in link.allMatches(page.markdown)) {
        final href = m.group(1)!;
        if (href.contains('://')) continue;
        if (lib.resolve(page.id, href) == null) broken.add('${page.id} → $href');
      }
    }
    expect(broken, isEmpty);
    expect(lib.manual.length, greaterThanOrEqualTo(15));
    for (final page in lib.pages.where((p) => !p.isReference)) {
      expect(page.keywords, isNotEmpty, reason: '${page.id} sem Palavras-chave');
    }
  });

  test('pesquisa encontra a página certa (sem acentos, prefixos)', () {
    final lib = HelpLibrary(_manual());
    String top(String q) => lib.search(q).first.page.id;
    expect(top('sair sem guardar'), '06-formularios-e-navegacao');
    expect(top('teclado numerico'), anyOf('referencia/TEdit', '07-campos-e-validacao'));
    expect(top('modo escuro'), anyOf('09-tema-linguas-arranque', '15-receitas'));
    expect(top('TStringList'), anyOf('14-do-delphi-para-o-dartrad', 'referencia/TStrings'));
    expect(top('importar projeto flutter'), '11-projetos-flutter-existentes');
    expect(top('TExpander'), 'referencia/TExpander');
    expect(lib.search('xyzzy'), isEmpty);
  });

  testWidgets('janela da Ajuda: mostra a página, segue ligações e pesquisa', (tester) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final lib = HelpLibrary(_manual());
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: HelpView(library: lib, initialPage: 'referencia/TEdit', highlight: 'KeyboardType')),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Caixa de texto de uma linha', findRichText: true), findsWidgets);
    expect(find.byType(Table), findsWidgets);
    expect(find.textContaining('em código: keyboardType', findRichText: true), findsOneWidget);

    // Índice → FAQ.
    await tester.tap(find.text('Perguntas frequentes').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('O DartRAD é grátis', findRichText: true), findsOneWidget);
    // Voltar.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.textContaining('Caixa de texto de uma linha', findRichText: true), findsWidgets);

    // Pesquisa.
    await tester.enterText(find.byType(TextField), 'puxar para atualizar');
    await tester.pumpAndSettle();
    expect(find.text('TScrollBox'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  test('a tabela das unidades opcionais (pt e en) lista cada unidade com os seus componentes', () {
    for (final dir in ['Docs/ajuda', 'Docs/ajuda/en']) {
      final md = File('$dir/10-unidades-opcionais.md').readAsStringSync();
      for (final unit in radUnits.keys) {
        final row = RegExp('^\\| $unit \\|(.*)\$', multiLine: true).firstMatch(md);
        expect(row, isNotNull, reason: '$dir: falta a linha da unidade $unit');
        for (final c in radComponents.where((c) => c.unit == unit)) {
          expect(row!.group(1), contains(c.type), reason: '$dir: $unit sem ${c.type}');
        }
      }
    }
  });

  test('a Ajuda (pt e en) chama-se DartRAD IDE: «DartRAD Studio» só no caminho da pasta de instalação', () {
    const pasta = r'VBC SoftSuite\DartRAD Studio'; // a pasta de instalação não muda de nome
    for (final dir in ['Docs/ajuda', 'Docs/ajuda/en']) {
      // As Novidades são históricas: as versões passadas ficam com o nome que tinham.
      for (final e in _manual(dir).entries.where((e) => e.key != 'novidades')) {
        for (final linha in e.value.split('\n')) {
          expect(linha.replaceAll(pasta, ''), isNot(contains('DartRAD Studio')), reason: '$dir/${e.key}.md: $linha');
        }
      }
    }
  });
}

/// Assets em memória, com o manifesto que o Flutter gera (AssetManifest.bin).
class _FakeBundle extends CachingAssetBundle {
  _FakeBundle(this.files);
  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage({
        for (final k in files.keys)
          k: [
            {'asset': k},
          ],
      })!;
    }
    final s = files[key];
    if (s == null) throw FlutterError('asset em falta: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}
