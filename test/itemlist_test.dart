// TItemList (m4-importador-1-1-15, fatia 1): a lista com modelo de item. Os filhos do TItemList são o
// modelo de UM item; na app repete-se por item (só os que se veem: a lista é preguiçosa), com os
// dados de um DataSource (um item por registo, {campo} nos textos) ou do código (ItemCount + onItem).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// O modelo: um nome e a cidade, e um botão que diz qual item foi tocado.
void Function(TItemView) _modelo(List<String> toques) => (item) {
      item
        ..add(TLabel()
          ..name = 'LabelNome'
          ..caption = '{nome}')
        ..add(TLabel()
          ..name = 'LabelCidade'
          ..caption = 'Vive em {cidade}');
      item.add(TButton()
        ..name = 'BtnVer'
        ..caption = 'Ver'
        ..setBounds(0, 0, 80, 32)).onClick = (sender) {
        final it = TItemView.of(sender)!;
        toques.add('${it.index} ${it.record?['nome']}');
      };
    };

Future<void> _show(WidgetTester tester, TItemList lista, {Size size = const Size(400, 600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = size.width
    ..height = size.height;
  f.add(lista);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

Future<TMemTable> _pessoas() async {
  final t = TMemTable()
    ..jsonData = '[{"nome": "Ana", "cidade": "Lisboa"}, {"nome": "Rui", "cidade": "Porto"},'
        ' {"nome": "Eva", "cidade": "Faro"}]';
  await t.open();
  return t;
}

void main() {
  testWidgets('com um DataSource: um item por registo, com {campo} trocado pelo valor', (tester) async {
    final t = await _pessoas();
    final lista = TItemList()
      ..dataSource = (TDataSource()..dataSet = t)
      ..align = TAlign.alClient
      ..template = _modelo([]);
    await _show(tester, lista);
    for (final s in ['Ana', 'Rui', 'Eva', 'Vive em Lisboa', 'Vive em Faro']) {
      expect(find.text(s), findsOneWidget, reason: s);
    }
    expect(find.text('Ver'), findsNWidgets(3));
    expect(find.text('{nome}'), findsNothing);
    expect(tester.getTopLeft(find.text('Rui')).dy, greaterThan(tester.getTopLeft(find.text('Ana')).dy));
  });

  testWidgets('os eventos dos filhos sabem de que item vêm (TItemView.of: index e record)', (tester) async {
    final t = await _pessoas();
    final toques = <String>[];
    final lista = TItemList()
      ..dataSource = (TDataSource()..dataSet = t)
      ..align = TAlign.alClient
      ..template = _modelo(toques);
    await _show(tester, lista);
    await tester.tap(find.text('Ver').at(1));
    await tester.tap(find.text('Ver').at(2));
    expect(toques, ['1 Rui', '2 Eva']);
  });

  testWidgets('os dados que mudam aparecem logo (inserir e gravar)', (tester) async {
    final t = await _pessoas();
    final lista = TItemList()
      ..dataSource = (TDataSource()..dataSet = t)
      ..align = TAlign.alClient
      ..template = _modelo([]);
    await _show(tester, lista);
    t.insert({'nome': 'Teresa', 'cidade': 'Braga'});
    await t.post();
    await tester.pumpAndSettle();
    expect(find.text('Teresa'), findsOneWidget);
  });

  testWidgets('em código: ItemCount e onItem enchem cada item (item[nome] dá a cópia do filho)', (tester) async {
    final lista = TItemList()
      ..itemCount = 4
      ..align = TAlign.alClient
      ..template = (item) {
        item.add(TLabel()..name = 'LabelNome');
      }
      ..onItem = (item) {
        (item['LabelNome']! as TLabel).caption = 'Linha ${item.index}';
      };
    await _show(tester, lista);
    for (var i = 0; i < 4; i++) {
      expect(find.text('Linha $i'), findsOneWidget);
    }
  });

  testWidgets('é preguiçosa: com 10 000 itens só constrói os que se veem', (tester) async {
    var construidos = 0;
    final lista = TItemList()
      ..itemCount = 10000
      ..align = TAlign.alClient
      ..template = (item) {
        item.add(TLabel()
          ..name = 'L'
          ..autoSize = false
          ..height = 40);
      }
      ..onItem = (item) {
        construidos++;
        (item['L']! as TLabel).caption = 'Item ${item.index}';
      };
    await _show(tester, lista);
    expect(find.text('Item 0'), findsOneWidget);
    expect(find.text('Item 9999'), findsNothing);
    expect(construidos, lessThan(60), reason: 'só os visíveis (e a margem do ListView)');
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(construidos, lessThan(200));
  });

  testWidgets('o separador: nenhum, um espaço ou uma linha (Divider)', (tester) async {
    final t = await _pessoas();
    final lista = TItemList()
      ..dataSource = (TDataSource()..dataSet = t)
      ..align = TAlign.alClient
      ..separator = TItemSeparator.isDivider
      ..template = (item) {
        item.add(TLabel()..caption = '{nome}');
      };
    await _show(tester, lista);
    expect(find.byType(Divider), findsNWidgets(2), reason: 'entre os 3 itens');
    lista
      ..separator = TItemSeparator.isGap
      ..separatorSize = 24;
    await tester.pumpAndSettle();
    expect(find.byType(Divider), findsNothing);
    final gap = tester.getTopLeft(find.text('Rui')).dy - tester.getBottomLeft(find.text('Ana')).dy;
    expect(gap, greaterThanOrEqualTo(24));
  });

  test('metadados, ajuda, designer e código gerado (o modelo como função, os eventos ligados)', () {
    final m = radMeta['TItemList']!;
    expect(m.container, isTrue);
    expect(m.prop('DataSource')?.enumType, 'TDataSource');
    for (final p in ['ItemCount', 'Separator', 'SeparatorSize']) {
      expect(m.prop(p), isNotNull, reason: p);
      expect(propHelp('TItemList', p, lang: 'pt'), isNotEmpty, reason: p);
      expect(propHelp('TItemList', p, lang: 'en'), isNotEmpty, reason: p);
    }
    expect(runtimeEnums['TItemSeparator'], TItemSeparator.values);
    expect(createRuntime('TItemList'), isA<TItemList>());
    expect(radIcons['TItemList'], isNotNull);

    final form = newFormModel('Form1');
    final lista = CompModel(type: 'TItemList', name: 'Lista');
    final linha = CompModel(type: 'TFlowPanel', name: 'Linha', props: {'Direction': 'fdRow'});
    final nome = CompModel(type: 'TLabel', name: 'LabelNome', props: {'Caption': '{nome}'});
    final ver = CompModel(type: 'TButton', name: 'BtnVer', props: {'Caption': 'Ver'}, events: {'OnClick': 'btnVerClick'});
    linha.children.addAll([nome, ver]);
    nome.parent = linha;
    ver.parent = linha;
    lista.children.add(linha);
    linha.parent = lista;
    form.children.add(lista);
    lista.parent = form;
    final code = generateFormBase(form);
    expect(code, contains('late final TItemList lista;'));
    expect(code, isNot(contains('late final TLabel labelNome;')), reason: 'os filhos do modelo não são campos');
    expect(code, contains('lista.template = (item) {'));
    expect(code, contains('final labelNome = TLabel()'));
    expect(code, contains('item.add(linha);'));
    expect(code, contains('linha.add(labelNome);'));
    expect(code, contains('btnVer.onClick = btnVerClick;'));
    expect(code, contains('void btnVerClick(TComponent sender);'));
  });
}
