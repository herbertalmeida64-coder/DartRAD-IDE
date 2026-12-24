// Faltas do runtime achadas na triagem das exceções de fidelidade da 1.0 (m4-importador-1-1-1;
// a triagem das exceções da fidelidade). Cada grupo é um caso reduzido do ecrã
// do exemplo que o pediu.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _formCom(String type, Map<String, Object?> props) {
  final f = newFormModel('Form1');
  final c = CompModel(type: type, name: 'C1')..props.addAll(props);
  f.children.add(c);
  c.parent = f;
  return f;
}

/// [prop] de [type] grava-se só fora da omissão: um formulário de antes fica igual.
void _soForaDaOmissao(String type, String prop, Object? omissao, Object? outro, String codigo) {
  final antes = _formCom(type, {});
  expect(encodeForm(antes), isNot(contains(prop)));
  expect(generateFormBase(_formCom(type, {prop: omissao})), generateFormBase(antes));
  expect(generateFormBase(_formCom(type, {prop: outro})), contains(codigo));
}

void _registada(String type, String prop, PType tipo, Object? omissao) {
  final pd = metaOf(type).prop(prop)!;
  expect(pd.type, tipo);
  expect(pd.def, omissao);
  expect(propHelp(type, prop, lang: 'pt'), isNotEmpty);
  expect(propHelp(type, prop, lang: 'en'), isNotEmpty);
}

void main() {
  // E: padroes/FormListNavShell. No Flutter, um NavigationBar é sempre a barra de baixo; no DartRAD a
  // barra vira barra de topo com texto a partir do WideBreakpoint. WideStyle = False desliga isso.
  group('E: TNavigationBar.WideStyle', () {
    Future<void> barra(WidgetTester tester, {required bool wideStyle}) async {
      final f = TForm()..titleBar = false;
      final nav = f.add(TNavigationBar()
        ..align = TAlign.alBottom
        ..height = 80
        ..wideStyle = wideStyle);
      nav.add(TNavItem()
        ..caption = 'Lista'
        ..icon = Icons.list);
      nav.add(TNavItem()
        ..caption = 'Mais'
        ..icon = Icons.more_horiz);
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
    }

    testWidgets('por omissão (True): num ecrã largo vira barra de topo, como sempre', (tester) async {
      expect(TNavigationBar().wideStyle, isTrue);
      await barra(tester, wideStyle: true);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('False: num ecrã largo continua a ser o NavigationBar em baixo', (tester) async {
      await barra(tester, wideStyle: false);
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(tester.getRect(find.byType(NavigationBar)).bottom, 800, reason: 'não passa para cima');
    });

    testWidgets('mudada em tempo de execução: a barra de topo volta a ser a de baixo, em baixo', (tester) async {
      final f = TForm()..titleBar = false;
      final nav = f.add(TNavigationBar()
        ..align = TAlign.alBottom
        ..height = 80);
      nav.add(TNavItem()
        ..caption = 'Lista'
        ..icon = Icons.list);
      nav.add(TNavItem()
        ..caption = 'Mais'
        ..icon = Icons.more_horiz);
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(find.byType(NavigationBar), findsNothing);
      expect(nav.align, TAlign.alTop);
      nav.wideStyle = false;
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();
      expect(nav.align, TAlign.alBottom);
      expect(tester.getRect(find.byType(NavigationBar)).bottom, 800);
    });

    test('no registo e só gravada com False', () {
      _registada('TNavigationBar', 'WideStyle', PType.boolean, true);
      _soForaDaOmissao('TNavigationBar', 'WideStyle', true, false, '..wideStyle = false');
    });
  });

  // B: app real, "Apagar tudo": ListTile(iconColor: …, leading: Icon(Icons.delete_forever), …). Como o
  // ListTile.iconColor do Flutter, o IconColor pinta o ícone da esquerda e o da direita.
  group('B: TListTile.IconColor', () {
    const vermelho = Color(0xFFB3261E);

    Color? corDe(WidgetTester tester, IconData icon) {
      final el = find.byIcon(icon).evaluate().single;
      return (el.widget as Icon).color ?? IconTheme.of(el).color;
    }

    Future<void> linha(WidgetTester tester, TListTile t) async {
      await tester.pumpWidget(MaterialApp(
        home: Material(child: Center(child: SizedBox(width: 320, height: 56, child: Builder(builder: t.build)))),
      ));
      await tester.pumpAndSettle();
    }

    testWidgets('por omissão: a cor do tema, como sempre', (tester) async {
      final t = TListTile()
        ..caption = 'Apagar tudo'
        ..icon = Icons.delete_forever;
      expect(t.iconColor, isNull);
      await linha(tester, t);
      expect(corDe(tester, Icons.delete_forever), isNot(vermelho));
    });

    testWidgets('IconColor: o ícone e o ícone da direita com a cor dada', (tester) async {
      await linha(tester, TListTile()
        ..caption = 'Apagar tudo'
        ..icon = Icons.delete_forever
        ..trailingIcon = Icons.chevron_right
        ..iconColor = vermelho);
      expect(corDe(tester, Icons.delete_forever), vermelho);
      expect(corDe(tester, Icons.chevron_right), vermelho);
    });

    testWidgets('IconColor também no ícone das variantes com controlo', (tester) async {
      await linha(tester, TListTile()
        ..caption = 'Avisos'
        ..icon = Icons.notifications
        ..control = TTileControl.tcSwitch
        ..iconColor = vermelho);
      expect(corDe(tester, Icons.notifications), vermelho);
    });

    testWidgets('IconColor no botão da direita (com OnTrailingClick)', (tester) async {
      await linha(tester, TListTile()
        ..caption = 'Apagar'
        ..trailingIcon = Icons.delete
        ..onTrailingClick = (_) {}
        ..iconColor = vermelho);
      expect(corDe(tester, Icons.delete), vermelho);
    });

    testWidgets('desativada: o ícone fica esbatido como o resto, não com o IconColor', (tester) async {
      await linha(tester, TListTile()
        ..caption = 'Apagar tudo'
        ..icon = Icons.delete_forever
        ..enabled = false
        ..iconColor = vermelho);
      expect(corDe(tester, Icons.delete_forever), isNot(vermelho));
    });

    test('no registo e só gravada fora da omissão', () {
      _registada('TListTile', 'IconColor', PType.color, 'clDefault');
      final antes = _formCom('TListTile', {});
      expect(generateFormBase(antes), isNot(contains('iconColor')));
      expect(encodeForm(antes), isNot(contains('IconColor')));
      expect(generateFormBase(_formCom('TListTile', {'IconColor': 'clDefault'})), generateFormBase(antes));
      expect(generateFormBase(_formCom('TListTile', {'IconColor': 'clRed'})), contains('..iconColor = '));
    });
  });

  // D: navigation_and_routing/FormBooks. Uma TabBar solta (sem TabBarView): as abas só mudam o índice
  // e o código mostra o resto. Com TabsOnly, o TPageControl desenha só a faixa das abas.
  group('D: TPageControl.TabsOnly', () {
    /// A moldura cinzenta da página do TPageControl.
    final moldura = find.byWidgetPredicate((w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).border == Border.all(color: const Color(0xFFB0B4BA)));

    Future<TPageControl> abas(WidgetTester tester, {required bool tabsOnly, List<int>? mudou}) async {
      final pc = TPageControl()
        ..tabBarHeight = 48
        ..tabsFill = true
        ..tabsOnly = tabsOnly;
      for (final t in ['Popular', 'Novos', 'Todos']) {
        pc.add(TTabSheet()..caption = t);
      }
      pc.onChange = (_) => mudou?.add(pc.activePageIndex);
      await tester.pumpWidget(MaterialApp(
        home: Material(
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: 400, height: 120, child: Builder(builder: pc.build)),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      return pc;
    }

    testWidgets('por omissão: a faixa e a página com moldura por baixo, como sempre', (tester) async {
      expect(TPageControl().tabsOnly, isFalse);
      await abas(tester, tabsOnly: false);
      expect(moldura, findsOneWidget);
    });

    testWidgets('TabsOnly: só as abas; tocar muda o índice e corre o OnChange', (tester) async {
      final mudou = <int>[];
      final pc = await abas(tester, tabsOnly: true, mudou: mudou);
      expect(moldura, findsNothing, reason: 'sem a página por baixo');
      expect(tester.getRect(find.text('Novos')).center.dy, closeTo(24, 1), reason: 'a aba na faixa de 48, em cima');
      await tester.tap(find.text('Todos'));
      await tester.pumpAndSettle();
      expect(pc.activePageIndex, 2);
      expect(mudou, [2]);
    });

    testWidgets('TabsOnly no aspeto clássico e sem páginas: desenha-se sem erros', (tester) async {
      final antes = radStyle;
      radStyle = TRadStyle.rsClassic;
      addTearDown(() => radStyle = antes);
      await abas(tester, tabsOnly: true);
      expect(tester.takeException(), isNull);
      expect(find.text('Novos'), findsOneWidget);
      final vazio = TPageControl()..tabsOnly = true;
      await tester.pumpWidget(MaterialApp(
        home: Material(child: SizedBox(width: 400, height: 48, child: Builder(builder: vazio.build))),
      ));
      expect(tester.takeException(), isNull);
    });

    test('designer: com TabsOnly não se larga nem se cola nada nas páginas (não se veriam), com aviso', () {
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      final d = ctl.active!;
      final pc = ctl.addComponent('TPageControl', d.root, const Offset(8, 8))!;
      if (pc.children.isEmpty) ctl.addPage(pc);
      final sheet = pc.children[(pc.prop('ActivePageIndex') as num).toInt()];
      ctl.setProp(pc, pc.meta.prop('TabsOnly')!, true);
      final avisos = ctl.messages.length;

      expect(ctl.addComponent('TButton', pc, const Offset(40, 80)), isNull);
      expect(sheet.children, isEmpty);
      expect(ctl.messages.length, greaterThan(avisos));
      expect(ctl.messages.last.kind, MsgKind.warning);
      expect(ctl.messages.last.text, contains('TabsOnly'));

      // Colar com o TPageControl selecionado também não vai para a página.
      final b = ctl.addComponent('TButton', d.root, const Offset(300, 300))!;
      ctl.select(b);
      ctl.copySelected();
      ctl.select(pc);
      ctl.paste();
      expect(sheet.children, isEmpty);

      // Um clique numa aba seleciona o TPageControl (a página não está no ecrã).
      ctl.pageClicked(pc, 0);
      expect(d.selected, same(pc));

      // Sem TabsOnly, como sempre: vai para a página ativa.
      ctl.setProp(pc, pc.meta.prop('TabsOnly')!, false);
      expect(ctl.addComponent('TButton', pc, const Offset(40, 80)), isNotNull);
      expect(sheet.children, hasLength(1));
    });

    test('no registo e só gravada com True', () {
      _registada('TPageControl', 'TabsOnly', PType.boolean, false);
      _soForaDaOmissao('TPageControl', 'TabsOnly', false, true, '..tabsOnly = true');
    });
  });

  // A: desktop_photo_search_material/FormPolicyDialog. O AlertDialog do Flutter tem a largura do
  // conteúdo (IntrinsicWidth, 280 no mínimo); o guia do Material 3 manda 560 no máximo. Com
  // DialogContentWidth, o formulário em modo de diálogo faz o mesmo em vez de usar o Width.
  group('A: TForm.DialogContentWidth', () {
    TForm dialogo(String texto, {required bool contentWidth}) {
      final f = TForm()
        ..width = 400
        ..height = 300
        ..titleBar = true
        ..caption = 'Termos'
        ..dialogAutoHeight = true
        ..dialogContentWidth = contentWidth;
      final conteudo = f.add(TFlowPanel()
        ..align = TAlign.alClient
        ..padding = 24);
      conteudo.add(TLabel()
        ..caption = texto
        ..wordWrap = true);
      final botoes = f.add(TFlowPanel()
        ..align = TAlign.alBottom
        ..direction = TFlowDirection.fdRow
        ..height = 64
        ..padding = 8);
      botoes.add(TButton()..caption = 'OK');
      return f;
    }

    Future<double> largura(WidgetTester tester, TForm f) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: Builder(builder: (_) => f.widget())));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // (o Dialog mede o ecrã todo: a janela é o Material dele)
      return tester.getSize(find.descendant(of: find.byType(Dialog), matching: find.byType(Material)).first).width;
    }

    testWidgets('por omissão: a largura do formulário, como sempre', (tester) async {
      expect(TForm().dialogContentWidth, isFalse);
      expect(await largura(tester, dialogo('• https://unsplash.com/terms', contentWidth: false)), 400);
    });

    testWidgets('com ela: alarga até caber o texto numa linha', (tester) async {
      // (nos testes cada letra tem 14 px: 30 letras são 420, mais as margens de 24 passam dos 400)
      const texto = '• https://unsplash.com/terms/1';
      final w = await largura(tester, dialogo(texto, contentWidth: true));
      expect(w, greaterThan(400));
      expect(w, lessThanOrEqualTo(560));
      final linha = tester.getSize(find.text(texto));
      expect(linha.height, lessThan(30), reason: 'uma linha só');
    });

    testWidgets('com ela: 280 no mínimo', (tester) async {
      expect(await largura(tester, dialogo('Sim?', contentWidth: true)), 280);
    });

    testWidgets('com ela: 560 no máximo, e o texto parte-se', (tester) async {
      final texto = List.filled(30, 'palavra').join(' ');
      expect(await largura(tester, dialogo(texto, contentWidth: true)), 560);
      expect(tester.getSize(find.text(texto)).height, greaterThan(30));
    });

    testWidgets('com ela: um campo e uma lista de botões (FormRenameDialog) não partem a medida', (tester) async {
      final f = dialogo('Novo nome', contentWidth: true);
      (f.controls.first as TFlowPanel).add(TEdit()..textHint = 'Nome');
      (f.controls.last as TFlowPanel).add(TButton()..caption = 'Cancelar');
      final w = await largura(tester, f);
      expect(w, inInclusiveRange(280, 560));
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('com ela: os controlos com LayoutBuilder (TCheckBox, TMemo, TRadioGroup) não rebentam a medida',
        (tester) async {
      final f = dialogo('Novo nome', contentWidth: true);
      final conteudo = f.controls.first as TFlowPanel;
      conteudo.add(TCheckBox()..caption = 'Não mostrar mais');
      conteudo.add(TMemo()..height = 60);
      f.add(TRadioGroup()
        ..align = TAlign.alTop
        ..height = 80
        ..items.add('Um')
        ..items.add('Dois'));
      // (contam 0 para a largura, como em release; o texto manda)
      expect(await largura(tester, f), inInclusiveRange(280, 560));
      expect(find.text('Não mostrar mais'), findsOneWidget);
    });

    testWidgets('com ela e posições absolutas: o meio mede o Width do desenho (não encolhe a 280)', (tester) async {
      final f = TForm()
        ..width = 400
        ..height = 200
        ..dialogAutoHeight = true
        ..dialogContentWidth = true;
      f.add(TEdit()
        ..left = 20
        ..top = 20
        ..width = 360
        ..height = 40);
      expect(await largura(tester, f), 400);
    });

    test('no registo e só gravada com True', () {
      _registada('TForm', 'DialogContentWidth', PType.boolean, false);
      final antes = newFormModel('Form1');
      expect(generateFormBase(antes), isNot(contains('dialogContentWidth')));
      expect(encodeForm(antes), isNot(contains('DialogContentWidth')));
      final com = newFormModel('Form1')..props['DialogContentWidth'] = true;
      expect(generateFormBase(com), contains('dialogContentWidth = true'));
    });
  });
}
