// m5-ide-1-2-13: as CORES do tema do projeto chegam aos componentes (só o raio tinha teste): o TButton, o TEdit
// e a barra de navegação (larga e estreita) pintam-se com os papéis que o bloco "tema" põe, por modo.
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _primaria = Color(0xFF112233);
const _contentor = Color(0xFFAA5500);
const _escuro = Color(0xFF445566);

void _limpar() {
  Application.seedColor = null;
  Application.lightColors = null;
  Application.darkColors = null;
}

TForm _form({required bool nav, bool wide = true}) {
  final f = TForm()
    ..titleBar = false
    ..width = 1200
    ..height = 400;
  f.add(TButton()..setBounds(10, 10, 120, 40));
  f.add(TEdit()..setBounds(10, 60, 200, 48));
  if (nav) {
    f.add(
      TNavigationBar()
        ..setBounds(0, 340, 1200, 60)
        ..align = TAlign.alBottom
        ..wideStyle = wide
        ..add(TNavItem()..caption = 'Início')
        ..add(TNavItem()..caption = 'Culto'),
    );
  }
  return f;
}

Future<void> _mostrar(WidgetTester tester, TForm f, {Brightness brightness = Brightness.light}) async {
  tester.view.physicalSize = const Size(1200, 400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: radTheme(brightness: brightness), home: TFormView(form: f)));
  await tester.pumpAndSettle();
}

/// O ElevatedButton do Material 3 pinta o texto com o primário (o fundo é uma superfície).
Material _materialDoBotao(WidgetTester tester) =>
    tester.widget<Material>(find.descendant(of: find.byWidgetPredicate((w) => w is ButtonStyleButton), matching: find.byType(Material)).first);

void main() {
  tearDown(_limpar);

  group('papéis do tema nos componentes', () {
    testWidgets('o TButton elevado leva o primário do modo claro no texto', (tester) async {
      Application.seedColor = const Color(0xFF336699);
      Application.lightColors = (c) => c.copyWith(primary: _primaria);
      await _mostrar(tester, _form(nav: false));
      expect(_materialDoBotao(tester).textStyle?.color, _primaria);
    });

    testWidgets('o TEdit com foco usa o primário do tema', (tester) async {
      Application.seedColor = const Color(0xFF336699);
      Application.lightColors = (c) => c.copyWith(primary: _primaria);
      await _mostrar(tester, _form(nav: false));
      await tester.tap(find.byType(TextField));
      await tester.pumpAndSettle();
      final decorador = tester.widget<InputDecorator>(find.byType(InputDecorator));
      expect(decorador.isFocused, isTrue);
      final tema = Theme.of(tester.element(find.byType(InputDecorator)));
      expect(tema.colorScheme.primary, _primaria);
      final borda = decorador.decoration.focusedBorder ?? tema.inputDecorationTheme.focusedBorder;
      if (borda is OutlineInputBorder) {
        expect(borda.borderSide.color, _primaria);
      }
    });

    testWidgets('a barra larga pinta o destino escolhido com o contentor secundário', (tester) async {
      Application.seedColor = const Color(0xFF336699);
      Application.lightColors = (c) => c.copyWith(secondaryContainer: _contentor);
      await _mostrar(tester, _form(nav: true));
      final botoes = tester.widgetList<TextButton>(find.byType(TextButton)).toList();
      expect(botoes, hasLength(2), reason: 'a barra larga tem um botão por destino');
      expect(botoes.first.style!.backgroundColor!.resolve({}), _contentor);
      expect(botoes.last.style!.backgroundColor?.resolve({}), isNull, reason: 'só o escolhido leva fundo');
    });

    testWidgets('a barra estreita (NavigationBar) herda o contentor secundário do tema', (tester) async {
      Application.seedColor = const Color(0xFF336699);
      Application.lightColors = (c) => c.copyWith(secondaryContainer: _contentor);
      await _mostrar(tester, _form(nav: true, wide: false));
      expect(find.byType(NavigationBar), findsOneWidget);
      final tema = Theme.of(tester.element(find.byType(NavigationBar)));
      expect(tema.colorScheme.secondaryContainer, _contentor);
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).indicatorColor, isNull);
    });

    testWidgets('o modo escuro usa os papéis escuros', (tester) async {
      Application.seedColor = const Color(0xFF336699);
      Application.lightColors = (c) => c.copyWith(primary: _primaria);
      Application.darkColors = (c) => c.copyWith(primary: _escuro);
      await _mostrar(tester, _form(nav: false), brightness: Brightness.dark);
      expect(_materialDoBotao(tester).textStyle?.color, _escuro);
    });

    testWidgets('sem papéis no tema, o botão fica com o primário da semente no texto', (tester) async {
      Application.seedColor = const Color(0xFF336699);
      await _mostrar(tester, _form(nav: false));
      expect(_materialDoBotao(tester).textStyle?.color, isNot(_primaria));
      expect(_materialDoBotao(tester).textStyle?.color, radTheme().colorScheme.primary);
    });
  });
}
