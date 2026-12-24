// O runtime não exporta nomes de topo genéricos: um projeto que defina um nome igual ao de um do
// runtime deixa de compilar (ambiguous_import). As datas por extenso são `formatDateTime` (o
// FormatDateTime do Delphi) e a classe `TDateFormats`.
import 'dart:io';

import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

final _type = RegExp(
  r'^(?:abstract\s+|sealed\s+|final\s+|base\s+|interface\s+|mixin\s+)*(?:class|enum|typedef)\s+(\w+)',
  multiLine: true,
);
final _mixin = RegExp(r'^mixin\s+(\w+)', multiLine: true);
final _ext = RegExp(r'^extension\s+(?:type\s+)?(\w+)\s*(?:<[^>]*>)?\s*(?:on|\()', multiLine: true);
final _func = RegExp(
  r'^(?!(?:import|export|part|library|class|enum|typedef|extension|mixin|abstract|sealed|final|const|var|late|base|interface|return|if|for|while|switch|else|static)\b)(?:[\w<>?,.\[\]]+\s+)+(\w+)\s*(?:<[^>]*>)?\s*\(',
  multiLine: true,
);
final _var = RegExp(r'^(?:final|const|var|late)\s+(?:[\w<>?,.\[\] ]+?\s+)?(\w+)\s*(?:=|;)', multiLine: true);

/// Os nomes públicos de topo que o texto de um ficheiro .dart declara (o código está formatado: a
/// declaração começa na coluna 0).
Set<String> topLevelNames(String source) => {
  for (final r in [_type, _mixin, _ext, _func, _var])
    for (final m in r.allMatches(source))
      if (!m[1]!.startsWith('_')) m[1]!,
};

void main() {
  final runtime = <String, Set<String>>{
    for (final f in Directory('lib/runtime').listSync().whereType<File>())
      if (f.path.endsWith('.dart')) f.path.replaceAll(r'\', '/'): topLevelNames(f.readAsStringSync()),
  };
  final all = {for (final s in runtime.values) ...s};

  test('o detetor de nomes de topo vê o que se espera (senão o teste não prova nada)', () {
    expect(all, containsAll(['showMessage', 'dateToStr', 'confirmDlg', 'TForm']));
    expect(topLevelNames('String formatDate(DateTime t) => x;\nclass TFoo {}\nconst k = 1;\n  void dentro() {}\n'),
        {'formatDate', 'TFoo', 'k'});
  });

  test('o runtime não exporta nomes genéricos das datas: formatDate, dateLong, dateWithWeekday, dateShort', () {
    for (final nome in ['formatDate', 'dateLong', 'dateWithWeekday', 'dateShort']) {
      expect(all, isNot(contains(nome)), reason: nome);
    }
    expect(all, containsAll(['formatDateTime', 'TDateFormats']));
  });

  test('o dateToStr de sempre, e as datas por extenso pelo novo nome', () {
    final t = DateTime(2026, 12, 9);
    expect(dateToStr(t), '09/12/2026');
    expect(formatDateTime(t, TDateFormats.long, const Locale('pt')), '9 de dezembro de 2026');
    expect(formatDateTime(t, TDateFormats.weekday, const Locale('pt')), 'Quarta-feira, 9 de dezembro');
    expect(formatDateTime(t, TDateFormats.short, const Locale('pt')), '9 DEZ');
    expect(formatDateTime(t, null, const Locale('en')), 'December 9, 2026');
  });
}
