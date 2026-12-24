// A letra dos títulos e as barras do bloco "tema" aplicadas a um ThemeData, para as amostras do diálogo
// do tema. Na app gerada faz o mesmo o temaExtra do main.dart (themeExtraStatements, no codegen): os
// testes comparam os dois.
import 'package:flutter/material.dart';

import '../core/project_theme.dart';
import '../runtime/dartrad.dart' show TThemeColor;

/// [t] com a letra dos títulos de [b] nos estilos display e headline (com a do texto, [textFamily], como alternativa) e as barras
/// pintadas com os papéis de [b]. Sem nenhum dos dois, [t] tal e qual.
ThemeData withThemeExtras(ThemeData t, ProjectTheme? b, {String textFamily = ''}) {
  if (b == null || b.readOnly) return t;
  final family = b.titleFontFamily;
  final bars = b.bars;
  if (family == null && bars.isEmpty) return t;
  final fallback = textFamily.isEmpty || textFamily == family ? null : [textFamily];
  TextStyle? title(TextStyle? s) => s?.copyWith(fontFamily: family, fontFamilyFallback: fallback);
  final x = t.textTheme;
  Color? role(String slot) => switch (bars[slot]) {
        final r? => themeRoleColor(t.colorScheme, r),
        null => null,
      };
  bool has(String bar) => bars.keys.any((k) => k.startsWith('$bar.'));
  return t.copyWith(
    textTheme: family == null
        ? null
        : x.copyWith(
            displayLarge: title(x.displayLarge),
            displayMedium: title(x.displayMedium),
            displaySmall: title(x.displaySmall),
            headlineLarge: title(x.headlineLarge),
            headlineMedium: title(x.headlineMedium),
            headlineSmall: title(x.headlineSmall),
          ),
    appBarTheme: has('topo')
        ? AppBarTheme(backgroundColor: role('topo.fundo'), foregroundColor: role('topo.texto'))
        : null,
    navigationBarTheme: has('navegacao')
        ? NavigationBarThemeData(backgroundColor: role('navegacao.fundo'), indicatorColor: role('navegacao.indicador'))
        : null,
  );
}

/// A cor do papel [role] ([kThemeRoles]) em [s]; null se o papel não existe.
Color? themeRoleColor(ColorScheme s, String role) =>
    kThemeRoles.contains(role) ? TThemeColor(role).resolve(s) : null;
