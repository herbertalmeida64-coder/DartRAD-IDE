// Navegação entre formulários (close + show, replaceWith, TFormHost), lista
// reordenável e as unidades opcionais "files" e "recorder".
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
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

void main() {
  testWidgets('close(); TOutro().show(); seguidos não deixam o velho por baixo', (tester) async {
    final lista = _page('Lista de estudos');
    final login = _page('Entrar', onButton: (f) {
      f.close();
      lista.show();
    });
    final porta = _page('Porta', onButton: (_) => login.show());
    await tester.pumpWidget(RadApp(title: 'T', form: porta));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Entrar'), findsOneWidget);
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Lista de estudos'), findsOneWidget);

    // Voltar atrás: deve ir para a Porta, não para o login.
    radNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Porta'), findsOneWidget);
    expect(find.text('Entrar', skipOffstage: false), findsNothing);
  });

  testWidgets('replaceWith troca o formulário; num TFormHost o close() não fecha a concha', (tester) async {
    final destino = _page('Estudos');
    final login = _page('Entrar', onButton: (f) => f.replaceWith(destino));
    final porta = _page('Porta', onButton: (_) => login.show());
    await tester.pumpWidget(RadApp(title: 'T', form: porta));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Estudos'), findsOneWidget);
    radNavigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Porta'), findsOneWidget, reason: 'o login foi substituído');

    final dentro = _page('Ecrã embutido', onButton: (f) => f.close());
    final shell = TForm()..titleBar = false;
    shell.add(TFormHost()..align = TAlign.alClient).form = dentro;
    await tester.pumpWidget(RadApp(title: 'T2', form: shell));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Ecrã embutido'), findsOneWidget);
  });

  testWidgets('TListView reordenável: a ordem nova fica nos itens e o OnReorder diz o que mudou', (tester) async {
    final f = TForm()..titleBar = false;
    final list = f.add(TListView()
      ..reorderable = true
      ..align = TAlign.alClient);
    list.items = [for (final t in ['Introdução', 'Leitura', 'Oração']) TListItem(title: t, data: t)];
    final moves = <(int, int)>[];
    list.onReorder = (s) => moves.add((list.reorderFrom, list.reorderTo));
    await tester.pumpWidget(MaterialApp(home: TFormView(form: f)));
    await tester.pumpAndSettle();
    expect(find.byType(ReorderableListView), findsOneWidget);
    tester.widget<ReorderableListView>(find.byType(ReorderableListView)).onReorderItem!(0, 2);
    await tester.pumpAndSettle();
    expect([for (final i in list.items) i.title], ['Leitura', 'Oração', 'Introdução']);
    expect(moves, [(0, 2)]);
  });

  test('unidades files e recorder: import no código e pacotes no pubspec', () async {
    final form = CompModel.fromJson({
      'type': 'TForm',
      'name': 'FormEditor',
      'children': [
        {'type': 'TOpenDialog', 'name': 'OpenCover', 'props': {'Filter': 'jpg;png'}},
        {'type': 'TAudioRecorder', 'name': 'RecorderVoice', 'props': {'MaxSeconds': 600}},
      ],
    });
    final g = generateFormBase(form);
    expect(g, contains("import '../rad/dartrad_files.dart';"));
    expect(g, contains("import '../rad/dartrad_recorder.dart';"));
    expect(g, contains("..filter = 'jpg;png'"));
    expect(g, contains('..maxSeconds = 600'));

    final tmp = await Directory.systemTemp.createTemp('dartrad_units');
    addTearDown(() => tmp.delete(recursive: true));
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: x\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final proj = RadProject(dir: tmp.path, name: 'X', forms: ['FormEditor'], mainForm: 'FormEditor');
    final io = ProjectIO(FlutterTool('flutter'), '//', unitSources: ProjectIO.unitSourcesFrom('.'));
    await io.saveProject(proj, [(root: form, code: '')]);
    final pub = File('${tmp.path}/pubspec.yaml').readAsStringSync();
    expect(pub, contains('file_picker: ^13.3.3'));
    expect(pub, contains('record: ^7.2.0'));
    expect(pub, isNot(contains('just_audio')));
    expect(File('${tmp.path}/lib/rad/dartrad_files.dart').readAsStringSync(), contains('class TOpenDialog'));
    expect(File('${tmp.path}/lib/rad/dartrad_recorder.dart').readAsStringSync(), contains('class TAudioRecorder'));
  });
}
