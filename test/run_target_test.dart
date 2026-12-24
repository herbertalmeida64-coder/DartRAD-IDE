// O alvo do F9: a lista do `flutter devices --machine`, o alvo guardado no .radproj, o F9 a correr
// nesse dispositivo, e a escolha na interface (lista ao lado do Executar no Clássico, grupo da barra
// de topo no Moderno).
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/run_target.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/run_target_menu.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _machine = '''
Waiting for another flutter command to release the startup lock...
[
  {"name": "Pixel 7", "id": "emulator-5554", "isSupported": true, "targetPlatform": "android-x64", "emulator": true},
  {"name": "Galaxy A54", "id": "R58M123", "isSupported": true, "targetPlatform": "android-arm64", "emulator": false},
  {"name": "Windows", "id": "windows", "isSupported": true, "targetPlatform": "windows-x64", "emulator": false},
  {"name": "Chrome", "id": "chrome", "isSupported": true, "targetPlatform": "web-javascript", "emulator": false},
  {"name": "Edge", "id": "edge", "isSupported": false, "targetPlatform": "web-javascript", "emulator": false}
]
''';

/// Um Flutter que não corre nada: devolve a lista dada e lembra-se do dispositivo do `run`.
class _FakeTool extends FlutterTool {
  _FakeTool() : super('flutter');
  List<RunDevice> found = parseFlutterDevices(_machine);
  String? started;

  @override
  Future<List<RunDevice>> devices() async => found;

  final execs = <List<String>>[];
  int execCode = 0;

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    execs.add(args);
    return execCode;
  }

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async =>
      started = device;
}

void main() {
  group('a lista dos dispositivos', () {
    test('lê o flutter devices --machine (com texto antes), sem os que não servem', () {
      final l = parseFlutterDevices(_machine);
      expect([for (final d in l) d.id], ['emulator-5554', 'R58M123', 'windows', 'chrome']);
      expect(l.first.kind, 'android');
      expect(l.first.emulator, isTrue);
      expect(l.first.mobile, isTrue);
      expect(l[3].kind, 'web');
      expect(parseFlutterDevices('sem flutter'), isEmpty);
      expect(parseFlutterDevices('[{"id": 3}'), isEmpty);
    });

    test('Windows e Chrome ficam sempre à frente, sem repetir', () {
      final l = mergeRunDevices(parseFlutterDevices(_machine));
      expect([for (final d in l) d.id], ['windows', 'chrome', 'emulator-5554', 'R58M123']);
      expect(mergeRunDevices(const []), kFixedDevices);
    });

    test('o alvo fica no .radproj (só quando não é o Windows)', () {
      final p = RadProject(dir: '.', name: 'App', forms: ['Form1'], mainForm: 'Form1');
      expect(p.toJson().containsKey('runDevice'), isFalse);
      p.runDevice = 'chrome';
      final back = RadProject.fromJson('.', p.toJson());
      expect(back.runDevice, 'chrome');
      expect(RadProject.fromJson('.', {'name': 'A', 'mainForm': 'F', 'forms': <String>[]}).runDevice, 'windows');
    });
  });

  group('o controlador', () {
    late Directory dir;
    late _FakeTool tool;
    late StudioController ctl;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dartrad_alvo');
      tool = _FakeTool();
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', tool: tool);
      ctl.confirmExecutionTrust = (report, action) async => true; // o aviso de confiança não é o assunto deste teste
      ctl.executionTrustStore = '${Directory.systemTemp.path}/confianca_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json'; // sem partilhar marcas entre testes
      ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('recusa um alvo que levaria comandos ao cmd (& | ; espaços)', () async {
      for (final mau in ['windows&calc', 'a|b', 'a;b', 'a b']) {
        await ctl.setRunDevice(mau);
        expect(ctl.project!.runDevice, 'windows', reason: mau);
      }
      expect(ctl.messages.last.text, contains('Dispositivo inválido'));
      expect(File(ctl.project!.file).existsSync(), isFalse, reason: 'não grava o .radproj');
    });

    test('procura os dispositivos e muda o alvo, gravando o .radproj', () async {
      expect(ctl.runTarget, kWindowsDevice);
      await ctl.refreshDevices();
      expect(ctl.runDevices.length, 4);
      await ctl.setRunDevice('emulator-5554');
      expect(ctl.runTarget.name, 'Pixel 7');
      expect(File(ctl.project!.file).readAsStringSync(), contains('"runDevice": "emulator-5554"'));
    });

    test('um alvo guardado que não está ligado aparece pelo id', () async {
      ctl.project!.runDevice = 'iphone-da-ana';
      expect(ctl.runTarget.id, 'iphone-da-ana');
      expect(ctl.runTarget.kind, 'other');
    });

    test('Correr os testes: flutter test, com o resultado nas Mensagens', () async {
      await ctl.runTests();
      expect(tool.execs.last, ['test']);
      expect(ctl.messages.last.text, 'Os testes passaram.');
      tool.execCode = 1;
      await ctl.runTests();
      expect(ctl.messages.last.text, 'Há testes a falhar (código 1).');
    });

    test('o F9 corre no alvo escolhido', () async {
      await ctl.setRunDevice('chrome');
      await ctl.run();
      expect(tool.started, 'chrome');
      expect(ctl.messages.map((m) => m.text), contains('> flutter run -d chrome'));
    });
  });

  group('a interface', () {
    Future<StudioController> ide(WidgetTester t, {required String style}) async {
      // (a letra dos testes é mais larga: no Moderno a barra de topo precisa de mais espaço)
      t.view.physicalSize = Size(style == 'modern' ? 2560 : 1920, 1080);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      ideStyle.value = style;
      addTearDown(() => ideStyle.value = 'classic');
      // Uma pasta que não existe: gravar o .radproj falha sem deixar ficheiros (nos testes de widgets
      // a escrita fica pendente e a pasta não se podia apagar).
      final dir = '${Directory.systemTemp.path}/dartrad_alvo_ui_nao_existe';
      final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
      ctl.loadInMemory(RadProject(dir: dir, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      ]);
      await t.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: StudioPage(ctl: ctl),
        ),
      );
      await t.pumpAndSettle();
      return ctl;
    }

    testWidgets('Clássico: a lista ao lado do Executar mostra o alvo e escolhe um telemóvel', (t) async {
      final ctl = await ide(t, style: 'classic');
      final target = find.byType(RunTargetButton);
      expect(target, findsOneWidget);
      // Fica na linha do Executar, à direita do Parar.
      expect(t.getCenter(target).dx, greaterThan(t.getCenter(find.byTooltip('Parar (Ctrl+F2)')).dx));
      expect(find.descendant(of: target, matching: find.text('Windows')), findsOneWidget);
      await t.tap(target);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('run-target-chrome')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('run-target-R58M123')));
      await t.pumpAndSettle();
      expect(ctl.project!.runDevice, 'R58M123');
      expect(find.descendant(of: target, matching: find.text('Galaxy A54')), findsOneWidget);
    });

    testWidgets('Clássico: a entrada "Alvo" no menu Executar', (t) async {
      final ctl = await ide(t, style: 'classic');
      await t.tap(find.text('Executar').first);
      await t.pumpAndSettle();
      expect(find.text('Alvo: Windows'), findsOneWidget);
      await t.tap(find.text('Alvo: Windows'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('run-target-chrome')).last);
      await t.pumpAndSettle();
      expect(ctl.project!.runDevice, 'chrome');
    });

    testWidgets('Moderno: o grupo da barra de topo é o alvo (Windows, Web, Telemóvel)', (t) async {
      final ctl = await ide(t, style: 'modern');
      await t.tap(find.byKey(const ValueKey('modern-target-web')));
      await t.pumpAndSettle();
      expect(ctl.project!.runDevice, 'chrome');
      await t.tap(find.byKey(const ValueKey('modern-target-mobile')));
      await t.pumpAndSettle();
      // Só os telemóveis e emuladores, nesta lista.
      expect(find.byKey(const ValueKey('run-target-windows')), findsNothing);
      await t.tap(find.byKey(const ValueKey('run-target-emulator-5554')));
      await t.pumpAndSettle();
      expect(ctl.project!.runDevice, 'emulator-5554');
      expect(find.text('Pixel 7 (emulador)'), findsOneWidget);
    });
  });
}
