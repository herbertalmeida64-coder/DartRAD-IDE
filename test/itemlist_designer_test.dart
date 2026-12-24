// TItemList no designer (1-1-15, fatia 2): o modelo (os filhos) edita-se como num TFlowPanel e, por
// baixo, vêm cópias esbatidas e não editáveis com os dados de desenho: os registos do JsonData do
// TMemTable ligado (pelo TDataSource) ou, sem eles, DesignCount cópias com os {campo} à vista.
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/registry_ui.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Como o designer: moldura (aqui, uma chave) só nos componentes do modelo; cria pelo registo do IDE.
class _Design implements RadDesignDelegate {
  _Design(this.model);
  final Set<TComponent> model;

  @override
  Widget wrap(TComponent component, Widget child) =>
      model.contains(component) ? KeyedSubtree(key: ValueKey('moldura-${component.name}'), child: child) : child;

  @override
  ImageProvider? resolveImage(String path) => null;

  @override
  Widget webImagePlaceholder(String url) => const SizedBox();

  @override
  void userChanged(TComponent component, String prop) {}

  @override
  void select(TComponent component) {}

  @override
  List<String> problemsOf(TComponent component) => const [];

  @override
  TComponent? createComponent(String className) =>
      radMeta.containsKey(className) ? createRuntime(className) : null;
}

class _Lista {
  _Lista(this.form, this.list, this.nome);
  final TForm form;
  final TItemList list;
  final TLabel nome;
}

/// Um formulário de desenho com uma lista cujo modelo é um rótulo '{nome}'. Com [json], liga-a (só
/// pelos nomes, como o designer) a um TDataSource e a um TMemTable com esses registos.
_Lista _form({String? json, int? designCount}) {
  final f = TForm()..name = 'Form1';
  if (json != null) {
    f.add(TMemTable()
      ..name = 'Dados'
      ..jsonData = json);
    f.add(TDataSource()..name = 'DS').setProperty('dataSetName', 'Dados');
  }
  final list = f.add(TItemList()
    ..name = 'Lista'
    ..separator = TItemSeparator.isGap);
  if (json != null) list.setProperty('dataSourceName', 'DS');
  if (designCount != null) list.designCount = designCount;
  final nome = list.add(TLabel()
    ..name = 'Nome'
    ..caption = '{nome}');
  return _Lista(f, list, nome);
}

Future<void> _show(WidgetTester tester, _Lista l) async {
  final design = _Design({l.form, l.list, l.nome});
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: RadDesign(
        delegate: design,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: 300, height: 500, child: Builder(builder: l.list.build)),
        ),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sem dados: o modelo e DesignCount (3) cópias com os {campo} à vista', (tester) async {
    final l = _form();
    await _show(tester, l);
    expect(l.list.designCount, 3);
    expect(find.text('{nome}'), findsNWidgets(4));
    // Só o modelo tem moldura (seleciona-se e arrasta-se); as cópias não.
    expect(find.byKey(const ValueKey('moldura-Nome')), findsOneWidget);
  });

  testWidgets('as cópias estão esbatidas e não recebem toques', (tester) async {
    final l = _form();
    await _show(tester, l);
    final copias = find.byKey(const ValueKey('copias-Lista'));
    expect(copias, findsOneWidget);
    expect(find.ancestor(of: find.text('{nome}').last, matching: find.byType(IgnorePointer)), findsWidgets);
    final op = tester.widget<Opacity>(find.ancestor(of: find.text('{nome}').last, matching: find.byType(Opacity)).first);
    expect(op.opacity, lessThan(1));
    // O modelo fica por cima, sem esbater.
    expect(tester.getTopLeft(find.text('{nome}').first).dy, lessThan(tester.getTopLeft(find.text('{nome}').last).dy));
    expect(find.ancestor(of: find.text('{nome}').first, matching: find.byType(Opacity)), findsNothing);
  });

  testWidgets('ligada a um TMemTable: uma cópia por registo do JsonData (no máximo DesignCount)', (tester) async {
    final l = _form(json: '[{"nome": "Ana"}, {"nome": "Rui"}]');
    await _show(tester, l);
    expect(find.text('{nome}'), findsOneWidget, reason: 'o modelo fica com o {campo}, para se editar');
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Rui'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Ana')).dy, lessThan(tester.getTopLeft(find.text('Rui')).dy));
  });

  testWidgets('DesignCount limita as cópias, e 0 mostra só o modelo', (tester) async {
    final l = _form(json: '[{"nome": "Ana"}, {"nome": "Rui"}, {"nome": "Eva"}]', designCount: 2);
    await _show(tester, l);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Rui'), findsOneWidget);
    expect(find.text('Eva'), findsNothing);
    l.list.designCount = 0;
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsNothing);
    expect(find.text('{nome}'), findsOneWidget);
  });

  testWidgets('mudar o modelo no inspetor muda as cópias', (tester) async {
    final l = _form(json: '[{"nome": "Ana"}]');
    await _show(tester, l);
    l.nome.caption = 'Olá {nome}';
    await tester.pumpAndSettle();
    expect(find.text('Olá Ana'), findsOneWidget);
    l.list.add(TLabel()
      ..name = 'Extra'
      ..caption = 'mais');
    await tester.pumpAndSettle();
    expect(find.text('mais'), findsNWidgets(2), reason: 'no modelo e na cópia');
  });

  testWidgets('um neto novo num contentor do modelo também conta (aparece e acompanha o inspetor)', (tester) async {
    final l = _form(json: '[{"nome": "Ana"}]');
    final caixa = l.list.add(TFlowPanel()..name = 'Caixa');
    await _show(tester, l);
    final neto = caixa.add(TLabel()
      ..name = 'Neto'
      ..caption = 'n {nome}');
    await tester.pumpAndSettle();
    expect(find.text('n Ana'), findsOneWidget);
    neto.caption = 'neto {nome}';
    await tester.pumpAndSettle();
    expect(find.text('neto Ana'), findsOneWidget);
  });

  testWidgets('mudar o JsonData do TMemTable muda as cópias', (tester) async {
    final l = _form(json: '[{"nome": "Ana"}]');
    await _show(tester, l);
    (l.form.findComponent('Dados')! as TMemTable).jsonData = '[{"nome": "Rui"}, {"nome": "Eva"}]';
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsNothing);
    expect(find.text('Rui'), findsOneWidget);
    expect(find.text('Eva'), findsOneWidget);
  });

  testWidgets('um JsonData inválido não rebenta o desenho: as cópias ficam com os {campo}', (tester) async {
    final l = _form(json: '[{"nome": ');
    await _show(tester, l);
    expect(tester.takeException(), isNull);
    expect(find.text('{nome}'), findsNWidgets(4));
  });

  testWidgets('um modelo vazio não mostra cópias', (tester) async {
    final l = _form();
    l.list.remove(l.nome);
    await _show(tester, l);
    expect(find.byKey(const ValueKey('copias-Lista')), findsNothing);
  });

  test('metadados e ajuda do DesignCount', () {
    expect(radMeta['TItemList']!.prop('DesignCount')?.def, 3);
    expect(propHelp('TItemList', 'DesignCount', lang: 'pt'), contains('designer'));
    expect(propHelp('TItemList', 'DesignCount', lang: 'en'), contains('designer'));
  });
}
