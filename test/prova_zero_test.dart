// Achados 6 e 7 da prova do zero: o TSwitch liga ao tocar no
// texto do Caption, e o tema e a língua postos no OnCreate do form principal valem no arranque.
import 'dart:async';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    Application.themeMode = TThemeMode.tmSystem;
    Application.locale = null;
    Application.supportedLocales = const [];
    Application.seedColor = null;
    Application.textScale = 1;
  });

  group('achado 6: TSwitch com Caption', () {
    (TForm, TSwitch, List<bool>) build({bool enabled = true}) {
      final clicks = <bool>[];
      final f = TForm()..titleBar = false;
      final sw = TSwitch()
        ..name = 'SwEscuro'
        ..caption = 'Tema escuro'
        ..width = 300
        ..height = 32
        ..enabled = enabled;
      sw.onClick = (_) => clicks.add(sw.checked);
      f.add(sw);
      return (f, sw, clicks);
    }

    testWidgets('tocar no texto do Caption liga e desliga, e chama o OnClick', (tester) async {
      final (f, sw, clicks) = build();
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      await tester.tap(find.text('Tema escuro'));
      await tester.pump();
      expect(sw.checked, isTrue);
      await tester.tap(find.text('Tema escuro'));
      await tester.pump();
      expect(sw.checked, isFalse);
      expect(clicks, [true, false]);
    });

    testWidgets('tocar no interruptor muda o estado uma só vez', (tester) async {
      final (f, sw, clicks) = build();
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(sw.checked, isTrue);
      expect(clicks, [true], reason: 'o toque não pode chegar ao interruptor e ao texto');
    });

    testWidgets('desligado (Enabled = false), o texto não muda o estado', (tester) async {
      final (f, sw, clicks) = build(enabled: false);
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      await tester.tap(find.text('Tema escuro'), warnIfMissed: false);
      await tester.pump();
      expect(sw.checked, isFalse);
      expect(clicks, isEmpty);
    });

    testWidgets('o leitor de ecrã diz o Caption junto com o interruptor', (tester) async {
      final handle = tester.ensureSemantics();
      final (f, _, _) = build();
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      final node = tester.getSemantics(find.byType(Switch));
      expect(node.label, contains('Tema escuro'));
      handle.dispose();
    });
  });

  group('achado 7: tema e língua no OnCreate do form principal', () {
    testWidgets('Application.themeMode posto no OnCreate vale no arranque', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = 'Lista'
        ..width = 100);
      f.onCreate = (_) => Application.themeMode = TThemeMode.tmLight;

      await tester.pumpWidget(RadApp(title: 'T', form: f));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'mudar o tema no OnCreate não pode dar erro');
      expect(Theme.of(tester.element(find.text('Lista'))).brightness, Brightness.light,
          reason: 'o Windows está escuro, mas a app pediu claro no OnCreate');
    });

    testWidgets('um form aberto com show() também aplica o tema do seu OnCreate', (tester) async {
      final principal = TForm()..titleBar = false;
      principal.add(TLabel()
        ..caption = 'Lista'
        ..width = 100);
      await tester.pumpWidget(RadApp(title: 'T', form: principal));
      await tester.pumpAndSettle();

      final defs = TForm()..titleBar = false;
      defs.add(TLabel()
        ..caption = 'Definições'
        ..width = 100);
      defs.onCreate = (_) => Application.themeMode = TThemeMode.tmDark;
      unawaited(defs.show());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(Theme.of(tester.element(find.text('Definições'))).brightness, Brightness.dark);
    });

    testWidgets('Application.locale no OnCreate vale no arranque sem contar como mudança de língua', (tester) async {
      Application.supportedLocales = const [Locale('en', 'US'), Locale('en', 'GB')];
      var changes = 0;
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = 'Lista'
        ..width = 100);
      f.onCreate = (_) => Application.locale = const Locale('en', 'GB');
      f.onLocaleChange = (_) => changes++;

      await tester.pumpWidget(RadApp(title: 'T', form: f));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(Localizations.localeOf(tester.element(find.text('Lista'))), const Locale('en', 'GB'));
      expect(changes, 0, reason: 'a língua do arranque não é uma mudança');

      Application.locale = const Locale('en', 'US');
      await tester.pumpAndSettle();
      expect(changes, 1, reason: 'mudar a língua depois continua a chamar o OnLocaleChange');
    });

    testWidgets('várias mudanças no OnCreate redesenham a app uma só vez', (tester) async {
      var redraws = 0;
      void count() => redraws++;
      Application.changes.addListener(count);
      addTearDown(() => Application.changes.removeListener(count));
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = 'Lista'
        ..width = 100);
      f.onCreate = (_) {
        Application.themeMode = TThemeMode.tmDark;
        Application.seedColor = const Color(0xFF6C217E);
        Application.textScale = 1.5;
      };

      await tester.pumpWidget(RadApp(title: 'T', form: f));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(redraws, 1);
      expect(Theme.of(tester.element(find.text('Lista'))).brightness, Brightness.dark);
    });

    testWidgets('um OnCreate que lança não deixa o redesenho preso', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = 'Lista'
        ..width = 100);
      f.onCreate = (_) {
        Application.themeMode = TThemeMode.tmDark;
        throw StateError('falha no OnCreate');
      };

      await tester.pumpWidget(RadApp(title: 'T', form: f));
      expect(tester.takeException(), isA<StateError>());
      await tester.pumpAndSettle();
      tester.takeException();

      final g = TForm()..titleBar = false;
      g.add(TLabel()
        ..caption = 'Outra'
        ..width = 100);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(RadApp(title: 'T2', form: g));
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.text('Outra'))).brightness, Brightness.dark,
          reason: 'o que o OnCreate mudou antes de lançar ficou');
      Application.themeMode = TThemeMode.tmLight;
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.text('Outra'))).brightness, Brightness.light,
          reason: 'depois, as mudanças continuam a redesenhar');
    });

    testWidgets('fora do OnCreate, mudar o tema continua a redesenhar logo', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()
        ..caption = 'Lista'
        ..width = 100);
      await tester.pumpWidget(RadApp(title: 'T', form: f));
      await tester.pumpAndSettle();
      Application.themeMode = TThemeMode.tmDark;
      await tester.pumpAndSettle();
      expect(Theme.of(tester.element(find.text('Lista'))).brightness, Brightness.dark);
    });
  });
}
