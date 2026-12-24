// m5-ide-1-2-6: o guião do próprio IDE (lib/ide/ide_drive.dart), com um Flutter falso. Os defeitos
// do relatório de 08/12 que o guião apanha: criar projeto sem mensagem (1) e o Flutter doctor sem
// projeto sem nada à vista (3). A falha diz o passo e deixa uma captura.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/confianca_execucao.dart' show executionTrustStorePath;
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/run_target.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/ide_drive.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/main.dart' show LaunchOptions;
import 'package:dartrad_studio/runtime/dartrad.dart' show Application;
import 'package:dartrad_studio/ui/modern/style_choice.dart' show StyleChoicePage;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Um Flutter que não corre nada: o exec devolve [code] e escreve [lines]; o run "arranca" se
/// [runStarts].
class _FakeTool extends FlutterTool {
  _FakeTool({this.code = 0, this.lines = const [], this.runStarts = true}) : super('flutter');
  final int code;
  final List<String> lines;
  final bool runStarts;
  final execs = <List<String>>[];
  var _running = false;

  @override
  bool get isRunning => _running;

  @override
  Future<void> startRun(String cwd, String device, LineSink onLine, void Function(int code) onExit) async {
    if (runStarts) {
      _running = true;
    } else {
      onLine('Error: Unable to find a target device', true);
      onExit(1);
    }
  }

  @override
  Future<void> stop() async => _running = false;

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    execs.add(args);
    for (final l in lines) {
      onLine(l, false);
    }
    return code;
  }

  @override
  Future<List<RunDevice>> devices() async => const [];
}

({IdeDrive drive, List<String> log, Map<String, Uint8List> saved}) driveOf(
  StudioController ctl,
  String script, {
  bool Function(String key)? visible,
}) {
  final log = <String>[];
  final saved = <String, Uint8List>{};
  final d = IdeDrive(
    script: script,
    ctl: ctl,
    log: log.add,
    save: (path, png) async => saved[path] = png,
    capture: () async => Uint8List.fromList([1, 2, 3]),
    isVisible: visible ?? (_) => true,
    visibleWait: const Duration(milliseconds: 100),
    menuActions: {'doctor': () async => ctl.doctor()},
    frame: () async {},
  );
  return (drive: d, log: log, saved: saved);
}

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ide_drive_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('guião inválido: código 2, sem correr nada', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    for (final bad in ['não é json', '[{"voar": 1}]', '[{"wait": "x"}]', '{"steps": 3}']) {
      final r = driveOf(ctl, bad);
      expect(await r.drive.run(), 2, reason: bad);
      expect(r.log.last, startsWith('INVALIDO'));
    }
  });

  test('o passo lang muda a língua do IDE a meio do guião (as capturas em inglês)', () async {
    addTearDown(() => ideLanguage.value = 'pt');
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ideLanguage.value = 'pt';
    var naCaptura = '';
    final d = IdeDrive(
      script: '[{"lang": "en"}, {"screenshot": "a.png"}]',
      ctl: ctl,
      log: (_) {},
      save: (_, _) async {},
      capture: () async {
        naCaptura = ideLanguage.value;
        return Uint8List.fromList([1]);
      },
      isVisible: (_) => true,
      frame: () async {},
    );
    expect(await d.run(), 0);
    expect(naCaptura, 'en', reason: 'a captura já sai em inglês');
    expect(await driveOf(ctl, '[{"lang": "pt"}]').drive.run(), 0);
    expect(ideLanguage.value, 'pt', reason: 'e volta ao português');
    for (final bad in ['[{"lang": "fr"}]', '[{"lang": 1}]']) {
      expect(IdeDrive.check(bad), isNotNull, reason: bad);
    }
  });

  test('defeito 1 de 08/12: criar projeto que falha é uma falha do passo, com o porquê', () async {
    // O flutter create falha (código 1) e não escreve nada.
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool(code: 1));
    final r = driveOf(ctl, '[{"newProject": {"name": "Verificacao1", "dir": "${dir.path.replaceAll(r'\', '/')}"}}]');
    final code = await r.drive.run();
    expect(code, 1);
    final fail = r.log.firstWhere((l) => l.startsWith('FALHOU'));
    expect(fail, startsWith('FALHOU 1 newProject'));
    expect(r.log.last, 'FIM falhou');
    expect(r.saved.keys, ['guiao.falha.png'], reason: 'a falha deixa uma captura');
    // Se o IDE escreveu uma mensagem de erro, o passo diz qual; se não, diz que não houve nenhuma.
    final errors = ctl.messages.where((m) => m.kind == MsgKind.error).toList();
    expect(fail, errors.isEmpty ? contains('sem nenhuma mensagem') : contains(errors.last.text));
  });

  test('defeito 3 de 08/12: o Flutter doctor sem projeto tem de ficar à vista', () async {
    final ctl = StudioController(
      settings: StudioSettings(),
      runtimeSource: '',
      tool: _FakeTool(lines: ['Doctor summary', '[√] Flutter']),
    );
    // Sem o painel das Mensagens no ecrã (como no ecrã de boas-vindas em 08/12): falha.
    final hidden = driveOf(ctl, '[{"doctor": true}, {"expectVisible": "MessagesView"}]', visible: (_) => false);
    expect(await hidden.drive.run(), 1);
    expect(hidden.log.firstWhere((l) => l.startsWith('FALHOU')), contains('MessagesView'));
    // Com ele à vista e a saída nas Mensagens: passa.
    final shown = driveOf(
      ctl,
      '[{"doctor": true}, {"expectVisible": "MessagesView"}, {"expectMessage": "Doctor summary"}]',
    );
    expect(await shown.drive.run(), 0);
    expect(shown.log, [
      'ok 1 doctor',
      'ok 2 expectVisible MessagesView',
      'ok 3 expectMessage Doctor summary',
      'FIM ok',
    ]);
  });

  test('expectMessage falha com o que se esperava; wait e screenshot', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ctl.log('Projeto aberto: x');
    final r = driveOf(
      ctl,
      '[{"wait": 1}, {"screenshot": "a.png"}, {"expectMessage": "aberto"}, {"expectMessage": "não há"}]',
    );
    expect(await r.drive.run(), 1);
    expect(r.saved.keys, containsAll(['a.png', 'guiao.falha.png']));
    expect(
      r.log.firstWhere((l) => l.startsWith('FALHOU')),
      'FALHOU 4 expectMessage não há: nenhuma mensagem com "não há"',
    );
  });

  test('run e stop: a app arranca e para; se não arrancar, o passo falha com o erro', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final ok = driveOf(ctl, '[{"run": true}, {"stop": true}]');
    expect(await ok.drive.run(), 0, reason: ok.log.join(' | '));
    final bad = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool(runStarts: false));
    bad.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final r = driveOf(bad, '[{"run": true}]');
    expect(await r.drive.run(), 1);
    expect(r.log.firstWhere((l) => l.startsWith('FALHOU')), startsWith('FALHOU 1 run: a app não ficou a correr'));
  });

  test('projectTheme muda a cor da marca sem gravar; uma cor que não se lê falha o passo (piloto da 1-2-13)', () async {
    addTearDown(() => Application.seedColor = null);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    final proj = RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1')..fontFamily = 'Roboto';
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    final ok = driveOf(ctl, '[{"projectTheme": {"seed": "#1B5E20"}}]');
    expect(await ok.drive.run(), 0, reason: ok.log.join(' | '));
    expect(proj.seedColor, '#1B5E20');
    expect(proj.fontFamily, 'Roboto', reason: 'o resto do tema fica');
    expect(Application.seedColor, const Color(0xFF1B5E20), reason: 'o designer desenha já com a cor nova');
    expect(File(p.join(dir.path, 'App.radproj')).existsSync(), isFalse, reason: 'o passo não grava o projeto');
    final bad = driveOf(ctl, '[{"projectTheme": {"seed": "verde"}}]');
    expect(await bad.drive.run(), 1);
    expect(bad.log.firstWhere((l) => l.startsWith('FALHOU')), startsWith('FALHOU 1 projectTheme'));
  });

  test('o guião marca o projeto numa loja própria, nunca na do perfil verdadeiro', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final r = driveOf(ctl, '[{"run": true}, {"stop": true}]');
    expect(await r.drive.run(), 0, reason: r.log.join(' | '));
    expect(ctl.executionTrustStore, isNotNull);
    expect(ctl.executionTrustStore, isNot(executionTrustStorePath()));
    expect(File(ctl.executionTrustStore!).existsSync(), isTrue);
  });

  test('um guião só dá confiança a projetos dentro da pasta temporária', () {
    final dentro = Directory.systemTemp.createTempSync('guiao_confia_');
    addTearDown(() => dentro.deleteSync(recursive: true));
    expect(driveMayTrust(dentro.path), isTrue);
    expect(driveMayTrust(p.join(dentro.path, 'App')), isTrue);
    expect(driveMayTrust(Directory.current.path), isFalse, reason: 'o projeto do utilizador fica de fora');
    expect(driveMayTrust(p.join(Directory.systemTemp.path, '..')), isFalse);
  });

  test('executar um projeto em que o guião não pode confiar falha logo, com o motivo (m5-ide-1-3-60)', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    final fora = p.join(Directory.current.path, 'build', 'guiao_fora_teste');
    ctl.loadInMemory(RadProject(dir: fora, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    var asked = false;
    ctl.confirmExecutionTrust = (_, _) async {
      asked = true;
      return Completer<bool>().future; // o diálogo que ninguém responde: antes o guião ficava aqui 20 min
    };
    final r = driveOf(ctl, '[{"run": true}]');
    expect(await r.drive.run().timeout(const Duration(seconds: 20)), 1);
    expect(asked, isFalse);
    expect(r.log.firstWhere((l) => l.startsWith('FALHOU')), allOf(startsWith('FALHOU 1 run'), contains('não confia')));
  });

  test('a loja do guião: a pasta de definições do guião, ou uma pasta temporária própria', () {
    expect(driveTrustStorePath({'DARTRAD_SETTINGS_DIR': 'C:/guiao/def'}).replaceAll(r'\', '/'),
        'C:/guiao/def/confianca_execucao.json');
    final sem = driveTrustStorePath(const {});
    expect(sem, contains('dartrad_drive'));
    expect(sem, isNot(executionTrustStorePath()));
  });

  test('o guião base do portão completo é válido (criar, pôr componente, gravar, abrir, executar, parar)', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    final base = File('tool/guioes/ide_base.json')
        .readAsStringSync()
        .replaceAll('{{pasta}}', dir.path.replaceAll(r'\', '/'));
    final ops = [for (final s in (jsonDecode(base) as Map)['steps'] as List) (s as Map).keys.single];
    expect(ops, containsAllInOrder(['newProject', 'addComponent', 'save', 'open', 'run', 'stop', 'menu', 'expectVisible']));
    // m5-ide-1-2-6: o «abrir» reabre o projeto que o guião gravou (o .radproj tem o nome do projeto).
    final steps = ((jsonDecode(base) as Map)['steps'] as List).cast<Map>();
    expect(steps.firstWhere((s) => s.containsKey('open'))['open'],
        '${dir.path.replaceAll(r'\', '/')}/GuiaoIde/GuiaoIde.radproj');
    // Com o Flutter falso não se cria projeto de verdade (o flutter create não corre): só se valida.
    final r = driveOf(ctl, '{"steps": []}');
    expect(await r.drive.run(), 0);
  });

  test('defeito 4 de 08/12: helpTables falha quando a tabela do manual aparece em markdown cru', () async {
    const lf = '# X\n\n| a | b |\n|---|---|\n| 1 | 2 |\n';
    final crlf = lf.replaceAll('\n', '\r\n');
    expect(helpTablesRender(lf), isTrue);
    expect(helpTablesRender(crlf), isFalse, reason: 'com CR no fim das linhas o parser não vê a tabela');
    expect(helpTablesRender('# Sem tabelas\n\ntexto\n'), isTrue);
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    IdeDrive drive(String text, List<String> log) => IdeDrive(
      script: '[{"helpTables": "01-comecar"}]',
      ctl: ctl,
      log: log.add,
      save: (_, _) async {},
      capture: () async => null,
      helpPage: (_) async => text,
    );
    final ok = <String>[], bad = <String>[];
    expect(await drive(lf, ok).run(), 0);
    expect(await drive(crlf, bad).run(), 1);
    expect(bad.first, 'FALHOU 1 helpTables 01-comecar: as tabelas de "01-comecar" aparecem em markdown cru');
  });

  test('o guião dos cinco defeitos de 08/12 é válido e cobre 1, 3 e 4 (2 e 5 têm teste)', () {
    final script = File('tool/guioes/ide_defeitos_0812.json').readAsStringSync();
    final ops = [for (final s in (jsonDecode(script) as Map)['steps'] as List) (s as Map).keys.single];
    expect(ops, containsAll(['newProject', 'menu', 'expectVisible', 'helpTables']));
  });

  test('menu: corre a ação do menu (a mesma do clique); expectVisible aceita alternativas', () async {
    final ctl = StudioController(
      settings: StudioSettings(),
      runtimeSource: '',
      tool: _FakeTool(lines: ['x']),
    );
    final r = driveOf(
      ctl,
      '[{"menu": "doctor"}, {"expectVisible": "MessagesView|AlertDialog"}]',
      visible: (k) => k == 'AlertDialog',
    );
    expect(await r.drive.run(), 0, reason: r.log.join(' | '));
    final none = driveOf(ctl, '[{"menu": "naoExiste"}]');
    expect(await none.drive.run(), 1);
    expect(none.log.first, contains('não há a ação de menu'));
  });

  test('08/12: uma captura só vale com o ecrã do IDE montado (não na escolha do estilo)', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    final style = driveOf(ctl, '[{"screenshot": "a.png"}]', visible: (k) => k != 'StudioPage');
    expect(await style.drive.run(), 1);
    expect(style.log.first, contains('o ecrã do IDE não está à vista'));
    expect(style.saved.keys, isNot(contains('a.png')), reason: 'não se grava a captura enganadora');
    final ok = driveOf(ctl, '[{"screenshot": "a.png"}]');
    expect(await ok.drive.run(), 0);
    expect(ok.saved.keys, contains('a.png'));
  });

  // 08/12 20:2x: o f2-feito.png mostrava `total` no editor, embora o ficheiro já tivesse `valor`.
  test('expectEditor confere o texto do editor aberto (não só o ficheiro em disco)', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final ok = driveOf(ctl, '[{"expectEditor": "class TForm1"}]');
    expect(await ok.drive.run(), 0, reason: ok.log.join(' | '));
    final bad = driveOf(ctl, '[{"expectEditor": "valor + 1"}]');
    expect(await bad.drive.run(), 1);
    expect(bad.log.first, contains('o editor não mostra "valor + 1"'));
  });

  test('expectEditor espera pelo conteúdo (o texto que chega depois, até ao visibleWait)', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final code = ctl.active!.code;
    Future<void>.delayed(const Duration(milliseconds: 50), () => code.text = '${code.text}\n// chegou');
    final r = driveOf(ctl, '[{"expectEditor": "// chegou"}]');
    expect(await r.drive.run(), 0, reason: r.log.join(' | '));
  });

  test('a captura espera por um frame desenhado antes de capturar', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    final order = <String>[];
    final d = IdeDrive(
      script: '[{"screenshot": "a.png"}]',
      ctl: ctl,
      log: (_) {},
      save: (_, _) async {},
      capture: () async {
        order.add('captura');
        return Uint8List.fromList([1]);
      },
      isVisible: (_) => true,
      frame: () async => order.add('frame'),
    );
    expect(await d.run(), 0);
    expect(order, ['frame', 'captura']);
  });

  test('o guião do F2 e do Ctrl+. confere o editor antes de cada captura', () {
    final steps = [
      for (final s
          in (jsonDecode(File('tool/guioes/ide_f2_ctrl_ponto.json').readAsStringSync()) as Map)['steps'] as List)
        (s as Map).keys.single,
    ];
    for (final shot in [steps.indexOf('screenshot'), steps.lastIndexOf('screenshot')]) {
      expect(steps[shot - 1], 'expectEditor', reason: 'antes da captura $shot');
    }
  });

  testWidgets('StudioPage e StyleChoicePage estão no mapa explícito do expectVisible', (t) async {
    await t.pumpWidget(MaterialApp(home: StyleChoicePage(onContinue: (_) {})));
    expect(widgetOnScreen('StyleChoicePage'), isTrue);
    expect(widgetOnScreen('StudioPage'), isFalse);
  });

  // O guião do Code Insight com o servidor real (m5-ide-1-2-2): completar e a ajuda de assinatura.
  test('expectCompletion e expectSignature: sem servidor, falham com o que se esperava (até ao visibleWait)', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final c = driveOf(ctl, '[{"expectCompletion": "Random"}]');
    expect(await c.drive.run(), 1);
    expect(c.log.first, contains('nenhuma sugestão do servidor com "Random"'));
    final s = driveOf(ctl, '[{"expectSignature": "max("}]');
    expect(await s.drive.run(), 1);
    expect(s.log.first, contains('a ajuda de assinatura não mostra "max("'));
  });

  test('o guião do Code Insight com o servidor real é válido e confere o completar e a assinatura', () {
    final text = File('tool/guioes/ide_code_insight.json').readAsStringSync();
    expect(IdeDrive.check(text), isNull);
    final ops = [for (final s in (jsonDecode(text) as Map)['steps'] as List) (s as Map).keys.single];
    expect(ops, containsAllInOrder(['newProject', 'writeFile', 'openFile', 'cursor', 'expectCompletion']));
    expect(ops, contains('expectSignature'));
  });

  // m6-plataformas-1-3-3: as capturas dos ícones (a paleta, a Estrutura e a janela do ícone da app).
  test('o guião dos ícones é válido: cada página da paleta e a janela do ícone da app, com a captura', () {
    final text = File('tool/guioes/ide_icones.json').readAsStringSync();
    expect(IdeDrive.check(text), isNull);
    final steps = [for (final s in (jsonDecode(text) as Map)['steps'] as List) s as Map];
    final menus = [for (final s in steps) if (s.keys.single == 'menu') s['menu']];
    for (final page in ['Standard', 'Additional', 'Layout', 'Data', 'System']) {
      expect(menus, contains('paleta:$page'), reason: page);
    }
    expect(menus, contains('iconeApp'));
    final shots = [for (final s in steps) if (s.keys.single == 'screenshot') s['screenshot']];
    expect(shots, containsAll([
      'paleta-standard.png',
      'paleta-additional.png',
      'paleta-layout.png',
      'paleta-data.png',
      'paleta-system.png',
      'estrutura-icones.png',
      'icone-da-app.png',
    ]));
  });

  // As capturas da Ajuda da 1.1: pôr dentro de um contentor, selecionar,
  // mudar uma propriedade e arrastar uma camada.
  test('addComponent do guião conserva a altura do TEdit fora da paleta', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    final root = newFormModel('Form1');
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1', m3Metrics: true), [
      (root: root, code: initialUserUnit('Form1')),
    ]);
    final r = driveOf(ctl, '[{"addComponent":{"type":"TEdit","x":16,"y":16}}]');
    expect(await r.drive.run(), 0, reason: r.log.join(' | '));
    expect(root.children.single.props['Height'], 32);
    expect(root.children.single.props['FlutterMetrics'], isNull);
  });

  test('capturas da 1.1: addComponent com parent, select e setProp', () async {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final r = driveOf(ctl, '''[
      {"addComponent": {"type": "TLayerPanel", "x": 16, "y": 16}},
      {"addComponent": {"type": "TLabel", "parent": "LayerPanel1", "x": 20, "y": 20}},
      {"setProp": {"name": "Label1", "prop": "LayerRight", "value": 12}},
      {"select": "Label1"}
    ]''');
    expect(await r.drive.run(), 0, reason: r.log.join(' | '));
    final label = ctl.active!.root.find('Label1')!;
    expect(label.parent!.name, 'LayerPanel1');
    expect(label.props['LayerRight'], 12);
    expect(ctl.active!.selected, same(label));
    final bad = driveOf(ctl, '[{"select": "NaoHa"}]');
    expect(await bad.drive.run(), 1);
    expect(bad.log.first, contains('NaoHa'));
  });

  test('o guião das capturas da Ajuda da 1.1 é válido e tem as capturas da lista', () {
    final text = File('tool/guioes/ide_capturas_ajuda_1_1.json').readAsStringSync();
    expect(IdeDrive.check(text), isNull);
    final steps = [for (final s in (jsonDecode(text) as Map)['steps'] as List) s as Map];
    final shots = [for (final s in steps) if (s.keys.single == 'screenshot') s['screenshot'] as String];
    expect(shots, containsAll([
      'camadas-painel.png',
      'camadas-estrutura.png',
      'camadas-subir-descer.png',
      'camadas-inspetor.png',
      'camadas-antes-de-arrastar.png',
      'camadas-depois-de-arrastar.png',
      'fundo-do-painel.png',
      'modo-programador.png',
    ]));
    expect(steps.map((s) => s.keys.single), contains('dragLayer'));
  });

  test('as opções da linha de comandos: --dartrad-drive guião (e --dartrad-drive=guião)', () {
    expect(ideDriveFile(['--dartrad-drive', 'g.json']), 'g.json');
    expect(ideDriveFile(['--x', '--dartrad-drive=h.json']), 'h.json');
    expect(ideDriveFile(['a.radproj']), isNull);
  });

  testWidgets('expectVisible procura no ecrã pela chave ou pelo tipo', (t) async {
    await t.pumpWidget(const MaterialApp(home: Text('olá', key: ValueKey('saudacao'))));
    expect(widgetOnScreen('saudacao'), isTrue);
    expect(widgetOnScreen('Text'), isTrue);
    expect(widgetOnScreen('MessagesView'), isFalse);
    // Fora do mapa explícito não se procura pelo nome do tipo (muda com --obfuscate).
    expect(widgetOnScreen('MaterialApp'), isFalse);
  });

  // ---- os guiões dos temas de 08/12 (Git, depurador, confiança, F2 e Ctrl+., página Projeto)

  test('todos os guiões de tool/guioes são válidos, e há um por tema de 08/12', () {
    final files = Directory('tool/guioes').listSync().whereType<File>().where((f) => f.path.endsWith('.json'));
    for (final f in files) {
      expect(IdeDrive.check(f.readAsStringSync()), isNull, reason: f.path);
    }
    final names = files.map((f) => f.uri.pathSegments.last).toSet();
    expect(
      names,
      containsAll([
        'ide_git.json',
        'ide_depurador.json',
        'ide_confianca.json',
        'ide_f2_ctrl_ponto.json',
        'ide_paleta_projeto.json',
      ]),
    );
  });

  StudioController noDisco() {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '', tool: _FakeTool());
    File('${dir.path}/pubspec.yaml').writeAsStringSync('name: loja\n');
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    return ctl;
  }

  test('writeFile e expectFile ficam dentro do projeto (fora, o passo falha)', () async {
    final ctl = noDisco();
    final ok = driveOf(
      ctl,
      '{"steps": [{"writeFile": {"path": "lib/a.dart", "text": "int a = 1;\\n"}},'
      '{"expectFile": {"path": "lib/a.dart", "contains": "a = 1"}}]}',
    );
    expect(await ok.drive.run(), 0, reason: ok.log.join('\n'));
    final fora = driveOf(ctl, '{"steps": [{"writeFile": {"path": "../fora.dart", "text": "x"}}]}');
    expect(await fora.drive.run(), 1);
    expect(fora.log.join('\n'), contains('fora do projeto'));
    expect(File('${dir.parent.path}/fora.dart').existsSync(), isFalse);
  });

  test(
    'writeFile grava pela gravação do projeto: uma junção para fora é recusada e a pasta de fora fica vazia',
    () async {
      if (!Platform.isWindows) return;
      final ctl = noDisco();
      final fora = Directory.systemTemp.createTempSync('ide_drive_fora_');
      addTearDown(() => fora.deleteSync(recursive: true));
      final j = '${dir.path}/lib/rad';
      Directory('${dir.path}/lib').createSync(recursive: true);
      final r = Process.runSync('cmd', ['/c', 'mklink', '/J', j.replaceAll('/', r'\'), fora.path]);
      expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
      addTearDown(() => Directory(j).deleteSync());
      final run = driveOf(ctl, '{"steps": [{"writeFile": {"path": "lib/rad/x.dart", "text": "int x = 1;"}}]}');
      expect(await run.drive.run(), 1);
      expect(run.log.join('\n'), contains('fora da pasta do projeto'));
      expect(fora.listSync(), isEmpty);
    },
  );

  test('writeFile verifica antes de criar a pasta: através de uma junção, fora não se cria nada', () async {
    if (!Platform.isWindows) return;
    final ctl = noDisco();
    final fora = Directory.systemTemp.createTempSync('ide_drive_fora2_');
    addTearDown(() => fora.deleteSync(recursive: true));
    final j = '${dir.path}/lib/rad';
    Directory('${dir.path}/lib').createSync(recursive: true);
    final r = Process.runSync('cmd', ['/c', 'mklink', '/J', j.replaceAll('/', r'\'), fora.path]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    addTearDown(() => Directory(j).deleteSync());
    final run = driveOf(ctl, '{"steps": [{"writeFile": {"path": "lib/rad/sub/x.dart", "text": "int x = 1;"}}]}');
    expect(await run.drive.run(), 1);
    expect(run.log.join('\n'), contains('fora da pasta do projeto'));
    expect(fora.listSync(), isEmpty, reason: 'a pasta sub/ não pode nascer fora do projeto');
  });

  test('o texto --dartrad-drive só está no ide_drive.dart, atrás do ideDriveAvailable', () {
    final main = File('lib/main.dart').readAsStringSync();
    final code = main.split('\n').where((l) => !l.trimLeft().startsWith('//')).join('\n');
    expect(code, isNot(contains("'--dartrad-drive")), reason: 'um literal no main fica no AOT da release');
    final drive = File('lib/ide/ide_drive.dart').readAsStringSync();
    expect(drive, contains('if (!ideDriveAvailable) return null;'));
    // O registo do guião também: as três funções do guião começam pela guarda.
    expect(
      RegExp(r'File\? driveLogFile\(String guiao\) \{\s*if \(!ideDriveAvailable\) return null;').hasMatch(drive),
      isTrue,
    );
    expect(LaunchOptions.parse(['--dartrad-drive', 'g.json']).drive, 'g.json');
    expect(LaunchOptions.parse(['--dartrad-drive', 'g.json']).open, isNull);
  });

  test('cursor, expectTrusted, scanWidgets e projectWidget', () async {
    final ctl = noDisco();
    final r = driveOf(ctl, '''{"steps": [
      {"writeFile": {"path": "lib/w.dart", "text": "class Cartao extends StatelessWidget {\\n  const Cartao({super.key, required this.t});\\n  final String t;\\n}\\n"}},
      {"scanWidgets": true},
      {"projectWidget": "Cartao"},
      {"expectTrusted": false},
      {"cursor": "Form1"}
    ]}''');
    expect(await r.drive.run(), 0, reason: r.log.join('\n'));
    expect(ctl.active!.root.descendants.where((c) => c.type == 'TWidgetHost'), hasLength(1));
    final sel = (ctl.activeFile?.code ?? ctl.active!.code).selection;
    expect(sel.baseOffset, greaterThan(0));
  });

  test('um passo novo com o argumento errado torna o guião inválido', () {
    expect(IdeDrive.check('{"steps": [{"breakpoint": {"file": "lib/main.dart"}}]}'), isNotNull);
    expect(IdeDrive.check('{"steps": [{"gitCommit": {"message": "x"}}]}'), isNotNull);
    expect(IdeDrive.check('{"steps": [{"expectTrusted": "sim"}]}'), isNotNull);
    expect(IdeDrive.check('{"steps": [{"breakpoint": {"file": "lib/main.dart", "text": "runApp("}}]}'), isNull);
  });
}
