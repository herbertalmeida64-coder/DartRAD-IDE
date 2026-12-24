// O TSecretEdit (m4-importador-1-1-44): um campo só de escrita para um segredo. O valor nunca se mostra, nunca é
// uma propriedade (por isso nunca vai ao .rform nem ao código gerado), só se lê dentro do OnReplace, e a caixa
// não deixa copiar nem cortar.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_inputs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _valor = 'sk-live-SEGREDO-123';

Future<void> _show(WidgetTester tester, TSecretEdit e) async {
  tester.view.physicalSize = const Size(420, 200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final f = TForm()
    ..titleBar = false
    ..width = 420
    ..height = 200;
  f.add(e..setBounds(10, 10, 380, 90));
  await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

void main() {
  group('o que se mostra', () {
    testWidgets('Não configurado / Configurado com a data; o valor nunca aparece', (tester) async {
      final e = TSecretEdit();
      await _show(tester, e);
      expect(find.text('Não configurado'), findsOneWidget);
      e
        ..isConfigured = true
        ..lastChangedAt = '2026-12-09 14:30';
      await tester.pumpAndSettle();
      expect(find.text('Configurado · mudou em 2026-12-09 14:30'), findsOneWidget);
      await tester.enterText(find.byType(TextField), _valor);
      await tester.pump();
      // O que está desenhado (a caixa oculta só mostra pontos): nenhum texto leva o valor.
      final desenhado = [
        for (final r in tester.widgetList<RichText>(find.byType(RichText))) r.text.toPlainText(),
        for (final t in tester.widgetList<Text>(find.byType(Text))) t.data ?? '',
      ];
      expect(desenhado.any((t) => t.contains('SEGREDO')), isFalse, reason: 'nem como texto nem como etiqueta');
    });

    testWidgets('a caixa é oculta, sem sugestões nem correção, sem contador e só deixa colar', (tester) async {
      final e = TSecretEdit();
      await _show(tester, e);
      final campo = tester.widget<TextField>(find.byType(TextField));
      expect(campo.obscureText, isTrue);
      expect(campo.enableSuggestions, isFalse);
      expect(campo.autocorrect, isFalse);
      expect(campo.enableIMEPersonalizedLearning, isFalse);
      expect(campo.contextMenuBuilder, isNotNull);
      expect(campo.maxLength, 1024);
      expect(
        campo.buildCounter!(tester.element(find.byType(TextField)), currentLength: 3, isFocused: true, maxLength: 1024),
        isNull,
      );
    });
  });

  group('substituir', () {
    testWidgets('o OnReplace lê o valor uma vez e a caixa apaga-o', (tester) async {
      final e = TSecretEdit();
      final lidos = <String>[];
      e.onReplace = (_) => lidos.add(e.secret);
      await _show(tester, e);
      expect(e.secret, '', reason: 'fora do OnReplace o valor nunca se lê');
      await tester.enterText(find.byType(TextField), _valor);
      await tester.pump();
      expect(e.hasPending, isTrue);
      expect(e.secret, '');
      await tester.tap(find.text('Substituir'));
      await tester.pumpAndSettle();
      expect(lidos, [_valor]);
      expect(e.secret, '');
      expect(e.hasPending, isFalse);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '');
    });

    testWidgets('Enter também substitui; sem valor, ReadOnly e desativado não fazem nada', (tester) async {
      var vezes = 0;
      final e = TSecretEdit()..onReplace = (_) => vezes++;
      await _show(tester, e);
      e.replace();
      expect(vezes, 0, reason: 'sem valor escrito');
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(vezes, 1);
      await tester.enterText(find.byType(TextField), 'def');
      e.readOnly = true;
      e.replace();
      expect(vezes, 1);
      e
        ..readOnly = false
        ..enabled = false;
      e.replace();
      expect(vezes, 1);
    });

    testWidgets('ClearAfterSubmit desligado deixa a caixa, mas o secret continua vazio fora do OnReplace', (tester) async {
      final e = TSecretEdit()..clearAfterSubmit = false;
      await _show(tester, e);
      await tester.enterText(find.byType(TextField), _valor);
      await tester.pump();
      e.replace();
      await tester.pump();
      expect(e.hasPending, isTrue);
      expect(e.secret, '');
      e.clear();
      expect(e.hasPending, isFalse);
    });

    testWidgets('um erro no OnReplace também apaga a caixa e fecha a leitura', (tester) async {
      final e = TSecretEdit();
      e.onReplace = (_) {
        expect(e.secret, 'abc');
        throw StateError('falhou');
      };
      await _show(tester, e);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.pump();
      expect(e.replace, throwsStateError);
      expect(e.secret, '');
      expect(e.hasPending, isFalse);
    });
  });

  group('nunca fica guardado', () {
    testWidgets('o valor não é uma propriedade: não está em nenhum texto do componente', (tester) async {
      final e = TSecretEdit();
      await _show(tester, e);
      await tester.enterText(find.byType(TextField), _valor);
      await tester.pump();
      expect('$e'.contains('SEGREDO'), isFalse);
      final m = radMeta['TSecretEdit']!;
      final chaves = m.props.map((p) => p.key.toLowerCase()).toList();
      for (final proibida in ['text', 'value', 'secret', 'password']) {
        expect(chaves, isNot(contains(proibida)));
      }
    });

    test('o código gerado com todas as propriedades não leva nenhum valor de segredo', () {
      final form = newFormModel('Form1');
      form.children.add(
        CompModel(
          type: 'TSecretEdit',
          name: 'ChaveApi',
          props: {'IsConfigured': true, 'LastChangedAt': '2026-12-09', 'ButtonCaption': 'Mudar', 'ClearAfterSubmit': false},
        ),
      );
      for (final c in form.children) {
        c.parent = form;
      }
      final code = generateFormBase(form);
      expect(code, contains('TSecretEdit()'));
      expect(code, contains('isConfigured = true'));
      expect(code, isNot(contains(_valor)));
      expect(code.toLowerCase(), isNot(contains('secret =')));
    });
  });

  test('o inspetor tem o componente, as propriedades e a ajuda em pt e en', () {
    final m = radMeta['TSecretEdit']!;
    expect(m.unit, 'inputs');
    expect(
      m.props.map((p) => p.key),
      containsAll(['IsConfigured', 'LastChangedAt', 'TextHint', 'ButtonCaption', 'ClearAfterSubmit', 'ReadOnly']),
    );
    expect(m.events, ['OnReplace']);
    for (final lang in ['pt', 'en']) {
      for (final p in m.props.where((p) => !p.designOnly)) {
        expect(propHelp('TSecretEdit', p.key, lang: lang), isNotNull, reason: '${p.key} $lang');
      }
      for (final e in m.events) {
        expect(eventHelp('TSecretEdit', e, lang: lang), isNotNull, reason: '$e $lang');
      }
    }
  });
}
