// O inspetor do código nos hosts no IDE, fatia 2 (m5-ide-1-2-3): um host importado tem o código no
// builder da unidade. Editar um argumento muda só esse pedaço da unidade, num passo do mesmo histórico
// do designer; o desfazer só repõe o literal se ainda lá estiver o novo, e senão recusa com aviso. O
// .rform não muda, os níveis também não, e funciona com o Code Insight desligado.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/host_args.dart';
import 'package:dartrad_studio/core/host_builder.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _unit = '''
import 'package:flutter/material.dart';

class Form1 extends Form1Base {
  void formCreate(TComponent sender) {
    host1.builder = (context) => Padding(
      padding: const EdgeInsets.all(8),
      child: Text('Olá', textAlign: TextAlign.center),
    );
    ligar();
  }

  void ligar() {}
}
''';

StudioController _ctl([String unit = _unit]) {
  final root = newFormModel('Form1');
  final h = CompModel(type: 'TWidgetHost', name: 'Host1', props: {
    'AutoSize': true,
    'Left': 10,
    'Top': 10,
    'Width': 300,
    'Height': 200,
  });
  root.children.add(h);
  h.parent = root;
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
    (root: root, code: unit),
  ]);
  return ctl;
}

String _text(StudioController ctl) => ctl.active!.code.text;

({HostBuilder b, HostArgs a}) _read(StudioController ctl) {
  final b = hostBuilder(_text(ctl), 'Host1')!;
  return (b: b, a: hostArgs(b.code));
}

HostArg _arg(HostArgs a, String path) => a.args.firstWhere((x) => x.path == path);

void main() {
  test('editar um argumento do builder: só esse pedaço da unidade muda, num passo do desfazer', () {
    final ctl = _ctl();
    final r = _read(ctl);
    final arg = _arg(r.a, 'Padding.child>Text.0');
    final undos = ctl.active!.undoStack.length;
    final rform = encodeForm(ctl.active!.root);
    expect(ctl.setHostBuilderArg(r.b, r.a, arg, 'Adeus'), isNull);
    final edited = _text(ctl);
    expect(edited, _unit.replaceRange(r.b.start + arg.offset, r.b.start + arg.end, "'Adeus'"));
    expect(ctl.active!.codeDirty, isTrue);
    expect(ctl.active!.undoStack.length, undos + 1);
    expect(encodeForm(ctl.active!.root), rform, reason: 'o .rform não muda');
    ctl.undo();
    expect(_text(ctl), _unit, reason: 'o desfazer volta byte a byte');
    ctl.redo();
    expect(_text(ctl), edited, reason: 'o refazer também');
  });

  test('o desfazer de um builder e o de um componente convivem no mesmo histórico', () {
    final ctl = _ctl();
    final r = _read(ctl);
    ctl.setHostBuilderArg(r.b, r.a, _arg(r.a, 'Padding.padding>EdgeInsets.all.0'), 12);
    final h = ctl.active!.root.find('Host1')!;
    ctl.setProp(h, h.meta.prop('Width')!, 320);
    ctl.undo();
    expect(ctl.active!.root.find('Host1')!.prop('Width'), 300);
    expect(_text(ctl), contains('EdgeInsets.all(12)'));
    ctl.undo();
    expect(_text(ctl), _unit);
  });

  test('escrever por cima do literal e desfazer: recusa com aviso e não estraga nada', () {
    final ctl = _ctl();
    final r = _read(ctl);
    ctl.setHostBuilderArg(r.b, r.a, _arg(r.a, 'Padding.child>Text.0'), 'Adeus');
    final d = ctl.active!;
    d.code.text = d.code.text.replaceFirst("'Adeus'", "'Escrito à mão'");
    final antes = d.code.text;
    final avisos = ctl.messages.length;
    ctl.undo();
    expect(d.code.text, antes);
    expect(ctl.messages.length, avisos + 1);
  });

  test('a unidade mudou desde a leitura: recusa e não mexe', () {
    final ctl = _ctl();
    final r = _read(ctl);
    final d = ctl.active!;
    d.code.text = d.code.text.replaceFirst('EdgeInsets.all(8)', 'EdgeInsets.all(9)');
    final antes = d.code.text;
    expect(ctl.setHostBuilderArg(r.b, r.a, _arg(r.a, 'Padding.child>Text.0'), 'x'), isNotNull);
    expect(d.code.text, antes);
  });

  test('os níveis não mudam e funciona com o Code Insight desligado', () {
    final ctl = _ctl();
    expect(ctl.codeInsightOn, isFalse);
    final before = hostLevels(ctl.active!.root);
    final r = _read(ctl);
    expect(ctl.setHostBuilderArg(r.b, r.a, _arg(r.a, 'Padding.child>Text.textAlign'), 'end'), isNull);
    expect(hostLevels(ctl.active!.root), before);
  });

  Future<StudioController> pump(WidgetTester tester, [String unit = _unit]) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ctl = _ctl(unit);
    await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
    await tester.pumpAndSettle();
    ctl.select(ctl.active!.root.find('Host1')!);
    await tester.pumpAndSettle();
    return ctl;
  }

  Future<void> rolaAte(WidgetTester tester, Finder f) async {
    final el = find.ancestor(of: find.text('Name').first, matching: find.byType(Scrollable)).evaluate().first;
    await tester.scrollUntilVisible(f, 120, scrollable: find.byElementPredicate((e) => identical(e, el)));
  }

  testWidgets('o inspetor mostra os argumentos do builder da unidade', (tester) async {
    await pump(tester);
    await rolaAte(tester, find.text('Text.textAlign'));
    expect(find.text('Text.textAlign'), findsOneWidget);
    expect(find.text('(no código da unidade)'), findsOneWidget);
  });

  testWidgets('um builder que não se edita: só leitura com o motivo, e o inspetor não cai', (tester) async {
    await pump(tester, _unit.replaceFirst('host1.builder = (context) => Padding(', 'if (true) host1.builder = (context) => Padding('));
    await rolaAte(tester, find.textContaining('(só leitura)'));
    expect(find.textContaining('(só leitura)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
