import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/import_report_en.dart';
import 'package:flutter_test/flutter_test.dart';

void esperaEscalaAmbiente(ImportedScreen pagina) {
  final rotulo = pagina.form.descendants.singleWhere((c) => c.type == 'TLabel');
  expect(rotulo.props.containsKey('TextScaleFactor'), isFalse);
  expect(pagina.code, isNot(contains('.textScaleFactor =')));
  expect(pagina.hosted, 0);
  final nota = '${rotulo.name}: a escala do texto vem de uma expressão e não foi convertida.';
  expect(pagina.todos.where((linha) => linha == nota), hasLength(1));
  expect(translateImportLine('- $nota'),
      '- ${rotulo.name}: the text scale comes from an expression and was not converted.');
}

void main() {
  test('o rótulo da animação conserva a legenda e assinala a escala calculada', () {
    final pagina = importFlutterSource('''
import 'package:flutter/material.dart';
class Painel extends StatefulWidget {
  @override
  State<Painel> createState() => _PainelState();
}
class _PainelState extends State<Painel> with SingleTickerProviderStateMixin {
  late final AnimationController progresso;
  @override
  void initState() {
    super.initState();
    progresso = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..addListener(() => setState(() {}));
  }
  @override
  Widget build(BuildContext context) => Scaffold(body: Text(
    progresso.value.toStringAsFixed(2), textScaler: TextScaler.linear(1 + progresso.value),
  ));
  @override
  void dispose() { progresso.dispose(); super.dispose(); }
}
''').screens.single;
    esperaEscalaAmbiente(pagina);
    expect(pagina.code, contains('.caption = progresso.value.toStringAsFixed(2)'));
  });

  test('o texto alternativo da data mantém o TLabel quando a escala é condicional', () {
    final pagina = importFlutterSource('''
import 'package:flutter/material.dart';
class Pagina extends StatelessWidget {
  final bool fixar;
  final String alternativa;
  const Pagina({this.fixar = false, this.alternativa = 'Data'});
  @override
  Widget build(BuildContext context) => Scaffold(body:
    Text(alternativa, textScaler: fixar ? TextScaler.noScaling : null));
}
''').screens.single;
    esperaEscalaAmbiente(pagina);
    expect(pagina.code, contains('.caption = alternativa'));
  });
}
