// m4-importador-1-2-22: DefaultTabController + TabBar(tabs: [Tab(icon: …)]) + TabBarView. Medição do
// material_ui_example (15/12/2026): o `icon:` das Tab perdia-se («Tab → sem componente», texto em falta em 12
// ecrãs) e uma aba só com ícone ganhava o rótulo inventado «Aba N». O TTabSheet já tem Icon; a conversão
// tem de o pôr, deixar o Caption vazio se a aba não tem texto, e pôr o ícone por cima do texto quando há os dois.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _src(String tabs) =>
    '''
import 'package:flutter/material.dart';

class AbasApp extends StatelessWidget {
  const AbasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Abas'),
          bottom: const TabBar(
            tabs: <Widget>[
$tabs
            ],
          ),
        ),
        body: const TabBarView(
          children: <Widget>[
            Center(child: Text('Nublado')),
            Center(child: Text('Chuva')),
            Center(child: Text('Sol')),
          ],
        ),
      ),
    );
  }
}
''';

List<CompModel> _sheets(String tabs) =>
    importFlutterSource(_src(tabs)).screens.single.form.descendants.where((c) => c.type == 'TTabSheet').toList();

CompModel _pageControl(String tabs) =>
    importFlutterSource(_src(tabs)).screens.single.form.descendants.firstWhere((c) => c.type == 'TPageControl');

void main() {
  group('as Tab do DefaultTabController levam o ícone', () {
    test('só com ícone: o Icon passa e o Caption fica vazio (sem «Aba N»)', () {
      final s = _sheets('''
              Tab(icon: Icon(Icons.cloud_outlined)),
              Tab(icon: Icon(Icons.beach_access_sharp)),
              Tab(icon: Icon(Icons.brightness_5_sharp)),
''');
      expect(s.length, 3);
      expect([for (final x in s) x.prop('Icon')], ['cloud_outlined', 'beach_access_sharp', 'brightness_5_sharp']);
      expect([for (final x in s) x.prop('Caption')], ['', '', ''], reason: 'o original não tem texto nas abas');
    });

    test('com texto e ícone: os dois passam, o ícone fica por cima e a barra tem os 72 das duas coisas', () {
      final tabs = '''
              Tab(icon: Icon(Icons.cloud_outlined), text: 'Nublado'),
              Tab(icon: Icon(Icons.beach_access_sharp), text: 'Chuva'),
              Tab(icon: Icon(Icons.brightness_5_sharp), text: 'Sol'),
''';
      final s = _sheets(tabs);
      expect([for (final x in s) x.prop('Caption')], ['Nublado', 'Chuva', 'Sol']);
      expect([for (final x in s) x.prop('Icon')], ['cloud_outlined', 'beach_access_sharp', 'brightness_5_sharp']);
      final pc = _pageControl(tabs);
      expect(pc.prop('TabIconPosition'), 'tipTop');
      expect(pc.prop('TabBarHeight'), 72);
    });

    test('só com texto: nada muda (sem Icon, sem tipTop, altura 46)', () {
      final tabs = '''
              Tab(text: 'Nublado'),
              Tab(text: 'Chuva'),
              Tab(text: 'Sol'),
''';
      final s = _sheets(tabs);
      expect([for (final x in s) x.prop('Caption')], ['Nublado', 'Chuva', 'Sol']);
      expect(s.every((x) => x.prop('Icon') == null || x.prop('Icon') == ''), isTrue);
      final pc = _pageControl(tabs);
      expect(pc.prop('TabIconPosition'), isNot('tipTop'));
      expect(pc.prop('TabBarHeight'), 46);
    });

    test('um ícone que não é Icons.x (calculado) não se inventa', () {
      final s = _sheets('''
              Tab(icon: Icon(Icons.cloud_outlined)),
              Tab(icon: buildIcon()),
              Tab(text: 'Sol'),
''');
      expect(s[0].prop('Icon'), 'cloud_outlined');
      expect(s[1].prop('Icon') == null || s[1].prop('Icon') == '', isTrue);
      expect(s[2].prop('Caption'), 'Sol');
    });
  });
}
