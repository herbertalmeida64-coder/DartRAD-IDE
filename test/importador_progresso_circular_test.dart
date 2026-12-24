// m4-importador-1-3-22: o CircularProgressIndicator convertido dava um TProgressBar linear de 200 × 8 (no
// material_ui (progress_indicator/circular_progress_indicator.0), o original mede 36 px e o convertido 8). O runtime já tem o modo circular (TProgressBar.Circular,
// 0cb99c69: sem Width nem Height mede 36 × 36). O conversor passa a escolher o modo circular quando o original é
// circular; o LinearProgressIndicator fica como estava.
@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

Iterable<CompModel> _todos(CompModel c) sync* {
  yield c;
  for (final k in c.children) {
    yield* _todos(k);
  }
}

CompModel _barra(String widget) {
  final ecra = importFlutterSource('''
import 'package:flutter/material.dart';
class Exemplo extends StatelessWidget {
  const Exemplo({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(body: Column(children: [$widget]));
}
''').screens.single;
  final barras = _todos(ecra.form).where((c) => c.type == 'TProgressBar').toList();
  expect(barras, hasLength(1), reason: _todos(ecra.form).map((c) => '${c.type} ${c.name}').join('\n'));
  return barras.single;
}

void main() {
  test('CircularProgressIndicator sem valor: TProgressBar circular de 36 × 36, a correr', () {
    final b = _barra('const CircularProgressIndicator()');
    expect(b.prop('Circular'), true);
    expect(b.prop('Style'), 'pbMarquee');
    expect(b.prop('Width'), 36);
    expect(b.prop('Height'), 36);
  });

  test('CircularProgressIndicator com valor: circular, com a posição', () {
    final b = _barra('const CircularProgressIndicator(value: 0.4)');
    expect(b.prop('Circular'), true);
    expect(b.prop('Position'), 40);
    expect(b.prop('Width'), 36);
    expect(b.prop('Height'), 36);
  });

  test('LinearProgressIndicator continua linear (200 × 8)', () {
    final b = _barra('const LinearProgressIndicator()');
    expect(b.prop('Circular'), anyOf(isNull, false));
    expect(b.prop('Style'), 'pbMarquee');
    expect(b.prop('Width'), 200);
    expect(b.prop('Height'), 8);
  });

  // O caso medido: FormProgressIndicatorExample do material_ui (progress_indicator/circular_progress_indicator.0),
  // com um indicador determinado e outro a correr, os dois 36 px no original e 200 × 8 no convertido.
  test('material_ui circular_progress_indicator.0: os dois indicadores são circulares de 36 × 36', () {
    final fonte = File('test/fixtures/material_ui/circular_progress_indicator.0.dart.txt')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');
    final ecra = importFlutterSource(fonte).screens.firstWhere((s) => s.form.name == 'FormProgressIndicatorExample');
    final todos = _todos(ecra.form).toList();
    final barras = todos.where((c) => c.type == 'TProgressBar').toList();
    expect(barras, hasLength(2), reason: todos.map((c) => '${c.type} ${c.name}').join('\n'));
    for (final b in barras) {
      expect(b.prop('Circular'), true, reason: '${b.name}: ${b.props}');
      expect(b.prop('Width'), 36, reason: '${b.name}: ${b.props}');
      expect(b.prop('Height'), 36, reason: '${b.name}: ${b.props}');
    }
    expect(barras.last.prop('Style'), 'pbMarquee');
  });
}
