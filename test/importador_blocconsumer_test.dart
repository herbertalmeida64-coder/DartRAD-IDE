// m4-importador-1-4-4, fatia B (BlocConsumer), pelas condições do Líder e da Segurança (18/12/2026):
// - o builder converte como o de um BlocBuilder (o mesmo caminho: _stateBuilder e o L4); com buildWhen ou bloc:, host;
// - o listener nunca corre para o estado inicial, só nas mudanças; o «anterior» do listenWhen começa no bloc.state do
//   momento da subscrição;
// - a mesma ordem do Flutter: o listener antes da reconstrução, na mesma subscrição do bloc;
// - o cancelamento ao fechar e o onError são do TForm.listenStream do runtime;
// - um listener com o context (Navigator, ScaffoldMessenger, showDialog), ou que a barreira do texto-fonte recusa (o
//   listener ou o listenWhen), deixa o BlocConsumer inteiro no host.
@Timeout(Duration(minutes: 2))
library;

import 'dart:async';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/runtime/dartrad.dart' as rt;
import 'package:flutter_test/flutter_test.dart';

String _screen(String consumer) => '''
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
      $consumer,
    ]));
  }
}
''';

ImportedScreen _import(String consumer) => importFlutterSource(_screen(consumer)).screens.single;

bool _host(ImportedScreen s) => s.code.contains('=> BlocConsumer<');

/// O corpo do formCreate do código gerado.
String _formCreate(String code) {
  final i = code.indexOf('void formCreate(TComponent sender) {');
  expect(i, greaterThanOrEqualTo(0), reason: code);
  return code.substring(i, code.indexOf('\n  }\n', i));
}

void main() {
  test('converte: o builder em componentes e o listener na subscrição do bloc, antes da reconstrução', () {
    final s = _import(
      'BlocConsumer<CounterCubit, int>(\n'
      "        listener: (context, n) { debugPrint('mudou para \$n'); },\n"
      "        builder: (context, n) => Text('Vai em \$n'),\n"
      '      )',
    );
    expect(_host(s), isFalse, reason: s.code);
    final fc = _formCreate(s.code);
    // (o «anterior» começa no estado da subscrição; o listener só corre dentro da subscrição, nunca no arranque)
    expect(fc, contains('= _counterCubit.state;'), reason: fc);
    final sub = fc.indexOf('listenStream(_counterCubit.stream');
    expect(sub, greaterThanOrEqualTo(0), reason: fc);
    final ouvinte = fc.indexOf("debugPrint('mudou para", sub);
    final reconstroi = fc.indexOf('_updateTexts();', sub);
    expect(ouvinte, greaterThan(sub), reason: fc);
    expect(reconstroi, greaterThan(ouvinte), reason: 'o listener antes da reconstrução, como no Flutter\n$fc');
    expect(RegExp("debugPrint\\('mudou para").allMatches(s.code), hasLength(1), reason: s.code);
    // (uma só subscrição ao bloc: a do BlocConsumer faz as duas coisas)
    expect(RegExp(r'listenStream\(_counterCubit\.stream').allMatches(s.code), hasLength(1), reason: s.code);
  });

  test('o listenWhen recebe o anterior e o atual, e o anterior avança a cada mudança', () {
    final s = _import(
      'BlocConsumer<CounterCubit, int>(\n'
      '        listenWhen: (anterior, atual) => atual > anterior,\n'
      "        listener: (context, n) { debugPrint('subiu'); },\n"
      "        builder: (context, n) => Text('\$n'),\n"
      '      )',
    );
    expect(_host(s), isFalse, reason: s.code);
    final fc = _formCreate(s.code);
    // (os parâmetros do listenWhen vão renomeados, para a troca global do parâmetro do builder não lhes tocar)
    expect(fc, matches(RegExp(r'atual\w* > anterior\w*')), reason: fc);
    // (o anterior passa a ser o atual depois de cada mudança, deixe ou não o listenWhen correr o listener)
    expect(fc, matches(RegExp(r'anterior\w* = \w+;')), reason: fc);
  });

  test('ficam no host: listener com o context, buildWhen, bloc:, listener que a barreira recusa', () {
    for (final c in [
      // (Navigator, ScaffoldMessenger e showDialog com o context: sem equivalentes, ordem do Líder)
      'BlocConsumer<CounterCubit, int>(listener: (context, n) { Navigator.of(context).pop(); }, '
          "builder: (context, n) => Text('\$n'))",
      'BlocConsumer<CounterCubit, int>(listener: (context, n) { '
          "ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('x'))); }, "
          "builder: (context, n) => Text('\$n'))",
      'BlocConsumer<CounterCubit, int>(listener: (context, n) { '
          "showDialog(context: context, builder: (_) => const Text('x')); }, builder: (context, n) => Text('\$n'))",
      // (o buildWhen, como no BlocBuilder)
      "BlocConsumer<CounterCubit, int>(buildWhen: (a, b) => a != b, listener: (context, n) { debugPrint('x'); }, "
          "builder: (context, n) => Text('\$n'))",
      // (um listener com uma atribuição: a barreira recusa)
      'BlocConsumer<CounterCubit, int>(listener: (context, n) { total = n; }, '
          "builder: (context, n) => Text('\$n'))",
    ]) {
      final s = _import(c);
      expect(_host(s), isTrue, reason: '$c\n${s.code}');
      expect(s.code, isNot(contains('listenStream(_counterCubit.stream')), reason: '$c\n${s.code}');
    }
  });

  // (os 2 testes de execução da história: a subscrição que o formCreate gera, com a mesma forma, sobre o
  // TForm.listenStream do runtime)
  group('execução: a subscrição gerada no TForm.listenStream', () {
    /// A forma do código do formCreate: o listener, o anterior a avançar e depois o _updateTexts.
    StreamSubscription<int> subscreve(rt.TForm f, Stream<int> s, List<String> registo, {required int inicial}) {
      var anterior0 = inicial; // o «anterior» do listenWhen começa aqui
      return f.listenStream<int>(s, (atual) {
        void ouvinte0(Object? ctxDoOuvinte, int estadoDoOuvinte) => registo.add('ouvinte $estadoDoOuvinte');
        bool quando0(int anteriorDoOuvinte, int atualDoOuvinte) => atualDoOuvinte != anteriorDoOuvinte;
        if (quando0(anterior0, atual)) ouvinte0(null, atual);
        anterior0 = atual;
        registo.add('refaz $atual'); // o _updateTexts
      });
    }

    test('duas mudanças seguidas: o listener e depois a reconstrução, cada vez; nada para o estado inicial', () async {
      final f = rt.TForm();
      final c = StreamController<int>.broadcast();
      final registo = <String>[];
      subscreve(f, c.stream, registo, inicial: 0);
      expect(registo, isEmpty, reason: 'o listener não corre para o estado inicial');
      c
        ..add(1)
        ..add(2);
      await Future<void>.delayed(Duration.zero);
      expect(registo, ['ouvinte 1', 'refaz 1', 'ouvinte 2', 'refaz 2']);
      // (o listenWhen com o anterior a avançar: o mesmo valor outra vez não chama o listener, mas refaz)
      c.add(2);
      await Future<void>.delayed(Duration.zero);
      expect(registo.sublist(4), ['refaz 2']);
      f.dispose();
      await c.close();
    });

    test('depois de fechar o formulário, nenhuma chamada', () async {
      final f = rt.TForm();
      final c = StreamController<int>.broadcast();
      final registo = <String>[];
      subscreve(f, c.stream, registo, inicial: 0);
      c.add(1);
      await Future<void>.delayed(Duration.zero);
      expect(registo, ['ouvinte 1', 'refaz 1']);
      f.dispose();
      c.add(2);
      await Future<void>.delayed(Duration.zero);
      expect(registo, ['ouvinte 1', 'refaz 1'], reason: 'a subscrição cancelou-se ao fechar');
      expect(c.hasListener, isFalse);
      await c.close();
    });
  });
}

