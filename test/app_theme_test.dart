// Tema da aplicação, cores do tema, CaptionKey/traduções, arranque e fontes.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    Application.translate = null;
    Application.seedColor = null;
    Application.fontFamily = null;
    Application.themeMode = TThemeMode.tmSystem;
    Application.textScale = 1;
    Application.locale = null;
  });

  test('o .radproj guarda o arranque e o tema; o main.dart aplica-os antes do formulário', () {
    final proj = RadProject(dir: '.', name: 'Tenda', forms: ['FormInicio'], mainForm: 'FormInicio')
      ..startup = 'app/arranque.dart#arrancar'
      ..seedColor = '#6C217E'
      ..secondaryColor = '#C4A501'
      ..fontFamily = 'Geist'
      ..themeMode = 'dark';
    final back = RadProject.fromJson('.', jsonDecode(jsonEncode(proj.toJson())) as Map<String, Object?>);
    expect(back.startup, 'app/arranque.dart#arrancar');
    expect((back.seedColor, back.secondaryColor, back.fontFamily, back.themeMode),
        ('#6C217E', '#C4A501', 'Geist', 'dark'));
    expect(RadProject(dir: '.', name: 'X', forms: ['Form1'], mainForm: 'Form1').toJson().containsKey('theme'), isFalse,
        reason: 'projetos antigos ficam iguais');

    final main = generateMain(proj);
    expect(main, contains("import 'app/arranque.dart' as startup;"));
    expect(main, contains('Future<void> main(List<String> args) async {'));
    expect(main, contains('Application.seedColor = const Color(0xFF6C217E);'));
    expect(main, contains('Application.secondaryColor = const Color(0xFFC4A501);'));
    expect(main, contains("Application.fontFamily = 'Geist';"));
    expect(main, contains('Application.themeMode = TThemeMode.tmDark;'));
    final i = main.indexOf('await startup.arrancar();');
    expect(i, greaterThan(main.indexOf('Application.seedColor')), reason: 'o arranque pode mudar o tema');
    expect(i, lessThan(main.indexOf('Application.run(')));

    final plain = generateMain(RadProject(dir: '.', name: 'X', forms: ['Form1'], mainForm: 'Form1'));
    expect(plain, isNot(contains('as startup')));
    expect(plain, isNot(contains('Application.seedColor')));
  });

  test('CaptionKey: o Caption vem de Application.translate; sem tradução fica o escrito', () {
    final l = TLabel()
      ..caption = 'Início'
      ..captionKey = 'homeTitle';
    expect(l.caption, 'Início');
    final pt = {'homeTitle': 'Início'}, en = {'homeTitle': 'Home'};
    var lang = en;
    Application.translate = (k) => lang[k];
    expect(l.caption, 'Home');
    lang = pt;
    expect(l.caption, 'Início');
    expect((TButton()
          ..caption = 'Fixo'
          ..captionKey = 'naoExiste')
        .caption, 'Fixo');
  });

  testWidgets('cores do tema: um painel clSurfaceContainer muda com o modo escuro', (tester) async {
    Application.seedColor = const Color(0xFF6C217E);
    Color? panelColor() => tester
        .widgetList<DecoratedBox>(find.ancestor(of: find.text('P'), matching: find.byType(DecoratedBox)))
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.color)
        .firstWhere((c) => c != null, orElse: () => null);

    TForm form() {
      final f = TForm()..titleBar = false;
      f.add(TPanel()
        ..caption = 'P'
        ..width = 100
        ..height = 50
        ..color = clSurfaceContainer
        ..fontColor = clOnSurface
        ..bevelOuter = TBevelCut.bvNone);
      return f;
    }

    await tester.pumpWidget(RadApp(title: 'T', form: form()));
    await tester.pumpAndSettle();
    final light = panelColor();
    expect(light, radTheme().colorScheme.surfaceContainer);

    Application.themeMode = TThemeMode.tmDark;
    await tester.pumpAndSettle();
    final dark = panelColor();
    expect(dark, radTheme(brightness: Brightness.dark).colorScheme.surfaceContainer);
    expect(dark, isNot(light));
    final text = tester.widget<Text>(find.text('P'));
    expect(text.style!.color, radTheme(brightness: Brightness.dark).colorScheme.onSurface);
  });

  testWidgets('RadApp: escala de letra, língua e traduções acompanham Application', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TLabel()
      ..caption = 'Início'
      ..captionKey = 'homeTitle'
      ..width = 200);
    final words = {'pt': 'Início', 'en': 'Home'};
    Application.translate = (k) => words[Application.locale?.languageCode ?? 'pt'];
    await tester.pumpWidget(RadApp(title: 'T', form: f));
    await tester.pumpAndSettle();
    expect(find.text('Início'), findsOneWidget);

    Application.locale = const Locale('en');
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget, reason: 'mudar a língua volta a desenhar');

    Application.textScale = 2;
    await tester.pumpAndSettle();
    final ctx = tester.element(find.text('Home'));
    expect(MediaQuery.textScalerOf(ctx).scale(10), closeTo(20, 0.01));
  });

  test('cores do tema no IDE: nome ↔ cor e amostra resolvida', () {
    expect(colorToJson(clPrimary), 'clPrimary');
    expect(colorFromJson('clOnSurface'), clOnSurface);
    expect(colorPreview('clPrimary'), radTheme().colorScheme.primary);
    expect(colorPreview('#FF0000'), const Color(0xFFFF0000));
  });

  test('fontes de assets/fonts ficam registadas no pubspec (e só uma vez)', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_fontes');
    addTearDown(() => tmp.delete(recursive: true));
    final fonts = Directory('${tmp.path}/assets/fonts')..createSync(recursive: true);
    for (final n in ['Fraunces-Variable.ttf', 'Roboto-Regular.ttf', 'Roboto-Bold.ttf', 'Geist-Variable.ttf', 'LICENCAS.md']) {
      File('${fonts.path}/$n').writeAsStringSync('x');
    }
    final pubspec = File('${tmp.path}/pubspec.yaml')
      ..writeAsStringSync('name: x\n\nflutter:\n  uses-material-design: true\n');
    final proj = RadProject(dir: tmp.path, name: 'X', forms: ['Form1'], mainForm: 'Form1');
    final io = ProjectIO(FlutterTool('flutter'), '');

    expect(ProjectIO.projectFonts(tmp.path).keys, ['Fraunces', 'Geist', 'Roboto']);
    io.ensurePubspecFonts(proj);
    io.ensurePubspecFonts(proj);
    final t = pubspec.readAsStringSync();
    expect(RegExp('fonts:').allMatches(t).length, 1 + 3, reason: 'uma secção + uma lista por família, sem repetir');
    expect(t, contains('    - family: Roboto\n      fonts:\n        - asset: assets/fonts/Roboto-Bold.ttf\n          weight: 700\n'));
    expect(t, contains('        - asset: assets/fonts/Geist-Variable.ttf\n'));
    expect(t, contains('uses-material-design: true'));

    // Com uma secção fonts: escrita à mão, o DartRAD não mexe.
    pubspec.writeAsStringSync('name: x\n\nflutter:\n  fonts:\n    - family: Minha\n');
    io.ensurePubspecFonts(proj);
    expect(pubspec.readAsStringSync(), 'name: x\n\nflutter:\n  fonts:\n    - family: Minha\n');
  });

  test('caption em código ganha à CaptionKey; Font.Name vai para o estilo', () {
    Application.translate = (k) => 'Traduzido';
    final l = TLabel()
      ..caption = 'Início'
      ..captionKey = 'homeTitle';
    expect(l.caption, 'Traduzido');
    l.caption = 'Montado em código';
    expect(l.captionKey, '', reason: 'atribuir em código limpa a chave');
    expect(l.caption, 'Montado em código');
    expect((TLabel()..fontName = 'Fraunces').textStyle.fontFamily, 'Fraunces');
    expect(TLabel().textStyle.fontFamily, isNot('Fraunces'), reason: 'sem Font.Name: a fonte do tema');
  });

  testWidgets('OnLocaleChange corre nos formulários abertos quando a língua muda', (tester) async {
    final f = TForm()..titleBar = false;
    final label = f.add(TLabel()..width = 200);
    final seen = <String?>[];
    f.onLocaleChange = (_) {
      seen.add(Application.locale?.languageCode);
      label.caption = 'data em ${Application.locale?.languageCode}';
    };
    await tester.pumpWidget(RadApp(title: 'T', form: f));
    await tester.pumpAndSettle();
    expect(seen, isEmpty);
    Application.locale = const Locale('es');
    await tester.pumpAndSettle();
    expect(seen, ['es']);
    expect(find.text('data em es'), findsOneWidget);
    Application.locale = const Locale('es');
    await tester.pumpAndSettle();
    expect(seen, ['es'], reason: 'a mesma língua não volta a disparar');
  });
}