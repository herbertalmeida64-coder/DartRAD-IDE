import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart' show TFormView, TListTile, radTheme;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ImportedScreen _pagina(String titulo, {String cor = ''}) => importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatefulWidget {
  const Pagina({super.key});
  @override
  State<Pagina> createState() => _PaginaState();
}
class _PaginaState extends State<Pagina> {
  bool year2023 = true;
  @override
  Widget build(BuildContext context) => Scaffold(body: Column(children: [
    SwitchListTile(
      title: $titulo,
      $cor
      value: year2023,
      onChanged: (bool value) => setState(() => year2023 = value),
    ),
  ]));
}
''').screens.single;

void main() {
  test('os dois títulos do indicador de progresso atualizam a legenda do mesmo SwitchListTile', () {
    final pagina = _pagina("year2023 ? const Text('Switch to latest M3 style') : const Text('Switch to year2023 M3 style')");
    final linha = pagina.form.descendants.singleWhere((c) => c.type == 'TListTile');
    expect(linha.props['Control'], 'tcSwitch');
    expect(linha.props.containsKey('Height'), isFalse);
    expect(linha.events['OnChange'], isNotEmpty);
    expect(pagina.code, matches(RegExp(
      r"""\.caption = \(?year2023\)? \? 'Switch to latest M3 style' : 'Switch to year2023 M3 style'""",
    )));
  });

  for (final plataforma in [TargetPlatform.android, TargetPlatform.windows]) {
    testWidgets('a linha mantém a altura, a cor e um toque no título em $plataforma', (tester) async {
      final pagina = _pagina("const Text('Interruptor')", cor: 'tileColor: Colors.red,');
      final linha = pagina.form.descendants.singleWhere((c) => c.type == 'TListTile');
      final doc = FormDoc(root: pagina.form, code: pagina.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      final controlo = doc.mirror[linha]! as TListTile;
      var toques = 0;
      controlo.onChange = (_) => toques++;
      // O exemplo original usa MaterialApp sem personalizar a densidade.
      final temaOriginal = ThemeData(platform: plataforma, visualDensity: VisualDensity.defaultDensityForPlatform(plataforma));
      await tester.pumpWidget(MaterialApp(theme: temaOriginal, home: Scaffold(body: Column(children: [
        SwitchListTile(title: const Text('Interruptor'), value: false, onChanged: (_) {}, tileColor: Colors.red),
      ]))));
      await tester.pumpAndSettle();
      final switchTile = find.byType(SwitchListTile);
      final area = tester.getRect(switchTile);
      final cor = tester.widget<SwitchListTile>(switchTile).tileColor!.toARGB32();
      await tester.pumpWidget(MaterialApp(theme: radTheme().copyWith(platform: plataforma), home: TFormView(form: doc.mirrorForm)));
      await tester.pumpAndSettle();
      expect(tester.getRect(switchTile), area);
      expect(tester.widget<SwitchListTile>(switchTile).tileColor?.toARGB32(), cor);
      final anterior = controlo.checked;
      await tester.tap(find.text('Interruptor'));
      await tester.pumpAndSettle();
      expect(controlo.checked, !anterior);
      expect(toques, 1);
    });
  }

  test('um ramo com ícone continua a ter a sua própria representação', () {
    final pagina = _pagina("year2023 ? const Icon(Icons.edit) : const Text('Editar')");
    expect(pagina.form.descendants.where((c) => c.type == 'TListTile'), isEmpty);
  });
}
