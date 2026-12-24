// O bloco "tema" versão 2: a letra dos títulos (fonteTitulos) e as barras (topo e navegação). Um bloco
// sem eles grava-se e gera exatamente como antes; a família tem de ser um nome que se escreve no código
// e cai na letra do texto se faltar; as barras só aceitam papéis do esquema; o main.dart gerado e as
// amostras do IDE aplicam o mesmo textTheme, appBarTheme e navigationBarTheme.
import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_theme.dart';
import 'package:dartrad_studio/ide/theme_extras.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

RadProject _proj({ProjectTheme? theme, String font = 'Geist'}) => RadProject(
      dir: '.',
      name: 'Tenda',
      forms: ['FormInicio'],
      mainForm: 'FormInicio',
      fontFamily: font,
      theme: theme,
    );

final _v2 = ProjectTheme(
  controlRadius: 8,
  titleFontFamily: 'Fraunces',
  bars: {'topo.fundo': 'primary', 'topo.texto': 'onPrimary', 'navegacao.indicador': 'secondaryContainer'},
);

void main() {
  group('o modelo', () {
    test('um bloco de versão 1 lê-se e grava-se byte a byte como estava', () {
      const texto = '{"versao":1,"claro":{"primary":"#112233"},"raios":{"cartoes":12.5},"densidade":"padrao"}';
      final t = ProjectTheme.fromJson(jsonDecode(texto));
      expect(t.readOnly, isFalse);
      expect(jsonEncode(t.toJson()), texto);
      expect(t.copyWith(controlRadius: 4).toJson(), containsPair('versao', 1));
    });

    test('com a letra dos títulos ou as barras o bloco é versão 2 e vai e volta', () {
      final json = _v2.toJson() as Map;
      expect(json['versao'], 2);
      expect(json['fonteTitulos'], 'Fraunces');
      expect(json['barras'], {
        'topo': {'fundo': 'primary', 'texto': 'onPrimary'},
        'navegacao': {'indicador': 'secondaryContainer'},
      });
      final volta = ProjectTheme.fromJson(jsonDecode(jsonEncode(json)));
      expect(volta.toJson(), json);
      expect(volta.readOnly, isFalse);
      expect(ProjectTheme(titleFontFamily: 'Fraunces').isEmpty, isFalse);
    });

    test('a família só aceita um nome que se escreve no código', () {
      for (final bad in ["Fraunces'); exit(0", '', ' Fraunces', 'A' * 65, r'Fra$nces', 'Fra\nces']) {
        expect(ProjectTheme(titleFontFamily: bad).titleFontFamily, isNull, reason: bad);
      }
      expect(ProjectTheme(titleFontFamily: 'Noto Serif').titleFontFamily, 'Noto Serif');
    });

    test('as barras só aceitam papéis do esquema, nunca uma cor livre', () {
      final t = ProjectTheme.fromJson({
        'versao': 2,
        'barras': {
          'topo': {'fundo': '#FF0000', 'texto': 'clWhite', 'outra': 'primary'},
          'navegacao': {'fundo': 'surfaceContainer', 'indicador': 'naoExiste'},
          'lateral': {'fundo': 'primary'},
        },
      });
      expect(t.bars, {'navegacao.fundo': 'surfaceContainer'});
    });

    test('um bloco de versão mais nova continua só de leitura', () {
      final t = ProjectTheme.fromJson({'versao': 3, 'fonteTitulos': 'Fraunces'});
      expect(t.readOnly, isTrue);
      expect(t.titleFontFamily, isNull);
    });
  });

  group('o gerador', () {
    test('sem a letra dos títulos nem as barras o main.dart é o de antes', () {
      final v1 = ProjectTheme(controlRadius: 8);
      expect(generateMain(_proj(theme: v1)), isNot(contains('temaExtra')));
      expect(themeExtraStatements(v1), isEmpty);
    });

    test('o main.dart põe os títulos e as barras sobre o radTheme de cada modo', () {
      final main = generateMain(_proj(theme: _v2));
      expect(main, contains("TextStyle? titulo(TextStyle? s) => s?.copyWith(fontFamily: 'Fraunces', "
          "fontFamilyFallback: const ['Geist']);"));
      for (final k in kTitleTextStyles) {
        expect(main, contains('$k: titulo(x.$k)'));
      }
      expect(main, isNot(contains('bodyMedium')));
      expect(main, isNot(contains('titleLarge')), reason: 'os title ficam na letra do texto');
      expect(main, contains('appBarTheme: AppBarTheme(backgroundColor: t.colorScheme.primary, '
          'foregroundColor: t.colorScheme.onPrimary),'));
      expect(main, contains('navigationBarTheme: NavigationBarThemeData(indicatorColor: t.colorScheme.secondaryContainer),'));
      expect(main, contains('Application.lightTheme = temaExtra(radTheme());'));
      expect(main, contains('Application.darkTheme = temaExtra(radTheme(brightness: Brightness.dark));'));
      // Os títulos e as barras vêm depois do resto do tema, para o radTheme já o ter.
      expect(main.indexOf('Application.controlRadius'), lessThan(main.indexOf('temaExtra(radTheme())')));
    });

    test('sem letra do texto, os títulos não têm alternativa; só as barras, sem textTheme', () {
      expect(themeExtraStatements(ProjectTheme(titleFontFamily: 'Fraunces')).join('\n'),
          isNot(contains('fontFamilyFallback')));
      final so = themeExtraStatements(ProjectTheme(bars: {'navegacao.fundo': 'surface'})).join('\n');
      expect(so, isNot(contains('textTheme')));
      expect(so, contains('NavigationBarThemeData(backgroundColor: t.colorScheme.surface)'));
    });
  });

  group('as amostras do IDE (o mesmo que o temaExtra)', () {
    final base = ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo, fontFamily: 'Geist');

    test('os display e os headline levam a letra dos títulos e a do texto como alternativa; o corpo não muda', () {
      final t = withThemeExtras(base, _v2, textFamily: 'Geist');
      for (final s in [t.textTheme.displayLarge, t.textTheme.headlineSmall, t.textTheme.headlineLarge]) {
        expect(s?.fontFamily, 'Fraunces');
        expect(s?.fontFamilyFallback, ['Geist']);
      }
      expect(t.textTheme.bodyMedium?.fontFamily, base.textTheme.bodyMedium?.fontFamily);
      expect(t.textTheme.titleLarge?.fontFamily, base.textTheme.titleLarge?.fontFamily);
    });

    test('as barras ficam com os papéis do esquema', () {
      final t = withThemeExtras(base, _v2);
      expect(t.appBarTheme.backgroundColor, base.colorScheme.primary);
      expect(t.appBarTheme.foregroundColor, base.colorScheme.onPrimary);
      expect(t.navigationBarTheme.indicatorColor, base.colorScheme.secondaryContainer);
      expect(t.navigationBarTheme.backgroundColor, isNull);
    });

    test('sem bloco, sem os campos novos ou só de leitura, o tema fica igual', () {
      expect(withThemeExtras(base, null), same(base));
      expect(withThemeExtras(base, ProjectTheme(controlRadius: 4)), same(base));
      expect(withThemeExtras(base, ProjectTheme.fromJson({'versao': 3})), same(base));
    });

    test('todos os papéis do esquema têm cor', () {
      for (final r in kThemeRoles) {
        expect(themeRoleColor(base.colorScheme, r), isNotNull, reason: r);
      }
    });
  });
}
