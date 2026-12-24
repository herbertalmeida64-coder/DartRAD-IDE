// Testes de COMPORTAMENTO dos formulários importados de lib/screens/construtores.dart. Correm no
// portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote `padroes` e
// a pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte do DartRAD.
//
// Foram escritos ANTES de o importador converter cada construtor: com o construtor inteiro num
// TWidgetHost passam (é o widget original a trabalhar) e, convertido, têm de continuar a passar.
// As perguntas de cada um:
//   - refaz quando o que ele ouve muda (o Listenable avisa, o espaço muda, o Future resolve);
//   - não refaz quando nada muda;
//   - fechado o formulário, larga o que ouvia.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_booking.dart';
import 'package:padroes/forms/form_local_listenable.dart';
import 'package:padroes/forms/form_selected.dart';
import 'package:padroes/forms/form_share.dart';
import 'package:padroes/forms/form_summary.dart';
import 'package:padroes/forms/form_trips.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/construtores.dart';

Widget _app(TForm form) => MaterialApp(home: Material(child: form.widget()));

/// O aviso do modelo e o desenho que vem a seguir.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
}

int _n(String text) => find.text(text).evaluate().length;

void main() {
  group('ListenableBuilder 1: estados de um comando, com o child a ouvir o modelo', () {
    late TripsModel vm;

    Future<void> open(WidgetTester tester) async {
      vm = TripsModel();
      await tester.pumpWidget(_app(TFormTrips()..viewModel = vm));
      await _settle(tester);
    }

    testWidgets('enquanto o comando não acabou mostra o estado dele', (tester) async {
      await open(tester);
      expect(_n('À espera das viagens'), 1);
      expect(_n('A carregar'), 0);
      expect(_n('Tentar de novo'), 0);
      expect(_n('0 viagens'), 0, reason: 'a lista só aparece com o comando acabado');

      vm.load.start();
      await _settle(tester);
      expect(_n('A carregar'), 1, reason: 'o comando avisou e o ecrã não se refez');

      vm.load.finish(ok: false);
      await _settle(tester);
      expect(_n('A carregar'), 0);
      expect(_n('Tentar de novo'), 1);

      // o botão do erro chama o comando outra vez
      await tester.tap(find.text('Tentar de novo'));
      await _settle(tester);
      expect(_n('A carregar'), 1);
      expect(_n('Tentar de novo'), 0);
    });

    testWidgets('acabado o comando, mostra o child, que ouve o modelo', (tester) async {
      await open(tester);
      vm.load.start();
      vm.load.finish();
      await _settle(tester);
      expect(_n('À espera das viagens'), 0);
      expect(_n('0 viagens'), 1);

      await tester.tap(find.text('Juntar Lisboa'));
      await _settle(tester);
      expect(_n('1 viagens'), 1);

      vm.add('Faro');
      await _settle(tester);
      expect(_n('2 viagens'), 1, reason: 'o modelo avisou e o ecrã não se refez');

      // e volta atrás quando o comando recomeça
      vm.load.start();
      await _settle(tester);
      expect(_n('2 viagens'), 0);
      expect(_n('A carregar'), 1);
    });

    testWidgets('nada mudou: não vai buscar as viagens outra vez', (tester) async {
      await open(tester);
      vm.load.finish();
      await _settle(tester);
      expect(_n('0 viagens'), 1);
      final before = vm.reads;
      expect(before, greaterThan(0));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(vm.reads, before, reason: 'refez-se sem ninguém ter avisado');
    });

    testWidgets('fechado o formulário, larga o comando e o modelo', (tester) async {
      await open(tester);
      vm.load.finish();
      await _settle(tester);
      expect(vm.load.listened, isTrue);
      expect(vm.listened, isTrue);
      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      expect(vm.load.listened, isFalse, reason: 'ficou a ouvir o comando depois de fechado');
      expect(vm.listened, isFalse, reason: 'ficou a ouvir o modelo depois de fechado');
    });
  });

  group('ListenableBuilder 2: um botão que o modelo ativa', () {
    testWidgets('sem viagem escolhida o botão não faz nada; com ela, partilha', (tester) async {
      final vm = TripsModel();
      await tester.pumpWidget(_app(TFormShare()..viewModel = vm));
      await _settle(tester);
      expect(_n('Escolhe uma viagem'), 1);
      await tester.tap(find.text('Escolhe uma viagem'), warnIfMissed: false);
      await _settle(tester);
      expect(_n('Partilhas: 0'), 1, reason: 'o botão devia estar inativo');

      await tester.tap(find.text('Escolher Porto'));
      await _settle(tester);
      expect(_n('Escolhe uma viagem'), 0);
      expect(_n('Partilhar Porto'), 1, reason: 'o modelo avisou e o botão não mudou');

      await tester.tap(find.text('Partilhar Porto'));
      await _settle(tester);
      expect(_n('Partilhas: 1'), 1);

      // escolhida de fora (não por um evento do formulário)
      vm.select('Braga');
      await _settle(tester);
      expect(_n('Partilhar Braga'), 1);
      vm.select(null);
      await _settle(tester);
      expect(_n('Escolhe uma viagem'), 1);
      await tester.tap(find.text('Escolhe uma viagem'), warnIfMissed: false);
      await _settle(tester);
      expect(_n('Partilhas: 1'), 1, reason: 'voltou a ficar inativo');
    });
  });

  group('ListenableBuilder 3: dois comandos com Listenable.merge e returns antecipados', () {
    testWidgets('qualquer um dos dois refaz o ecrã', (tester) async {
      final vm = TripsModel();
      await tester.pumpWidget(_app(TFormBooking()..viewModel = vm));
      await _settle(tester);
      expect(_n('Reserva pronta'), 1);

      vm.load.start();
      await _settle(tester);
      expect(_n('Um momento'), 1, reason: 'o segundo comando da lista avisou');
      expect(_n('Reserva pronta'), 0);
      vm.load.finish();
      await _settle(tester);
      expect(_n('Reserva pronta'), 1);

      vm.save.start();
      await _settle(tester);
      expect(_n('Um momento'), 1, reason: 'o primeiro comando da lista avisou');
      vm.save.finish(ok: false);
      await _settle(tester);
      expect(_n('Um momento'), 0);
      expect(_n('Gravar outra vez'), 1);

      await tester.tap(find.text('Gravar outra vez'));
      await _settle(tester);
      expect(_n('Um momento'), 1);
      vm.save.finish();
      await _settle(tester);
      expect(_n('Reserva pronta'), 1);
    });

    testWidgets('fechado o formulário, larga os dois comandos', (tester) async {
      final vm = TripsModel();
      await tester.pumpWidget(_app(TFormBooking()..viewModel = vm));
      await _settle(tester);
      expect(vm.load.listened && vm.save.listened, isTrue);
      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      expect(vm.load.listened || vm.save.listened, isFalse);
    });
  });

  group('ListenableBuilder 4: uma variável do builder e um return antecipado', () {
    testWidgets('a variável acompanha o modelo', (tester) async {
      final vm = TripsModel();
      await tester.pumpWidget(_app(TFormSelected()..viewModel = vm));
      await _settle(tester);
      expect(_n('Nenhuma viagem escolhida'), 1);
      expect(_n('Limpar'), 0);

      vm.select('Porto');
      await _settle(tester);
      expect(_n('Nenhuma viagem escolhida'), 0);
      expect(_n('Viagem: Porto'), 1);
      expect(_n('5 letras'), 1);

      vm.select('Lisboa');
      await _settle(tester);
      expect(_n('Viagem: Lisboa'), 1);
      expect(_n('6 letras'), 1);

      await tester.tap(find.text('Limpar'));
      await _settle(tester);
      expect(_n('Nenhuma viagem escolhida'), 1);
      expect(_n('Viagem: Lisboa'), 0);
    });
  });

  group('ListenableBuilder 6: o listenable é uma variável do build()', () {
    testWidgets('o formulário ouve-a e larga-a ao fechar', (tester) async {
      final vm = TripsModel();
      await tester.pumpWidget(_app(TFormLocalListenable()..viewModel = vm));
      await _settle(tester);
      expect(_n('Parado'), 1);
      expect(vm.load.listened, isTrue);

      vm.load.start();
      await _settle(tester);
      expect(_n('A carregar'), 1, reason: 'o comando avisou e o ecrã não se refez');
      vm.load.finish();
      await _settle(tester);
      expect(_n('Parado'), 1);

      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      expect(vm.load.listened, isFalse, reason: 'ficou a ouvir o comando depois de fechado');
    });
  });

  group('ListenableBuilder 7: um widget do ficheiro dentro do builder (cartão em código)', () {
    testWidgets('o cartão refaz-se quando o modelo avisa, e só então', (tester) async {
      final vm = TripsModel();
      await tester.pumpWidget(_app(TFormSummary()..viewModel = vm));
      await _settle(tester);
      expect(_n('Sem viagens'), 1);

      vm.add('Lisboa');
      await _settle(tester);
      expect(_n('Sem viagens'), 0);
      expect(_n('Total: 1 (Lisboa)'), 1, reason: 'o modelo avisou e o cartão ficou com os dados antigos');

      await tester.tap(find.text('Juntar Faro'));
      await _settle(tester);
      expect(_n('Total: 2 (Faro)'), 1);

      final before = vm.reads;
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(vm.reads, before, reason: 'refez-se sem ninguém ter avisado');
    });
  });
}
