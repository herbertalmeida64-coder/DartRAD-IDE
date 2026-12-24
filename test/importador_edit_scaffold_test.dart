import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

// Exemplo próprio de uma página de edição com separadores e cartões.
// Os widgets da aplicação e as ações ficam no host. Só o intervalo de
// altura fixa numa lista explicitamente de Widget é candidato.
String fonteEdicao(String intervalo, {String tipo = '<Widget>', String antes = ''}) => '''
import 'package:flutter/material.dart';
import 'pecas.dart';

class Edicao extends StatelessWidget {
  const Edicao({super.key});
  @override
  Widget build(BuildContext context) => EditScaffold(
    appBarBottom: const Text('Dados'),
    onSavePressed: () { debugPrint('guardar'); },
    body: AppTabForm(children: [
      ScrollableListView(children: <Widget>[
        FormCard(children: $antes$tipo[$intervalo]),
      ]),
    ]),
  );
}
''';

ImportedScreen _pagina(String fonte) => importFlutterSource(fonte, sourceImport: '../original.dart').screens.single;

void main() {
  test('o cartão mantém o campo e a ação e separa só o intervalo fixo', () {
    final s = _pagina(fonteEdicao(
      "TextField(), const SizedBox(height: 16), SizedBox(height: 2.5), Text('Fim')",
    ));
    expect(s.hosted, 1);
    final host = s.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
    final painel = host.children.single;
    expect(painel.type, 'TPanel');
    expect(painel.prop('Height'), 16);
    expect(painel.prop('Width'), 0);
    expect(host.prop('Slots'), [painel.prop('Slot')]);
    expect(s.code, contains(".buildSlot(context, '${painel.prop('Slot')}') ?? const SizedBox.shrink()"));
    expect(s.code, contains('TextField()'));
    expect(s.code, contains("debugPrint('guardar')"));
    expect(s.code, contains('SizedBox(height: 2.5)'));
    expect(s.code, isNot(contains('SizedBox(height: 16)')));
    final opaco = _pagina(fonteEdicao(
      "TextField(), const SizedBox(height: 16), SizedBox(height: 2.5), Text('Fim')",
      tipo: '',
    ));
    expect(s.converted, opaco.converted + 1);
    expect(s.hostedWidgets, opaco.hostedWidgets - 1);
  });

  // Casos sintéticos das duas perdas do 108. A prova de interação de
  // Guardar no corpo único é independente da extração em hosts existentes.
  for (final (nome, corpo) in [
    ('TaskSettings', "AppForm(child: Column(children: [Text('Tarefa'), TextField()]))"),
    ('InvoiceEmail', "Row(children: [Expanded(child: Column(children: [Text('Assunto'), TextField()]))])"),
  ]) {
    test('$nome mantém os componentes do corpo único sem criar um novo host', () {
      final fonte = '''
import 'package:flutter/material.dart';
class $nome extends StatelessWidget {
  @override
  Widget build(BuildContext context) => EditScaffold(
    onSavePressed: () { debugPrint('guardar'); },
    body: $corpo,
  );
}
''';
      final s = _pagina(fonte);
      final base = _pagina(fonte.replaceFirst("onSavePressed: () { debugPrint('guardar'); },", ''));
      expect(s.converted, greaterThan(1));
      expect(s.converted, base.converted);
      expect(s.hostedWidgets, base.hostedWidgets);
      expect(s.form.descendants.any((c) => c.type == 'TLabel'), isTrue);
      expect(s.form.descendants.any((c) => c.type == 'TEdit'), isTrue);
    });
  }

  test('GeneratedNumbers e SubscriptionEdit preservam ordem, alturas e ação', () {
    for (final alturas in [[20], [8, 16, 8, 8, 16, 8]]) {
      final s = _pagina(fonteEdicao(alturas.map((h) => 'const SizedBox(height: $h)').join(', ')));
      final host = s.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
      expect(host.children.map((c) => c.prop('Height')), alturas);
      expect(host.prop('Slots'), host.children.map((c) => c.prop('Slot')).toList());
      expect('.buildSlot('.allMatches(s.code), hasLength(alturas.length));
      expect('SizedBox.shrink()'.allMatches(s.code), hasLength(alturas.length));
      expect(s.code, contains("debugPrint('guardar')"));
    }
  });

  test('listas restritas, constantes, chaves e conteúdo ficam no cartão', () {
    for (final fonte in [
      fonteEdicao('SizedBox(height: 12)', tipo: '<SizedBox>'),
      fonteEdicao('SizedBox(height: 12)', antes: 'const '),
      fonteEdicao('SizedBox(height: 12)').replaceFirst('FormCard(', 'const FormCard('),
      fonteEdicao('SizedBox(height: 12)').replaceFirst('AppTabForm(', 'const AppTabForm('),
      fonteEdicao('SizedBox(height: 12)').replaceFirst('children: [', 'children: const ['),
      fonteEdicao("SizedBox(height: 12, key: ValueKey('k'))"),
      fonteEdicao("SizedBox(height: 12, child: Text('A'))"),
      fonteEdicao('SizedBox(height: MediaQuery.sizeOf(context).height / 10)'),
    ]) {
      final s = _pagina(fonte);
      expect(s.code, contains('SizedBox('));
      expect(s.code, isNot(contains('.buildSlot(')));
      expect(s.form.descendants.where((c) => c.type == 'TPanel'), isEmpty);
    }
  });
}
