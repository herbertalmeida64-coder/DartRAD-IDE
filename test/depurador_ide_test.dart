// m5-ide-1-2-1, fatia 1: o depurador no IDE (lib/ide/depurador.dart, o controlador, a margem do
// editor e as teclas), com o adaptador falso de test/dap_falso.dart. Condições do Líder: F9
// intacto; Depurar com atalho próprio; avisos de memória; pontos só nas unidades do utilizador,
// guardados por projeto fora do .rform; Parar e fechar o projeto não deixam nada vivo.
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/dap_cliente.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/run_target.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/depurador.dart';
import 'package:dartrad_studio/ui/code_editor.dart';
import 'package:dartrad_studio/ui/debug_view.dart';
import 'package:dartrad_studio/ui/panels.dart' show MessagesView;
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'dap_falso.dart';

/// Um Flutter que não corre nada: regista o F9.
class _FakeTool extends FlutterTool {
  _FakeTool() : super('flutter');
  final runs = <String>[];

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async =>
      runs.add(device);

  @override
  Future<List<RunDevice>> devices() async => const [];
}

({Debugger debugger, List<FakeDapProcess> started, List<int> killed}) fakeDebugger({
  Duration stackDelay = Duration.zero,
}) {
  final started = <FakeDapProcess>[], killed = <int>[];
  final d = Debugger(
    client: DebugClient(
      flutterExecutable: 'flutter',
      stopGrace: const Duration(milliseconds: 50),
      killTree: (pid) async {
        killed.add(pid);
        for (final f in started) {
          if (f.pid == pid) f.crash(-9);
        }
      },
      starter: (exe, args, {workingDirectory}) async {
        final f = FakeDapProcess(stackDelay: stackDelay);
        started.add(f);
        return f;
      },
    ),
  );
  return (debugger: d, started: started, killed: killed);
}

void main() {
  test('condição 4: pontos de paragem só nas unidades do utilizador; nas zonas geradas, o motivo', () {
    expect(breakpointRefusal('lib/forms/form1.dart'), isNull);
    expect(breakpointRefusal('lib/../../fora.dart'), isNotNull, reason: 'não sai do projeto por ..');
    expect(breakpointRefusal(r'lib\..\..\fora.dart'), isNotNull);
    expect(breakpointRefusal('lib/app/cliente.dart'), isNull);
    expect(breakpointRefusal('lib/forms/form1.g.dart'), contains('gerado'));
    expect(breakpointRefusal('lib/rad/dartrad.dart'), isNotNull);
    expect(breakpointRefusal('pubspec.yaml'), isNotNull);
    expect(breakpointRefusal('test/a_test.dart'), isNotNull);
  });

  test('condição 3: os avisos de memória (deixam continuar; sem números no texto)', () {
    const gb = 1024 * 1024 * 1024;
    expect(debugMemoryWarnings(2 * gb, 16 * gb, insightOn: true), hasLength(1));
    expect(debugMemoryWarnings(5 * gb, 8 * gb, insightOn: true).single, contains('Code Insight'));
    expect(debugMemoryWarnings(5 * gb, 8 * gb, insightOn: false), isEmpty);
    expect(debugMemoryWarnings(null, null, insightOn: true), isEmpty);
    for (final w in debugMemoryWarnings(1, 1, insightOn: true)) {
      expect(w, isNot(contains(RegExp(r'\d'))), reason: 'os números só no manual');
    }
  });

  group('no controlador', () {
    late Directory dir;
    String path(String rel) => p.join(dir.path, rel);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('dartrad_depurar');
      File(path('lib/forms/form1.dart'))
        ..createSync(recursive: true)
        ..writeAsStringSync(initialUserUnit('Form1'));
      File(path('lib/forms/form1.rform')).writeAsStringSync('{"marca":"rform"}');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    StudioController open(Debugger d, {FlutterTool? tool}) {
      // De confiança (m5-ide-1-2-7): sem ela o depurador não arranca.
      final ctl = StudioController(
        settings: StudioSettings()..gitTrusted.add(gitTrustKey(gitTrustRoot(dir.path))),
        runtimeSource: '// runtime',
        tool: tool ?? _FakeTool(),
        debugger: d,
        // A memória lida já (o PowerShell do sistema, com a máquina carregada, demorava segundos e
        // deixava o teste a depender do tempo).
        freeRam: () async => 16 << 30,
        totalRam: () async => 32 << 30,
      );
      ctl.confirmExecutionTrust = (report, action) async => true; // o aviso de confiança não é o assunto destes testes
      ctl.executionTrustStore = '${Directory.systemTemp.path}/confianca_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json'; // sem partilhar marcas entre testes
      final proj = RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1')..runDevice = 'windows';
      ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
      d.projectOpened(dir.path);
      return ctl;
    }

    test('Depurar compila e corre o projeto: pede a confiança para executar, e sem ela não arranca', () async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      final asked = <String>[];
      ctl.confirmExecutionTrust = (report, action) async {
        asked.add(action);
        return false;
      };
      await ctl.debugStart();
      expect(asked, ['run']);
      expect(f.started, isEmpty);
    });

    test('LOW: depois do shutdown (e do dispose), mudar um ponto não rebenta com um aviso a quem já saiu', () async {
      final f = fakeDebugger();
      f.debugger.projectOpened(dir.path);
      await f.debugger.shutdown();
      f.debugger.dispose();
      expect(() => f.debugger.toggle(path('lib/forms/form1.dart'), 3), returnsNormally);
    });

    testWidgets('LOW: os botões do painel do depurador têm pelo menos 32 px e um nome para o leitor de ecrã', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: Scaffold(
            body: Center(
              child: DebugButton(id: 'debug-stop', icon: Icons.stop, tip: 'Parar (Ctrl+F2)', onTap: () {}),
            ),
          ),
        ),
      );
      final size = t.getSize(find.byKey(const ValueKey('debug-stop')));
      expect(size.width, greaterThanOrEqualTo(32));
      expect(size.height, greaterThanOrEqualTo(32));
      expect(find.bySemanticsLabel('Parar (Ctrl+F2)'), findsOneWidget);
    });

    test('condição 4: guardam-se por projeto fora do .rform e voltam ao abrir; na zona gerada recusa', () async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      ctl.toggleBreakpoint(path('lib/forms/form1.dart'), 9);
      ctl.toggleBreakpoint(path('lib/forms/form1.g.dart'), 3);
      expect(ctl.messages.last.text, contains('gerado'));
      expect(File(path(breakpointsFile)).readAsStringSync(), contains('"lib/forms/form1.dart"'));
      expect(File(path('lib/forms/form1.rform')).readAsStringSync(), '{"marca":"rform"}');
      final again = fakeDebugger().debugger..projectOpened(dir.path);
      expect(again.pointsOf(path('lib/forms/form1.dart')), {9});
      expect(again.pointsOf(path('lib/forms/form1.g.dart')), isEmpty);
      ctl.toggleBreakpoint(path('lib/forms/form1.dart'), 9);
      expect(File(path(breakpointsFile)).existsSync(), isFalse, reason: 'sem pontos, sem ficheiro');
      await ctl.closeProject();
    });

    test('Depurar arranca com os pontos; quando para, mostra as variáveis; Parar não deixa nada', () async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      ctl.toggleBreakpoint(path('lib/forms/form1.dart'), 9);
      await ctl.debugStart();
      final a = f.started.single;
      final bp = a.received.firstWhere((m) => m['command'] == 'setBreakpoints')['arguments']! as Map;
      expect((bp['breakpoints'] as List).single, {'line': 9});
      await _until(() => f.debugger.locals.isNotEmpty);
      expect(ctl.debugging, isTrue);
      expect(f.debugger.state, DebugState.paused);
      expect(f.debugger.locals.map((v) => v.name), ['n', 'cliente']);
      await ctl.debugStop();
      expect(a.exited, isTrue);
      expect(f.killed, [a.pid]);
      expect(ctl.debugging, isFalse);
    });

    test('uma pilha que chega depois de a app voltar a correr não deixa uma paragem velha', () async {
      final f = fakeDebugger(stackDelay: const Duration(milliseconds: 80));
      final ctl = open(f.debugger);
      await ctl.debugStart();
      await _until(() => f.debugger.state == DebugState.paused);
      expect(f.debugger.state, DebugState.paused);
      await f.debugger.client.resume();
      // A resposta atrasada (80 ms) do falso tem de chegar: os dois temporizadores estão no mesmo
      // isolate e disparam pela ordem dos prazos, com ou sem carga.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(f.debugger.state, DebugState.running);
      expect(f.debugger.stoppedLine, isNull);
      expect(f.debugger.frames, isEmpty);
      await ctl.debugStop();
    });

    test('fechar o projeto para a sessão e mata a árvore', () async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      await ctl.debugStart();
      await ctl.closeProject();
      expect(f.started.single.exited, isTrue);
      expect(f.killed, [f.started.single.pid]);
    });

    test('condição 6: nesta versão só no Windows (outro destino avisa e não arranca)', () async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      ctl.project!.runDevice = 'chrome';
      await ctl.debugStart();
      expect(f.started, isEmpty);
      expect(ctl.messages.last.text, contains('Windows'));
    });

    testWidgets('condição 2: o F9 executa como sempre e não depura; o Shift+F9 depura', (t) async {
      t.view.physicalSize = const Size(1440, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(() async {
        // Criados aqui dentro: as filas do depurador andam no tempo real (não no falso do teste).
        final f = fakeDebugger();
        final tool = _FakeTool();
        final ctl = open(f.debugger, tool: tool);
        await t.pumpWidget(
          MaterialApp(
            theme: ideTheme(),
            home: StudioPage(ctl: ctl),
          ),
        );
        await t.pump();
        ctl.confirmExecutionTrust = (report, action) async => true; // o aviso de confiança não é o assunto deste teste
        ctl.executionTrustStore = '${Directory.systemTemp.path}/confianca_${identityHashCode(ctl)}_${DateTime.now().microsecondsSinceEpoch}.json'; // sem partilhar marcas entre testes
        await t.sendKeyEvent(LogicalKeyboardKey.f9);
        // Espera-se pelo estado (o run feito), não por um tempo fixo.
        await _until(() => tool.runs.isNotEmpty);
        expect(tool.runs, ['windows']);
        expect(f.started, isEmpty, reason: 'o F9 não lança o depurador');
        await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await t.sendKeyEvent(LogicalKeyboardKey.f9);
        await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        // Espera-se pelo estado (o adaptador arrancado).
        await _until(() => f.started.isNotEmpty);
        expect(f.started, hasLength(1));
        expect(tool.runs, ['windows'], reason: 'o Shift+F9 não passa pelo F9');
        await ctl.debugStop();
      });
    });

    // 08/12, depurador-parado.png: o painel das Mensagens tinha a faixa "BOTTOM OVERFLOWED BY 93 PIXELS".
    testWidgets('parado, o painel das Mensagens à altura da captura não transborda', (t) async {
      await t.runAsync(() async {
        final f = fakeDebugger();
        final ctl = open(f.debugger);
        await ctl.debugStart();
        await _until(() => f.debugger.state == DebugState.paused && f.debugger.locals.isNotEmpty);
        for (final h in [120.0, 150.0, 260.0]) {
          await t.pumpWidget(
            MaterialApp(
              theme: ideTheme(),
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 836,
                    height: h,
                    child: MessagesView(ctl: ctl),
                  ),
                ),
              ),
            ),
          );
          await t.pump();
          expect(t.takeException(), isNull, reason: 'sem faixa de overflow a $h px');
          expect(find.byKey(const ValueKey('debug-view')), findsOneWidget);
        }
        await ctl.debugStop();
      });
    });

    // +15 no master: o diálogo do Modo de programador vale também para o F9 com depurador.
    test('Depurar: com plugins e o Modo de programador desligado, explica e não lança o adaptador', () async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      var help = 0;
      ctl.developerModeNeeded = (_) async => true;
      ctl.developerModeHelp = () async => help++;
      await ctl.debugStart();
      expect(f.started, isEmpty);
      expect(help, 1);
      expect(ctl.messages.last.text, contains('Modo de programador'));
    });

    test('Depurar: a mensagem do Flutter vinda pelo depurador ("requires symlink support") explica', () async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      var help = 0;
      ctl.developerModeHelp = () async => help++;
      f.debugger.client.onOutput?.call('Building with plugins requires symlink support.');
      f.debugger.client.onOutput?.call('Building with plugins requires symlink support.');
      expect(help, 1);
    });

    testWidgets('a margem do editor: um clique marca o ponto, outro desmarca', (t) async {
      final f = fakeDebugger();
      final ctl = open(f.debugger);
      final code = ctl.docs.single.code;
      t.view.physicalSize = const Size(1000, 600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Widget editor() => MaterialApp(
        theme: ideTheme(),
        home: Scaffold(
          body: CodeEditor(
            controller: code,
            breakpoints: ctl.breakpointsOf(code),
            onToggleBreakpoint: (l) => ctl.toggleBreakpointIn(code, l),
          ),
        ),
      );
      await t.pumpWidget(editor());
      final gutter = t.getTopLeft(find.byKey(const ValueKey('code-gutter')));
      await t.tapAt(gutter + const Offset(8, 8 + 2)); // a primeira linha
      expect(ctl.breakpointsOf(code), {1});
      await t.pumpWidget(editor());
      await t.tapAt(gutter + const Offset(8, 8 + 2));
      expect(ctl.breakpointsOf(code), isEmpty);
    });
  });
}

/// Espera até [done] ser verdade (o estado, não um tempo): cede a vez em ciclos curtos, e o limite só
/// existe para o teste acabar com uma falha clara em vez de ficar pendurado.
Future<void> _until(bool Function() done) async {
  final sw = Stopwatch()..start();
  while (!done()) {
    if (sw.elapsed > const Duration(seconds: 60)) fail('o estado esperado não chegou em 60 s');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
