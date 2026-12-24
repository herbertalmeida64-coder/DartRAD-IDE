// m4-importador-1-3-31: a CupertinoFormSection (a secção dos formulários do iOS) passa a TListSection com
// FormStyle, pelo mesmo caminho da CupertinoListSection: o cabeçalho e o rodapé de texto vão para Header e
// Footer, e cada linha (um CupertinoFormRow, num host) é uma linha da secção. Antes saía um painel
// genérico, com o cabeçalho num TLabel bold 16, as linhas afastadas 12 px e sem divisores (no cupertino_ui,
// cupertino_form_row.0: FormCupertinoFormRowExample e App, ~60 dos 78 defeitos de cada ecrã em fa245501).
// Uma secção com uma lista de linhas que não é escrita, ou com argumentos que o TListSection não tem, fica
// como estava.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

ImportedScreen _pagina(String corpo) => importFlutterSource('''
import 'package:cupertino_ui/cupertino_ui.dart';
class Exemplo extends StatelessWidget {
  const Exemplo({super.key, required this.linhas});
  final List<Widget> linhas;
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(child: $corpo);
}
''').screens.single;

void main() {
  test('cupertino_form_row.0: a CupertinoFormSection é um TListSection com FormStyle e as quatro linhas', () {
    final fonte =
        File('test/fixtures/cupertino_ui/cupertino_form_row.0.dart.txt').readAsStringSync().replaceAll('\r\n', '\n');
    final ecra = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormCupertinoFormRowExample');
    final seccoes = _todos(ecra.form).where((c) => c.type == 'TListSection').toList();
    expect(seccoes, hasLength(1), reason: _todos(ecra.form).map((c) => '${c.type} ${c.name}').join('\n'));
    final s = seccoes.single;
    expect(s.props['FormStyle'], isTrue);
    expect(s.props['Header'], 'Connectivity');
    expect(s.props.containsKey('InsetGrouped'), isFalse);
    expect(s.children, hasLength(4), reason: 'as quatro CupertinoFormRow');
    expect(_todos(ecra.form).where((c) => c.name.startsWith('LabelTituloConnectivity')), isEmpty,
        reason: 'o cabeçalho é o Header da secção, não um TLabel à parte');
  });

  test('a CupertinoFormSection.insetGrouped também, com InsetGrouped', () {
    final ecra = _pagina("CupertinoFormSection.insetGrouped(header: const Text('Rede'), "
        "footer: const Text('Nota'), children: [const CupertinoFormRow(child: Text('Wi-Fi'))])");
    final s = _todos(ecra.form).singleWhere((c) => c.type == 'TListSection');
    expect(s.props['FormStyle'], isTrue);
    expect(s.props['InsetGrouped'], isTrue);
    expect(s.props['Header'], 'Rede');
    expect(s.props['Footer'], 'Nota');
    expect(s.children, hasLength(1));
  });

  test('com as linhas numa variável, ou com um argumento que o TListSection não tem, fica como estava', () {
    for (final corpo in [
      "CupertinoFormSection(header: const Text('Rede'), children: linhas)",
      "CupertinoFormSection(header: const Text('Rede'), margin: const EdgeInsets.all(8), "
          "children: [const CupertinoFormRow(child: Text('Wi-Fi'))])",
    ]) {
      final ecra = _pagina(corpo);
      expect(_todos(ecra.form).where((c) => c.type == 'TListSection'), isEmpty, reason: corpo);
    }
  });
}
