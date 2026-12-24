// TForm.listenStream: o formulário ouve um Stream enquanto está aberto e cancela a subscrição ao fechar
// (irmã do listenTo; sem depender de pacotes de estado). Os erros do callback não rebentam a app.
import 'dart:async';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um Stream que conta se alguém o ouve (para ver que nada fica subscrito).
class _Fonte<T> {
  _Fonte() {
    controlador = StreamController<T>.broadcast(
      onListen: () {
        ouvintes++;
        escutas++;
      },
      onCancel: () => ouvintes--,
    );
  }
  late final StreamController<T> controlador;
  int ouvintes = 0;
  int escutas = 0; // quantas vezes alguém chamou listen (mesmo que cancelasse logo)
  Stream<T> get stream => controlador.stream;
  Future<void> emite(T v) async {
    controlador.add(v);
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  // Portão 6b33da4d (io_flip, FormMainMenu): a moldura convertida (L2) chama listenStream e listenTo
  // como o formulário; o TFrame não os tinha e o ecrã deixava de compilar. Delegam no formulário dono.
  test('uma moldura ouve um Stream e um Listenable pelo formulário dono, que os larga ao fechar', () async {
    final f = TForm(), s = _Fonte<int>(), n = ValueNotifier(0);
    final fr = TFrame(f);
    final vistos = <int>[];
    var avisos = 0;
    final sub = fr.listenStream<int>(s.stream, vistos.add);
    expect(fr.listenTo(n, () => avisos++), same(n));
    await s.emite(3);
    n.value = 1;
    expect(vistos, [3]);
    expect(avisos, 1);
    await fr.stopListeningStream(sub);
    expect(s.ouvintes, 0);
    final sub2 = fr.listenStream<int>(s.stream, (_) {});
    f.dispose();
    expect(s.ouvintes, 0, reason: 'o formulário larga o que a moldura ouvia');
    n.value = 2;
    expect(avisos, 1, reason: 'o listenTo da moldura também se largou');
    expect(sub2, isA<StreamSubscription<int>>());
  });

  test('o release() da moldura larga só o que ela ouvia; o formulário continua a ouvir o seu', () async {
    // (MEDIUM 3 da Segurança: as molduras refeitas pelo _put ficavam subscritas até o formulário fechar)
    final f = TForm(), s = _Fonte<int>(), n = ValueNotifier(0);
    var doForm = 0, daMoldura = 0;
    f.listenStream<int>(s.stream, (_) => doForm++);
    final fr = TFrame(f);
    fr.listenStream<int>(s.stream, (_) => daMoldura++);
    fr.listenTo(n, () => daMoldura++);
    // (a _Fonte é broadcast: `ouvintes` só diz se há algum)
    fr.release();
    await Future<void>.delayed(Duration.zero);
    expect(s.ouvintes, 1, reason: 'o do formulário continua');
    await s.emite(1);
    n.value = 1;
    expect(doForm, 1);
    expect(daMoldura, 0);
    f.dispose();
  });

  test('o release() da moldura não larga o par que o formulário também ouve (sem callback)', () {
    // (MEDIUM B da 2.ª revisão: o par (n, _changed) era o mesmo e o formulário deixava de se redesenhar)
    final f = TForm(), n = ValueNotifier(0);
    var redesenhos = 0;
    f.addListener(() => redesenhos++);
    f.listenTo(n);
    final a = TFrame(f), b = TFrame(f);
    a.listenTo(n);
    b.listenTo(n);
    a.release();
    n.value = 1;
    expect(redesenhos, greaterThanOrEqualTo(2), reason: 'o formulário e a moldura b continuam');
    b.release();
    final antes = redesenhos;
    n.value = 2;
    expect(redesenhos, greaterThan(antes), reason: 'o formulário continua a ouvir o seu');
    f.dispose();
  });

  test('o callback corre a cada valor emitido e devolve a subscrição', () async {
    final f = TForm(), s = _Fonte<int>();
    final vistos = <int>[];
    final sub = f.listenStream<int>(s.stream, vistos.add);
    expect(sub, isA<StreamSubscription<int>>());
    expect(s.ouvintes, 1);
    await s.emite(1);
    await s.emite(2);
    expect(vistos, [1, 2]);
    f.dispose();
  });

  testWidgets('ao fechar o formulário cancela a subscrição, depois do OnClose', (tester) async {
    final f = TForm()..titleBar = false;
    final s = _Fonte<String>();
    var ouvintesNoClose = -1;
    final vistos = <String>[];
    f.onCreate = (_) => f.listenStream<String>(s.stream, vistos.add);
    f.onClose = (_) => ouvintesNoClose = s.ouvintes;
    await tester.pumpWidget(RadApp(title: 'T', form: f));
    await tester.pumpAndSettle();
    expect(s.ouvintes, 1);
    s.controlador.add('a');
    await tester.pump(); // o tempo é do teste: sem Future.delayed
    expect(vistos, ['a']);
    await tester.pumpWidget(const SizedBox());
    expect(ouvintesNoClose, 1, reason: 'no OnClose ainda ouve');
    expect(s.ouvintes, 0, reason: 'cancelada ao fechar');
    s.controlador.add('b');
    await tester.pump();
    expect(vistos, ['a'], reason: 'depois de fechar já não chega nada');
  });

  test('um formulário descartado sem o close() também cancela', () async {
    final f = TForm(), s = _Fonte<int>();
    f.listenStream<int>(s.stream, (_) {});
    f.dispose();
    expect(s.ouvintes, 0);
  });

  test('um callback que lança (síncrono ou assíncrono) não rebenta e os valores seguintes continuam a chegar', () async {
    final f = TForm(), s = _Fonte<int>();
    final vistos = <int>[];
    final erros = <Object>[];
    await runZonedGuarded(() async {
      f.listenStream<int>(s.stream, (v) {
        vistos.add(v);
        if (v == 1) throw StateError('falhou');
        if (v == 2) return Future<void>.error(StateError('falhou depois'));
        return null;
      });
      await s.emite(1);
      await s.emite(2);
      await s.emite(3);
    }, (e, _) => erros.add(e));
    expect(vistos, [1, 2, 3]);
    expect(erros, isEmpty, reason: 'nada chegou à zona: $erros');
    f.dispose();
  });

  test('um erro do próprio Stream não rebenta nem cancela a subscrição', () async {
    final f = TForm(), s = _Fonte<int>();
    final vistos = <int>[];
    final erros = <Object>[];
    await runZonedGuarded(() async {
      f.listenStream<int>(s.stream, vistos.add);
      s.controlador.addError(StateError('do stream'));
      await Future<void>.delayed(Duration.zero);
      await s.emite(7);
    }, (e, _) => erros.add(e));
    expect(erros, isEmpty);
    expect(vistos, [7]);
    f.dispose();
  });

  test('um Stream que termina deixa a lista limpa; o dispose depois não dá erro', () async {
    final f = TForm();
    final c = StreamController<int>();
    final vistos = <int>[];
    f.listenStream<int>(c.stream, vistos.add);
    c.add(1);
    await c.close();
    await Future<void>.delayed(Duration.zero);
    expect(vistos, [1]);
    expect(f.dispose, returnsNormally);
  });

  test('stopListeningStream cancela uma só e o resto continua', () async {
    final f = TForm(), a = _Fonte<int>(), b = _Fonte<int>();
    final sa = f.listenStream<int>(a.stream, (_) {});
    f.listenStream<int>(b.stream, (_) {});
    await f.stopListeningStream(sa);
    expect([a.ouvintes, b.ouvintes], [0, 1]);
    f.dispose();
    expect(b.ouvintes, 0);
  });

  test('depois de fechado, uma subscrição tardia é ignorada (cancelada) e dita na consola', () async {
    final f = TForm(), s = _Fonte<int>();
    f.dispose();
    final avisos = <String?>[];
    final antes = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => avisos.add(m);
    addTearDown(() => debugPrint = antes);
    final vistos = <int>[];
    final sub = f.listenStream<int>(s.stream, vistos.add);
    await Future<void>.delayed(Duration.zero);
    expect(s.ouvintes, 0, reason: 'não ficou subscrita');
    expect(s.escutas, 0, reason: 'nem sequer abriu a ligação para a fechar');
    expect(sub, isA<StreamSubscription<int>>());
    await s.emite(1);
    expect(vistos, isEmpty);
    expect(avisos.join(), contains('já fechou'));
  });

  test('um callback assíncrono que falha fica na consola (não na zona)', () async {
    final f = TForm(), s = _Fonte<int>();
    final avisos = <String?>[];
    final antes = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => avisos.add(m);
    addTearDown(() => debugPrint = antes);
    final erros = <Object>[];
    await runZonedGuarded(() async {
      f.listenStream<int>(s.stream, (v) async => throw StateError('tarde'));
      await s.emite(1);
      await Future<void>.delayed(Duration.zero);
    }, (e, _) => erros.add(e));
    expect(erros, isEmpty);
    expect(avisos.join(), contains('tarde'));
    f.dispose();
  });

  test('um cancel que lança não rebenta o fecho; o stopListeningStream duas vezes também não', () async {
    final f = TForm();
    final c = StreamController<int>(onCancel: () => throw StateError('cancel falhou'));
    final sub = f.listenStream<int>(c.stream, (_) {});
    await expectLater(f.stopListeningStream(sub), completes);
    await expectLater(f.stopListeningStream(sub), completes);
    final c2 = StreamController<int>(onCancel: () => throw StateError('cancel falhou'));
    f.listenStream<int>(c2.stream, (_) {});
    expect(f.dispose, returnsNormally);
    await Future<void>.delayed(Duration.zero);
  });

  test('se largar o que ouvia falhar, o dispose cancela os Streams e o super.dispose corre na mesma', () async {
    final f = TForm(), s = _Fonte<int>(), mau = _FonteQueFalha();
    f.listenTo(mau, () {});
    f.listenStream<int>(s.stream, (_) {});
    expect(f.dispose, throwsStateError);
    expect(s.ouvintes, 0, reason: 'os Streams foram cancelados');
    expect(() => f.addListener(() {}), throwsFlutterError, reason: 'o ChangeNotifier ficou descartado');
  });
}

/// Um Listenable cujo removeListener falha (para ver que o dispose não pára a meio).
class _FonteQueFalha extends ChangeNotifier {
  @override
  void removeListener(VoidCallback listener) => throw StateError('removeListener falhou');
}
