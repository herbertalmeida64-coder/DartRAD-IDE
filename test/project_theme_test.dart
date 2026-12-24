// O bloco "tema" versionado do .radproj: lê-se e grava-se sem perder os 6 campos de hoje; sem ele o
// código gerado não muda; um bloco mais novo grava-se como veio; o runtime aplica papéis, cantos e
// densidade; e o tema.dart exportado nunca passa por cima do que o programador editou.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_theme.dart';
import 'package:dartrad_studio/core/theme_export.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

RadProject _proj({ProjectTheme? theme, String dir = '.'}) => RadProject(
      dir: dir,
      name: 'Tenda',
      forms: ['FormInicio'],
      mainForm: 'FormInicio',
      seedColor: '#336699',
      fontFamily: 'Inter',
      themeMode: 'dark',
      theme: theme,
    );

RadProject _volta(RadProject proj) =>
    RadProject.fromJson(proj.dir, jsonDecode(jsonEncode(proj.toJson())) as Map<String, Object?>);

final _completo = ProjectTheme(
  light: {'primary': '#112233', 'surface': 'clWhite'},
  dark: {'primary': '#AABBCC'},
  controlRadius: 4,
  cardRadius: 12.5,
  dialogRadius: 28,
  density: 'padrao',
);

void _limpar() {
  Application.seedColor = null;
  Application.lightColors = null;
  Application.darkColors = null;
  Application.controlRadius = null;
  Application.cardRadius = null;
  Application.dialogRadius = null;
  Application.density = null;
}

void main() {
  tearDown(_limpar);

  group('o .radproj', () {
    test('sem o bloco não há chave "tema" e o main.dart é o de sempre; um bloco vazio também', () {
      expect(_proj().toJson().containsKey('tema'), isFalse);
      expect(_volta(_proj()).theme, isNull);
      expect(generateMain(_proj(theme: ProjectTheme())), generateMain(_proj()));
      expect(generateMain(_proj()), isNot(contains('lightColors')));
    });

    test('o bloco vai e volta, e os 6 campos ficam onde estavam', () {
      final volta = _volta(_proj(theme: _completo));
      expect(volta.theme!.toJson(), _completo.toJson());
      expect(volta.theme!.readOnly, isFalse);
      expect((volta.seedColor, volta.fontFamily, volta.themeMode), ('#336699', 'Inter', 'dark'));
      expect(volta.toJson()['theme'], _proj().toJson()['theme']);
      expect((volta.toJson()['tema'] as Map)['versao'], 1);
    });

    test('um bloco mais novo (ou que não se entende) grava-se como veio e não se muda', () {
      for (final bloco in <Object>[
        {'versao': 3, 'claro': {'primary': '#112233'}, 'novidade': [1, 2]},
        {'claro': {'primary': '#112233'}},
        'texto',
      ]) {
        final json = {..._proj().toJson(), 'tema': bloco};
        final proj = RadProject.fromJson('.', jsonDecode(jsonEncode(json)) as Map<String, Object?>);
        expect(proj.theme!.readOnly, isTrue, reason: '$bloco');
        expect(proj.theme!.copyWith(cardRadius: 3).toJson(), bloco);
        expect(proj.toJson()['tema'], bloco);
        expect(generateMain(proj), generateMain(_proj()));
      }
    });

    test('o que não é válido fica de fora: cores, papéis, raios e densidade', () {
      final t = ProjectTheme.fromJson({
        'versao': 1,
        'claro': {'primary': '#112233); exit(0', 'naoExiste': '#112233', 'secondary': 7, 'error': '#FF112233'},
        'raios': {'controlos': -1, 'cartoes': 1000, 'dialogos': 'x'},
        'densidade': 'enorme',
      });
      expect(t.light, {'error': '#FF112233'});
      expect((t.controlRadius, t.cardRadius, t.dialogRadius, t.density), (null, 64.0, null, null));
    });
  });

  group('o código gerado', () {
    test('o main.dart aplica os papéis por modo, os cantos e a densidade', () {
      final main = generateMain(_proj(theme: _completo));
      expect(main, contains('Application.lightColors = (c) => c.copyWith('));
      expect(main, contains('primary: const Color(0xFF112233),'));
      expect(main, contains('surface: clWhite,'));
      expect(main, contains('Application.darkColors = (c) => c.copyWith('));
      expect(main, contains('Application.controlRadius = 4;'));
      expect(main, contains('Application.cardRadius = 12.5;'));
      expect(main, contains('Application.density = VisualDensity.standard;'));
    });

    test('um nome do tema ou uma cor que não existe não entram no código', () {
      final main = generateMain(_proj(theme: ProjectTheme(light: {'primary': 'clPrimary', 'onPrimary': 'clInventada'})));
      expect(main, isNot(contains('lightColors')));
    });
  });

  group('o runtime', () {
    test('sem nada o radTheme é o de sempre', () {
      final t = radTheme();
      expect(t.visualDensity, VisualDensity.compact);
      expect(t.cardTheme.shape, isNull);
      expect(t.filledButtonTheme.style, isNull);
    });

    test('papéis por modo sobre a semente, cantos e densidade', () {
      Application.seedColor = const Color(0xFF336699);
      final escuroAntes = radTheme(brightness: Brightness.dark).colorScheme.primary;
      Application.lightColors = (c) => c.copyWith(primary: const Color(0xFF112233));
      Application.cardRadius = 3;
      Application.dialogRadius = 5;
      Application.controlRadius = 2;
      Application.density = VisualDensity.comfortable;
      final t = radTheme();
      expect(t.colorScheme.primary, const Color(0xFF112233));
      expect(radTheme(brightness: Brightness.dark).colorScheme.primary, escuroAntes);
      expect(t.visualDensity, VisualDensity.comfortable);
      expect((t.cardTheme.shape as RoundedRectangleBorder).borderRadius, BorderRadius.circular(3));
      expect((t.dialogTheme.shape as RoundedRectangleBorder).borderRadius, BorderRadius.circular(5));
      expect(
        (t.filledButtonTheme.style!.shape!.resolve({}) as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(2),
      );
    });

    testWidgets('o TButton e o TEdit leem o tema', (tester) async {
      Application.controlRadius = 3;
      final f = TForm()..titleBar = false;
      f.add(TButton()..setBounds(10, 10, 120, 40));
      f.add(TEdit()..setBounds(10, 60, 200, 48));
      await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
      await tester.pumpAndSettle();
      final botao = tester.widget<Material>(
        find.descendant(of: find.byWidgetPredicate((w) => w is ButtonStyleButton), matching: find.byType(Material)),
      );
      expect((botao.shape! as RoundedRectangleBorder).borderRadius, BorderRadius.circular(3));
      final campo = tester.widget<InputDecorator>(find.byType(InputDecorator));
      final borda = campo.decoration.border! as OutlineInputBorder;
      expect(borda.borderRadius, BorderRadius.circular(3));
    });
  });

  group('exportar o tema.dart', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('rad_tema'));
    tearDown(() => tmp.deleteSync(recursive: true));

    test('escreve, volta a escrever por cima do que é seu e nunca por cima do editado', () {
      final primeiro = exportThemeDart(_proj(theme: _completo, dir: tmp.path));
      expect(primeiro.written, isTrue);
      final file = File(p.join(tmp.path, 'lib', 'app', 'tema.dart'));
      expect(file.readAsStringSync(), contains('ThemeData temaDoProjeto(Brightness brightness)'));
      // O git pode trocar as mudanças de linha: continua a ser o nosso.
      file.writeAsStringSync(file.readAsStringSync().replaceAll('\n', '\r\n'));
      expect(exportThemeDart(_proj(dir: tmp.path)).written, isTrue);
      final editado = '${file.readAsStringSync()}// à mão\n';
      file.writeAsStringSync(editado);
      final recusado = exportThemeDart(_proj(theme: _completo, dir: tmp.path));
      expect(recusado.written, isFalse);
      expect(recusado.current, editado);
      expect(recusado.proposed, contains('lightColors'));
      expect(file.readAsStringSync(), editado);
    });

    test('um ficheiro que não saiu daqui fica como está', () {
      final file = File(p.join(tmp.path, 'lib', 'app', 'tema.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync('const meu = 1;\n');
      expect(exportThemeDart(_proj(dir: tmp.path)).written, isFalse);
      expect(file.readAsStringSync(), 'const meu = 1;\n');
    });
  });
}
