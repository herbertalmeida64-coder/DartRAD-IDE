import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

// Amostra da lista de hosts do lote 51: cupertino_checkbox.0.dart:17.
const _pagina = "CupertinoPageScaffold(navigationBar: CupertinoNavigationBar(middle: Text('Inventário')), "
    "child: SafeArea(child: Center(child: Text('Disponível'))))";

ImportedScreen _ecra(String app, {String biblioteca = 'package:flutter/cupertino.dart'}) =>
    importFlutterSource('''
import '$biblioteca';
class Inventario extends StatelessWidget {
  const Inventario({super.key});
  @override
  Widget build(BuildContext context) => $app;
}
''').screens.single;

void main() {
  test('o home dá uma página Cupertino com título editável e tema local', () {
    for (final origem in ['package:flutter/cupertino.dart', 'package:cupertino_ui/cupertino_ui.dart']) {
      for (final tema in [
        '',
        'theme: CupertinoThemeData(brightness: .light),',
        'theme: CupertinoThemeData(brightness: Brightness.dark, primaryColor: Color(0xff937237)),',
      ]) {
        final ecra = _ecra('const CupertinoApp($tema home: $_pagina)', biblioteca: origem);
        expect(ecra.form.props['PageStyle'], 'psCupertino', reason: '$origem $tema');
        expect(ecra.form.props['TitleBar'], isTrue);
        expect(ecra.form.props['Caption'], 'Inventário');
        expect(ecra.hostRoots.any((h) => h.widget == 'CupertinoApp'), isFalse);
        expect(ecra.appTheme, isEmpty);
      }
    }
  });

  test('opções de navegação, de tema e de margem sem representação conservam a raiz', () {
    for (final (raiz, motivo) in [
      ('CupertinoApp(restorationScopeId: "cofre", home: $_pagina)', 'restorationScopeId'),
      ('CupertinoApp(theme: CupertinoThemeData(textTheme: CupertinoTextThemeData()), home: $_pagina)', 'theme'),
      ('CupertinoApp(home: ${_pagina.replaceFirst('middle: ', 'trailing: Text("Extra"), middle: ')})', 'trailing'),
      ('CupertinoApp(home: ${_pagina.replaceFirst('SafeArea(child:', 'SafeArea(top: false, child:')})', 'SafeArea'),
    ]) {
      final ecra = _ecra(raiz);
      expect(ecra.hostRoots.single.widget, 'CupertinoApp');
      expect(ecra.hostRoots.single.cause, contains(motivo));
    }
  });

  test('os motivos de host da página e da barra identificam só o argumento', () {
    for (final (pagina, identificador, valor) in [
      (_pagina.replaceFirst('navigationBar:', 'backgroundColor: Color(0xff937237), navigationBar:'), 'backgroundColor', '0xff937237'),
      (_pagina.replaceFirst('middle:', 'trailing: Text("Etiqueta da oficina"), middle:'), 'trailing', 'Etiqueta da oficina'),
      (_pagina.replaceFirst('navigationBar:', 'Color(0xff937237), navigationBar:'), 'argumento sem nome', '0xff937237'),
      (_pagina.replaceFirst('middle:', 'Text("Etiqueta da oficina"), middle:'), 'argumento sem nome', 'Etiqueta da oficina'),
    ]) {
      final host = _ecra('CupertinoApp(home: $pagina)').hostRoots.single;
      expect(host.widget, 'CupertinoApp');
      expect(host.cause, contains(identificador));
      expect(host.cause, isNot(contains(valor)));
    }
  });

  test('uma barra criada pelo ecrã conserva o botão que a fábrica acrescenta', () {
    const fabrica = '''
sdk.CupertinoNavigationBar CupertinoNavigationBar({required Widget middle}) =>
    sdk.CupertinoNavigationBar(middle: middle,
      trailing: CupertinoButton(onPressed: () {}, child: const Text('Gravar')));
''';
    for (final local in [false, true]) {
      final ecra = importFlutterSource('''
import 'package:flutter/cupertino.dart';
import 'package:flutter/cupertino.dart' as sdk;
class Inventario extends StatelessWidget {
  const Inventario({super.key});
  ${local ? '' : fabrica}
  @override
  Widget build(BuildContext context) {
    ${local ? fabrica : ''}
    return CupertinoApp(home: $_pagina);
  }
}
''').screens.single;
      expect(ecra.hostRoots.single.widget, 'CupertinoApp', reason: 'fábrica local: $local');
      expect(ecra.hostRoots.single.cause, contains('CupertinoNavigationBar'));
    }
  });
}
