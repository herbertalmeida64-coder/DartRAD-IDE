import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

String fonteTemas({
  String tema = 'theme: ThemeData(brightness: Brightness.dark)',
  String corpo = '''Center(child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
      TextButton(onPressed: abrir, child: const Text('Abrir')),
      const SizedBox(height: 10),
      TextButton(onPressed: fechar, child: const Text('Fechar')),
    ]))''',
}) => '''
import 'package:flutter/material.dart';

final toques = <String>[];
void abrir() => toques.add('Abrir');
void fechar() => toques.add('Fechar');

class Temas extends StatelessWidget {
  const Temas({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    $tema,
    home: Scaffold(body: $corpo),
  );
}
''';

final fonteSombra = fonteTemas(corpo: 'Column(children: <Widget>[SizedBox(height: 10)])')
    .replaceAll('Temas', 'Sombra')
    .replaceFirst('  @override', "  Widget SizedBox({required double height}) => const Text('Conte\u00fado');\n  @override");

ImportedScreen _pagina(String fonte) =>
    importFlutterSource(fonte, sourceImport: '../original.dart').screens.single;

void main() {
  test('mantém a MaterialApp e o tema e separa apenas o intervalo do corpo', () {
    for (final tema in [
      'theme: ThemeData(brightness: Brightness.dark)',
      'themeAnimationStyle: AnimationStyle.noAnimation, theme: ThemeData()',
      'themeAnimationStyle: AnimationStyle.noAnimation, themeMode: ThemeMode.system, '
          'theme: ThemeData(), darkTheme: ThemeData.dark()',
    ]) {
      final s = _pagina(fonteTemas(tema: tema));
      final host = s.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
      expect(s.hostRoots.single.widget, 'MaterialApp');
      expect(host.prop('Slots'), ['intervalo1']);
      final painel = host.children.single;
      expect(painel.type, 'TPanel');
      expect(painel.prop('Height'), 10);
      expect(painel.prop('Slot'), 'intervalo1');
      expect(s.code, contains(tema));
      expect(s.code, contains('home: Scaffold(body: Center('));
      expect(s.code, isNot(contains('SizedBox(height: 10)')));
      final slot = s.code.indexOf(".buildSlot(context, 'intervalo1')");
      expect(slot, greaterThan(s.code.indexOf('onPressed: abrir')));
      expect(s.code.indexOf('onPressed: fechar'), greaterThan(slot));
      expect('onPressed: abrir'.allMatches(s.code), hasLength(1));
    }
  });

  test('o corpo direto preserva a ação e o intervalo de 20', () {
    final s = _pagina(fonteTemas(corpo: '''Column(children: <Widget>[
      OutlinedButton(onPressed: abrir, child: const Text('Abrir')),
      const SizedBox(height: 20),
      const Text('Fim'),
    ])'''));
    final host = s.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
    expect(host.children.single.prop('Height'), 20);
    expect(s.code, contains('OutlinedButton(onPressed: abrir'));
    expect(s.code, contains("const Text('Fim')"));
  });

  test('não abre um home constante nem uma aplicação com rotas ou builder próprio', () {
    const tema = 'theme: ThemeData(brightness: Brightness.dark)';
    for (final fonte in [
      fonteTemas(corpo: 'Column(children: <Widget>[SizedBox(height: 10)])')
          .replaceFirst('home: Scaffold(', 'home: const Scaffold('),
      fonteTemas(tema: "$tema, initialRoute: '/ficha'"),
      fonteTemas(tema: '$tema, builder: (context, child) => child!'),
      fonteTemas(tema: 'title: titulo()'),
      fonteTemas(corpo: 'Column(children: <Widget>[outro.SizedBox(height: 10)])'),
      '${fonteTemas()}\nclass SizedBox extends StatelessWidget {}',
    ]) {
      final s = _pagina(fonte);
      expect(s.code, isNot(contains('.buildSlot(')));
      expect(s.code, contains('SizedBox(height: 10'));
    }
  });

  test('preserva o método SizedBox da classe que desenha conteúdo', () {
    final s = _pagina(fonteSombra);
    expect(s.code, contains('SizedBox(height: 10)'));
    expect(s.code, contains('Widget SizedBox('));
    expect(s.code, contains('Conte\u00fado'));
    expect(s.code, isNot(contains('.buildSlot(')));
    expect(s.form.descendants.where((c) => c.type == 'TPanel'), isEmpty);
  });

  test('não atravessa constantes, chaves, conteúdo, eixos trocados ou listas roláveis', () {
    for (final corpo in [
      'const Column(children: <Widget>[SizedBox(height: 10)])',
      'Column(children: const <Widget>[SizedBox(height: 10)])',
      'Column(children: <Widget>[SizedBox(height: 10, key: ValueKey(1))])',
      'Column(children: <Widget>[SizedBox(height: 10, child: Text("X"))])',
      'Row(children: <Widget>[SizedBox(height: 10)])',
      'ListView(children: <Widget>[SizedBox(height: 10)])',
    ]) {
      final s = _pagina(fonteTemas(corpo: corpo));
      expect(s.code, isNot(contains('.buildSlot(')), reason: corpo);
      expect(s.code, contains('SizedBox(height: 10'), reason: corpo);
    }
  });
}
