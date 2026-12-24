// O inspetor do código nos hosts no IDE (m5-ide-1-2-3, fatia 1): editar um argumento literal do
// WidgetCode é um passo do desfazer do designer, o .rform volta byte a byte, os níveis (nativo,
// estruturado, host) não mudam, funciona com o Code Insight desligado, e um WidgetCode que não analisa
// fica só de leitura com o motivo, sem o inspetor cair.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/host_args.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _code = '''Padding(
  padding: const EdgeInsets.all(8), // margem
  child: Text('Olá',   textAlign: TextAlign.center,),
)''';

StudioController _ctl(String code) {
  final root = newFormModel('Form1');
  final h = CompModel(type: 'TWidgetHost', name: 'Host1', props: {
    'WidgetCode': code,
    'Left': 10,
    'Top': 10,
    'Width': 300,
    'Height': 200,
  });
  root.children.add(h);
  h.parent = root;
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
    (root: root, code: initialUserUnit('Form1')),
  ]);
  return ctl;
}

CompModel _host(StudioController ctl) => ctl.active!.root.find('Host1')!;
String _codeOf(StudioController ctl) => _host(ctl).prop('WidgetCode') as String;
HostArg _arg(HostArgs a, String path) => a.args.firstWhere((x) => x.path == path);

void main() {
  test('editar um argumento: só o intervalo dele muda, e é um passo do desfazer', () {
    final ctl = _ctl(_code);
    final a = hostArgs(_codeOf(ctl));
    final arg = _arg(a, 'Padding.child>Text.0');
    final undos = ctl.active!.undoStack.length;
    expect(ctl.setHostArg(_host(ctl), a, arg, 'Adeus'), isNull);
    final edited = _codeOf(ctl);
    expect(edited, _code.replaceRange(arg.offset, arg.end, "'Adeus'"));
    expect(ctl.active!.undoStack.length, undos + 1);
    ctl.undo();
    expect(_codeOf(ctl), _code, reason: 'o desfazer volta byte a byte');
    ctl.redo();
    expect(_codeOf(ctl), edited, reason: 'o refazer também');
  });

  test('o código mudou desde que se leu: recusa, sem mexer nem entrar no desfazer', () {
    final ctl = _ctl(_code);
    final a = hostArgs(_codeOf(ctl));
    final h = _host(ctl);
    ctl.setProp(h, h.meta.prop('WidgetCode')!, '$_code ');
    final undos = ctl.active!.undoStack.length;
    expect(ctl.setHostArg(_host(ctl), a, _arg(a, 'Padding.padding>EdgeInsets.all.0'), 4), isNotNull);
    expect(_codeOf(ctl), '$_code ');
    expect(ctl.active!.undoStack.length, undos);
  });

  test('gravar e abrir o .rform dá o WidgetCode editado byte a byte', () {
    final ctl = _ctl(_code);
    final a = hostArgs(_codeOf(ctl));
    ctl.setHostArg(_host(ctl), a, _arg(a, 'Padding.child>Text.textAlign'), 'end');
    final text = encodeForm(ctl.active!.root);
    final back = decodeForm(text);
    expect(back.find('Host1')!.prop('WidgetCode'), _codeOf(ctl));
    expect(encodeForm(back), text);
    expect(_arg(hostArgs(back.find('Host1')!.prop('WidgetCode') as String), 'Padding.child>Text.textAlign').value, 'end');
  });

  test('os níveis (nativo, estruturado, host) não mudam com as edições', () {
    final ctl = _ctl(_code);
    final before = hostLevels(ctl.active!.root);
    var a = hostArgs(_codeOf(ctl));
    ctl.setHostArg(_host(ctl), a, _arg(a, 'Padding.padding>EdgeInsets.all.0'), 12);
    a = hostArgs(_codeOf(ctl));
    ctl.setHostArg(_host(ctl), a, _arg(a, 'Padding.child>Text.0'), 'x');
    expect(hostLevels(ctl.active!.root), before);
  });

  test('funciona com o Code Insight desligado (só o parse, sem servidor de linguagem)', () {
    final ctl = _ctl(_code);
    expect(ctl.codeInsightOn, isFalse);
    final a = hostArgs(_codeOf(ctl));
    expect(ctl.setHostArg(_host(ctl), a, _arg(a, 'Padding.padding>EdgeInsets.all.0'), 16), isNull);
    expect(_codeOf(ctl), contains('EdgeInsets.all(16)'));
  });

  Future<StudioController> pump(WidgetTester tester, String code) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = _ctl(code);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();
    ctl.select(_host(ctl));
    await tester.pumpAndSettle();
    return ctl;
  }

  /// Rola a lista do inspetor até [f] (a lista só constrói o que se vê).
  Future<void> rolaAte(WidgetTester tester, Finder f) async {
    final el = find.ancestor(of: find.text('Name').first, matching: find.byType(Scrollable)).evaluate().first;
    await tester.scrollUntilVisible(f, 120, scrollable: find.byElementPredicate((e) => identical(e, el)));
  }

  testWidgets('o inspetor mostra os argumentos do código do host', (tester) async {
    await pump(tester, _code);
    await rolaAte(tester, find.text('Text.textAlign'));
    expect(find.text('Text.textAlign'), findsOneWidget);
    expect(find.text('EdgeInsets.all.0'), findsOneWidget);
  });

  testWidgets('um WidgetCode que não analisa: só leitura com o motivo, e o inspetor não cai', (tester) async {
    await pump(tester, "Text('a'");
    await rolaAte(tester, find.textContaining('(só leitura)'));
    expect(find.textContaining('(só leitura)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
