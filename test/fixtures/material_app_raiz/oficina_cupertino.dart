import 'package:flutter/cupertino.dart';

class ConferenciaScreen extends StatelessWidget {
  const ConferenciaScreen({super.key});

  @override
  Widget build(BuildContext context) => const CupertinoApp(
        theme: CupertinoThemeData(brightness: Brightness.light),
        home: CupertinoPageScaffold(
          navigationBar: CupertinoNavigationBar(middle: Text('Conferência')),
          child: SafeArea(child: LinhaDeStock()),
        ),
      );
}

class LinhaDeStock extends StatefulWidget {
  const LinhaDeStock({super.key});
  @override
  State<LinhaDeStock> createState() => _LinhaDeStockState();
}

class _LinhaDeStockState extends State<LinhaDeStock> {
  bool? contado = false;
  @override
  Widget build(BuildContext context) => CupertinoCheckbox(
        value: contado,
        onChanged: (valor) => setState(() => contado = valor),
      );
}
