// Lacunas pedidas pela conversão de uma app real: OnCloseQuery,
// TEdit.KeyboardType, TMemo com AutoSize, TExpander, TProgressBar pbMarquee e
// as cores tertiary/errorContainer do tema.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TForm _page(String text, {void Function(TForm f)? onButton}) {
  final f = TForm()..titleBar = false;
  f.add(TLabel()
    ..caption = text
    ..width = 300);
  if (onButton != null) {
    f.add(TButton()
      ..caption = 'Seguir'
      ..top = 40
      ..onClick = (_) => onButton(f));
  }
  return f;
}

Future<void> _app(WidgetTester tester, TForm f, {Size size = const Size(360, 700)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RadApp(title: 'T', form: f));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('OnCloseQuery: canClose = false trava o Voltar do sistema e o close()', (tester) async {
    var podeSair = false;
    var perguntas = 0;
    final editor = _page('Editor', onButton: (f) => f.close());
    editor.onCloseQuery = (_) async {
      perguntas++;
      await Future<void>.delayed(Duration.zero); // como um confirmDlg
      editor.canClose = podeSair;
    };
    final porta = _page('Porta', onButton: (_) => editor.show());
    await _app(tester, porta);
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Editor'), findsOneWidget);

    // Voltar do sistema (botão do telemóvel): fica.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Editor'), findsOneWidget);
    expect(perguntas, 1);

    // close() em código: também fica.
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Editor'), findsOneWidget);
    expect(perguntas, 2);

    // Agora deixa sair.
    podeSair = true;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Porta'), findsOneWidget);
    expect(find.text('Editor', skipOffstage: false), findsNothing);
  });

  testWidgets('TEdit.KeyboardType escolhe o teclado do telemóvel', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TEdit()
      ..name = 'Email'
      ..keyboardType = TKeyboardType.ktEmail);
    f.add(TEdit()
      ..top = 50
      ..keyboardType = TKeyboardType.ktDecimal);
    await _app(tester, f);
    final campos = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(campos[0].keyboardType, TextInputType.emailAddress);
    expect(campos[1].keyboardType, const TextInputType.numberWithOptions(decimal: true));
  });

  testWidgets('TMemo com AutoSize cresce com o texto até MaxLines', (tester) async {
    final f = TForm()..titleBar = false;
    final col = f.add(TScrollBox()..align = TAlign.alClient);
    final memo = col.add(TMemo()
      ..autoSize = true
      ..minLines = 2
      ..maxLines = 5);
    col.add(TLabel()..caption = 'Depois');
    await _app(tester, f);
    final vazio = tester.getSize(find.byType(TextField)).height;

    memo.lines.text = List.generate(4, (i) => 'linha $i').join('\n');
    await tester.pumpAndSettle();
    final quatro = tester.getSize(find.byType(TextField)).height;
    expect(quatro, greaterThan(vazio + 20), reason: 'cresceu');

    memo.lines.text = List.generate(20, (i) => 'linha $i').join('\n');
    await tester.pumpAndSettle();
    final vinte = tester.getSize(find.byType(TextField)).height;
    expect(vinte, lessThan(quatro * 2), reason: 'pára nas 5 linhas');
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Depois')).top, greaterThanOrEqualTo(tester.getRect(find.byType(TextField)).bottom));
  });

  testWidgets('TExpander abre e fecha ao tocar no cabeçalho e chama OnChange', (tester) async {
    final f = TForm()..titleBar = false;
    final col = f.add(TScrollBox()..align = TAlign.alClient);
    var mudou = 0;
    final exp = col.add(TExpander()
      ..caption = 'Mais opções'
      ..expanded = false
      ..onChange = (_) => mudou++);
    exp.add(TLabel()..caption = 'Conteúdo escondido');
    col.add(TLabel()..caption = 'Rodapé');
    await _app(tester, f);
    expect(find.text('Conteúdo escondido'), findsNothing);
    final fechado = tester.getRect(find.text('Rodapé')).top;

    await tester.tap(find.text('Mais opções'));
    await tester.pumpAndSettle();
    expect(exp.expanded, isTrue);
    expect(mudou, 1);
    expect(find.text('Conteúdo escondido'), findsOneWidget);
    expect(tester.getRect(find.text('Rodapé')).top, greaterThan(fechado + 10), reason: 'empurra o que vem a seguir');

    await tester.tap(find.text('Mais opções'));
    await tester.pumpAndSettle();
    expect(exp.expanded, isFalse);
    expect(find.text('Conteúdo escondido'), findsNothing);
    expect(mudou, 2);
  });

  testWidgets('TProgressBar pbMarquee: barra sem valor (a correr)', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TProgressBar()
      ..position = 40
      ..style = TProgressStyle.pbMarquee);
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(RadApp(title: 'T', form: f));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, isNull);
  });

  testWidgets('cores tertiary e errorContainer vêm do tema', (tester) async {
    final f = TForm()..titleBar = false;
    final p = f.add(TPanel()
      ..color = clErrorContainer
      ..width = 50
      ..height = 50);
    late ColorScheme s;
    await _app(tester, f);
    s = Theme.of(tester.element(find.byType(Scaffold))).colorScheme;
    expect(radResolveColor(clErrorContainer), s.errorContainer);
    expect(radResolveColor(clOnErrorContainer), s.onErrorContainer);
    expect(radResolveColor(clTertiaryContainer), s.tertiaryContainer);
    expect(radResolveColor(clOnTertiaryContainer), s.onTertiaryContainer);
    expect(radResolveColor(clTertiary), s.tertiary);
    expect(radResolveColor(clOnTertiary), s.onTertiary);
    expect(radNamedColors['clErrorContainer'], clErrorContainer);
    expect(p.color, s.errorContainer);
  });
}
