// m5-ide-1-4-44: com muitos formulários abertos (uma app real tem 31), a faixa dos separadores desliza com a roda simples,
// mantém o ativo à vista e tem um botão com a lista dos abertos. Nos dois estilos e com janelas estreitas.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _strip = find.byKey(const ValueKey('doc-tabs'));
final _list = find.byKey(const ValueKey('doc-tabs-list'));
Finder _item(String name) => find.byKey(ValueKey('doc-tabs-item-$name'));
Finder _fileItem(String rel) => find.byKey(ValueKey('doc-tabs-file-$rel'));
Finder _tab(String name) => find.descendant(of: _strip, matching: find.text(name));

String _unit(int n) => '${unitName('Form$n')}.dart';

StudioController _controller({int forms = 31, String dir = '.', StudioSettings? settings}) {
  final names = [for (var i = 1; i <= forms; i++) 'Form$i'];
  final ctl = StudioController(settings: settings ?? StudioSettings(), runtimeSource: '');
  addTearDown(ctl.dispose);
  ctl.loadInMemory(RadProject(dir: dir, name: 'App', forms: names, mainForm: 'Form1'), [
    for (final n in names) (root: newFormModel(n), code: initialUserUnit(n)),
  ]);
  return ctl;
}

Future<void> _open(WidgetTester t, StudioController ctl, {required String style, double width = 1540}) async {
  t.view.physicalSize = Size(width, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  ideStyle.value = style;
  await t.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
  await t.pumpAndSettle();
}

/// O nome do separador [name] está inteiro dentro da faixa.
void _expectInView(WidgetTester t, String name) {
  final strip = t.getRect(_strip), tab = t.getRect(_tab(name));
  expect(tab.left, greaterThanOrEqualTo(strip.left), reason: '$name cortado à esquerda');
  expect(tab.right, lessThanOrEqualTo(strip.right), reason: '$name cortado à direita');
}

bool _inView(WidgetTester t, String name) {
  final strip = t.getRect(_strip), tab = t.getRect(_tab(name));
  return tab.left >= strip.left && tab.right <= strip.right;
}

Future<void> _wheel(WidgetTester t, double dy) async {
  final mouse = TestPointer(7, PointerDeviceKind.mouse);
  await t.sendEventToBinding(mouse.hover(t.getCenter(_strip)));
  await t.sendEventToBinding(mouse.scroll(Offset(0, dy)));
  await t.sendEventToBinding(mouse.removePointer());
  await t.pumpAndSettle();
}

void main() {
  tearDown(() {
    ideStyle.value = 'classic';
    ideLanguage.value = 'pt';
  });

  for (final style in ['classic', 'modern']) {
    for (final width in [1000.0, 1540.0]) {
      testWidgets('$style, $width px: o separador ativo está à vista ao abrir e ao mudar', (t) async {
        final ctl = _controller();
        ctl.activate(ctl.docs.last);
        await _open(t, ctl, style: style, width: width);
        _expectInView(t, _unit(31));

        for (final n in [1, 16, 30, 2]) {
          ctl.activate(ctl.docs[n - 1]);
          await t.pumpAndSettle();
          _expectInView(t, _unit(n));
        }
      });
    }

    testWidgets('$style: o separador ativo continua à vista ao estreitar e alargar a janela', (t) async {
      final ctl = _controller();
      await _open(t, ctl, style: style, width: 2400);
      ctl.activate(ctl.docs[7]);
      await t.pumpAndSettle();
      _expectInView(t, _unit(8));
      for (final width in [1540.0, 1000.0, 2400.0]) {
        t.view.physicalSize = Size(width, 1000);
        await t.pumpAndSettle();
        _expectInView(t, _unit(8));
      }
    });

    testWidgets('$style: a marca «por gravar» não deixa o separador ativo cortado', (t) async {
      final ctl = _controller();
      await _open(t, ctl, style: style);
      ctl.activate(ctl.docs[19]); // vem da esquerda: fica encostado ao fim da faixa
      await t.pumpAndSettle();
      final tab = find.ancestor(of: _tab(_unit(20)), matching: find.byType(InkWell)).first;
      final width = t.getSize(tab).width;

      ctl.active!.formDirty = true;
      ctl.select(ctl.active!.root);
      await t.pumpAndSettle();
      expect(t.getSize(tab).width, greaterThan(width));
      expect(t.getRect(tab).right, lessThanOrEqualTo(t.getRect(_strip).right + 0.01));
    });

    testWidgets('$style: a roda simples desliza a faixa, e ela não volta atrás sozinha', (t) async {
      final ctl = _controller();
      await _open(t, ctl, style: style);
      expect(_inView(t, _unit(1)), isTrue);

      await _wheel(t, 400);
      expect(_inView(t, _unit(1)), isFalse);

      // Uma mudança que não troca de separador redesenha o IDE, mas não mexe na faixa.
      final before = t.getTopLeft(_tab(_unit(1)));
      ctl.select(ctl.active!.root);
      await t.pumpAndSettle();
      expect(t.getTopLeft(_tab(_unit(1))), before);

      await _wheel(t, -10000);
      expect(_inView(t, _unit(1)), isTrue);
      await _wheel(t, 100000);
      expect(_inView(t, _unit(31)), isTrue);
    });

    testWidgets('$style: a lista leva ao formulário escolhido, também ao que já está ativo', (t) async {
      final ctl = _controller();
      await _open(t, ctl, style: style);
      await t.tap(_list);
      await t.pumpAndSettle();
      await t.ensureVisible(_item(_unit(20)));
      await t.pumpAndSettle();
      await t.tap(_item(_unit(20)));
      await t.pumpAndSettle();
      expect(ctl.active!.name, 'Form20');
      expect(_item(_unit(20)), findsNothing, reason: 'a lista fecha');
      _expectInView(t, _unit(20));

      // Longe do ativo com a roda: escolhê-lo na lista traz a faixa de volta.
      await _wheel(t, -100000);
      expect(_inView(t, _unit(20)), isFalse);
      await t.tap(_list);
      await t.pumpAndSettle();
      await t.tap(_item(_unit(20)));
      await t.pumpAndSettle();
      _expectInView(t, _unit(20));
    });

    testWidgets('$style: a lista abre, percorre-se e fecha só com o teclado', (t) async {
      final ctl = _controller();
      ctl.activate(ctl.docs[24]);
      await _open(t, ctl, style: style);
      final icon = find.descendant(of: _list, matching: find.byType(Icon));
      Focus.of(t.element(icon)).requestFocus();
      await t.pumpAndSettle();

      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(_item(_unit(25)), findsOneWidget);
      // Começa no ativo: uma seta para baixo é o seguinte.
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(ctl.active!.name, 'Form26');
      _expectInView(t, _unit(26));

      await t.tap(_list);
      await t.pumpAndSettle();
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pumpAndSettle();
      expect(_item(_unit(26)), findsNothing);
      expect(ctl.active!.name, 'Form26');
    });

    testWidgets('$style: os ficheiros abertos também estão na lista', (t) async {
      final dir = Directory.systemTemp.createTempSync('dartrad_separadores');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File(p.join(dir.path, 'pubspec.yaml'))..writeAsStringSync('name: app\n');
      final ctl = _controller(dir: dir.path);
      ctl.openFile(file.path);
      await _open(t, ctl, style: style);
      _expectInView(t, 'pubspec.yaml');

      ctl.activate(ctl.docs.first);
      await t.pumpAndSettle();
      await t.tap(_list);
      await t.pumpAndSettle();
      await t.ensureVisible(_fileItem('pubspec.yaml'));
      await t.pumpAndSettle();
      await t.tap(_fileItem('pubspec.yaml'));
      await t.pumpAndSettle();
      expect(ctl.activeFile?.name, 'pubspec.yaml');
      _expectInView(t, 'pubspec.yaml');
    });

    testWidgets('$style: com um só formulário não há lista', (t) async {
      await _open(t, _controller(forms: 1), style: style);
      expect(_strip, findsOneWidget);
      expect(_list, findsNothing);
    });
  }

  testWidgets('classic: com a coluna do editor muito estreita, a barra de alinhar dá lugar aos separadores', (t) async {
    final settings = StudioSettings()..layout['leftW'] = 560;
    final ctl = _controller(settings: settings);
    await _open(t, ctl, style: 'classic', width: 1000);
    expect(find.byIcon(Icons.align_horizontal_left), findsOneWidget);
    expect(find.byIcon(Icons.border_vertical), findsNothing);
    expect(t.getSize(_strip).width, greaterThan(140));
    ctl.activate(ctl.docs[12]);
    await t.pumpAndSettle();
    _expectInView(t, _unit(13));
  });

  testWidgets('a dica da lista está nas duas línguas', (t) async {
    final ctl = _controller();
    await _open(t, ctl, style: 'classic');
    expect(find.byTooltip('Separadores abertos (31)'), findsOneWidget);
    ideLanguage.value = 'en';
    ctl.select(ctl.active!.root);
    await t.pumpAndSettle();
    expect(find.byTooltip('Open tabs (31)'), findsOneWidget);
  });
}
