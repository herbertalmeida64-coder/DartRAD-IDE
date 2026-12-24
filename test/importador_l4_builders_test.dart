// m4-importador-1-2-4 (L4): os builders das bibliotecas de estado que escolhem pelo estado. Um `?:`, um
// `if` numa lista ou returns antecipados sobre os campos do estado (`if (state.loading) return A;
// return B;`) passam a um painel de estados, como os do FutureBuilder; as variáveis do builder, antes
// do 1.º `if`, passam a campos do formulário, refeitos no _updateTexts. Um `is` (no Flutter promove o
// estado e num campo não), um switch, um `for`, outra função que desenha ou uma variável depois de um
// return antecipado ficam no host, como antes.
import 'package:dartrad_studio/core/flutter_import.dart';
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

List<String?> _captions(ImportedScreen s) =>
    s.form.descendants.where((c) => c.type == 'TLabel').map((c) => c.props['Caption'] as String?).toList();

void main() {
  group('BlocBuilder que escolhe pelo estado', () {
    test('um ?: sobre o estado: um painel de estados, com a condição sobre o campo do Bloc', () {
      final s = _import("BlocBuilder<CounterCubit, int>(builder: (context, n) => n > 0 ? const Text('a') : const Text('b'))");
      expect(s.code, isNot(contains('=> BlocBuilder<')), reason: s.code);
      expect(_captions(s), containsAll(['a', 'b']));
      expect(s.code, contains('_counterCubit.state > 0'));
      expect(s.code, contains('listenStream(_counterCubit.stream, (_) => _updateTexts());'));
    });

    test('returns antecipados com uma variável antes: a variável passa a campo e os ramos a um painel', () {
      final s = _import(
        'BlocBuilder<CounterCubit, int>(builder: (context, n) {\n'
        "        final texto = 'Vai em \$n';\n"
        "        if (n == 0) return const Text('Vazio');\n"
        '        return Text(texto);\n'
        '      })',
      );
      expect(s.code, isNot(contains('=> BlocBuilder<')), reason: s.code);
      expect(_captions(s), contains('Vazio'));
      expect(s.code, contains(r"texto = 'Vai em ${_counterCubit.state}';"));
      expect(s.code, contains(' texto; // era uma variável do builder do BlocBuilder'));
      expect(s.code, contains('_counterCubit.state == 0'));
    });

    test('um if numa lista de filhos converte', () {
      final s = _import(
        "BlocBuilder<CounterCubit, int>(builder: (context, n) => Column(children: [const Text('Topo'), if (n > 0) Text('Há \$n')]))",
      );
      expect(s.code, isNot(contains('=> BlocBuilder<')), reason: s.code);
      expect(s.code, contains('_counterCubit.state > 0'));
    });

    test('um is, um switch, um for ou um itemBuilder ficam no host', () {
      for (final body in [
        // (no Flutter o is promove o estado; o campo do Bloc não promove)
        "BlocBuilder<CounterCubit, int>(builder: (context, n) => n is int ? Text('\$n') : const Text('b'))",
        "BlocBuilder<CounterCubit, int>(builder: (context, n) => switch (n) { 0 => const Text('zero'), _ => Text('\$n') })",
        "BlocBuilder<CounterCubit, int>(builder: (context, n) => Column(children: [for (var i = 0; i < n; i++) Text('\$i')]))",
        "BlocBuilder<CounterCubit, int>(builder: (context, n) => ListView.builder(itemCount: n, itemBuilder: (_, i) => Text('\$i')))",
        // (a variável depois de um return antecipado já não fica aqui: converte com a atribuição sob a guarda
        // negada, m4-importador-1-3-4 fatia A; ver importador_l4_variavel_depois_guarda_test)
      ]) {
        expect(_import(body).code, contains('=> BlocBuilder<'), reason: body);
      }
    });
  });

  // Peça 2: numa moldura (um widget com estado próprio) o builder converte como no formulário; a
  // moldura ouve pelo listenStream e pelo listenTo dela, que o release() larga quando sai.
  group('numa moldura', () {
    String frame(String builder) => '''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
}

class Cart extends ChangeNotifier {
  int get count => 0;
}

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Início')), body: const _Contador());
}

class _Contador extends StatefulWidget {
  const _Contador();

  @override
  State<_Contador> createState() => _ContadorState();
}

class _ContadorState extends State<_Contador> {
  bool _aberto = true;

  @override
  Widget build(BuildContext context) {
    if (!_aberto) return const Text('Fechado');
    return Column(children: [
      TextButton(onPressed: () => setState(() => _aberto = false), child: const Text('Fechar')),
      $builder,
    ]);
  }
}
''';

    test('um BlocBuilder com ?: numa moldura: a moldura ouve o Bloc pelo listenStream', () {
      final s = importFlutterSource(
        frame("BlocBuilder<CounterCubit, int>(builder: (context, n) => n > 0 ? Text('Vai em \$n') : const Text('Zero'))"),
      ).screens.firstWhere((x) => x.className == 'Painel');
      expect(s.code, contains('extends TFrame'), reason: s.code);
      expect(s.code, isNot(contains('=> BlocBuilder<')), reason: s.code);
      expect(s.code, contains('listenStream(_counterCubit.stream, (_) => _updateTexts());'));
      expect(s.code, contains('_counterCubit.state > 0'));
    });

    test('um Consumer numa moldura: a moldura ouve o ChangeNotifier pelo listenTo (o release larga-o)', () {
      final s = importFlutterSource(
        frame("Consumer<Cart>(builder: (context, cart, child) => Text('\${cart.count} itens'))"),
      ).screens.firstWhere((x) => x.className == 'Painel');
      expect(s.code, contains('extends TFrame'), reason: s.code);
      expect(s.code, isNot(contains('=> Consumer<')), reason: s.code);
      expect(s.code, contains('listenTo(_cart, _updateTexts);'));
      expect(s.code, isNot(contains('_cart.addListener')));
    });
  });

  group('StoreConnector e Consumer que escolhem pelo estado', () {
    test('StoreConnector com um ?: sobre o vm converte', () {
      final s = _import(
        'StoreConnector<AppState, String>(converter: (store) => store.state.title, '
        'builder: (context, t) => t.isEmpty ? const SizedBox() : Text(t))',
      );
      expect(s.code, isNot(contains('=> StoreConnector<')), reason: s.code);
      expect(s.code, contains('_vm.isEmpty'));
      expect(s.code, contains('listenStream(_store.onChange, (_) {'));
    });

    test('Consumer com returns antecipados converte', () {
      final s = _import(
        'Consumer<Cart>(builder: (context, cart, child) {\n'
        "        if (cart.count == 0) return const Text('Vazio');\n"
        "        return Text('\${cart.count} itens');\n"
        '      })',
      );
      expect(s.code, isNot(contains('=> Consumer<')), reason: s.code);
      expect(_captions(s), contains('Vazio'));
      expect(s.code, contains('_cart.count == 0'));
      expect(s.code, contains(r"'${_cart.count} itens'"));
    });
  });
}
