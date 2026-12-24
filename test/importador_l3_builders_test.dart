// L3 das bibliotecas de estado (reports/desenho-bibliotecas-estado.md): os builders simples, cujo
// corpo é uma árvore de widgets sem escolher pelo estado, desenham-se em componentes. O formulário
// ouve a fonte (o Bloc pelo listenStream, o ChangeNotifier pelo addListener) e o que lê o estado vai
// para o _updateTexts. Os que usam o child pré-construído ficam no host, como antes. Os que escolhem
// pelo estado (?:, if, returns antecipados) são o L4: importador_l4_builders_test.dart.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String body) => '''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
  void increment() => emit(state + 1);
}

class Cart extends ChangeNotifier {
  int get count => 0;
  String get title => 'Carrinho';
}

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [
      $body,
    ]));
  }
}
''';

ImportedScreen _import(String body) => importFlutterSource(_screen(body)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

void main() {
  group('BlocBuilder', () {
    test('simples: a árvore em componentes, o Bloc ouvido pelo listenStream e o estado no _updateTexts', () {
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, contagem) => Column(children: [\n'
        "        const Text('Contador'),\n"
        "        Text('Vai em \$contagem'),\n"
        '      ]))',
      );
      expect(s.code, isNot(contains('=> BlocBuilder<')), reason: 'já não fica num host');
      expect(_all(s, 'TLabel').map((c) => c.props['Caption']), contains('Contador'));
      expect(s.code, contains('_counterCubit = context.read<CounterCubit>();'));
      expect(s.code, contains('listenStream(_counterCubit.stream, (_) => _updateTexts());'));
      expect(s.code, contains(r"'Vai em ${_counterCubit.state}'"));
      expect(s.code, isNot(contains('_counterCubit.addListener')));
    });

    test('o itemBuilder, o bloc: dado à mão e o parâmetro com nome usado fora ficam no host', () {
      for (final body in [
        // (a palavra do parâmetro numa string: a troca é no código todo e estragava o texto)
        "BlocBuilder<CounterCubit, int>(builder: (context, value) => Text('Invalid value: \$value'))",
        // (uma função na árvore desenha pelo estado: um itemBuilder não é simples)
        "BlocBuilder<CounterCubit, int>(builder: (context, n) => ListView.builder(itemCount: n, itemBuilder: (_, i) => Text('\$i')))",
        "BlocBuilder<CounterCubit, int>(bloc: CounterCubit(), builder: (context, n) => Text('\$n'))",
      ]) {
        final s = _import(body);
        expect(s.code, contains('=> BlocBuilder<'), reason: body);
      }
    });
  });

  group('StoreConnector (redux)', () {
    test('simples: o store lido do contexto, o vm num campo refeito pelo converter a cada mudança', () {
      final s = _import(
        'StoreConnector<AppState, String>(converter: (store) => store.state.title, '
        "builder: (context, titulo) => Text('Título: \$titulo'))",
      );
      expect(s.code, isNot(contains('=> StoreConnector<')));
      expect(s.code, contains('_store = StoreProvider.of<AppState>(context, listen: false);'));
      expect(s.code, contains('_vm = _vmOf();'));
      expect(s.code, contains('listenStream(_store.onChange, (_) {'));
      expect(s.code, contains(r"'Título: ${_vm}'"));
    });

    test('o converter escreve-se uma só vez (um método), usado no OnCreate e a cada mudança', () {
      // (Info 2 da Segurança do L3: não repetir o código, nem os efeitos, do converter)
      final s = _import(
        'StoreConnector<AppState, String>(converter: (store) => store.state.title, '
        "builder: (context, titulo) => Text('Título: \$titulo'))",
      );
      expect('_store.state.title'.allMatches(s.code), hasLength(1));
      expect(s.code, contains('String _vmOf() => _store.state.title;'));
      expect('_vm = _vmOf();'.allMatches(s.code), hasLength(2));
    });

    test('o que tem mais argumentos (distinct) fica no host', () {
      for (final body in [
        'StoreConnector<AppState, String>(distinct: true, converter: (store) => store.state.title, '
            'builder: (context, t) => Text(t))',
      ]) {
        expect(_import(body).code, contains('=> StoreConnector<'), reason: body);
      }
    });
  });

  group('Consumer e Selector (provider)', () {
    test('Consumer simples: o ChangeNotifier ouvido pelo addListener e o valor no _updateTexts', () {
      final s = _import("Consumer<Cart>(builder: (context, cart, child) => Text('\${cart.count} itens'))");
      expect(s.code, isNot(contains('=> Consumer<')));
      expect(s.code, contains('_cart = context.read<Cart>();'));
      expect(s.code, contains('_cart.addListener(_updateTexts);'));
      expect(s.code, contains(r"'${_cart.count} itens'"));
    });

    test('Consumer que usa o child pré-construído fica no host', () {
      final s = _import(
        "Consumer<Cart>(child: const Text('fixo'), builder: (context, cart, child) => Column(children: [child!, Text('\${cart.count}')]))",
      );
      expect(s.code, contains('=> Consumer<'));
    });

    test('Selector simples: o valor escolhido lê-se do campo pelo selector', () {
      final s = _import("Selector<Cart, String>(selector: (_, cart) => cart.title, builder: (context, titulo, child) => Text(titulo))");
      expect(s.code, isNot(contains('=> Selector<')));
      expect(s.code, contains('_cart.addListener(_updateTexts);'));
      expect(s.code, contains('(_cart.title)'));
    });
  });
}
