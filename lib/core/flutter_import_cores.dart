// m4-importador-1-2-17 (notas a rever até 1480): as constantes de cor da app. Um `static const grey1 =
// Color(0xFFF2F2F2);` numa classe (o AppColors do compass_app) é uma cor fixa: o índice guarda-a como
// `AppColors.grey1#argb` (o valor ARGB, exato num double), ao lado das constantes numéricas ([numericConsts]), e o
// [_Converter.color] converte `AppColors.grey1` nela, em vez de deixar a nota «Cor … não convertida».
part of 'flutter_import.dart';

/// As constantes de cor das classes de [source]: `<Classe>.<nome>#argb` → o valor ARGB. Só `static const` com um
/// `Color(0x…)` escrito; o resto (final, outra constante, um ColorScheme) fica de fora.
Map<String, double> appColorConsts(String source) {
  if (!source.contains('static const') || !source.contains('Color(')) return const {};
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final out = <String, double>{};
  for (final c in unit.declarations.whereType<ClassDeclaration>()) {
    final cls = c.namePart.typeName.lexeme;
    for (final f in c.body.members.whereType<FieldDeclaration>()) {
      if (!f.isStatic || !f.fields.isConst) continue;
      for (final v in f.fields.variables) {
        final init = v.initializer;
        final call = init == null ? null : _call(init);
        if (call == null || call.$1 != 'Color' || call.$2 != null || call.$3.arguments.length != 1) continue;
        final value = call.$3.arguments.single;
        final argb = value is IntegerLiteral ? value.value : null;
        // (só uma cor de 32 bits: um Color(0xFFFFFFFFFFFF) dava '#FFFFFFFFFFFF', que não é cor; LOW da Segurança no
        // 10f5b7ef)
        if (argb != null && argb >= 0 && argb <= 0xFFFFFFFF) out['$cls.${v.name.lexeme}#argb'] = argb.toDouble();
      }
    }
  }
  return out;
}
