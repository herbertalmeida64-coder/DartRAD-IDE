// A imagem de fundo do TPanel e do TFlowPanel (exceção de fidelidade G, fecha a m4-importador-1-1-1):
// BackgroundPicture (o mesmo tipo da Picture do TImage) e BackgroundFit (o TImageFit do TImage),
// desenhada por baixo dos filhos. Serve o Importador, que converte o Stack de duas camadas "imagem que
// enche + conteúdo, sem Positioned". Por omissão vazia: nenhum projeto existente muda, byte a byte.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/ui/designer.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Future<void> _mostra(WidgetTester tester, TControl c) async {
  await tester.pumpWidget(MaterialApp(
    home: Material(child: Center(child: SizedBox(width: 200, height: 120, child: Builder(builder: c.build)))),
  ));
  await tester.pump();
}

/// A imagem de fundo desenhada (a DecorationImage de uma caixa), ou null.
DecorationImage? _fundo(WidgetTester tester) {
  for (final b in tester.widgetList<DecoratedBox>(find.byType(DecoratedBox))) {
    final d = b.decoration;
    if (d is BoxDecoration && d.image != null) return d.image;
  }
  return null;
}

CompModel _form(String type, Map<String, Object?> props) {
  final f = newFormModel('Form1');
  final c = CompModel(type: type, name: 'P1')..props.addAll(props);
  f.children.add(c);
  c.parent = f;
  return f;
}

void main() {
  group('runtime', () {
    testWidgets('por omissão: sem imagem de fundo, como sempre', (tester) async {
      final pn = TPanel()..color = const Color(0xFFEEEEEE);
      expect(pn.backgroundPicture, '');
      expect(pn.backgroundFit, TImageFit.ifCover);
      await _mostra(tester, pn);
      expect(_fundo(tester), isNull);
    });

    testWidgets('com BackgroundPicture: a imagem por baixo dos filhos, com o fit (ifCover por omissão)', (tester) async {
      final fp = TFlowPanel()..backgroundPicture = 'assets/images/fundo.png';
      fp.add(TLabel()..caption = 'Por cima');
      await _mostra(tester, fp);
      final img = _fundo(tester)!;
      expect((img.image as AssetImage).assetName, 'assets/images/fundo.png');
      expect(img.fit, BoxFit.cover);
      // Por baixo: a caixa com a imagem é um antepassado do texto (desenha-se antes dele).
      final caixa = find.byWidgetPredicate(
          (w) => w is DecoratedBox && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).image != null);
      expect(find.descendant(of: caixa, matching: find.text('Por cima')), findsOneWidget);
      expect(tester.widget<DecoratedBox>(caixa).position, DecorationPosition.background);
    });

    testWidgets('BackgroundFit com os valores do Fit do TImage (o ifAuto conta como ifCover)', (tester) async {
      for (final (fit, box) in [
        (TImageFit.ifContain, BoxFit.contain),
        (TImageFit.ifFill, BoxFit.fill),
        (TImageFit.ifFitWidth, BoxFit.fitWidth),
        (TImageFit.ifNone, BoxFit.none),
        (TImageFit.ifAuto, BoxFit.cover),
      ]) {
        await _mostra(tester, TPanel()
          ..backgroundPicture = 'assets/images/f.png'
          ..backgroundFit = fit);
        expect(_fundo(tester)!.fit, box, reason: '$fit');
      }
    });

    testWidgets('um endereço http é uma imagem da internet, como no TImage', (tester) async {
      await _mostra(tester, TPanel()..backgroundPicture = 'https://exemplo.pt/f.png');
      expect(_fundo(tester)!.image, isA<NetworkImage>());
    });

    testWidgets('com os cantos do painel e também na caixa animada (AnimationDuration)', (tester) async {
      await _mostra(tester, TFlowPanel()
        ..backgroundPicture = 'assets/images/f.png'
        ..borderRadius = 12
        ..animationDuration = 200);
      expect(_fundo(tester), isNotNull);
    });
  });

  testWidgets('com contorno, cantos e gradiente: a imagem na mesma caixa, por baixo do contorno', (tester) async {
    await _mostra(tester, TPanel()
      ..backgroundPicture = 'assets/images/f.png'
      ..borderColor = const Color(0xFF0000FF)
      ..borderRadius = 10
      ..color = const Color(0xFFFFFFFF)
      ..color2 = const Color(0xFF000000));
    final caixa = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((b) => b.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.image != null);
    expect(caixa.border, isNotNull);
    expect(caixa.borderRadius, BorderRadius.circular(10));
    expect(caixa.gradient, isNotNull);
  });

  group('no designer: a origem segue as regras do TImage (só dentro do projeto)', () {
    late Directory proj;
    late StudioController ctl;
    setUp(() {
      proj = Directory.systemTemp.createTempSync('fundo_proj_');
      File(p.join(proj.path, 'assets', 'images', 'f.png'))
        ..createSync(recursive: true)
        ..writeAsBytesSync(const [0x89, 0x50, 0x4E, 0x47]);
    });
    tearDown(() => proj.deleteSync(recursive: true));

    Future<CompModel> painel(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      ctl.loadInMemory(RadProject(dir: proj.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      await tester.pumpWidget(MaterialApp(theme: ideTheme(), home: StudioPage(ctl: ctl)));
      await tester.pumpAndSettle();
      return ctl.addComponent('TPanel', ctl.active!.root, const Offset(40, 40))!;
    }

    ImageProvider? noDesigner(WidgetTester tester) {
      for (final b in tester.widgetList<DecoratedBox>(
          find.descendant(of: find.byType(DesignSurface), matching: find.byType(DecoratedBox)))) {
        final d = b.decoration;
        if (d is BoxDecoration && d.image != null) return d.image!.image;
      }
      return null;
    }

    testWidgets('uma imagem do projeto lê-se do disco do projeto', (tester) async {
      final m = await painel(tester);
      ctl.setProp(m, m.meta.prop('BackgroundPicture')!, 'assets/images/f.png');
      await tester.pump();
      final img = noDesigner(tester);
      expect(img, isA<FileImage>());
      expect(p.isWithin(proj.path, (img! as FileImage).file.path), isTrue);
    });

    testWidgets('um caminho absoluto, UNC ou com .. não se lê do disco', (tester) async {
      final m = await painel(tester);
      for (final fora in [r'C:\Windows\win.ini', r'\\servidor\partilha\x.png', r'..\fora.png', '../fora.png']) {
        ctl.setProp(m, m.meta.prop('BackgroundPicture')!, fora);
        await tester.pump();
        expect(noDesigner(tester), isNot(isA<FileImage>()), reason: fora);
      }
    });
  });

  group('IDE e gravação', () {
    test('no registo do TPanel e do TFlowPanel, com ajuda nas duas línguas', () {
      for (final t in ['TPanel', 'TFlowPanel']) {
        final pic = radMeta[t]!.prop('BackgroundPicture')!;
        expect(pic.type, PType.picture, reason: t);
        expect(pic.def, '', reason: t);
        final fit = radMeta[t]!.prop('BackgroundFit')!;
        expect(fit.type, PType.enumeration, reason: t);
        expect(fit.enumType, 'TImageFit', reason: t);
        expect(fit.def, 'ifCover', reason: t);
        for (final prop in ['BackgroundPicture', 'BackgroundFit']) {
          expect(propHelp(t, prop, lang: 'pt'), isNotEmpty, reason: '$t.$prop');
          expect(propHelp(t, prop, lang: 'en'), isNotEmpty, reason: '$t.$prop');
        }
      }
    });

    test('por omissão o código gerado e o .rform ficam iguais; com ela, gravam-se', () {
      for (final t in ['TPanel', 'TFlowPanel']) {
        final antes = _form(t, {});
        expect(generateFormBase(antes), isNot(contains('background')), reason: t);
        expect(encodeForm(antes), isNot(contains('Background')), reason: t);
        expect(generateFormBase(_form(t, {'BackgroundPicture': '', 'BackgroundFit': 'ifCover'})),
            generateFormBase(antes), reason: t);
        final com = generateFormBase(_form(t, {'BackgroundPicture': 'assets/images/f.png', 'BackgroundFit': 'ifContain'}));
        expect(com, contains("..backgroundPicture = 'assets/images/f.png'"), reason: t);
        expect(com, contains('..backgroundFit = TImageFit.ifContain'), reason: t);
      }
    });

    test('a gravação: sem fundo, o projeto igual byte a byte; com ele, o assets/images no pubspec', () async {
      Future<Map<String, List<int>>> grava(Map<String, Object?> props) async {
        final tmp = await Directory.systemTemp.createTemp('fundo_');
        addTearDown(() => tmp.delete(recursive: true));
        File(p.join(tmp.path, 'pubspec.yaml'))
            .writeAsStringSync('name: x\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
        final proj = RadProject(dir: tmp.path, name: 'X', forms: ['Form1'], mainForm: 'Form1');
        await ProjectIO(FlutterTool('flutter'), '// runtime\n', unitSources: ProjectIO.unitSourcesFrom('.'))
            .saveProject(proj, [(root: _form('TPanel', props), code: initialUserUnit('Form1'))]);
        return {
          for (final f in tmp.listSync(recursive: true).whereType<File>())
            p.relative(f.path, from: tmp.path): f.readAsBytesSync(),
        };
      }

      // Um projeto que já existe não tem estas propriedades: nada do que se grava fala delas, e o pubspec
      // não ganha o assets/images. (A comparação byte a byte com o código de antes foi feita à parte, com o
      // mesmo projeto gravado pelo lote 76bc577 e por este ramo.)
      final sem = await grava({});
      for (final e in sem.entries) {
        expect(String.fromCharCodes(e.value).toLowerCase(), isNot(contains('background')), reason: e.key);
      }
      expect(String.fromCharCodes(sem['pubspec.yaml']!), isNot(contains('assets/images')));
      final com = await grava({'BackgroundPicture': 'assets/images/f.png'});
      expect(String.fromCharCodes(com['pubspec.yaml']!), contains('- assets/images/'));
    });
  });
}
