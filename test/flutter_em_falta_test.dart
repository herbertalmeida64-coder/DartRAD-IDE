// m5-ide-1-1-1: ao abrir, sem o flutter.bat que o FlutterTool.detect devolve, o IDE avisa numa caixa
// (ValueKey('missing-flutter')) e nas Mensagens. A -56 leva à instalação e permite escolher logo o ficheiro.
import 'dart:io';

import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/flutter_em_falta.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _texto = 'O DartRAD IDE precisa do Flutter SDK para criar, executar e compilar apps. '
    'Se já o instalaste, escolhe o flutter.bat na pasta bin do Flutter. Se ainda não o tens, segue o guia de instalação.';
const _guia = 'https://docs.flutter.dev/install';

void main() {
  group('missingFlutterWarning', () {
    test('o «flutter.bat» sem pasta (o detect não achou nenhum) e um caminho que não existe avisam', () {
      expect(missingFlutterWarning('flutter.bat'), _texto);
      expect(missingFlutterWarning(r'C:\nao-existe\flutter\bin\flutter.bat'), _texto);
      expect(missingFlutterWarning(''), _texto);
    });

    test('um flutter.bat que existe não avisa (e o aviso não volta)', () {
      final dir = Directory.systemTemp.createTempSync('flutter_em_falta_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final bat = File('${dir.path}${Platform.pathSeparator}flutter.bat')..writeAsStringSync('@echo off');
      expect(missingFlutterWarning(bat.path), isNull);
    });
  });

  group('a caixa ao abrir', () {
    // O detect falso: devolve um flutter.bat que não existe.
    String detectFalso(String? saved) => r'C:\nao-existe\flutter\bin\flutter.bat';

    Future<(List<String>, List<String>)> abrir(WidgetTester t, String Function(String?) detect) async {
      final log = <String>[];
      final acoes = <String>[];
      await t.pumpWidget(MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (ctx) => TextButton(
            onPressed: () => warnMissingFlutter(
              ctx,
              flutterCmd: detect(null),
              log: log.add,
              choose: () async => acoes.add('escolher'),
              openSite: (uri) async => acoes.add(uri.toString()),
            ),
            child: const Text('abrir'),
          ),
        ),
      ));
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      return (log, acoes);
    }

    testWidgets('sem Flutter: a caixa missing-flutter, a linha nas Mensagens e os dois botões', (t) async {
      final (log, acoes) = await abrir(t, detectFalso);
      expect(find.byKey(const ValueKey('missing-flutter')), findsOneWidget);
      expect(find.text(_texto), findsOneWidget);
      expect(log, [_texto]);
      expect(find.text('Escolher o flutter.bat…'), findsOneWidget);
      expect(find.byKey(const ValueKey('missing-flutter-site')), findsOneWidget);
      expect(find.text(_guia), findsOneWidget);

      await t.tap(find.text(_guia));
      await t.pumpAndSettle();
      expect(acoes, [_guia]);
      expect(find.byKey(const ValueKey('missing-flutter')), findsOneWidget, reason: 'abrir o site não fecha a caixa');

      await t.tap(find.byKey(const ValueKey('missing-flutter-choose')));
      await t.pumpAndSettle();
      expect(acoes, [_guia, 'escolher']);
      expect(find.byKey(const ValueKey('missing-flutter')), findsNothing, reason: 'escolher fecha a caixa');
    });

    testWidgets('em inglês a ligação só abre a página oficial, independentemente do caminho recebido', (t) async {
      final before = ideLanguage.value;
      addTearDown(() => ideLanguage.value = before);
      ideLanguage.value = 'en';
      final (log, acoes) = await abrir(t, (_) => 'https://example.invalid/?p=flutter.bat');
      expect(find.text('The Flutter SDK is missing'), findsOneWidget);
      expect(find.text('Choose flutter.bat…'), findsOneWidget);
      expect(log.single, contains('installation guide'));
      expect(log.single, isNot(contains('example.invalid')));
      await t.tap(find.text(_guia));
      await t.pumpAndSettle();
      expect(acoes, [_guia]);
      await t.tap(find.text('Choose flutter.bat…'));
      await t.pumpAndSettle();
      expect(acoes, [_guia, 'escolher']);
    });

    testWidgets('com um flutter.bat que existe não aparece nada', (t) async {
      final dir = Directory.systemTemp.createTempSync('flutter_em_falta_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final bat = File('${dir.path}${Platform.pathSeparator}flutter.bat')..writeAsStringSync('@echo off');
      final (log, _) = await abrir(t, (_) => bat.path);
      expect(find.byKey(const ValueKey('missing-flutter')), findsNothing);
      expect(log, isEmpty);
    });
  });
}
