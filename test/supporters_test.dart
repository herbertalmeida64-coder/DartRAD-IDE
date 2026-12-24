// Apoiantes: a lista no "Acerca de", lida dos ficheiros de texto do repositório (um nome por linha),
// em duas listas; com os ficheiros vazios a secção não aparece.
import 'dart:convert';

import 'package:dartrad_studio/ide/supporters.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um AssetBundle com os ficheiros dados (os que faltam dão erro, como um asset que não existe).
class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);
  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw FlutterError('não existe: $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}

Future<void> _about(WidgetTester tester, Map<String, String> files) async {
  tester.view.physicalSize = const Size(1200, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    DefaultAssetBundle(
      bundle: _Bundle(files),
      child: MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(onPressed: () => showAboutDartRad(context), child: const Text('abrir')),
        ),
      ),
    ),
  );
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
}

void main() {
  test('o formato do marketing: [fundadores] e [apoiantes], um nome por linha, pela ordem do ficheiro', () {
    final s = SupporterLists.parse(
      '# Linhas começadas por # são comentários.\n[fundadores]\nMaria Silva\n\n  Lda. Exemplo  \n[apoiantes]\nJoão Pereira\n',
    );
    expect(s.founders, ['Maria Silva', 'Lda. Exemplo']);
    expect(s.others, ['João Pereira']);
    expect(SupporterLists.parse('# só comentários\n[fundadores]\n[apoiantes]\n').isEmpty, isTrue);
    expect(SupporterLists.parse('[apoiantes]\nAna\n').founders, isEmpty);
  });

  test('o ficheiro do repositório existe, está no pubspec e vai vazio na 1.0', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final text = await rootBundle.loadString(kSupportersAsset);
    expect(SupporterLists.parse(text).isEmpty, isTrue);
  });

  testWidgets('Acerca de: as duas listas, com os nomes', (tester) async {
    await _about(tester, {kSupportersAsset: '[fundadores]\nAna Silva\nBruno Costa\n[apoiantes]\n# lista\nCarla\n'});
    expect(find.text('Apoiantes fundadores'), findsOneWidget);
    expect(find.text('Apoiantes'), findsOneWidget);
    expect(find.text('Ana Silva · Bruno Costa'), findsOneWidget);
    expect(find.text('Carla'), findsOneWidget);
  });

  testWidgets('Acerca de: só uma das listas com nomes, só essa aparece', (tester) async {
    await _about(tester, {kSupportersAsset: '[fundadores]\n[apoiantes]\nCarla\n'});
    expect(find.text('Apoiantes fundadores'), findsNothing);
    expect(find.text('Apoiantes'), findsOneWidget);
  });

  testWidgets('Acerca de: com os ficheiros vazios (ou sem eles) a secção não aparece', (tester) async {
    await _about(tester, {kSupportersAsset: '# vazio\n[fundadores]\n[apoiantes]\n'});
    expect(find.text('Apoiantes fundadores'), findsNothing);
    expect(find.text('Apoiantes'), findsNothing);
    expect(find.text('Atalhos'), findsOneWidget); // o resto do Acerca de continua lá
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await _about(tester, {});
    expect(find.text('Apoiantes'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
