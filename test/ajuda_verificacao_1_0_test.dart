// Defeitos da verificação do setup 1.0.0+12 (verificacoes/relatorio-maquina-1-0812.md, secção 4):
//  4/11) nos capítulos do manual as tabelas e as listas apareciam em markdown cru (as páginas vêm
//        com CRLF da cópia de trabalho do Windows) e o resumo da pesquisa também;
//  2)    o antivírus pode apagar o dart.exe do Flutter: pergunta nas Perguntas frequentes e aviso
//        do IDE ao abrir;
//  10)   "Novidades" começava por "Próxima versão" e não pela 1.0.0.
import 'dart:io';

import 'package:dartrad_studio/ide/project_files.dart';
import 'package:dartrad_studio/core/help_docs.dart';
import 'package:dartrad_studio/ui/help_view.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _crlfChapter =
    '# Capítulo\r\n'
    '\r\n'
    'Palavras-chave: teste.\r\n'
    '\r\n'
    '| Unidade | Componentes | Pacote |\r\n'
    '|---|---|---|\r\n'
    '| Áudio | TAudioPlayer | audioplayers |\r\n'
    '\r\n'
    '- um item\r\n'
    '- outro item\r\n';

/// Compara versões «1.3» e «1.2.0» por componentes numéricos (a falta conta 0).
int _compareVersions(String a, String b) {
  final x = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  final y = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
  for (var i = 0; i < (x.length > y.length ? x.length : y.length); i++) {
    final c = (i < x.length ? x[i] : 0).compareTo(i < y.length ? y[i] : 0);
    if (c != 0) return c;
  }
  return 0;
}

/// null se as Novidades cumprem a regra do topo; senão, o problema. [pubspecVersion] pode trazer «+build».
String? novidadesProblema(String text, String pubspecVersion, {required bool inEnglish}) {
  final release = pubspecVersion.split('+').first;
  final heads = RegExp(r'^## (.+)$', multiLine: true).allMatches(text.replaceAll('\r\n', '\n')).map((m) => m[1]!.trim()).toList();
  if (heads.isEmpty) return 'sem secções';
  final first = heads.first;
  if (first.startsWith('Próxima') || first.startsWith('Next')) return 'o topo não pode ser «$first»';
  final suffix = inEnglish ? 'in development' : 'em desenvolvimento';
  final dev = RegExp(r'^(\d+(?:\.\d+)*) \((.+)\)$').firstMatch(first);
  if (dev != null && (dev[2] == 'em desenvolvimento' || dev[2] == 'in development')) {
    if (dev[2] != suffix) return '«$first» está no idioma errado';
    if (_compareVersions(dev[1]!, release) <= 0) return '«$first» tem de ser maior do que a versão $release do pubspec';
    if (heads.length < 2 || !heads[1].startsWith(release)) return 'abaixo de «$first» tem de vir «## $release»';
    return null;
  }
  if (!first.startsWith(release)) return 'o topo «$first» não começa pela versão $release do pubspec';
  return null;
}

void main() {
  test('as páginas do manual com CRLF ficam só com LF (o parser de tabelas e listas não vê o CR)', () {
    final lib = HelpLibrary({'01-comecar': _crlfChapter});
    expect(lib.page('01-comecar')!.markdown, isNot(contains('\r')));
  });

  testWidgets('um capítulo com CRLF desenha a tabela e a lista (não o markdown cru)', (t) async {
    final page = HelpLibrary({'01-comecar': _crlfChapter}).page('01-comecar')!;
    await t.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: MarkdownView(markdown: page.markdown, onLink: (_) {}),
          ),
        ),
      ),
    );
    expect(find.byType(Table), findsOneWidget);
    expect(find.textContaining('|---|'), findsNothing);
    expect(find.textContaining('- um item'), findsNothing);
    expect(find.textContaining('um item'), findsOneWidget);
  });

  test('o resumo dos resultados da pesquisa vem sem markdown (lista, ligação, ênfase)', () {
    final lib = HelpLibrary({
      '08-listas-e-dados':
          '# Listas\n\nPalavras-chave: menu.\n\n- [TPopupMenu](TPopupMenu.md): o **menu** de contexto, com `Items`.\n',
    });
    final hit = lib.search('menu').firstWhere((h) => h.page.id == '08-listas-e-dados');
    expect(hit.snippet, 'TPopupMenu: o menu de contexto, com Items.');
  });

  test('as Perguntas frequentes têm o antivírus que apaga o dart.exe, com a exceção, em PT e EN', () {
    final pt = File('Docs/ajuda/faq.md').readAsStringSync();
    final en = File('Docs/ajuda/en/faq.md').readAsStringSync();
    expect(pt, contains('O antivírus bloqueou ou apagou o dart.exe'));
    expect(pt, contains(r'C:\VBC SoftSuite'));
    expect(en, contains('The antivirus blocked or deleted dart.exe'));
    expect(en, contains(r'C:\VBC SoftSuite'));
  });

  test('o aviso ao abrir quando falta o dart.exe do Flutter configurado', () {
    final dir = Directory.systemTemp.createTempSync('sem_dart_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final flutter = File(p.join(dir.path, 'flutter', 'bin', 'flutter.bat'))
      ..createSync(recursive: true)
      ..writeAsStringSync('@echo off');
    final dart = File(p.join(dir.path, 'flutter', 'bin', 'cache', 'dart-sdk', 'bin', 'dart.exe'));
    // Flutter sem o dart.exe (o antivírus apagou-o): avisa, com o caminho.
    expect(missingDartWarning(flutter.path), contains(dart.path));
    // Com o dart.exe: nada a dizer.
    dart
      ..createSync(recursive: true)
      ..writeAsStringSync('x');
    expect(missingDartWarning(flutter.path), isNull);
    // Sem Flutter configurado (ou só "flutter.bat" no PATH): não é este aviso.
    expect(missingDartWarning('flutter.bat'), isNull);
    expect(missingDartWarning(p.join(dir.path, 'nao_existe', 'flutter.bat')), isNull);
  });

  // Guarda das Novidades (regra do Líder, 17/12): o topo é a versão do pubspec (de LANÇAMENTO) ou, só
  // enquanto a versão seguinte se desenvolve, «## X (em desenvolvimento)» / «## X (in development)» com
  // X MAIOR do que a do pubspec e a «## <pubspec>» logo abaixo. Quando o pubspec chega a X, o título
  // passa a «## X» sem o sufixo. «Próxima versão» e «Next» continuam recusados.
  group('guarda das Novidades', () {
    test('1.3 (em desenvolvimento) no topo é aceite com o pubspec em 1.2.0, com a 1.2.0 logo abaixo', () {
      expect(novidadesProblema('# Novidades\n\n## 1.3 (em desenvolvimento)\n\nx\n\n## 1.2.0 (dezembro de 2026)\n', '1.2.0+23', inEnglish: false), isNull);
      expect(novidadesProblema("# What's new\n\n## 1.3 (in development)\n\nx\n\n## 1.2.0 (December 2026)\n", '1.2.0+23', inEnglish: true), isNull);
      // Sem a secção em desenvolvimento, o topo é a versão do pubspec.
      expect(novidadesProblema('# N\n\n## 1.2.0 (dezembro de 2026)\n', '1.2.0+23', inEnglish: false), isNull);
    });

    test('com o pubspec em 1.3.0 a secção tem de chamar-se «1.3.0», sem «(em desenvolvimento)»', () {
      expect(novidadesProblema('# N\n\n## 1.3 (em desenvolvimento)\n\n## 1.2.0 (x)\n', '1.3.0+24', inEnglish: false), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.3 (in development)\n\n## 1.2.0 (x)\n', '1.3.0+24', inEnglish: true), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.3.0 (janeiro de 2027)\n\n## 1.2.0 (x)\n', '1.3.0+24', inEnglish: false), isNull);
      expect(novidadesProblema('# N\n\n## 1.3.0 (January 2027)\n\n## 1.2.0 (x)\n', '1.3.0+24', inEnglish: true), isNull);
    });

    test('recusa «Próxima versão», «Next», versão que não é maior, sufixo no outro idioma e a versão do pubspec em falta', () {
      expect(novidadesProblema('# N\n\n## Próxima versão\n\n## 1.2.0 (x)\n', '1.2.0+23', inEnglish: false), isNotNull);
      expect(novidadesProblema('# N\n\n## Next\n\n## 1.2.0 (x)\n', '1.2.0+23', inEnglish: true), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.2 (em desenvolvimento)\n\n## 1.2.0 (x)\n', '1.2.0+23', inEnglish: false), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.1 (em desenvolvimento)\n\n## 1.2.0 (x)\n', '1.2.0+23', inEnglish: false), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.3 (in development)\n\n## 1.2.0 (x)\n', '1.2.0+23', inEnglish: false), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.3 (em desenvolvimento)\n\n## 1.2.0 (x)\n', '1.2.0+23', inEnglish: true), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.3 (em desenvolvimento)\n\n## 1.1.0 (x)\n', '1.2.0+23', inEnglish: false), isNotNull);
      expect(novidadesProblema('# N\n\n## 1.3 (em desenvolvimento)\n', '1.2.0+23', inEnglish: false), isNotNull);
    });

    test('as Novidades reais (PT e EN) cumprem a regra com a versão do pubspec', () {
      final pubspec = RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())![1]!;
      expect(novidadesProblema(File('Docs/ajuda/novidades.md').readAsStringSync(), pubspec, inEnglish: false), isNull);
      expect(novidadesProblema(File('Docs/ajuda/en/novidades.md').readAsStringSync(), pubspec, inEnglish: true), isNull);
    });
  });

  // +15 (DECISÃO do Líder): depois de desinstalar, o settings.json fica de propósito.
  test('as Perguntas frequentes dizem que o settings.json fica na pasta DartRAD do APPDATA depois de desinstalar, em PT e EN', () {
    final pt = File('Docs/ajuda/faq.md').readAsStringSync();
    final en = File('Docs/ajuda/en/faq.md').readAsStringSync();
    expect(pt, contains(r'%APPDATA%\DartRAD'));
    expect(pt, contains('desinstalar'));
    expect(en, contains(r'%APPDATA%\DartRAD'));
    expect(en, contains('uninstall'));
  });

  // Camadas: Ctrl+PageUp/PageDown sobe e desce a camada (o Ctrl+Shift+↑/↓ é do redimensionar).
  test('os atalhos e o capítulo do designer têm o Ctrl+PageUp/PageDown das camadas, em PT e EN', () {
    for (final f in [
      'Docs/ajuda/atalhos.md',
      'Docs/ajuda/en/atalhos.md',
      'Docs/ajuda/03-designer.md',
      'Docs/ajuda/en/03-designer.md',
    ]) {
      expect(File(f).readAsStringSync(), contains('Ctrl+PageUp'), reason: f);
    }
  });

  // A Ajuda da 1.1 do que entra agora no master (TLayerPanel, o fundo dos painéis, o Modo de programador).
  test('o capítulo do designer explica as camadas (Estrutura, subir e descer, arestas presas), em PT e EN', () {
    final pt = File('Docs/ajuda/03-designer.md').readAsStringSync();
    final en = File('Docs/ajuda/en/03-designer.md').readAsStringSync();
    expect(pt, contains('## Camadas (TLayerPanel)'));
    expect(en, contains('## Layers (TLayerPanel)'));
    for (final w in ['Estrutura', 'camada', 'LayerRight', 'LayerLeft']) {
      expect(pt, contains(w), reason: w);
    }
    for (final w in ['Structure', 'layer', 'LayerRight', 'LayerLeft']) {
      expect(en, contains(w), reason: w);
    }
  });

  test('as Novidades da 1.0.1 têm as camadas, o fundo dos painéis e o Modo de programador, em PT e EN', () {
    String sec(String path, String head) {
      final t = File(path).readAsStringSync().replaceAll('\r\n', '\n');
      final i = t.indexOf(head);
      expect(i, greaterThanOrEqualTo(0), reason: head);
      return t.substring(i, t.indexOf('\n## ', i));
    }

    final pt = sec('Docs/ajuda/novidades.md', '## 1.0.1 (dezembro');
    final en = sec('Docs/ajuda/en/novidades.md', '## 1.0.1 (December');
    for (final s in [pt, en]) {
      expect(s, contains('TLayerPanel'));
      expect(s, contains('BackgroundPicture'));
    }
    expect(pt, contains('Modo de programador'));
    expect(en, contains('Developer Mode'));
  });

  // m7-importador-100-7: o mapa de rotas no manual (o capítulo dos projetos Flutter que já existem).
  test('o capítulo 11 explica o Mapa de rotas (Projeto, rotas.json, abrir o formulário), em PT e EN', () {
    final pt = File('Docs/ajuda/11-projetos-flutter-existentes.md').readAsStringSync();
    final en = File('Docs/ajuda/en/11-projetos-flutter-existentes.md').readAsStringSync();
    expect(pt, contains('## Mapa de rotas'));
    expect(pt, contains('Projeto ▸ Mapa de rotas'));
    expect(pt, contains('rotas.json'));
    expect(en, contains('## Route map'));
    expect(en, contains('Project ▸ Route map'));
    expect(en, contains('rotas.json'));
    // O que o Importador faz de facto (05b3520, confirmado no f5b23f1): não pisa um rotas.json que já existe, e no modo adotado não
    // liga o mapa ao main.
    expect(pt, contains('reimportacao/rotas.json'));
    expect(en, contains('reimportacao/rotas.json'));
    expect(pt, contains('modo adotado'));
    expect(en, contains('adopted mode'));
  });
}
