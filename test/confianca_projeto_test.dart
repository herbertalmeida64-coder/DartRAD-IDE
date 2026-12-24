// m5-ide-1-2-7, Confiança no projeto (Líder, 08/12, depois da Segurança): uma só confiança, a do Git.
// Sem ela, abrir um projeto não arranca o dart language-server (que corria os plugins do analisador
// de um projeto de fora), nem o git, nem o depurador; o editor funciona como texto. "Confio neste
// projeto" liga o Git e o Code Insight de uma vez.
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/assistant_tools.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/dap_cliente.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/lsp_cliente.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/code_insight.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/depurador.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'dap_falso.dart';
import 'lsp_falso.dart';

void main() {
  late Directory dir;
  late List<FakeLspProcess> servers;
  late List<FakeDapProcess> adapters;

  CodeInsight fakeInsight() => CodeInsight(
    log: (t, {warning = false}) {},
    memoryReader: (pid) async => null,
    clientFactory: (dart) => DartLanguageClient(
      dartExecutable: dart,
      stopGrace: const Duration(milliseconds: 50),
      killTree: (_) async {},
      starter: (exe, args, {workingDirectory}) async {
        final f = FakeLspProcess();
        servers.add(f);
        return f;
      },
    ),
  );

  Debugger fakeDebugger() => Debugger(
    client: DebugClient(
      flutterExecutable: 'flutter',
      stopGrace: const Duration(milliseconds: 50),
      killTree: (_) async {},
      starter: (exe, args, {workingDirectory}) async {
        final f = FakeDapProcess();
        adapters.add(f);
        return f;
      },
    ),
  );

  setUp(() {
    servers = [];
    adapters = [];
    dir = Directory.systemTemp.createTempSync('confianca_projeto_');
  });
  tearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // o Windows pode ainda segurar um ficheiro
    }
  });

  /// Um flutter falso com o dart.exe ao lado (o servidor falso nunca o corre).
  String fakeFlutter() {
    final bin = Directory(p.join(dir.path, '_sdk', 'bin'))..createSync(recursive: true);
    File(p.join(bin.path, 'cache', 'dart-sdk', 'bin', Platform.isWindows ? 'dart.exe' : 'dart')).createSync(recursive: true);
    return p.join(bin.path, 'flutter.bat');
  }

  Future<StudioController> open(StudioSettings settings, CodeInsight ins, {Debugger? dbg}) async {
    final ctl = StudioController(
      settings: settings,
      runtimeSource: '// runtime',
      insight: ins,
      debugger: dbg,
      gitExe: findGit(),
      tool: FlutterTool(fakeFlutter()),
    );
    final proj = RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1')..runDevice = 'windows';
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    await ctl.startProjectServices(proj);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return ctl;
  }

  test('sem confiança: zero language-server, Code Insight desligado, Git desligado', () async {
    final ins = fakeInsight();
    final ctl = await open(StudioSettings(), ins);
    expect(servers, isEmpty, reason: 'abrir um projeto de fora arrancou o language-server');
    expect(ctl.projectTrusted, isFalse);
    expect(ctl.codeInsightOn, isFalse, reason: 'o editor funciona como texto');
    expect(ctl.git?.trusted ?? false, isFalse);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('"Confio neste projeto" liga o Git e o Code Insight de uma vez, e fica guardado', () async {
    final settings = StudioSettings();
    final ins = fakeInsight();
    final ctl = await open(settings, ins);
    expect(servers, isEmpty);
    await ctl.trustProject();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(ctl.projectTrusted, isTrue);
    expect(servers, hasLength(1), reason: 'com confiança, o Code Insight funciona como hoje');
    expect(ctl.codeInsightOn, isTrue);
    expect(ctl.git?.trusted ?? true, isTrue);
    expect(settings.gitTrusted, contains(gitTrustKey(gitTrustRoot(dir.path))));
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('um projeto já de confiança abre com o Code Insight, como hoje', () async {
    final settings = StudioSettings()..gitTrusted.add(gitTrustKey(gitTrustRoot(dir.path)));
    final ins = fakeInsight();
    final ctl = await open(settings, ins);
    expect(servers, hasLength(1));
    expect(ctl.projectTrusted, isTrue);
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('sem confiança, a ferramenta do LaLa que corre o analisador recusa (não lança o flutter)', () async {
    final ins = fakeInsight();
    final tool = _CountingTool(fakeFlutter());
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime', insight: ins, tool: tool);
    final proj = RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    final r = await AssistantTools(ctl, AssistantSettings()..allowEdits = true).run('verificar_codigo', const {});
    expect(r.error, isTrue);
    expect(r.text, contains('Confio neste projeto'));
    expect(tool.calls, isEmpty, reason: 'o analisador correu num projeto de fora');
    await ins.shutdown();
  });

  test('sem confiança, o depurador não arranca (diz porquê)', () async {
    final ins = fakeInsight();
    final dbg = fakeDebugger();
    final ctl = await open(StudioSettings(), ins, dbg: dbg);
    await ctl.debugStart();
    expect(adapters, isEmpty, reason: 'o depurador arrancou num projeto de fora');
    expect(ctl.messages.last.text, contains('Confio neste projeto'));
    await ctl.closeProject();
    await ins.shutdown();
  });

  test('um projeto criado pelo IDE por um caminho com junção (Documentos no OneDrive) fica de confiança', () {
    if (!Platform.isWindows) return;
    if (gitTrustRoot(dir.path) != realPath(dir.path)) return; // a pasta temporária está num repositório
    final j = p.join(Directory.systemTemp.path, 'confianca_onedrive_${DateTime.now().microsecondsSinceEpoch}');
    final r = Process.runSync('cmd', ['/c', 'mklink', '/J', j, dir.path]);
    if (r.exitCode != 0) return;
    addTearDown(() => Directory(j).deleteSync());
    final novo = p.join(j, 'App');
    Directory(novo).createSync();
    expect(createdProjectOwnsTrust(novo), isTrue, reason: 'o repositório (nenhum) é o do projeto, pelo caminho real');
    // Com um repositório numa pasta acima, não (pede a confiança à parte).
    Directory(p.join(dir.path, '.git')).createSync();
    expect(createdProjectOwnsTrust(novo), isFalse);
  });

  test('sem .git, a chave é a pasta do projeto pelo caminho real (uma junção dá a mesma)', () {
    if (!Platform.isWindows) return;
    if (gitTrustRoot(dir.path) != p.canonicalize(realPath(dir.path))) return; // a pasta temporária está num repositório
    final j = p.join(Directory.systemTemp.path, 'confianca_juncao_${DateTime.now().microsecondsSinceEpoch}');
    final r = Process.runSync('cmd', ['/c', 'mklink', '/J', j, dir.path]);
    if (r.exitCode != 0) return;
    addTearDown(() => Directory(j).deleteSync());
    expect(gitTrustKey(gitTrustRoot(j)), gitTrustKey(gitTrustRoot(dir.path)));
  });
}

/// Um flutter que só conta as chamadas (nada corre).
class _CountingTool extends FlutterTool {
  _CountingTool(super.cmd);
  final calls = <List<String>>[];

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    calls.add(args);
    return 0;
  }
}
