import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<StudioController> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
      [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await tester.pumpAndSettle();
  ctl.setTool('TButton');
  await tester.tapAt(tester.getTopLeft(find.byType(RadLayout).first) + const Offset(16, 16));
  await tester.pumpAndSettle();
  return ctl;
}

Future<void> _key(WidgetTester tester, LogicalKeyboardKey k, {int times = 1}) async {
  for (var i = 0; i < times; i++) {
    await tester.sendKeyEvent(k);
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Elevation só aparece nos botões flutuantes e mantém-se nos painéis', (tester) async {
    final ctl = await _pump(tester);
    tester.view.physicalSize = const Size(1440, 2400);
    final form = ctl.active!.root;
    final button = form.children.firstWhere((c) => c.type == 'TButton');
    final plain = CompModel(type: 'TButton', name: 'Outro')..parent = form;
    final panel = CompModel(type: 'TPanel', name: 'Panel1')..parent = form;
    form.children.addAll([plain, panel]);
    Future<void> check(List<CompModel> selection, bool visible) async {
      ctl.selectMany(selection);
      await tester.pumpAndSettle();
      expect(find.text('Elevation'), visible ? findsOneWidget : findsNothing);
    }

    await check([button], false);
    for (final style in ['bsFab', 'bsFabSmall', 'bsFabLarge']) {
      ctl.setProp(button, button.meta.prop('Style')!, style);
      await check([button], true);
    }
    await check([button, plain], false);
    await check([button, panel], false);
    await check([panel], true);
  });

  testWidgets('Footer só se edita em filhos diretos de um formulário Material', (tester) async {
    final ctl = await _pump(tester);
    tester.view.physicalSize = const Size(1440, 2400);
    final form = ctl.active!.root;
    final panel = CompModel(type: 'TFlowPanel', name: 'Panel1')..parent = form;
    final nested = CompModel(type: 'TFlowPanel', name: 'Panel2')..parent = panel;
    form.children.add(panel);
    panel.children.add(nested);
    final menu = find.byWidgetPredicate((w) => w is DropdownButton<String> && w.value == 'ffNone');
    Future<void> check(List<CompModel> selection, bool editable) async {
      ctl.selectMany(selection);
      await tester.pumpAndSettle();
      expect(find.text('Footer'), findsOneWidget);
      expect(menu, editable ? findsOneWidget : findsNothing);
    }

    await check([panel], true);
    await check([nested], false);
    await check([panel, nested], false);
    ctl.setProp(form, form.meta.prop('PageStyle')!, 'psCupertino');
    await check([panel], false);
  });

  test('todas as propriedades e todos os eventos têm texto de ajuda', () {
    for (final m in [formMeta, ...radComponents]) {
      for (final p in m.props.where((p) => !p.designOnly)) {
        expect(propHelp(m.type, p.key), isNotNull, reason: '${m.type}.${p.key}');
        if (p.group.isNotEmpty) expect(propHelp(m.type, p.group), isNotNull, reason: p.group);
      }
      for (final e in m.events) {
        expect(eventHelp(m.type, e), isNotNull, reason: '${m.type}.$e');
      }
    }
    for (final a in radAnchorNames) {
      expect(propHelp('TButton', 'Anchors.$a'), isNotNull);
    }
    expect(propHelp('TButton', 'Name'), isNotNull);
    expect(propHelp('TForm', 'Caption'), contains('janela'));
    expect(propHelp('TPanel', 'Caption'), contains('painel'));
  });

  testWidgets('F11, setas, Enter, escrever por cima, Esc e o rodapé', (tester) async {
    final ctl = await _pump(tester);
    var b = ctl.active!.root.find('Button1')!;

    await _key(tester, LogicalKeyboardKey.f11);
    // A primeira linha é Name; o rodapé explica-a.
    expect(find.textContaining('primeira letra minúscula'), findsOneWidget);

    await _key(tester, LogicalKeyboardKey.arrowDown); // Align
    expect(find.textContaining('alClient'), findsWidgets);
    expect(find.textContaining('predefinido: alNone'), findsOneWidget);

    await _key(tester, LogicalKeyboardKey.enter); // percorre: alNone → alTop
    expect(b.props['Align'], 'alTop');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(b.props['Align'], 'alBottom');
    ctl.undo();
    ctl.undo();
    await tester.pumpAndSettle();
    b = ctl.active!.root.find('Button1')!; // o desfazer recria o modelo
    expect(b.props.containsKey('Align'), isFalse);

    // Até Enabled: Align, AlignSelf, AnimationCurve, AnimationDuration, Anchors, AutoSize, Caption,
    // CaptionKey, Color, DropDownMenu, Enabled
    await _key(tester, LogicalKeyboardKey.arrowDown, times: 10);
    expect(find.textContaining('Desligado fica esbatido'), findsOneWidget);
    await _key(tester, LogicalKeyboardKey.enter);
    expect(b.props['Enabled'], false);

    // Caption: escrever substitui; Enter grava e volta à lista.
    await _key(tester, LogicalKeyboardKey.arrowUp, times: 4);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyO, character: 'O');
    await tester.pump();
    EditableText field() => tester.widget<EditableText>(
        find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus));
    expect(field().controller.text, 'O');
    // Com o campo em edição, as teclas não voltam a começar a edição.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK, character: 'K');
    await tester.pump();
    expect(field().controller.text, 'O');
    await tester.enterText(find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus), 'OK');
    await _key(tester, LogicalKeyboardKey.enter);
    expect(b.props['Caption'], 'OK');

    // Esc repõe o valor (não grava)
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX, character: 'X');
    await tester.pump();
    await _key(tester, LogicalKeyboardKey.escape);
    expect(b.props['Caption'], 'OK');

    // Seta para baixo a meio da edição grava e muda de linha.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ, character: 'Z');
    await tester.pump();
    await _key(tester, LogicalKeyboardKey.arrowDown);
    expect(b.props['Caption'], 'Z');
    expect(find.textContaining('Chave de tradução'), findsOneWidget); // CaptionKey

    // → abre o grupo Font, ← fecha (Font começa aberto: fecha e volta a abrir).
    // Color, DropDownMenu, Enabled, ExcludeSemantics, Flex, FlexFit, FlutterMetrics, Font
    await _key(tester, LogicalKeyboardKey.arrowDown, times: 8);
    expect(find.textContaining('tamanho, cor e negrito'), findsOneWidget);
    // (skipOffstage: false: com as linhas de Flex e das frações, o Bold pode ficar já fora do ecrã.)
    await _key(tester, LogicalKeyboardKey.arrowLeft);
    expect(find.text('Bold', skipOffstage: false), findsNothing);
    await _key(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('Bold', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a linha ativa fica ao mudar de componente; eventos com ajuda', (tester) async {
    final ctl = await _pump(tester);
    await _key(tester, LogicalKeyboardKey.f11);
    // Align, AlignSelf, AnimationCurve, AnimationDuration, Anchors, AutoSize, Caption
    await _key(tester, LogicalKeyboardKey.arrowDown, times: 7);
    expect(find.textContaining('Texto mostrado no componente'), findsOneWidget);
    ctl.select(ctl.active!.root);
    await tester.pumpAndSettle();
    expect(find.textContaining('Título da janela'), findsOneWidget);

    await tester.tap(find.text('Eventos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('quando o formulário é criado'), findsOneWidget);
    expect(find.textContaining('Enter cria formCreate'), findsOneWidget);
  });

  testWidgets('tema: claro, escuro e seguir o Windows', (tester) async {
    final t = IdeThemeMode();
    final saved = <String>[];
    t.onSaved = saved.add;
    t.init('dark');
    expect(t.value, isTrue);
    t.setMode('system');
    expect(t.mode, 'system');
    expect(t.value, isFalse); // o ambiente de teste está em claro
    t.toggle();
    expect(t.mode, 'dark');
    expect(saved, ['system', 'dark']);
    t.init('light', override: 'escuro');
    expect(t.value, isTrue);
  });

  test('definições: só gravam quando vêm do disco', () {
    final s = StudioSettings();
    expect(s.persist, isFalse);
    s.layout['leftW'] = 333;
    expect(s.size('leftW', 300), 333);
    expect(s.size('messagesH', 150), 150);
    s.save(); // não faz nada (não toca no ficheiro do utilizador)
  });
}
