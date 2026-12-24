// Testes de COMPORTAMENTO dos formulários importados de lib/screens/construtores_animated.dart.
// Correm no portão (tool/portao.dart), na cópia da fixture, depois de importada: aqui o pacote
// `padroes` e a pasta lib/forms ainda não existem, por isso não entram na análise nem na suíte
// do DartRAD.
//
// Foram escritos ANTES de o importador mexer no AnimatedBuilder: com ele inteiro num TWidgetHost
// passam (é o widget original a trabalhar) e, convertido, têm de continuar a passar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:padroes/forms/form_messages.dart';
import 'package:padroes/forms/form_pulse.dart';
import 'package:padroes/forms/form_send.dart';
import 'package:padroes/forms/form_style.dart';
import 'package:padroes/rad/dartrad.dart';
import 'package:padroes/screens/construtores_animated.dart';

Widget _app(TForm form) => MaterialApp(home: Material(child: form.widget()));

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 20));
}

int _n(String text) => find.text(text).evaluate().length;

void main() {
  group('AnimatedBuilder 1: um ValueNotifier<bool> e um return antecipado', () {
    testWidgets('acompanha o notifier e o botão continua a trabalhar', (tester) async {
      final loading = Watched<bool>(false);
      await tester.pumpWidget(_app(TFormSend()..loading = loading));
      await _settle(tester);
      expect(_n('Enviar'), 1);
      expect(_n('A enviar'), 0);

      loading.value = true;
      await _settle(tester);
      expect(_n('A enviar'), 1, reason: 'o notifier avisou e o ecrã não se refez');
      expect(_n('Enviar'), 0);

      loading.value = false;
      await _settle(tester);
      expect(_n('A enviar'), 0);
      await tester.tap(find.text('Enviar'));
      await _settle(tester);
      expect(_n('Enviadas: 1'), 1);
    });

    testWidgets('nada mudou: não lê o notifier outra vez; fechado, larga-o', (tester) async {
      final loading = Watched<bool>(false);
      await tester.pumpWidget(_app(TFormSend()..loading = loading));
      await _settle(tester);
      final before = loading.reads;
      expect(before, greaterThan(0));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(loading.reads, before, reason: 'refez-se sem ninguém ter avisado');
      expect(loading.listened, isTrue);

      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      expect(loading.listened, isFalse, reason: 'ficou a ouvir o notifier depois de fechado');
    });
  });

  group('AnimatedBuilder 2: a raiz do build() a ouvir uma lista, com uma variável do builder', () {
    testWidgets('a variável acompanha a lista', (tester) async {
      final messages = Watched<List<String>>(<String>[]);
      await tester.pumpWidget(_app(TFormMessages()..messages = messages));
      await _settle(tester);
      expect(_n('Sem mensagens'), 1);

      messages.value = ['olá'];
      await _settle(tester);
      expect(_n('Sem mensagens'), 0, reason: 'a lista avisou e o ecrã não se refez');
      expect(_n('Última: olá'), 1);
      expect(_n('1 mensagens'), 1);

      messages.value = ['olá', 'adeus'];
      await _settle(tester);
      expect(_n('Última: adeus'), 1);
      expect(_n('2 mensagens'), 1);

      messages.value = <String>[];
      await _settle(tester);
      expect(_n('Sem mensagens'), 1);

      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      expect(messages.listened, isFalse, reason: 'ficou a ouvir a lista depois de fechado');
    });
  });

  group('AnimatedBuilder 3: vários ValueNotifier com Listenable.merge', () {
    testWidgets('qualquer um deles refaz o texto', (tester) async {
      final size = Watched<int>(12), bold = Watched<bool>(false);
      await tester.pumpWidget(
        _app(
          TFormStyle()
            ..size = size
            ..bold = bold,
        ),
      );
      await _settle(tester);
      expect(_n('Tamanho 12'), 1);

      size.value = 14;
      await _settle(tester);
      expect(_n('Tamanho 14'), 1, reason: 'o primeiro notifier avisou e o texto não mudou');

      bold.value = true;
      await _settle(tester);
      expect(_n('Tamanho 14, negrito'), 1, reason: 'o segundo notifier avisou e o texto não mudou');

      await tester.pumpWidget(const SizedBox());
      await _settle(tester);
      expect(size.listened || bold.listened, isFalse);
    });
  });

  group('AnimatedBuilder 4: uma animação a sério', () {
    testWidgets('anima a cada quadro, com o child lá dentro', (tester) async {
      await tester.pumpWidget(_app(TFormPulse()));
      await _settle(tester);
      double opacity() => tester.widget<Opacity>(find.byType(Opacity)).opacity;
      expect(_n('Pulsar'), 1);
      expect(opacity(), 0.5);

      await tester.tap(find.text('Pulsar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(opacity(), closeTo(0.75, 0.01), reason: 'a meio da animação');
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacity(), 1.0);
      expect(_n('Pulsar'), 1);
    });
  });
}
