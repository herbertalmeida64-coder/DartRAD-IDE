// Atrito 6 (1.2): Projeto ▸ Adicionar ficheiro à app. O diálogo mostra o NOME FINAL (assets/<pasta>/<nome
// limpo>) antes de copiar e, se o ficheiro não pode entrar, a frase fixa; o controlador copia, junta à lista
// do projeto (por gravar) e nunca muda nada se a cópia for recusada.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_assets.dart';
import 'package:dartrad_studio/core/project_assets_copy.dart';
import 'package:dartrad_studio/core/project_io.dart' show StudioSettings;
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/add_asset_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Future<({String source, String folder})? Function()> _abrir(WidgetTester tester, String? picked) async {
  tester.view.physicalSize = const Size(1600, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  ({String source, String folder})? r;
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (c) => TextButton(
        onPressed: () async => r = await showAddAssetDialog(c, pick: () async => picked),
        child: const Text('abrir'),
      ),
    ),
  ));
  await tester.tap(find.text('abrir'));
  await tester.pumpAndSettle();
  return () => r;
}

Future<void> _escolher(WidgetTester tester) async {
  await tester.tap(find.text('Escolher o ficheiro…'));
  await tester.pumpAndSettle();
}

VoidCallback? _onAdicionar(WidgetTester tester) =>
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Adicionar')).onPressed;

void main() {
  group('o diálogo', () {
    testWidgets('mostra o nome final antes de copiar e devolve a origem e a pasta', (tester) async {
      final r = await _abrir(tester, '/x/Minha Música (1).MP3');
      expect(_onAdicionar(tester), isNull, reason: 'sem ficheiro escolhido não há o que adicionar');
      await _escolher(tester);
      expect(find.text('assets/audio/Minha_M_sica__1_.mp3'), findsOneWidget);
      expect(_onAdicionar(tester), isNotNull);
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();
      expect(r()!.source, '/x/Minha Música (1).MP3');
      expect(r()!.folder, 'audio');
    });

    testWidgets('um ficheiro que não pode entrar mostra a frase fixa e não deixa adicionar', (tester) async {
      final r = await _abrir(tester, '/x/run.exe');
      await _escolher(tester);
      expect(find.text(kAssetCopyRefusedMessage), findsOneWidget);
      expect(_onAdicionar(tester), isNull);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(r(), isNull);
    });

    testWidgets('mudar a pasta refaz o nome final e a regra da extensão', (tester) async {
      final r = await _abrir(tester, '/x/horarios.json');
      await _escolher(tester);
      expect(find.text(kAssetCopyRefusedMessage), findsOneWidget, reason: 'json não é áudio');
      await tester.tap(find.text('Dados'));
      await tester.pumpAndSettle();
      expect(find.text('assets/data/horarios.json'), findsOneWidget);
      await tester.tap(find.text('Adicionar'));
      await tester.pumpAndSettle();
      expect(r()!.folder, 'data');
    });

    testWidgets('cancelar o seletor de ficheiros não muda nada', (tester) async {
      await _abrir(tester, null);
      await _escolher(tester);
      expect(_onAdicionar(tester), isNull);
    });
  });

  group('o controlador', () {
    late Directory root;
    late String src;
    late RadProject proj;
    late StudioController ctl;

    setUp(() {
      root = Directory.systemTemp.createTempSync('dartrad_addasset_');
      src = p.join(root.path, 'fora');
      Directory(src).createSync();
      final dir = p.join(root.path, 'proj');
      Directory(dir).createSync();
      proj = RadProject(dir: dir, name: 'X', forms: ['Form1'], mainForm: 'Form1');
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '')
        ..loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    });
    tearDown(() => root.deleteSync(recursive: true));

    String write(String name, List<int> bytes) {
      final f = File(p.join(src, name))..writeAsBytesSync(bytes);
      return f.path;
    }

    test('copia, junta à lista do projeto e deixa o projeto por gravar', () {
      final rel = ctl.addAssetFile(write('Dados 1.json', [1, 2]), 'data');
      expect(rel, 'assets/data/Dados_1.json');
      expect(proj.assets, ['assets/data/Dados_1.json']);
      expect(File(p.join(proj.dir, 'assets', 'data', 'Dados_1.json')).readAsBytesSync(), [1, 2]);
      expect(ctl.anyDirty, isTrue);
      expect(validateAssetList(proj.assets), proj.assets);
    });

    test('uma cópia recusada não muda a lista nem suja o projeto', () {
      expect(ctl.addAssetFile(write('run.exe', [1]), 'data'), isNull);
      expect(proj.assets, isEmpty);
      expect(ctl.anyDirty, isFalse);
      expect(Directory(p.join(proj.dir, 'assets')).existsSync(), isFalse);
    });

    test('o mesmo nome outra vez é recusado e a lista fica com um só', () {
      final s = write('a.json', [1]);
      expect(ctl.addAssetFile(s, 'data'), 'assets/data/a.json');
      expect(ctl.addAssetFile(s, 'data'), isNull);
      expect(proj.assets, ['assets/data/a.json']);
    });

    test('com a lista cheia não copia nada', () {
      proj.assets = [for (var i = 0; i < kMaxAssets; i++) 'assets/data/f$i.json'];
      expect(ctl.addAssetFile(write('z.json', [1]), 'data'), isNull);
      expect(proj.assets.length, kMaxAssets);
      expect(Directory(p.join(proj.dir, 'assets')).existsSync(), isFalse);
    });

    test('sem projeto aberto não faz nada', () {
      final vazio = StudioController(settings: StudioSettings(), runtimeSource: '');
      expect(vazio.addAssetFile(write('a.json', [1]), 'data'), isNull);
    });
  });
}
