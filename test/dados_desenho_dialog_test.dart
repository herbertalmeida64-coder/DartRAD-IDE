// O diálogo de confiança dos dados de desenho diz o que a confiança cobre, tal como o designTrustHash o
// faz: o dartrad_design, os três pubspec do projeto e, num workspace do pub, os da raiz do workspace;
// e o que não cobre (o código dos pacotes path:). Em pt e em en.
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dados_desenho_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> _texto(WidgetTester tester, String lang) async {
  ideLanguage.value = lang;
  addTearDown(() => ideLanguage.value = 'pt');
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => showDesignDataTrustDialog(context, '// dados'),
        child: const Text('abrir'),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return [for (final t in tester.widgetList<Text>(find.byType(Text))) t.data ?? ''].join('\n');
}

void main() {
  testWidgets('pt: diz que os pubspec da raiz do workspace contam, e que o código dos path: não', (tester) async {
    final t = await _texto(tester, 'pt');
    expect(t, contains('pubspec_overrides.yaml'));
    expect(t, contains('raiz do workspace'));
    expect(t, contains('path:'));
    expect(t, isNot(contains('nem os pubspec de um workspace')), reason: 'deixou de ser verdade');
  });

  testWidgets('en: o mesmo, traduzido', (tester) async {
    final t = await _texto(tester, 'en');
    expect(t, contains('workspace root'));
    expect(t, contains('path:'));
    expect(t, isNot(contains('nor the pubspecs of a workspace')));
    expect(t, isNot(contains('raiz do workspace')), reason: 'traduzido, não em português');
  });
}
