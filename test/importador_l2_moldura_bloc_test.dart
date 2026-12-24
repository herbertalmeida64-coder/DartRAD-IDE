// Portão 7c3ecabc (io_flip, FormMainMenu): com o BlocProvider<T> à raiz no buildAround (L2), uma
// moldura (o widget com estado próprio, convertido à parte) que faz `context.watch<T>()` ouvia o
// Bloc com addListener, que um Bloc não tem. O conversor da moldura passa a saber os Blocs que a
// raiz fornece (o _blocTypes) e ouve-o com o listenStream.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _src = r'''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CounterBloc extends Bloc<int, int> {
  CounterBloc() : super(0);
}

class Ecra extends StatelessWidget {
  const Ecra({super.key});
  @override
  Widget build(BuildContext context) {
    return BlocProvider<CounterBloc>(
      create: (_) => CounterBloc(),
      child: Scaffold(body: Column(children: [const Text('Topo'), const Painel()])),
    );
  }
}

class Painel extends StatefulWidget {
  const Painel({super.key});
  @override
  State<Painel> createState() => _PainelState();
}

class _PainelState extends State<Painel> {
  bool aberto = false;
  @override
  Widget build(BuildContext context) {
    final n = context.watch<CounterBloc>().state;
    return Column(children: [
      Text('Valor $n'),
      TextButton(onPressed: () => setState(() => aberto = !aberto), child: const Text('Abrir')),
    ]);
  }
}
''';

void main() {
  test('a moldura dentro do BlocProvider da raiz ouve o Bloc com o listenStream, não com addListener', () {
    final s = importFlutterSource(_src, sourceImport: '../ecra.dart').screens.firstWhere((x) => x.className == 'Ecra');
    expect(s.code, contains('Widget buildAround('), reason: 'o BlocProvider foi para o buildAround (L2)');
    expect(s.code, contains('TFramePainel'), reason: 'o Painel é uma moldura');
    expect(s.code, isNot(contains('.addListener(')), reason: 'um Bloc não é um Listenable');
    expect(s.code, contains('listenStream('));
  });
}
