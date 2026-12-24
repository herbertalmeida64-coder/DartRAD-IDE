// Compatibilidade com projetos Flutter feitos fora do DartRAD: modo adotado,
// formulários DartRAD dentro de uma app Flutter e widgets de fora num TWidgetHost.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('adotar um projeto Flutter: cria o .radproj e não toca no main.dart nem nas fontes', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_adotar');
    addTearDown(() => tmp.delete(recursive: true));
    const pubspec = 'name: minha_app\n\ndependencies:\n  flutter:\n    sdk: flutter\n\nflutter:\n  uses-material-design: true\n';
    const mainDart = "import 'package:flutter/material.dart';\nvoid main() => runApp(const MaterialApp(home: Text('A minha app')));\n";
    File('${tmp.path}/pubspec.yaml').writeAsStringSync(pubspec);
    File('${tmp.path}/lib/main.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync(mainDart);
    File('${tmp.path}/assets/fonts/Geist-Variable.ttf')
      ..createSync(recursive: true)
      ..writeAsStringSync('x');

    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    expect(proj.name, 'MinhaApp');
    expect(proj.adopted, isTrue);
    expect(File('${tmp.path}/MinhaApp.radproj').readAsStringSync(), contains('"adopted": true'));
    expect(File('${tmp.path}/lib/forms/form1.rform').existsSync(), isTrue);
    expect(File('${tmp.path}/lib/forms/form1.dart').existsSync(), isTrue);
    expect(File('${tmp.path}/lib/rad/dartrad.dart').readAsStringSync(), '// runtime');
    expect(File('${tmp.path}/lib/main.dart').readAsStringSync(), mainDart, reason: 'o main.dart é do programador');
    expect(File('${tmp.path}/pubspec.yaml').readAsStringSync(), pubspec, reason: 'nem as fontes nem nada no pubspec');

    await io.saveProject(proj, forms);
    expect(File('${tmp.path}/lib/main.dart').readAsStringSync(), mainDart);

    // Voltar a abrir a pasta abre o .radproj que já lá está.
    final (again, _) = await io.adoptProject(tmp.path);
    expect(again.file, proj.file);
    expect(again.adopted, isTrue);

    expect(() => io.adoptProject(Directory.systemTemp.path), throwsA(isA<RadError>()));
  });

  test('TWidgetHost com WidgetCode: builder e imports no código gerado', () {
    final g = generateFormBase(CompModel.fromJson({
      'type': 'TForm',
      'name': 'Form1',
      'children': [
        {
          'type': 'TWidgetHost',
          'name': 'HostChart',
          'props': {
            'WidgetCode': 'SalesChart(year: 2026)',
            'Imports': ['package:minha_app/widgets/sales_chart.dart', "import '../screens/x.dart';", ''],
          },
        },
      ],
    }));
    expect(g, contains("import 'package:minha_app/widgets/sales_chart.dart';"));
    expect(g, contains("import '../screens/x.dart';"));
    expect(g, contains('hostChart.builder = (context) => SalesChart(year: 2026);'));
    expect(widgetHostImport("'package:a/b.dart';"), "import 'package:a/b.dart';");
  });

  testWidgets('um formulário DartRAD dentro de uma app Flutter normal (widget() + radNavigatorKey)', (tester) async {
    final f = TForm()..titleBar = false;
    f.add(TButton()
      ..caption = 'Olá'
      ..width = 100
      ..onClick = (_) => showMessage('Dentro da app de fora'));
    await tester.pumpWidget(MaterialApp(
      navigatorKey: radNavigatorKey,
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => f.widget())),
            child: const Text('Abrir o ecrã DartRAD'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Abrir o ecrã DartRAD'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Olá'));
    await tester.pumpAndSettle();
    expect(find.text('Dentro da app de fora'), findsOneWidget);
  });
}
