// TForm.listenTo (m4-importador-1-1-24, fatia A): o formulário ouve um Listenable enquanto está
// aberto e larga-o sozinho ao fechar. A assinatura está na PASSAGEM-PRODUTO.md; o Importador troca o
// _listenTo(old, now, changed) que gerava por listenTo(now, changed, old).
import 'dart:async';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um Listenable que conta os ouvintes que tem (para ver que nada fica a ouvir).
class _Fonte extends ChangeNotifier {
  int ouvintes = 0;

  @override
  void addListener(VoidCallback listener) {
    ouvintes++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    ouvintes--;
    super.removeListener(listener);
  }

  void muda() => notifyListeners();
}

void main() {
  test('ouve e chama o changed a cada aviso; outra vez com o mesmo par não junta outro ouvinte', () {
    final f = TForm(), a = _Fonte();
    var n = 0;
    void mudou() => n++;
    expect(f.listenTo(a, mudou), same(a));
    f.listenTo(a, mudou); // no _updateTexts, que corre muitas vezes
    expect(a.ouvintes, 1);
    a.muda();
    expect(n, 1);
  });

  test('com replacing deixa de ouvir o de antes (o ListenableBuilder a quem dão outro)', () {
    final f = TForm(), a = _Fonte(), b = _Fonte();
    var n = 0;
    void mudou() => n++;
    var ouvido = f.listenTo(a, mudou);
    ouvido = f.listenTo(b, mudou, ouvido);
    expect(ouvido, same(b));
    expect(a.ouvintes, 0);
    a.muda();
    expect(n, 0);
    b.muda();
    expect(n, 1);
    // O mesmo objeto como replacing não o larga.
    f.listenTo(b, mudou, b);
    expect(b.ouvintes, 1);
  });

  test('sem changed, o formulário redesenha-se a cada aviso', () {
    final f = TForm(), a = _Fonte();
    var redesenhos = 0;
    f.addListener(() => redesenhos++);
    f.listenTo(a);
    a.muda();
    expect(redesenhos, 1);
  });

  test('stopListening larga o par', () {
    final f = TForm(), a = _Fonte();
    var n = 0;
    void mudou() => n++;
    f.listenTo(a, mudou);
    f.listenTo(a);
    f.stopListening(a, mudou);
    expect(a.ouvintes, 1, reason: 'o sem changed continua');
    f.stopListening(a);
    expect(a.ouvintes, 0);
    a.muda();
    expect(n, 0);
  });

  for (final como in ['barreira', 'para trás']) {
    testWidgets('um modal fechado pela $como larga o que ouvia; o Listenable a avisar depois não dá erro',
        (tester) async {
      tester.view.physicalSize = const Size(800, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final principal = TForm()..titleBar = false;
      final modal = TForm()
        ..titleBar = false
        ..width = 300
        ..height = 200;
      final a = _Fonte();
      modal.onCreate = (_) => modal.listenTo(a);
      await tester.pumpWidget(RadApp(title: 'T', form: principal));
      await tester.pumpAndSettle();
      unawaited(modal.showModal());
      await tester.pumpAndSettle();
      expect(a.ouvintes, 1);
      if (como == 'barreira') {
        await tester.tapAt(const Offset(10, 10)); // fora da janela: a barreira fecha-a
      } else {
        await tester.binding.handlePopRoute(); // o botão para trás
      }
      await tester.pumpAndSettle();
      expect(a.ouvintes, 0, reason: 'largado sem o close()');
      a.muda();
      expect(tester.takeException(), isNull);
    });
  }

  test('um formulário descartado sem o close() não dá "used after disposed" se o Listenable avisar', () {
    final f = TForm(), a = _Fonte();
    f.listenTo(a); // sem changed: o formulário redesenha-se
    f.dispose(); // descartado por quem o tinha (sem passar pelo close)
    expect(a.ouvintes, 0, reason: 'o dispose larga o que ouvia');
    expect(a.muda, returnsNormally);
  });

  testWidgets('ao fechar o formulário larga todos, depois do OnClose', (tester) async {
    final f = TForm()..titleBar = false;
    final a = _Fonte(), b = _Fonte();
    var ouvintesNoClose = -1;
    f.onCreate = (_) {
      f.listenTo(a, () {});
      f.listenTo(b);
    };
    f.onClose = (_) => ouvintesNoClose = a.ouvintes;
    await tester.pumpWidget(RadApp(title: 'T', form: f));
    await tester.pumpAndSettle();
    expect([a.ouvintes, b.ouvintes], [1, 1]);
    await tester.pumpWidget(const SizedBox());
    expect(ouvintesNoClose, 1, reason: 'no OnClose ainda ouve');
    expect([a.ouvintes, b.ouvintes], [0, 0], reason: 'larga todos ao fechar');
  });
}
