// Fase 3, DECISÃO A do Líder (10/12) com quatro condições: a classe «App» cujo build é só um
// MaterialApp/CupertinoApp com `home: X()` (X convertido na mesma importação) deixa de ficar num host:
// passa a um TFormHost que mostra o formulário do X. (1) Só com o home a construir direto uma classe
// que a importação converte; routes, onGenerateRoute, router, builder: e home calculado ficam no host.
// (2) O tema literal que o projeto sabe guardar (a cor principal, o modo claro/escuro) passa para o
// projeto; o resto vai para a nota (e com temas diferentes entre Apps, nada passa). (3) Sem ciclo: a
// App cujo home é ela própria, ou outra App, fica no host.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _file(String app) => '''
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class ExemploApp extends StatelessWidget {
  const ExemploApp({super.key});
  @override
  Widget build(BuildContext context) {
    return $app;
  }
}

class Exemplo extends StatelessWidget {
  const Exemplo({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Olá'));
}
''';

ImportedScreen _app(String app) => importFlutterSource(_file(app)).screens.firstWhere((s) => s.className == 'ExemploApp');

void main() {
  test('CupertinoApp(home: Exemplo()): um TFormHost que mostra o formulário do Exemplo', () {
    final s = _app('const CupertinoApp(theme: CupertinoThemeData(brightness: Brightness.dark), home: Exemplo())');
    expect(s.code, isNot(contains('=> const CupertinoApp(')), reason: 'já não fica num host');
    final host = s.form.descendants.where((c) => c.type == 'TFormHost').single;
    expect(host.props['Align'], 'alClient');
    final n = host.name[0].toLowerCase() + host.name.substring(1);
    expect(s.code, contains('$n.form = TFormExemplo();'));
    expect(s.code, contains("import 'form_exemplo.dart';"));
    expect(s.appTheme, {'themeMode': 'dark'});
  });

  test('o tema que o projeto não guarda vai para a nota', () {
    final s = _app('MaterialApp(theme: ThemeData(useMaterial3: false, fontFamily: "Roboto"), home: const Exemplo())');
    expect(s.form.descendants.where((c) => c.type == 'TFormHost'), hasLength(1));
    expect(s.todos.where((t) => t.contains('tema')), isNotEmpty);
    expect(s.appTheme, isEmpty);
  });

  test('a cor do colorSchemeSeed passa para o tema do projeto', () {
    final s = _app('MaterialApp(theme: ThemeData(colorSchemeSeed: Colors.teal), home: const Exemplo())');
    expect(s.appTheme['seedColor'], isNotNull);
  });

  test('só a App que é a raiz do build: uma App dentro de outro widget fica no host (o ciclo)', () {
    final s = _app('Builder(builder: (_) => const MaterialApp(home: Exemplo()))');
    expect(s.form.descendants.where((c) => c.type == 'TFormHost'), isEmpty);
  });

  test('uma cor que não é escrita (colorScheme.primary) não passa para o projeto: vai para a nota', () {
    final s = _app('MaterialApp(theme: ThemeData(colorSchemeSeed: Theme.of(context).colorScheme.primary), home: const Exemplo())');
    expect(s.appTheme.containsKey('seedColor'), isFalse);
    expect(s.todos.where((t) => t.contains('colorSchemeSeed')), isNotEmpty);
  });

  test('o formulário do home importado antes com outro nome: o código da App passa ao nome antigo', () {
    const code = "import 'form_exemplo2.dart';\n  hostHome.form = TFormExemplo2();\n";
    final out = renameFormRefs(code, {'FormExemplo2': 'FormExemplo'});
    expect(out, contains("import 'form_exemplo.dart';"));
    expect(out, contains('hostHome.form = TFormExemplo();'));
  });

  test('renameFormRefs troca tudo num só varrimento: {A→B, B→C} nunca manda A para C', () {
    const code = "import 'form_a.dart';\nimport 'form_b.dart';\n  h1.form = TFormA();\n  h2.form = TFormB();\n";
    final out = renameFormRefs(code, {'FormA': 'FormB', 'FormB': 'FormC'});
    expect(out, contains("import 'form_b.dart';"));
    expect(out, contains("import 'form_c.dart';"));
    expect(out, contains('h1.form = TFormB();'));
    expect(out, contains('h2.form = TFormC();'));
  });

  group('o tema das Apps no projeto (condição 2)', () {
    RadProject proj() => RadProject(dir: '.', name: 'p', forms: ['Form1'], mainForm: 'Form1');

    test('um só tema pedido, num projeto sem tema: passa', () {
      final p = proj();
      final note = applyAppTheme(p, [
        {'seedColor': 'clTeal', 'themeMode': 'dark'},
        {'seedColor': 'clTeal', 'themeMode': 'dark'},
      ]);
      expect(p.seedColor, 'clTeal');
      expect(p.themeMode, 'dark');
      expect(note, contains('passou'));
    });

    test('temas diferentes entre Apps: nada passa, fica a nota', () {
      final p = proj();
      final note = applyAppTheme(p, [
        {'themeMode': 'dark'},
        {'themeMode': 'light'},
      ]);
      expect(p.themeMode, 'system');
      expect(note, contains('diferentes'));
    });

    test('um projeto que já tem tema fica com o dele', () {
      final p = proj()..seedColor = 'clRed';
      final note = applyAppTheme(p, [
        {'seedColor': 'clTeal'},
      ]);
      expect(p.seedColor, 'clRed');
      expect(note, contains('já tem'));
    });

    test('sem temas pedidos, nada a dizer', () {
      expect(applyAppTheme(proj(), const []), isNull);
    });
  });

  test('fica no host: routes, home com argumentos, home que não é ecrã do ficheiro, e o ciclo', () {
    for (final app in [
      "MaterialApp(routes: {'/': (_) => const Exemplo()})",
      "MaterialApp(home: Exemplo(key: UniqueKey()))",
      'MaterialApp(home: const Placeholder())',
      'const MaterialApp(home: ExemploApp())',
    ]) {
      final s = _app(app);
      expect(s.form.descendants.where((c) => c.type == 'TFormHost'), isEmpty, reason: app);
    }
  });
}
