@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/results.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/import_report_en.dart';
import 'package:dartrad_studio/core/meta.dart' show lowerFirst;
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/controller.dart' show FormDoc;
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

ImportedScreen _segmentos(String seletor, {
  String cor = 'skyColors[_selectedSegment]',
  String acao = '',
  String opcao = "Text('Viridian')",
  String inicial = 'Sky.midnight',
  bool bloqueia = false,
}) => importFlutterSource('''
import 'package:cupertino_ui/cupertino_ui.dart';
enum Sky { midnight, viridian }
Map<Sky, Color> skyColors = <Sky, Color>{
  Sky.midnight: const Color(0xff191970),
  Sky.viridian: const Color(0xff40826d),
};
class Exemplo extends StatefulWidget {
  const Exemplo({super.key});
  @override
  State<Exemplo> createState() => _ExemploState();
}
class _ExemploState extends State<Exemplo> {
  Sky _selectedSegment = $inicial;
  ${bloqueia ? 'Set<Sky> bloqueadas = <Sky>{Sky.midnight};' : ''}
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: $cor,
    navigationBar: CupertinoNavigationBar(middle: $seletor<Sky>(
      groupValue: _selectedSegment,
      ${bloqueia ? 'disabledChildren: bloqueadas,' : ''}
      onValueChanged: (value) { if (value != null) { setState(() { _selectedSegment = value; $acao }); } },
      children: const {Sky.midnight: Text('Midnight'), Sky.viridian: $opcao},
    )),
    child: const Center(child: Text('Céu')),
  );
}
''').screens.single;

// Só leitura dos exemplos reais na biblioteca local. Não os copiar para o
// repositório, descarregar dependências ou executar o código da aplicação.
File? _exemplo(String nome) {
  final raiz = Directory.current.parent;
  for (final dir in [raiz, raiz.parent]) {
    final f = File('${dir.path}/biblioteca/corpora/flutter_packages/packages/cupertino_ui/'
        'example/lib/segmented_control/$nome.0.dart');
    if (f.existsSync()) return f;
  }
  return null;
}

void _confere(ImportedScreen ecra, String estilo, List<String> nomes) {
  expect(ecra.hosted, 0, reason: '${ecra.hostRoots} ${ecra.todos}');
  expect(ecra.hostedWidgets, 0);
  expect(ecra.form.prop('PageStyle'), 'psCupertino');
  expect(ecra.form.prop('TitleBar'), isFalse);
  final botao = ecra.form.descendants.singleWhere((c) => c.type == 'TSegmentedButton');
  expect(botao.prop('Style'), estilo);
  expect(botao.prop('Items'), nomes);
  expect(botao.events['OnChange'], isNotEmpty);
  expect(generateFormBase(ecra.form), contains('TSegmentedStyle.$estilo'));
  expect(ecra.code, contains('color = skyColors[_selectedSegment]'));
  expect(ecra.code, contains('.itemIndex = '));
  expect(ecra.code, contains('_selectedSegment = '));
  expect(ecra.code, contains('.indexOf(_selectedSegment)'));
  expect(ecra.code, isNot(contains('setState(')));
  expect(ecra.code, isNot(contains('hostPaginaSeletor')));
}

void main() {
  for (final (seletor, nome, estilo, antes, minimo) in [
    ('CupertinoSegmentedControl', 'cupertino_segmented_control', 'ssCupertino', 9, 10),
    ('CupertinoSlidingSegmentedControl', 'cupertino_sliding_segmented_control', 'ssCupertinoSliding', 12, 7),
  ]) {
    final ficheiro = _exemplo(nome);
    test('$nome.0.dart real, os $antes nós saem do host e o fundo segue o índice', () {
      final fonte = ficheiro!.readAsStringSync().replaceAll('\r\n', '\n');
      final ecra = importFlutterSource(fonte).screens.singleWhere((s) => s.className == 'SegmentedControlExample');
      stdout.writeln('$nome: ${ecra.converted} convertidos, ${ecra.hostedWidgets} nós em ${ecra.hosted} hosts');
      _confere(ecra, estilo, ['Midnight', 'Viridian', 'Cerulean']);
      expect(ecra.converted, greaterThanOrEqualTo(minimo));
      final simples = estilo == 'ssCupertino';
      final controlo = ecra.form.descendants.singleWhere((c) => c.type == 'TSegmentedButton');
      expect(controlo.prop('FlutterMetrics'), isTrue);
      expect(controlo.prop('Height'), simples ? 34 : 32);
      expect(controlo.props.containsKey('Width'), isFalse);
      final id = lowerFirst(controlo.name);
      final atualiza = ecra.code.split('  void _updateTexts() {').last.split('\n  }').first;
      expect(ecra.code, contains('$id.cupertinoItemPadding = 20.0;'));
      if (simples) {
        expect(atualiza, contains('$id.selectedColor = skyColors[_selectedSegment];'));
        expect(ecra.code, isNot(contains('$id.thumbColor =')));
        expect(controlo.props.containsKey('Font.Color'), isFalse);
        expect(ecra.code, contains('$id.cupertinoOuterPadding = 12.0;'));
        expect(ecra.code, isNot(contains('$id.cupertinoTrackColor')));
        expect(ecra.code, isNot(contains('$id.cupertinoInheritFont')));
      } else {
        expect(atualiza, contains('$id.thumbColor = skyColors[_selectedSegment]!;'));
        expect(ecra.code, isNot(contains('$id.selectedColor =')));
        expect(ecra.code, isNot(contains('$id.cupertinoOuterPadding')));
        expect(ecra.code, contains('$id.cupertinoTrackColor = CupertinoColors.systemGrey2;'));
        expect(ecra.code, contains('$id.cupertinoInheritFont = true;'));
        expect(controlo.props['Font.Color'], '#FFFFFFFF');
        expect(controlo.props.containsKey('Font.Size'), isFalse);
      }
      expect(ecra.form.descendants.where((c) => c.type == 'TSwitch'), hasLength(simples ? 2 : 1));
      if (simples) {
        expect(ecra.code, contains('_disabledChildren.contains('));
      }
      expect(ecra.todos.join(' '), contains(simples ? 'disabledChildren' : 'isMomentary'));
      for (final nota in ecra.todos.where((n) => n.contains('seletor') || n.startsWith('disabledChildren'))) {
        expect(translateImportLine(nota), isNot(nota));
      }
    }, skip: ficheiro == null ? 'Requer a biblioteca local do cupertino_ui.' : false);

    test('$seletor abre no espelho no índice escolhido e o evento repõe o índice mesmo quando a opção é recusada', () {
      final simples = estilo == 'ssCupertino';
      final ecra = _segmentos(seletor, inicial: '.viridian', bloqueia: simples);
      final botao = ecra.form.descendants.singleWhere((c) => c.type == 'TSegmentedButton');
      expect(botao.prop('ItemIndex'), 1);
      const lista = '[Sky.midnight, Sky.viridian]';
      final indice = '${lowerFirst(botao.name)}.itemIndex';
      final guarda = simples ? 'if (!bloqueadas.contains($lista[$indice])) ' : '';
      final code = ecra.code.replaceAll(RegExp(r'\s+'), ' ');
      expect(code, contains('${guarda}_selectedSegment = $lista[$indice]; _updateTexts();'), reason: code);
      expect(code, contains('$indice = $lista.indexOf(_selectedSegment);'));
    });

    testWidgets('$seletor deixa ver o fundo da página e mantém o corpo centrado no ecrã', (tester) async {
      final ecra = _segmentos(seletor);
      final doc = FormDoc(root: ecra.form, code: ecra.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      final f = doc.mirrorForm;
      final barra = doc.mirror.values.whereType<TFlowPanel>().singleWhere(
        (p) => p.controls.any((c) => c is TSegmentedButton),
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final size in const [Size(400, 1000), Size(1280, 900)]) {
        await tester.binding.setSurfaceSize(size);
        f.color = size.width == 400 ? Colors.indigo : Colors.green;
        await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
        await tester.pumpAndSettle();
        expect(barra.color, anyOf(isNull, Colors.transparent, f.color));
        expect(tester.getCenter(find.text('Céu')).dy, closeTo(size.height / 2, 5));
      }
    });

    testWidgets('$seletor no espelho, o toque muda o fundo e uma escolha impedida repõe o índice', (tester) async {
      final ecra = _segmentos(seletor);
      final doc = FormDoc(root: ecra.form, code: ecra.code);
      addTearDown(doc.code.dispose);
      addTearDown(doc.codeFocus.dispose);
      final f = doc.mirrorForm;
      final s = doc.mirror.values.whereType<TSegmentedButton>().single;
      const cores = [Colors.indigo, Colors.green];
      var atual = 0;
      final impedidos = <int>{};
      // O espelho não executa código importado. Ligar a regra de seleção
      // aqui e conferir separadamente o código do evento e as duas unidades.
      void atualiza() {
        f.color = cores[atual];
        s.itemIndex = atual;
      }
      atualiza();
      s.onChange = (_) {
        if (!impedidos.contains(s.itemIndex)) atual = s.itemIndex;
        atualiza();
      };
      await tester.pumpWidget(MaterialApp(theme: radTheme(), home: TFormView(form: f)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Viridian'));
      await tester.pumpAndSettle();
      expect(s.itemIndex, 1);
      expect(f.color, cores[1]);
      impedidos.add(0);
      await tester.tap(find.text('Midnight'));
      await tester.pumpAndSettle();
      expect(s.itemIndex, 1);
      expect(f.color, cores[1]);
      impedidos.clear();
      await tester.tap(find.text('Midnight'));
      await tester.pumpAndSettle();
      expect(s.itemIndex, 0);
      expect(f.color, cores[0]);
    });

    test('$seletor sem margens conserva o fundo, a escolha e o corpo editável', () {
      final ecra = _segmentos(seletor);
      _confere(ecra, estilo, ['Midnight', 'Viridian']);
      expect(ecra.code, contains('.cupertinoItemPadding = 0.0;'));
      expect(ecra.code, isNot(contains('.selectedColor =')));
      expect(ecra.code, isNot(contains('.thumbColor =')));
      expect(ecra.code, isNot(contains('.cupertinoOuterPadding')));
      expect(ecra.code, isNot(contains('.cupertinoInheritFont')));
      expect(ecra.form.descendants.any((c) => c.type == 'TLabel' && c.props['Caption'] == 'Céu'), isTrue);
    });

    test('$seletor conserva o original se cada opção tiver um recuo diferente', () {
      final ecra = _segmentos(seletor,
          opcao: "Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('Viridian'))");
      expect(ecra.code, contains('$seletor<Sky>'));
      expect(ecra.form.descendants.where((c) => c.type == 'TSegmentedButton'), isEmpty);
    });

    test('$seletor preserva a página original se a ação também tiver outros efeitos', () {
      final ecra = _segmentos(seletor, acao: 'debugPrint("mudou");');
      expect(ecra.code, contains('backgroundColor: skyColors[_selectedSegment]'));
      expect(ecra.code, contains('$seletor<Sky>'));
      expect(ecra.code, contains('_selectedSegment = value;'));
      expect(ecra.code, contains('debugPrint("mudou")'));
      expect(ecra.code, isNot(contains('setState(')));
      final moldura = ecra.form.descendants.singleWhere((c) => c.type == 'TWidgetHost');
      expect(moldura.descendants.any((c) => c.type == 'TLabel' && c.props['Caption'] == 'Céu'), isTrue);
      expect(ecra.code, contains('.buildChild(context)'));
      expect(ecra.code, contains('.refresh();'));
    });

    test('$seletor com uma opção que não é um rótulo conserva o host', () {
      final ecra = _segmentos(seletor, opcao: 'SizedBox(width: 20)');
      expect(ecra.code, contains('$seletor<Sky>'));
      expect(ecra.form.descendants.where((c) => c.type == 'TSegmentedButton'), isEmpty);
    });
  }

  test('uma chamada sem tipo confirmado não é copiada para o fundo', () {
    final ecra = _segmentos('CupertinoSegmentedControl', cor: 'escolherCor(_selectedSegment)');
    expect(ecra.code, isNot(contains('backgroundColor: escolherCor(')));
  });

  final exemplos = [for (final nome in ['cupertino_segmented_control', 'cupertino_sliding_segmented_control'])
    ?_exemplo(nome)];
  test('o analisador resolve os dois formulários reais e as bases, sem correr os exemplos', () async {
    final dir = Directory.systemTemp.createTempSync('seletor_ios_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File escreve(String path, String content) => File(p.normalize(p.join(dir.path, path)))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
    final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map;
    final raiz = exemplos.first.parent.parent.parent;
    escreve('.dart_tool/package_config.json', jsonEncode({
      'configVersion': 2,
      'packages': [
        for (final entry in config['packages'] as List)
          if (!['dartrad_studio', 'cupertino_ui'].contains(entry['name'])) entry,
        for (final (nome, uri) in [('prova', '../'), ('origem', raiz.uri.toString()), ('cupertino_ui', raiz.parent.uri.toString())])
          {'name': nome, 'rootUri': uri, 'packageUri': 'lib/', 'languageVersion': '3.13'},
      ],
    }));
    escreve('pubspec.yaml', 'name: prova\nenvironment:\n  sdk: ^3.13.0\n');
    escreve('lib/rad/dartrad.dart', File('lib/runtime/dartrad.dart').readAsStringSync());
    final files = <File>[];
    final nomes = <String>{};
    for (final f in exemplos) {
      final origem = 'package:origem/segmented_control/${p.basename(f.path)}';
      final s = importFlutterSource(f.readAsStringSync(), sourceImport: origem, taken: nomes)
          .screens.singleWhere((s) => s.className == 'SegmentedControlExample');
      nomes.add(s.form.name);
      final unit = unitName(s.form.name);
      files.add(escreve('lib/forms/$unit.dart', s.code));
      files.add(escreve('lib/forms/$unit.g.dart', generateFormBase(s.form)));
    }
    expect(nomes, hasLength(2));
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final analysis = newAnalysisCollection([dir.path],
        sdkPath: flutter == null ? null : p.join(flutter, 'bin', 'cache', 'dart-sdk'));
    addTearDown(analysis.dispose);
    for (final file in files) {
      final unit = await analysis.contextFor(file.path).currentSession.getResolvedUnit(file.path);
      if (unit is! ResolvedUnitResult) fail('O analisador não abriu $file');
      expect([for (final d in unit.diagnostics) if (d.severity.name == 'error') d.message], isEmpty, reason: file.path);
    }
  }, skip: exemplos.length != 2 ? 'Requer a biblioteca local do cupertino_ui.' : false);
}
