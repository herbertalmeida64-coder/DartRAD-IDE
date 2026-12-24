// +15 (3.ª verificação da 1.0.0+14): E3, um projeto com plugins não compila no Windows sem o Modo de
// programador, e o IDE só mostrava a mensagem do Flutter em inglês. E o passo 12: a mensagem de apoio não
// aparecia depois do F9.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/modo_programador_dialog.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um Flutter que não corre nada: o run escreve [lines] e fica a correr.
class _FakeTool extends FlutterTool {
  _FakeTool([this.lines = const []]) : super('flutter');
  final List<String> lines;
  final runs = <String>[];
  var _running = false;

  @override
  bool get isRunning => _running;

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async {
    runs.add(device);
    _running = true;
    for (final l in lines) {
      onLine(l, false);
    }
  }

  @override
  Future<void> stop() async => _running = false;
}

/// Um Flutter que demora a lançar (como o flutter run de verdade): só conta como a correr no fim.
class _SlowTool extends _FakeTool {
  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async {
    runs.add(device);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    _running = true;
  }
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('modo_programador_'));
  tearDown(() => dir.deleteSync(recursive: true));

  StudioController open(_FakeTool tool, {StudioSettings? settings}) {
    final ctl = StudioController(settings: settings ?? StudioSettings(), runtimeSource: '', tool: tool);
    ctl.confirmExecutionTrust = (report, action) async => true; // o aviso de confiança não é o assunto destes testes
    ctl.executionTrustStore = '${Directory.systemTemp.path}/confianca_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json'; // sem partilhar marcas entre testes
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    return ctl;
  }

  // A ligação ao núcleo do Produto (lib/core/modo_programador.dart): sem nada injetado nos campos, um
  // projeto com um plugin e o registo a 0 não lança e abre o diálogo.
  test('ligado ao núcleo: projeto com plugin e o Modo de programador a 0 → não lança, abre o diálogo', () async {
    Directory('${dir.path}${Platform.pathSeparator}windows').createSync();
    File('${dir.path}${Platform.pathSeparator}.flutter-plugins-dependencies').writeAsStringSync(
      '{"plugins": {"windows": [{"name": "file_picker"}]}}',
    );
    final tool = _FakeTool();
    final ctl = open(tool);
    final asked = <List<String>>[];
    ctl.developerModeReg = (exe, args) async {
      asked.add(args);
      return ProcessResult(1, 0, 'AllowDevelopmentWithoutDevLicense    REG_DWORD    0x0', '');
    };
    ctl.developerModeWindows = true;
    var help = 0;
    ctl.developerModeHelp = () async => help++;
    await ctl.run();
    expect(asked, hasLength(1), reason: 'leu o registo pelo núcleo');
    expect(tool.runs, isEmpty);
    expect(help, 1);
    expect(ctl.isSymlinkPluginError('Building with plugins requires symlink support.'), isTrue);
  });

  group('E3: o Modo de programador', () {
    test('antes de lançar o flutter: com plugins e o modo desligado, explica e não lança', () async {
      final tool = _FakeTool();
      final ctl = open(tool);
      var help = 0;
      ctl.developerModeNeeded = (_) async => true;
      ctl.developerModeHelp = () async => help++;
      await ctl.run();
      expect(tool.runs, isEmpty, reason: 'o flutter falharia: não se lança');
      expect(help, 1);
      expect(ctl.messages.last.text, contains('Modo de programador'));
    });

    test('sem plugins (ou com o modo ligado), o F9 lança como sempre', () async {
      final tool = _FakeTool();
      final ctl = open(tool);
      var help = 0;
      ctl.developerModeNeeded = (_) async => false;
      ctl.developerModeHelp = () async => help++;
      await ctl.run();
      expect(tool.runs, ['windows']);
      expect(help, 0);
    });

    test('pela mensagem do Flutter ("requires symlink support"): explica uma vez', () async {
      final tool = _FakeTool([
        'Building with plugins requires symlink support.',
        'Please enable Developer Mode in your system settings.',
        'Building with plugins requires symlink support.',
      ]);
      final ctl = open(tool);
      var help = 0;
      ctl.isSymlinkPluginError = (l) => l.contains('requires symlink support');
      ctl.developerModeHelp = () async => help++;
      await ctl.run();
      expect(help, 1);
    });

    testWidgets('o diálogo explica em português e o botão abre as definições (o IDE não liga nada)', (t) async {
      var opened = 0;
      await t.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDeveloperModeDialog(context, openSettings: () async => opened++),
              child: const Text('abrir'),
            ),
          ),
        ),
      );
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      expect(find.textContaining('Modo de programador'), findsWidgets);
      expect(opened, 0, reason: 'nada se liga sozinho');
      await t.tap(find.text('Abrir as definições de programador'));
      await t.pumpAndSettle();
      expect(opened, 1);
    });
  });

  // +15, ponto 3: "depois de um F9 com a app a correr apareceu uma segunda janela da app, com o desenho
  // antigo". Um segundo F9 enquanto o primeiro ainda lança o flutter (antes de contar como a correr) lançava
  // outro flutter run, e outra janela.
  test('um segundo F9 enquanto o primeiro ainda arranca não lança outra app', () async {
    final tool = _SlowTool();
    final ctl = open(tool);
    final first = ctl.run();
    final second = ctl.run();
    await Future.wait([first, second]);
    expect(tool.runs, ['windows'], reason: 'uma só app, uma só janela');
  });

  group('passo 12: a mensagem de apoio depois do F9', () {
    test('a primeira app que compila e arranca com o F9 mostra "Ver como apoiar"', () async {
      final tool = _FakeTool(['Syncing files to device Windows...', 'Flutter run key commands.']);
      final settings = StudioSettings();
      final ctl = open(tool, settings: settings);
      await ctl.run();
      expect(ctl.messages.map((m) => m.text), contains(startsWith('A tua app compilou')));
      expect(settings.supportNoticeShown, isTrue);
    });

    test('uma app que não chega a arrancar não mostra a mensagem', () async {
      final tool = _FakeTool(['Error: something failed']);
      final ctl = open(tool);
      await ctl.run();
      expect(ctl.messages.map((m) => m.text), isNot(contains(startsWith('A tua app compilou'))));
    });
  });
}
