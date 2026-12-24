// TWindowTitle (unidade opcional "window"): o título da janela do sistema acompanha o
// Caption do formulário, em código e quando a língua muda.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> titles;

  setUp(() {
    titles = [];
    radWindowTitleSink = titles.add;
  });

  tearDown(() {
    radWindowTitleSink = null;
    Application.translate = null;
    Application.locale = null;
  });

  Future<void> show(WidgetTester tester, TForm f) async {
    await tester.pumpWidget(RadApp(title: 'App', form: f));
    await tester.pumpAndSettle();
  }

  testWidgets('ao abrir fica com o Caption do formulário e acompanha as mudanças em código', (tester) async {
    final f = TForm()..caption = 'Clientes';
    final w = f.add(TWindowTitle());
    await show(tester, f);
    expect(titles, ['Clientes']);

    f.caption = 'Clientes (3)';
    await tester.pumpAndSettle();
    expect(titles, ['Clientes', 'Clientes (3)']);

    // Outra propriedade do formulário não repete o título.
    f.color = clRed;
    await tester.pumpAndSettle();
    expect(titles.length, 2);

    // Title preenchido ganha ao Caption; vazio volta a segui-lo.
    w.title = 'Gestão';
    await tester.pumpAndSettle();
    expect(titles.last, 'Gestão');
    f.caption = 'Outra coisa';
    await tester.pumpAndSettle();
    expect(titles.last, 'Gestão');
    w.title = '';
    await tester.pumpAndSettle();
    expect(titles.last, 'Outra coisa');
  });

  testWidgets('quando a língua muda, o título passa para a tradução do Caption (CaptionKey)', (tester) async {
    const texts = {
      'pt': {'titulo': 'Definições'},
      'en': {'titulo': 'Settings'},
    };
    Application.translate = (k) => texts[Application.locale?.languageCode ?? 'pt']?[k];
    final f = TForm()
      ..caption = 'reserva'
      ..captionKey = 'titulo';
    f.add(TWindowTitle());
    await show(tester, f);
    expect(titles, ['Definições']);

    Application.locale = const Locale('en');
    await tester.pumpAndSettle();
    expect(titles.last, 'Settings');
    expect(titles.where((t) => t == 'Settings').length, 1, reason: 'uma mudança, um título');

    Application.locale = const Locale('pt');
    await tester.pumpAndSettle();
    expect(titles.last, 'Definições');
  });

  testWidgets('a tradução ligada só no OnCreate também chega ao título', (tester) async {
    final f = TForm()
      ..caption = 'reserva'
      ..captionKey = 'titulo';
    f.onCreate = (_) => Application.translate = (k) => k == 'titulo' ? 'Traduzido' : null;
    f.add(TWindowTitle());
    await show(tester, f);
    expect(titles.last, 'Traduzido');
  });

  testWidgets('um segundo formulário com TWindowTitle manda enquanto está aberto; ao fechar volta o primeiro', (
    tester,
  ) async {
    final f = TForm()..caption = 'Principal';
    f.add(TWindowTitle());
    await show(tester, f);
    final g = TForm()..caption = 'Ficha';
    g.add(TWindowTitle());
    g.show();
    await tester.pumpAndSettle();
    expect(titles, ['Principal', 'Ficha']);

    // O de baixo não se mete enquanto o de cima está aberto.
    f.caption = 'Principal 2';
    await tester.pumpAndSettle();
    expect(titles.last, 'Ficha');

    g.close();
    await tester.pumpAndSettle();
    expect(titles.last, 'Principal 2');
  });

  test('projeto: os dois ficheiros da unidade em lib/rad, o pacote ffi e o import no código', () async {
    expect(radMeta['TWindowTitle']?.unit, 'window');
    expect(radMeta['TWindowTitle']!.nonVisual, isTrue);
    final form = CompModel.fromJson({
      'type': 'TForm',
      'name': 'Form1',
      'children': [
        {
          'type': 'TWindowTitle',
          'name': 'WindowTitle1',
          'props': {'Title': 'Gestão'},
        },
      ],
    });
    final g = generateFormBase(form);
    expect(g, contains("import '../rad/dartrad_window.dart';"));
    expect(g, contains("..title = 'Gestão'"));

    final tmp = await Directory.systemTemp.createTemp('dartrad_window');
    addTearDown(() => tmp.delete(recursive: true));
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: x\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final proj = RadProject(dir: tmp.path, name: 'X', forms: ['Form1'], mainForm: 'Form1');
    final io = ProjectIO(FlutterTool('flutter'), '//', unitSources: ProjectIO.unitSourcesFrom('.'));
    await io.saveProject(proj, [(root: form, code: '')]);
    expect(File('${tmp.path}/pubspec.yaml').readAsStringSync(), contains('ffi: '));
    final main = File('${tmp.path}/lib/rad/dartrad_window.dart').readAsStringSync();
    expect(main, contains('class TWindowTitle'));
    // Para a web continuar a compilar, o dart:ffi só pode estar no ficheiro do Windows.
    expect(main, isNot(contains("'dart:ffi'")));
    expect(main, isNot(contains("'dart:io'")));
    expect(File('${tmp.path}/lib/rad/dartrad_window_win.dart').readAsStringSync(), contains("'dart:ffi'"));
  });

  test('sem o código de um ficheiro extra da unidade, gravar diz qual falta', () async {
    final form = CompModel.fromJson({
      'type': 'TForm',
      'name': 'Form1',
      'children': [
        {'type': 'TWindowTitle', 'name': 'WindowTitle1'},
      ],
    });
    final tmp = await Directory.systemTemp.createTemp('dartrad_window');
    addTearDown(() => tmp.delete(recursive: true));
    File('${tmp.path}/pubspec.yaml').writeAsStringSync('name: x\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final proj = RadProject(dir: tmp.path, name: 'X', forms: ['Form1'], mainForm: 'Form1');
    final io = ProjectIO(FlutterTool('flutter'), '//', unitSources: {'window': '// só o principal'});
    await expectLater(
      io.saveProject(proj, [(root: form, code: '')]),
      throwsA(isA<RadError>().having((e) => '$e', 'mensagem', contains('dartrad_window_win.dart'))),
    );
  });
}
