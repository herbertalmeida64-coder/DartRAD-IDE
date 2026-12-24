// L2 das bibliotecas de estado (reports/desenho-bibliotecas-estado.md, com as condições do Líder de
// 10/12): os embrulhos que só fornecem ou só ouvem (BlocProvider, MultiBlocProvider,
// RepositoryProvider, MultiRepositoryProvider, BlocListener, MultiBlocListener, MultiProvider e
// StoreProvider) deixam de pôr o ecrã inteiro num host. O filho desenha-se em componentes; o código
// original do embrulho fica na unidade, no `buildAround` do formulário, e o TFormView põe-no por
// fora da página. Assim os providers continuam na árvore em execução (condição 1): o OnCreate, os
// eventos (`context.read<XBloc>()`) e os TWidgetHost encontram-nos. O designer desenha só o filho.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String build, {String fields = ''}) => '''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
  void increment() => emit(state + 1);
}

class Contador extends StatelessWidget {
  const Contador({super.key});
$fields
  @override
  Widget build(BuildContext context) {
    $build
  }
}
''';

ImportedScreen _import(String build, {String fields = ''}) =>
    importFlutterSource(_screen(build, fields: fields)).screens.single;

List<CompModel> _all(ImportedScreen s, String type) => s.form.descendants.where((c) => c.type == type).toList();

const _body = '''Scaffold(body: Column(children: [
      const Text('Contador'),
      FilledButton(onPressed: () => context.read<CounterCubit>().increment(), child: const Text('Mais')),
    ]))''';

/// Um InheritedWidget no lugar do provider (o Studio não depende do flutter_bloc).
class _Caixa extends InheritedWidget {
  const _Caixa({required this.valor, required super.child});
  final String valor;
  static String? of(BuildContext c) => c.getInheritedWidgetOfExactType<_Caixa>()?.valor;
  @override
  bool updateShouldNotify(_Caixa old) => old.valor != valor;
}

/// Um formulário gerado com um embrulho: o buildAround põe a _Caixa por fora da página.
class _FormComCaixa extends TForm {
  String? lidoNoCreate;
  String? lidoNoClique;
  late final TButton botao;
  late final TWidgetHost host;

  _FormComCaixa() {
    titleBar = false;
    botao = TButton()..caption = 'Ler';
    host = TWidgetHost()..builder = (context) => Text('host: ${_Caixa.of(context)}');
    add(TFlowPanel()
      ..setBounds(0, 0, 400, 300)
      ..add(botao)
      ..add(host));
    onCreate = (_) => lidoNoCreate = _Caixa.of(context);
    botao.onClick = (_) => lidoNoClique = _Caixa.of(context);
  }

  @override
  Widget buildAround(BuildContext context, Widget page) => _Caixa(valor: 'da app', child: page);
}

void main() {
  group('importador', () {
    test('BlocProvider à volta do ecrã: o filho em componentes e o provider no buildAround', () {
      final s = _import('return BlocProvider(create: (_) => CounterCubit(), child: $_body);');
      expect(s.code, isNot(contains('=> BlocProvider(')), reason: 'o ecrã já não fica inteiro num host');
      expect(_all(s, 'TButton').single.props['Caption'], 'Mais');
      expect(s.code, contains('Widget buildAround(BuildContext context, Widget page)'));
      expect(s.code, contains('BlocProvider(create: (_) => CounterCubit(), child: page)'));
      expect(s.code, contains('context.read<CounterCubit>().increment()'), reason: 'o evento lê do provider');
      expect(s.todos.where((t) => t.contains('BlocProvider') && t.contains('buildAround')), isNotEmpty);
    });

    test('a unidade cala o unused_shown_name: os nomes de um `show` do original podem ir para o .g.dart', () {
      // (portão 6b33da4d, news FormUserProfile2: AppBackButton e AppColors passaram aos componentes e o
      // `import … show` copiado do original dava 2 avisos; como o unused_import, que já se cala)
      final s = _import('return BlocProvider(create: (_) => CounterCubit(), child: $_body);');
      final ignore = RegExp(r'// ignore_for_file: (.*)').firstMatch(s.code)?[1] ?? '';
      expect(ignore.split(', '), containsAll(['unused_import', 'unused_shown_name']));
    });

    test('embrulhos dentro de embrulhos ficam pela mesma ordem (o de fora por fora)', () {
      final s = _import(
        'return MultiBlocProvider(providers: [BlocProvider(create: (_) => CounterCubit())], '
        "child: BlocListener<CounterCubit, int>(listener: (context, n) => debugPrint('\$n'), child: $_body));",
      );
      expect(_all(s, 'TButton'), hasLength(1));
      final around = RegExp(r'Widget buildAround\(BuildContext context, Widget page\) \{\s*return ([\s\S]*?);\s*\}')
          .firstMatch(s.code)?[1];
      expect(around, isNotNull);
      expect(around!.indexOf('MultiBlocProvider('), lessThan(around.indexOf('BlocListener<CounterCubit, int>(')));
      expect(around, contains('child: page)'));
    });

    test('um embrulho que lê uma variável do build fica no host (ela ainda não existe por fora da página)', () {
      final s = _import(
        'final cubit = CounterCubit();\n    return BlocProvider.value(value: cubit, child: $_body);',
      );
      expect(s.code, isNot(contains('Widget buildAround(')));
    });

    test('um embrulho que lê um campo late atribuído no initState fica no host (o buildAround corre antes)', () {
      // (Info 2 da Segurança: o buildAround corre antes do OnCreate; o campo ainda não tem valor)
      String src(String field, String init) => '''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
}

class Contador extends StatefulWidget {
  const Contador({super.key});
  @override
  State<Contador> createState() => _ContadorState();
}

class _ContadorState extends State<Contador> {
  $field

  @override
  void initState() {
    super.initState();
    $init
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(value: _cubit, child: $_body);
  }
}
''';
      final late = importFlutterSource(src('late final CounterCubit _cubit;', '_cubit = CounterCubit();')).screens.single;
      expect(late.code, isNot(contains('Widget buildAround(')));
      final nullable = importFlutterSource(src('CounterCubit? _cubit;', '_cubit = CounterCubit();')).screens.single;
      expect(nullable.code, isNot(contains('Widget buildAround(')));
      // (um campo com valor inicial já existe quando o formulário se cria: pode subir)
      final ready = importFlutterSource(src('final CounterCubit _cubit = CounterCubit();', '')).screens.single;
      expect(ready.code, contains('Widget buildAround('));
    });

    test('só à raiz do build: um embrulho numa coluna fica no host (subir mudava-lhe o alcance)', () {
      final s = _import(
        "return Scaffold(body: Column(children: [const Text('Topo'), "
        "BlocProvider(create: (_) => CounterCubit(), child: const Text('Dentro'))]));",
      );
      expect(s.code, isNot(contains('Widget buildAround(')));
      expect(s.code, contains('BlocProvider(create: (_) => CounterCubit()'), reason: 'fica no host, como antes');
    });

    test('a Page que embrulha um XView do mesmo ficheiro fica no host (o portão de 06bb6cb: io_flip e news)', () {
      // (o XView tem o seu próprio formulário; convertido no lugar perdia os campos da lista de
      // inicialização e o WidgetsBindingObserver: erros no gerado)
      final src = _screen('return BlocProvider(create: (_) => CounterCubit(), child: const ContadorView());')
          .replaceFirst('class Contador extends', '''
class ContadorView extends StatelessWidget {
  const ContadorView({super.key});
  @override
  Widget build(BuildContext context) => const Text('Vista');
}

class Contador extends''');
      final s = importFlutterSource(src).screens.firstWhere((x) => x.className == 'Contador');
      expect(s.code, isNot(contains('Widget buildAround(')));
      expect(s.code, contains('BlocProvider(create: (_) => CounterCubit()'));
    });

    test('o BlocProvider<T> diz que T é um Bloc: o watch dele passa ao listenStream mesmo sem tipos', () {
      final s = _import(
        'return BlocProvider<CounterCubit>(create: (_) => CounterCubit(), child: Scaffold(body: '
        "Text('\${context.watch<CounterCubit>().state}')));",
      );
      expect(s.code, contains('Widget buildAround('));
      expect(s.code, contains('listenStream(_counterCubit.stream'));
      expect(s.code, isNot(contains('_counterCubit.addListener')));
      // (o tipo do create também serve, sem o <T>)
      final s2 = _import(
        'return BlocProvider(create: (_) => CounterCubit(), child: Scaffold(body: '
        "Text('\${context.watch<CounterCubit>().state}')));",
      );
      expect(s2.code, contains('listenStream(_counterCubit.stream'));
    });

    test('um título da AppBar que é um widget (AppLogo.dark()) não vai para o caption (o HomeView do news)', () {
      final s = _import(
        'return BlocListener<CounterCubit, int>(listener: (context, n) {}, child: Scaffold(appBar: AppBar(title: '
        "AppLogo.dark()), body: const Text('Corpo')));",
        fields: 'static const x = 0;',
      );
      expect(s.code, isNot(contains('caption = AppLogo')));
      expect(s.todos.where((t) => t.contains('AppLogo')), isNotEmpty);
    });

    test('o .value com o que vem da app também passa (lê do contexto por cima do formulário)', () {
      final s = _import('return BlocProvider.value(value: context.read<CounterCubit>(), child: $_body);');
      expect(s.code, contains('BlocProvider.value(value: context.read<CounterCubit>(), child: page)'));
    });
  });

  group('runtime: o buildAround fica por fora da página (condição 1)', () {
    testWidgets('o OnCreate, um evento e um TWidgetHost leem o que o embrulho dá', (tester) async {
      final f = _FormComCaixa();
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      await tester.pumpAndSettle();
      expect(f.lidoNoCreate, 'da app');
      expect(find.text('host: da app'), findsOneWidget);
      await tester.tap(find.text('Ler'));
      await tester.pumpAndSettle();
      expect(f.lidoNoClique, 'da app');
    });

    testWidgets('sem embrulho, o TFormView é o de sempre (o buildAround devolve a página)', (tester) async {
      final f = TForm()..titleBar = false;
      f.add(TLabel()..caption = 'Olá');
      await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
      expect(find.text('Olá'), findsOneWidget);
    });
  });
}
