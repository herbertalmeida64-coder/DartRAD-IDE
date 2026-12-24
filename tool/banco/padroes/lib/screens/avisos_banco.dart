// Casos reduzidos dos avisos que o analisador dava no código gerado do banco (05/12/2026: 7 numa
// app real e 1 no form_app, todos unnecessary_non_null_assertion). Têm a mesma origem: no
// original, o `!` fazia falta porque a variável era um CAMPO do widget (`final String? sub`), que
// o Dart não promove; no cartão gerado o campo passa a PARÂMETRO da função, que o Dart promove
// sozinho, e o `!` copiado do original fica a mais. Um ecrã com os quatro feitios:
//
//  1. _Kpi (app real, financeiro e obra): `if (sub != null) Text(sub!)`.
//  2. _KpiLong (app real, painel): `if (sub != null && sub!.isNotEmpty) Text(sub!)`.
//  3. _FileLine (app real, importação): antes do return,
//     `final differs = file != null && !_same(file!, int.tryParse(shown) ?? file!)`.
//  4. _DemoTile (form_app): `Text(demo!.name)` e, mais abaixo, `demo!.route` numa closure. O
//     primeiro `!` faz falta (não há guarda); o segundo sobra, porque o primeiro já promoveu.
import 'package:flutter/material.dart';

class PromotedParamsScreen extends StatefulWidget {
  const PromotedParamsScreen({super.key});

  @override
  State<PromotedParamsScreen> createState() => _PromotedParamsScreenState();
}

class _PromotedParamsScreenState extends State<PromotedParamsScreen> {
  String _opened = 'nada';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _Kpi('Faturado', '1 200 €', sub: 'este mês'),
          const _Kpi('Por faturar', '300 €'),
          const _KpiLong('Margem', '18 %', sub: ''),
          const _KpiLong('Custos', '900 €', sub: 'com subempreitadas'),
          const _FileLine('Total', '1200', file: 1250),
          const _FileLine('IVA', '276'),
          _DemoTile(demo: const _Demo('Formulário', 'form'), onOpen: (route) => setState(() => _opened = route)),
          Text('Aberto: $_opened'),
        ],
      ),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.label, this.value, {this.sub});

  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(label), Text(value), if (sub != null) Text(sub!)],
    );
  }
}

class _KpiLong extends StatelessWidget {
  const _KpiLong(this.label, this.value, {this.sub});

  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [Text(label), Text(value), if (sub != null && sub!.isNotEmpty) Text(sub!)],
    );
  }
}

bool _same(int a, int b) => a == b;

class _FileLine extends StatelessWidget {
  const _FileLine(this.label, this.shown, {this.file});

  final String label;
  final String shown;
  final int? file;

  @override
  Widget build(BuildContext context) {
    final differs = file != null && !_same(file!, int.tryParse(shown) ?? file!);
    return Row(
      children: [
        Expanded(child: Text(label)),
        Text(shown),
        if (file != null)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text(differs ? '(ficheiro: $file, difere)' : '(ficheiro: $file)'),
          ),
      ],
    );
  }
}

class _Demo {
  const _Demo(this.name, this.route);

  final String name;
  final String route;
}

class _DemoTile extends StatelessWidget {
  const _DemoTile({this.demo, required this.onOpen});

  final _Demo? demo;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(demo!.name),
      onTap: () {
        onOpen('/${demo!.route}');
      },
    );
  }
}
