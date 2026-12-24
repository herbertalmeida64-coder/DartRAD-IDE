// O TItemList com `items` (registos postos em código, sem DataSource), o ItemTemplateName (o modelo de
// outra lista do formulário) e o FilterText dos conjuntos de dados no inspetor (m4-importador-1-1-38).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// O modelo: o nome e a cidade.
void _modelo(TItemView item) {
  item
    ..add(TLabel()
      ..name = 'LabelNome'
      ..caption = '{nome}')
    ..add(TLabel()
      ..name = 'LabelCidade'
      ..caption = 'Vive em {cidade}');
}

Future<void> _show(WidgetTester tester, TForm f) async {
  tester.view.physicalSize = const Size(400, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

TForm _form(List<TControl> cs) {
  final f = TForm()
    ..titleBar = false
    ..width = 400
    ..height = 700;
  for (final c in cs) {
    f.add(c);
  }
  return f;
}

void main() {
  group('items', () {
    testWidgets('um item por mapa, com os {campo} trocados, sem DataSource nem ItemCount', (tester) async {
      final lista = TItemList()
        ..align = TAlign.alClient
        ..template = _modelo
        ..items = [
          {'nome': 'Ana', 'cidade': 'Lisboa'},
          {'nome': 'Rui', 'cidade': 'Porto'},
        ];
      await _show(tester, _form([lista]));
      for (final s in ['Ana', 'Rui', 'Vive em Lisboa', 'Vive em Porto']) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      expect(lista.count, 2);
    });

    testWidgets('mudar os items refaz a lista; null volta ao ItemCount', (tester) async {
      final lista = TItemList()
        ..align = TAlign.alClient
        ..template = _modelo
        ..items = [
          {'nome': 'Ana', 'cidade': 'Lisboa'},
        ];
      await _show(tester, _form([lista]));
      lista.items = [
        {'nome': 'Eva', 'cidade': 'Faro'},
        {'nome': 'Rui', 'cidade': 'Porto'},
      ];
      await tester.pumpAndSettle();
      expect(find.text('Ana'), findsNothing);
      expect(find.text('Eva'), findsOneWidget);
      lista
        ..items = null
        ..itemCount = 1;
      await tester.pumpAndSettle();
      expect(find.text('Eva'), findsNothing);
      expect(find.text('{nome}'), findsOneWidget);
    });

    testWidgets('com um DataSource, os items não contam', (tester) async {
      final t = TMemTable()..jsonData = '[{"nome": "Rui", "cidade": "Porto"}]';
      await t.open();
      final lista = TItemList()
        ..align = TAlign.alClient
        ..template = _modelo
        ..dataSource = (TDataSource()..dataSet = t)
        ..items = [
          {'nome': 'Ana', 'cidade': 'Lisboa'},
          {'nome': 'Eva', 'cidade': 'Faro'},
        ];
      await _show(tester, _form([lista]));
      expect(find.text('Rui'), findsOneWidget);
      expect(find.text('Ana'), findsNothing);
      expect(lista.count, 1);
    });

    test('a lista de items não se muda por fora', () {
      final origem = <TRecord>[
        {'nome': 'Ana'},
      ];
      final lista = TItemList()..items = origem;
      origem.add({'nome': 'Rui'});
      expect(lista.items, hasLength(1));
      expect(() => lista.items!.add({'nome': 'X'}), throwsUnsupportedError);
    });
  });

  group('ItemTemplateName', () {
    testWidgets('usa o modelo de outra lista do formulário, com os dados desta', (tester) async {
      final modelo = TItemList()
        ..name = 'ListaModelo'
        ..setBounds(0, 0, 400, 10)
        ..template = _modelo;
      final outra = TItemList()
        ..name = 'ListaDois'
        ..align = TAlign.alClient
        ..itemTemplateName = 'listamodelo'
        ..items = [
          {'nome': 'Ana', 'cidade': 'Lisboa'},
        ];
      await _show(tester, _form([modelo, outra]));
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Vive em Lisboa'), findsOneWidget);
    });

    testWidgets('um nome que não existe, o da própria lista e um ciclo usam o modelo da própria lista', (tester) async {
      final a = TItemList()
        ..name = 'ListaA'
        ..setBounds(0, 0, 400, 100)
        ..template = _modelo
        ..itemTemplateName = 'ListaB'
        ..items = [
          {'nome': 'Ana', 'cidade': 'Lisboa'},
        ];
      final b = TItemList()
        ..name = 'ListaB'
        ..setBounds(0, 120, 400, 100)
        ..itemTemplateName = 'ListaA';
      final c = TItemList()
        ..name = 'ListaC'
        ..setBounds(0, 240, 400, 100)
        ..template = (item) {
          item.add(TLabel()..caption = 'só do C {nome}');
        }
        ..itemTemplateName = 'ListaC'
        ..items = [
          {'nome': 'x'},
        ];
      final d = TItemList()
        ..name = 'ListaD'
        ..setBounds(0, 360, 400, 100)
        ..template = (item) {
          item.add(TLabel()..caption = 'só do D {nome}');
        }
        ..itemTemplateName = 'NaoExiste'
        ..items = [
          {'nome': 'y'},
        ];
      await _show(tester, _form([a, b, c, d]));
      expect(tester.takeException(), isNull);
      // A e B apontam uma à outra: um ciclo; cada uma fica com o seu (a B não tem nenhum, a A mostra o dela).
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('só do C x'), findsOneWidget);
      expect(find.text('só do D y'), findsOneWidget);
    });

    test('o código gerado escreve o ItemTemplateName e a lista sem filhos não ganha template', () {
      final form = newFormModel('Form1');
      form.children.add(CompModel(type: 'TItemList', name: 'ListaDois', props: {'ItemTemplateName': 'ListaUm'}));
      for (final c in form.children) {
        c.parent = form;
      }
      final code = generateFormBase(form);
      expect(code, contains("itemTemplateName = 'ListaUm'"));
      expect(code, isNot(contains('listaDois.template')));
    });
  });

  group('FilterText no inspetor', () {
    test('o TMemTable e o TSupabaseTable têm a propriedade, com ajuda em pt e en', () {
      for (final type in ['TMemTable', 'TSupabaseTable']) {
        expect(radMeta[type]!.props.map((p) => p.key), contains('FilterText'), reason: type);
        expect(propHelp(type, 'FilterText'), isNotNull);
        expect(propHelp(type, 'FilterText', lang: 'en'), isNotNull);
      }
      for (final type in ['TItemList', 'TItemGrid']) {
        expect(radMeta[type]!.props.map((p) => p.key), contains('ItemTemplateName'), reason: type);
        expect(propHelp(type, 'ItemTemplateName', lang: 'en'), isNotNull);
      }
    });

    test('o código gerado escreve o FilterText, e o filtro filtra', () async {
      final form = newFormModel('Form1');
      form.children.add(CompModel(type: 'TMemTable', name: 'Pessoas', props: {'FilterText': 'ana'}));
      for (final c in form.children) {
        c.parent = form;
      }
      expect(generateFormBase(form), contains("filterText = 'ana'"));
      final t = TMemTable()
        ..jsonData = '[{"nome": "Ana"}, {"nome": "Rui"}]'
        ..filterText = 'ana';
      await t.open();
      expect(t.recordCount, 1);
    });
  });
}
