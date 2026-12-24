// Os três defeitos que a 5.ª e a 6.ª consultas ao GPT apontaram e o Líder confirmou no código
// (pacote-agente-externo/PARECER-1012-3-futurebuilder-e-bloc.md):
// 1. o FutureBuilder ignorava o initialData (o formulário mostrava «a carregar» em vez dos dados
//    iniciais, o F21 do Finamp);
// 2. um FutureBuilder<void> dava `void? _fbData` e `_fbData = await …`, que não compila (o F09 do
//    Wonderous e o F16 do Aves);
// 3. o BlocBuilder com buildWhen convertia-se e mostrava sempre o último estado, mesmo os que o
//    buildWhen rejeitava: agora fica no host.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

String _future(String builder, {String fields = '', bool stateful = false}) => stateful
    ? '''
import 'package:flutter/material.dart';

class Lista extends StatefulWidget {
  const Lista({super.key});

  @override
  State<Lista> createState() => _ListaState();
}

class _ListaState extends State<Lista> {
$fields
  Future<List<String>> _load() async => ['a'];
  Future<void> _sync() async {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $builder);
  }
}
'''
    : '''
import 'package:flutter/material.dart';

class Lista extends StatelessWidget {
  const Lista({super.key});

  Future<List<String>> _load() async => ['a'];
  Future<void> _sync() async {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: $builder);
  }
}
''';

ImportedScreen _import(String src) {
  final s = importFlutterSource(src).screens.single;
  expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty);
  return s;
}

void main() {
  group('FutureBuilder com initialData', () {
    test('uma chamada: os dados começam no initialData, uma vez, antes do primeiro load', () {
      final s = _import(
        _future('''FutureBuilder<List<String>>(
        future: _load(),
        initialData: const ['inicial'],
        builder: (context, snap) {
          if (snap.hasData) return Text('\${snap.data!.length}');
          return const Text('A carregar');
        },
      )'''),
      );
      expect(s.hosted, 0);
      final at = s.code.indexOf("_fbData = const ['inicial'];");
      expect(at, greaterThan(0), reason: s.code);
      expect(at, lessThan(s.code.indexOf('_fbLoad(); // carrega os dados')));
      expect("_fbData = const ['inicial'];".allMatches(s.code), hasLength(1));
    });

    test('um campo vigiado: o initialData entra no OnCreate, antes do primeiro _updateTexts', () {
      final s = _import(
        _future(
          '''FutureBuilder<List<String>>(
        future: _future,
        initialData: const [],
        builder: (context, snap) => Text('\${snap.data?.length}'),
      )''',
          fields: '  late Future<List<String>> _future = _load();',
          stateful: true,
        ),
      );
      expect(s.hosted, 0);
      final create = s.code.indexOf('void formCreate(');
      final at = s.code.indexOf('_fbData = const [];');
      expect(at, greaterThan(create), reason: s.code);
      expect(at, lessThan(s.code.indexOf('_updateTexts();', create)));
    });

    test('um initialData com uma variável do build(): fica no host (não existe no OnCreate)', () {
      final s = importFlutterSource(
        _future('''FutureBuilder<List<String>>(
        future: _load(),
        initialData: primeiros,
        builder: (context, snap) => Text('\${snap.data?.length}'),
      )''').replaceFirst('    return Scaffold(', "    final primeiros = ['x'];\n    return Scaffold("),
      ).screens.single;
      expect(s.code, isNot(contains('_fbData = primeiros;')));
      expect(s.code, contains('FutureBuilder<List<String>>('));
    });

    test('um initialData com uma variável do build() dentro de um texto: fica no host (LOW 6)', () {
      final s = importFlutterSource(
        _future('''FutureBuilder<String>(
        future: _nome(),
        initialData: 'Olá \$nome',
        builder: (context, snap) => Text('\${snap.data}'),
      )''')
            .replaceFirst('    return Scaffold(', "    final nome = 'x';\n    return Scaffold(")
            .replaceFirst('  @override', "  Future<String> _nome() async => 'y';\n\n  @override"),
      ).screens.single;
      expect(s.code, isNot(contains(r"_fbData = 'Olá $nome';")));
      expect(s.code, contains('FutureBuilder<String>('));
    });

    test('um campo late do initState: o initialData vem depois do initState (HIGH 1)', () {
      final s = _import(
        _future(
          '''FutureBuilder<List<String>>(
        future: _future,
        initialData: _cache,
        builder: (context, snap) => Text('\${snap.data?.length}'),
      )''',
          fields:
              '  late List<String> _cache;\n  late Future<List<String>> _future = _load();\n\n'
              '  @override\n  void initState() {\n    super.initState();\n    _cache = [];\n  }\n',
          stateful: true,
        ),
      );
      final create = s.code.indexOf('void formCreate(');
      final ready = s.code.indexOf('_cache = [];', create);
      final at = s.code.indexOf('_fbData = _cache;', create);
      expect(ready, greaterThan(create), reason: s.code);
      expect(at, greaterThan(ready), reason: s.code);
    });

    test('dentro de um ramo: o initialData só quando o ramo aparece, antes do load (HIGH 2)', () {
      final s = _import(
        _future(
          '''_aberto ? FutureBuilder<List<String>>(
        future: _load(),
        initialData: const ['x'],
        builder: (context, snap) => Text('\${snap.data?.length}'),
      ) : const Text('fechado')''',
          fields: '  bool _aberto = false;',
          stateful: true,
        ),
      );
      final create = s.code.indexOf('void formCreate(');
      final close = s.code.indexOf('\n  }', create);
      expect(s.code.substring(create, close), isNot(contains("const ['x']")), reason: s.code);
      final started = s.code.indexOf('_fbLoadStarted = true;');
      final at = s.code.indexOf("_fbData = const ['x'];");
      expect(started, greaterThan(0), reason: s.code);
      expect(at, greaterThan(started));
      expect(at, lessThan(s.code.indexOf('Future.microtask(_fbLoad);')));
    });

    test('atrás de um `if (c)` numa lista: fica no host, o initialData não corre com o c falso (N1)', () {
      final s = importFlutterSource(
        _future(
          '''Column(children: [
        if (_user != null) FutureBuilder<List<String>>(
          future: _load(),
          initialData: _user!.split(','),
          builder: (context, snap) => Text('\${snap.data?.length}'),
        ),
      ])''',
          fields: '  String? _user;',
          stateful: true,
        ),
      ).screens.single;
      expect(s.code, isNot(contains("_fbData = _user!.split(',');")));
      expect(s.code, contains('FutureBuilder<List<String>>('));
    });

    test('com o erro do load os dados deixam de valer, como no FutureBuilder (MEDIUM 3)', () {
      final s = _import(
        _future('''FutureBuilder<List<String>>(
        future: _load(),
        initialData: const [],
        builder: (context, snap) => Text('\${snap.data?.length}'),
      )'''),
      );
      expect(s.code, contains('_fbError = e;\n      _fbData = null;'));
    });

    test('sem initialData não aparece atribuição inicial', () {
      final s = _import(
        _future('''FutureBuilder<List<String>>(
        future: _load(),
        builder: (context, snap) => Text('\${snap.data?.length}'),
      )'''),
      );
      expect(s.code, isNot(contains('_fbData = const')));
    });
  });

  group('FutureBuilder<void>', () {
    test('o loader só espera e guarda o erro: sem campo de dados nem `void?`', () {
      final s = _import(
        _future('''FutureBuilder<void>(
        future: _sync(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.done) return const Text('Pronto');
          return const Text('A sincronizar');
        },
      )'''),
      );
      expect(s.hosted, 0);
      expect(s.code, isNot(contains('void?')));
      expect(s.code, isNot(contains('_fbData')));
      expect(s.code, contains('await (_sync());'));
      expect(s.code, contains('(!_fbLoading)'));
    });

    test('um campo vigiado: espera, guarda o erro, sem dados', () {
      final s = _import(
        _future(
          '''FutureBuilder<void>(
        future: _future,
        builder: (context, snap) => snap.hasError ? Text('\${snap.error}') : const Text('ok'),
      )''',
          fields: '  late Future<void> _future = _sync();',
          stateful: true,
        ),
      );
      expect(s.code, isNot(contains('void?')));
      expect(s.code, isNot(contains('_fbData')));
      expect(s.code, contains('await asked;'));
    });

    test('hasData é sempre false e data sempre null', () {
      final s = _import(
        _future('''FutureBuilder<void>(
        future: _sync(),
        builder: (context, snap) => Text(snap.hasData ? 'sim' : 'não'),
      )'''),
      );
      expect(s.code, isNot(contains('_fbData')));
      expect(s.code, contains("caption = false ? 'sim' : 'não';"));
    });

    test('o snapshot usado inteiro fica no host', () {
      final s = importFlutterSource(
        _future('''FutureBuilder<void>(
        future: _sync(),
        builder: (context, snap) => _mostra(snap),
      )''').replaceFirst(
          '  @override',
          '  Widget _mostra(AsyncSnapshot<void> s) => Text(s.hasError ? "erro" : "ok");\n\n  @override',
        ),
      ).screens.single;
      expect(s.code, isNot(contains('void?')));
      expect(s.code, contains('FutureBuilder<void>('));
    });
  });

  test('dois FutureBuilders com o mesmo snapshot: o void no host não apaga as trocas do outro (MEDIUM 5)', () {
    final s = _import(
      _future('''Column(children: [
        FutureBuilder<List<String>>(
          future: _load(),
          builder: (context, s) => Text('\${s.data?.length}'),
        ),
        FutureBuilder<void>(
          future: _sync(),
          builder: (context, s) => _mostra(s),
        ),
      ])''').replaceFirst(
        '  @override',
        '  Widget _mostra(AsyncSnapshot<void> s) => Text(s.hasError ? "erro" : "ok");\n\n  @override',
      ),
    );
    expect(s.code, contains('_fbData?.length'));
    expect(s.code, isNot(contains(r'${s.data?.length}')));
    expect(s.code, contains('FutureBuilder<void>('));
  });

  group('BlocBuilder com buildWhen', () {
    test('fica no host: o formulário não pode mostrar só os estados aceites', () {
      final s = _import('''
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);
}

class Painel extends StatelessWidget {
  const Painel({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Column(children: [
      BlocBuilder<CounterCubit, int>(
        buildWhen: (antes, agora) => agora.isEven,
        builder: (context, n) => Text('Vai em \$n'),
      ),
    ]));
  }
}
''');
      expect(s.code, contains('BlocBuilder<CounterCubit, int>('));
      expect(s.code, isNot(contains('listenStream(_counterCubit.stream')));
    });
  });
}
