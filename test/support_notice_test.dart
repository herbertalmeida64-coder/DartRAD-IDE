// A linha das Mensagens depois da primeira compilação bem-sucedida: uma só vez por instalação
// (guardado nas definições), fecha-se com um clique, e com o endereço vazio não aparece.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

StudioController _ctl({String url = 'https://exemplo.test/apoiar'}) =>
    StudioController(settings: StudioSettings(), runtimeSource: '')..supportUrl = url;

bool _isNotice(Msg m) => m.text.contains('O DartRAD IDE é grátis');

void main() {
  test('com o endereço vazio, não aparece nem fica marcado', () {
    final ctl = _ctl(url: '');
    ctl.noteBuildSucceeded();
    expect(ctl.messages.where(_isNotice), isEmpty);
    expect(ctl.settings.supportNoticeShown, isFalse);
  });

  test('na primeira compilação aparece uma vez, com a ligação; nas seguintes, não', () {
    final opened = <String>[];
    final ctl = _ctl()..openUrl = opened.add;
    ctl.noteBuildSucceeded();
    final notice = ctl.messages.where(_isNotice).toList();
    expect(notice, hasLength(1));
    expect(notice.single.text, contains('A tua app compilou.'));
    expect(notice.single.text, 'A tua app compilou. O DartRAD IDE é grátis e é pago por quem o usa.');
    expect(notice.single.linkText, 'Ver como apoiar');
    expect(notice.single.closeHint, 'Não mostrar outra vez');
    expect(notice.single.onClose, isNotNull);
    expect(ctl.settings.supportNoticeShown, isTrue);
    notice.single.action!();
    expect(opened, ['https://exemplo.test/apoiar']);
    ctl.noteBuildSucceeded();
    expect(ctl.messages.where(_isNotice), hasLength(1));
  });

  test('com a constante (a omissão), a linha aparece na primeira compilação e abre esse endereço', () {
    final opened = <String>[];
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '')..openUrl = opened.add;
    ctl.noteBuildSucceeded();
    final notice = ctl.messages.where(_isNotice).single;
    notice.action!();
    expect(opened, ['https://buymeacoffee.com/vbcsoftsuite']);
  });

  test('uma instalação que já a viu não a volta a ver', () {
    final ctl = _ctl();
    ctl.settings.supportNoticeShown = true;
    ctl.noteBuildSucceeded();
    expect(ctl.messages.where(_isNotice), isEmpty);
  });

  testWidgets('nas Mensagens fecha-se com um clique no ×', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = _ctl();
    final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    await tester.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: StudioPage(ctl: ctl),
      ),
    );
    await tester.pumpAndSettle();
    ctl.log('outra linha');
    ctl.noteBuildSucceeded();
    await tester.pumpAndSettle();
    expect(find.textContaining('O DartRAD IDE é grátis'), findsOneWidget);
    // A ligação abre a página; a linha em si não.
    final opened = <String>[];
    ctl.openUrl = opened.add;
    await tester.tap(find.text('outra linha'));
    await tester.tap(find.byKey(const ValueKey('message-link')));
    expect(opened, ['https://exemplo.test/apoiar']);
    expect(find.byTooltip('Não mostrar outra vez'), findsOneWidget);
    final close = find.byKey(const ValueKey('message-close'));
    expect(close, findsOneWidget); // só a linha do aviso tem ×
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.textContaining('O DartRAD IDE é grátis'), findsNothing);
    expect(ctl.messages.where(_isNotice), isEmpty);
    expect(find.text('outra linha'), findsOneWidget);
  });
}
