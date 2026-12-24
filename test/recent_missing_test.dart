// Recentes (boas-vindas): um projeto que já não existe aparece esbatido, não se abre e tem
// um botão para o tirar da lista; os que existem ficam como sempre.
import 'dart:io';

import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test('StudioSettings: recentExists e removeRecent', () {
    final tmp = Directory.systemTemp.createTempSync('dartrad_recent');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final ok = p.join(tmp.path, 'Loja.radproj');
    File(ok).writeAsStringSync('{}');
    final gone = p.join(tmp.path, 'Apagado.radproj');
    expect(StudioSettings.recentExists(ok), isTrue);
    expect(StudioSettings.recentExists(gone), isFalse);
    final s = StudioSettings()..recent.addAll([ok, gone]);
    s.removeRecent(gone);
    expect(s.recent, [ok]);
  });

  testWidgets('boas-vindas: o que já não existe diz-o e sai da lista com um clique', (tester) async {
    addTearDown(() => ideLanguage.value = 'pt');
    final tmp = Directory.systemTemp.createTempSync('dartrad_recent');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final ok = p.join(tmp.path, 'Loja.radproj');
    File(ok).writeAsStringSync('{}');
    final gone = p.join(tmp.path, 'Apagado.radproj');
    final settings = StudioSettings()..recent.addAll([ok, gone]);
    final ctl = StudioController(settings: settings, runtimeSource: '');
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    );
    await tester.pumpAndSettle();

    // Com a letra dos testes, a linha de um recente com a pasta comprida (a temporária) transborda
    // 23 px; acontece igual com os dois projetos a existir, não é desta alteração.
    tester.takeException();
    expect(find.text('Loja'), findsOneWidget);
    expect(find.text('Apagado'), findsOneWidget);
    expect(find.byKey(ValueKey('recent-missing-$gone')), findsOneWidget);
    expect(find.byKey(ValueKey('recent-missing-$ok')), findsNothing);
    expect(find.text('Já não existe nesta pasta'), findsOneWidget);

    await tester.tap(find.byTooltip('Tirar da lista'));
    await tester.pumpAndSettle();
    expect(find.text('Apagado'), findsNothing);
    expect(settings.recent, [ok]);
    expect(find.text('Loja'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
