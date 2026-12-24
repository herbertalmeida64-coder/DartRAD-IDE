import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String corpo, {String pagina = ''}) => importFlutterSource('''
import 'package:cupertino_ui/cupertino_ui.dart';
class Exemplo extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    $pagina
    child: $corpo,
  );
}
''').screens.single;

String _seccao(String tipo, {String fundo = ''}) {
  final formulario = tipo == 'CupertinoFormSection';
  final linhas = formulario
      ? "const CupertinoFormRow(child: Text('Wi-Fi'))"
      : "const CupertinoListTile(title: Text('Wi-Fi')), "
          "const CupertinoListTile(title: Text('Push to master'), additionalInfo: SizedBox(width: 80, child: Text('Not available')))";
  final grupo = "$tipo($fundo header: const Text('Ligações'), children: [$linhas])";
  return formulario ? 'SafeArea(child: $grupo)' : grupo;
}

void main() {
  for (final (seccao, linha) in [
    ('CupertinoListSection', 'CupertinoListTile'),
    ('CupertinoListSection.insetGrouped', 'CupertinoListTile.notched'),
  ]) {
    test('$seccao nativa pinta até ao fim do corpo e conserva as linhas uma só vez', () {
      final corpo = """$seccao(header: const Text('My Reminders'), children: [
        $linha(title: const Text('Open pull request')),
        $linha(title: const Text('Push to master'), additionalInfo: const Text('Not available')),
        $linha(title: const Text('View last commit')),
      ])""";
      for (final pagina in ['', 'backgroundColor: const Color(0xff183040),']) {
        final ecra = _pagina(corpo, pagina: pagina);
        final fundo = ecra.form.children.single;
        final lista = ecra.form.descendants.singleWhere((c) => c.type == 'TListSection');
        expect(fundo.props['Align'], 'alClient');
        expect(fundo.children, [lista], reason: 'O fundo abrange a área livre abaixo da secção.');
        expect(lista.props['Align'], 'alClient');
        expect(lista.props['Header'], 'My Reminders');
        expect(lista.children.map((c) => c.props['Caption']), ['Open pull request', 'Push to master', 'View last commit']);
        expect(lista.children.map((c) => c.type), everyElement('TListTile'));
        expect(ecra.hosted, 0);
        final nome = fundo.name[0].toLowerCase() + fundo.name.substring(1);
        expect(ecra.code, contains('$nome.color = radCupertinoOrigem.CupertinoColors.systemGroupedBackground.resolveFrom(context)'));
        expect(ecra.form.props['Color'], pagina.isEmpty ? isNull : '#FF183040');
      }
    });
  }

  // (m4-importador-1-3-31: a CupertinoFormSection passou a TListSection com FormStyle, como a de lista
  // nativa: o fundo é o painel à volta, ver o teste a seguir)
  test('CupertinoFormSection nativa (TListSection com FormStyle) pinta até ao fim do corpo', () {
    final ecra = _pagina(_seccao('CupertinoFormSection'));
    final fundo = ecra.form.children.single;
    final lista = fundo.children.single;
    String campo(String nome) => nome[0].toLowerCase() + nome.substring(1);
    expect(fundo.type, 'TPanel');
    expect(fundo.props['Align'], 'alClient');
    expect(lista.type, 'TListSection');
    expect(lista.props['FormStyle'], isTrue);
    expect(lista.props['Align'], 'alClient');
    expect(lista.props['Header'], 'Ligações');
    expect(lista.children.single.type, 'TWidgetHost');
    expect(ecra.code, contains('${campo(fundo.name)}.color = radCupertinoOrigem.CupertinoColors.systemGroupedBackground.resolveFrom(context)'));
    expect(ecra.form.props.containsKey('Color'), isFalse);
  });

  for (final tipo in ['CupertinoListSection', 'CupertinoListSection.insetGrouped']) {
    test('$tipo conserva o fundo exterior e a cor própria das linhas', () {
      final ecra = _pagina(_seccao(tipo));
      final seccao = ecra.form.children.single;
      final grupo = seccao.children.last;
      String campo(String nome) => nome[0].toLowerCase() + nome.substring(1);
      expect(seccao.type, 'TFlowPanel');
      expect(grupo.type, 'TFlowPanel');
      expect(grupo.children.map((c) => c.type), ['TListTile', 'TWidgetHost']);
      expect(grupo.children.first.props['Caption'], 'Wi-Fi');
      expect(grupo.children.first.props['Style'], 'lsCupertino');
      expect(ecra.code, contains('${campo(seccao.name)}.color = radCupertinoOrigem.CupertinoColors.systemGroupedBackground.resolveFrom(context)'));
      expect(ecra.code, contains('${campo(grupo.name)}.color = radCupertinoOrigem.CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context)'));
      expect(ecra.form.props.containsKey('Color'), isFalse);
    });
  }

  test('a cor explícita da secção é editável, independente da cor da página', () {
    final ecra = _pagina(_seccao('CupertinoListSection', fundo: 'backgroundColor: const Color(0xff284050),'),
        pagina: 'backgroundColor: const Color(0xff183040),');
    expect(ecra.form.props['Color'], '#FF183040');
    expect(ecra.form.children.single.props['Color'], '#FF284050');
    expect(ecra.code, isNot(contains('CupertinoColors.systemGroupedBackground.resolveFrom')));
  });

  test('a secção dentro de uma coluna não pinta o resto da página', () {
    final ecra = _pagina("Column(children: [${_seccao('CupertinoListSection')}, const Text('Fora')])");
    expect(ecra.form.children.single.props.containsKey('Color'), isFalse);
    expect(ecra.code, isNot(contains('columnPagina.color =')));
  });
}
