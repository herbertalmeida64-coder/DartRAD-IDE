// As peças dos apoios também existem no estilo Moderno: a entrada "Apoiar o DartRAD IDE" no menu
// Ajuda (da barra de topo), a linha depois da primeira compilação na gaveta das Mensagens e a lista
// dos apoiantes no "Acerca de".
import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/supporters.dart';
import 'package:dartrad_studio/ui/modern/modern_palette.dart';
import 'package:dartrad_studio/ui/panels.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);
  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) return rootBundle.load(key);
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }
}

Future<StudioController> _modern(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ideStyle.value = 'modern';
  addTearDown(() => ideStyle.value = 'classic');
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '')
    ..supportUrl = 'https://exemplo.test/apoiar';
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  await tester.pumpWidget(
    DefaultAssetBundle(
      bundle: _Bundle({kSupportersAsset: '[fundadores]\nAna Silva\n[apoiantes]\nCarla\n'}),
      child: MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(ModernPalette), findsOneWidget, reason: 'o IDE está no estilo Moderno');
  return ctl;
}

void main() {
  testWidgets('Moderno: "Apoiar o DartRAD IDE" no menu Ajuda da barra de topo', (tester) async {
    final opened = <String>[];
    final ctl = await _modern(tester);
    ctl.openUrl = opened.add;
    await tester.tap(find.text('Ajuda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apoiar o DartRAD IDE…'));
    await tester.pumpAndSettle();
    expect(opened, ['https://exemplo.test/apoiar']);
  });

  testWidgets('Moderno: a linha depois da primeira compilação aparece na gaveta das Mensagens', (tester) async {
    final opened = <String>[];
    final ctl = await _modern(tester);
    ctl.openUrl = opened.add;
    ctl.noteBuildSucceeded();
    await tester.pumpAndSettle();
    final line = find.descendant(
      of: find.byType(MessagesView),
      matching: find.textContaining('O DartRAD IDE é grátis'),
    );
    expect(line, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('message-link')));
    expect(opened, ['https://exemplo.test/apoiar']);
    await tester.tap(find.byKey(const ValueKey('message-close')));
    await tester.pumpAndSettle();
    expect(find.textContaining('O DartRAD IDE é grátis'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Moderno: a lista dos apoiantes no "Acerca de"', (tester) async {
    await _modern(tester);
    await tester.tap(find.text('Ajuda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sobre o DartRAD IDE'));
    await tester.pumpAndSettle();
    expect(find.text('Apoiantes fundadores'), findsOneWidget);
    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('Carla'), findsOneWidget);
  });
}
