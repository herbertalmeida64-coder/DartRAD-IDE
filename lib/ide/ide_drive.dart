// O GUIÃO DO PRÓPRIO IDE (m5-ide-1-2-6): `dartrad_studio.exe --dartrad-drive guiao.json` corre
// passos sobre o IDE (criar e abrir projeto, pôr um componente, gravar, compilar, Flutter doctor)
// e confirma o que o utilizador veria (mensagens, painéis no ecrã). Mesmo formato do motor do
// runtime: uma linha `ok`/`FALHOU` por passo, `FIM ok`/`FIM falhou`, captura na falha, e o código
// de saída 0 (passou), 1 (um passo falhou) ou 2 (guião inválido). Só fora de release.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show AlertDialog;
import 'package:flutter/widgets.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:path/path.dart' as p;

import '../core/atomic_write.dart' show AtomicFileWrite;
import '../core/dap_cliente.dart' show DebugState;
import '../core/lsp_cliente.dart' show realPath;
import '../core/project_io.dart' show StudioSettings;
import '../runtime/dartrad.dart' show TControl, TLayerPanel;

import '../core/help_docs.dart';
import '../ui/help_view.dart' show loadHelpLibrary;
import '../ui/modern/style_choice.dart' show StyleChoicePage;
import '../ui/panels.dart' show MessagesView;
import '../ui/studio_page.dart' show StudioPage;

import '../l10n/ide_l10n.dart' show ideLanguage, ideLanguages;
import 'controller.dart';

/// Se esta build aceita o guião (como no runtime: nunca em release).
const bool ideDriveAvailable = !kReleaseMode;

/// O guião pedido na linha de comandos (`--dartrad-drive x.json` ou `--dartrad-drive=x.json`).
/// Fora de release só: com [ideDriveAvailable] constante e falso, o compilador corta o resto, e o texto
/// da opção não fica no executável.
String? ideDriveFile(List<String> args) {
  if (!ideDriveAvailable) return null;
  String? file;
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--dartrad-drive') file = i + 1 < args.length ? args[i + 1] : '';
    if (args[i].startsWith('--dartrad-drive=')) file = args[i].substring('--dartrad-drive='.length);
  }
  return file;
}

/// O registo do guião [guiao] (`x.json` → `x.log`, ao lado), vazio; null se não se consegue criar
/// (o IDE sai então com 2, em vez de ficar aberto sem guião nem registo).
File? driveLogFile(String guiao) {
  if (!ideDriveAvailable) return null;
  final file = File(guiao).absolute;
  final log = File(p.join(file.parent.path, '${p.basenameWithoutExtension(file.path)}.log'));
  try {
    log.writeAsStringSync('# $ideDriveSentinel\n');
    return log;
  } on FileSystemException {
    return null;
  }
}

/// O texto-sentinela do motor de guiões: vai na primeira linha do registo de cada guião, e só existe
/// no caminho do guião (atrás do [ideDriveAvailable]). O guião do Setup procura-o no AOT da release:
/// se lá estiver, o motor foi no executável (sem depender de nomes de métodos nem do --obfuscate).
const ideDriveSentinel = 'DARTRAD_IDE_DRIVE_MOTOR';

/// A identidade do Git só do guião, escrita no `.git/config` do projeto temporário em [projectDir]
/// (o IDE tira as GIT_* do ambiente, e numa máquina sem `user.name` o commit do guião falhava). O
/// config global e o do utilizador não mudam. false se [projectDir] não tem `.git/config`.
bool guiaoGitIdentity(String projectDir) {
  if (!ideDriveAvailable) return false;
  final config = File(p.join(projectDir, '.git', 'config'));
  if (!config.existsSync()) return false;
  final text = config.readAsStringSync();
  if (text.contains('guiao@dartrad.localhost')) return true;
  config.writeAsStringSync(
    '${text.endsWith('\n') ? text : '$text\n'}[user]\n\tname = Guião DartRAD\n\temail = guiao@dartrad.localhost\n',
    flush: true,
  );
  return true;
}

/// Se [arg] é a opção do guião (`--dartrad-drive`, seguida do ficheiro). Em release, nunca.
bool isIdeDriveFlag(String arg) {
  if (!ideDriveAvailable) return false;
  return arg == '--dartrad-drive';
}

/// Os tipos que o guião conhece pelo nome (`expectVisible`), sem depender do nome do tipo em tempo de
/// execução. Um tipo novo junta-se aqui.
final Map<String, bool Function(Widget w)> ideDriveTypes = {
  'MessagesView': (w) => w is MessagesView,
  'AlertDialog': (w) => w is AlertDialog,
  'Text': (w) => w is Text,
  // O ecrã do IDE e o da escolha do estilo: uma captura só vale com o do IDE (08/12).
  'StudioPage': (w) => w is StudioPage,
  'StyleChoicePage': (w) => w is StyleChoicePage,
};

/// Se há no ecrã um widget com a chave `ValueKey<String>(name)` ou do tipo [name] de [ideDriveTypes].
bool widgetOnScreen(String name) {
  // Pelo tipo só por este mapa explícito, com `is`: o nome de um tipo muda com --obfuscate.
  final byType = ideDriveTypes[name];
  var found = false;
  void visit(Element e) {
    if (found) return;
    final w = e.widget;
    if ((w.key is ValueKey<String> && (w.key! as ValueKey<String>).value == name) || (byType != null && byType(w))) {
      found = true;
      return;
    }
    e.visitChildren(visit);
  }

  final root = WidgetsBinding.instance.rootElement;
  if (root != null) visit(root);
  return found;
}

/// Se uma página do manual, tal como o IDE a mostra, tem as tabelas desenhadas: se o texto tem uma
/// linha de separação de tabela (`|---|`), o parser do visor tem de ver uma tabela (defeito 4 de
/// 08/12: com CRLF via-se o markdown cru).
bool helpTablesRender(String markdown) {
  final hasTable = RegExp(r'^\s*\|?\s*:?-{3,}', multiLine: true).hasMatch(markdown);
  if (!hasTable) return true;
  // Como o visor (MarkdownView): a linha das palavras-chave sai e as linhas partem-se no \n.
  final src = markdown.split('\n').where((l) => !isHelpKeywordsLine(l)).join('\n');
  final nodes = md.Document(
    extensionSet: md.ExtensionSet.gitHubFlavored,
    encodeHtml: false,
  ).parseLines(src.split('\n'));
  bool anyTable(List<md.Node> ns) =>
      ns.any((n) => n is md.Element && (n.tag == 'table' || anyTable(n.children ?? const [])));
  return anyTable(nodes);
}

/// O texto de uma página do manual como o IDE o carrega (dos assets), ou null se não existir.
Future<String?> _helpPageFromAssets(String id) async => (await loadHelpLibrary()).page(id)?.markdown;

/// As ações do menu que o guião pode correr (`{"menu": "doctor"}`), registadas pelo ecrã do IDE com o
/// mesmo código que o clique no menu corre (por ex. o doctor que abre a janela do resultado).
final ideDriveMenu = <String, Future<void> Function()>{};

class _StepFail implements Exception {
  _StepFail(this.message);
  final String message;
}

/// O motor: corre um guião (JSON) sobre o IDE.
/// A loja das marcas de confiança de um guião: na pasta de definições do guião (DARTRAD_SETTINGS_DIR) ou
/// numa pasta temporária própria. Nunca a do perfil verdadeiro do utilizador.
String driveTrustStorePath(Map<String, String> env) {
  final dir = env['DARTRAD_SETTINGS_DIR'];
  final base = dir != null && dir.isNotEmpty ? dir : p.join(Directory.systemTemp.path, 'dartrad_drive');
  return p.join(base, 'confianca_execucao.json');
}

/// Se um guião pode dar confiança ao projeto em [projectDir]: só dentro da pasta temporária do sistema (onde os
/// guiões criam os projetos); nunca a um projeto do utilizador noutro sítio.
bool driveMayTrust(String projectDir) => p.isWithin(realPath(Directory.systemTemp.path), realPath(projectDir));

class IdeDrive {
  IdeDrive({
    required this.script,
    required this.ctl,
    required this.log,
    required this.save,
    required this.capture,
    this.isVisible = widgetOnScreen,
    this.helpPage = _helpPageFromAssets,
    this.menuActions,
    this.visibleWait = const Duration(seconds: 15),
    this.failShot = 'guiao.falha.png',
    this.frame = _nextFrame,
    this.release = kReleaseMode,
  });

  /// Se é uma build release: aí o passo trustExecution não existe (nos testes, outro).
  final bool release;

  /// Espera por um frame desenhado (a captura mostra o último desenhado: sem isto, saía o ecrã de
  /// antes do F2, 08/12).
  final Future<void> Function() frame;

  static Future<void> _nextFrame() async {
    WidgetsBinding.instance.scheduleFrame();
    await WidgetsBinding.instance.endOfFrame;
  }

  final String script;
  final StudioController ctl;

  /// Uma linha por passo e a linha final.
  final void Function(String line) log;

  /// Grava uma captura (PNG) em [path], relativo à pasta do guião.
  final Future<void> Function(String path, Uint8List png) save;
  final Future<Uint8List?> Function() capture;

  /// Se um widget (chave ou tipo) está no ecrã.
  final bool Function(String name) isVisible;

  /// O texto de uma página do manual (dos assets do IDE).
  final Future<String?> Function(String id) helpPage;

  /// As ações do menu (por omissão as que o ecrã registou em [ideDriveMenu]).
  final Map<String, Future<void> Function()>? menuActions;

  /// Quanto o expectVisible espera que o widget apareça (uma janela que abre depois de uma ação).
  final Duration visibleWait;

  /// A captura tirada quando um passo falha.
  final String failShot;

  static const _ops = {
    'newProject',
    'open',
    'addComponent',
    'save',
    'build',
    'run',
    'stop',
    'doctor',
    'expectMessage',
    'expectVisible',
    'helpTables',
    'menu',
    'wait',
    'screenshot',
    'close',
    // Os temas de 08/12 (m5-ide-1-2-6): Git, depurador, confiança, F2 e Ctrl+., página Projeto.
    'writeFile',
    'expectFile',
    'expectEditor',
    'openFile',
    'cursor',
    'openFlutter',
    'trust',
    'expectTrusted',
    'gitInit',
    'gitCommit',
    'gitRename',
    'expectGit',
    'breakpoint',
    'debugStart',
    // m5-ide-1-2-11: a confiança para executar num projeto de fora, por passo explícito (fora de release).
    'trustExecution',
    'expectDebug',
    'debugStop',
    'rename',
    'quickFix',
    'scanWidgets',
    'projectWidget',
    // O Code Insight com o servidor real (m5-ide-1-2-2): completar e a ajuda de assinatura.
    'expectCompletion',
    'expectSignature',
    // As capturas da Ajuda da 1.1 (camadas e fundo dos painéis).
    'select',
    'setProp',
    'dragLayer',
    // A língua do IDE a meio do guião (as capturas em inglês, 11/12).
    'lang',
    // A cor da marca a meio do guião, sem gravar (a prova visual do piloto da m5-ide-1-2-13).
    'projectTheme',
  };

  /// Se [script] é um guião válido (o motivo, se não for): para validar os guiões sem os correr.
  static String? check(String script) {
    try {
      IdeDrive(
        script: script,
        ctl: StudioController(settings: StudioSettings(), runtimeSource: ''),
        log: (_) {},
        save: (_, _) async {},
        capture: () async => null,
      )._parse();
      return null;
    } on FormatException catch (e) {
      return e.message;
    }
  }

  /// Corre o guião: 0 (tudo passou), 1 (um passo falhou) ou 2 (guião inválido).
  Future<int> run() async {
    final List<(String, Object?)> steps;
    try {
      steps = _parse();
    } on FormatException catch (e) {
      log('INVALIDO ${e.message}');
      return 2;
    }
    for (var i = 0; i < steps.length; i++) {
      final (op, arg) = steps[i];
      final what = '${i + 1} $op${_describe(op, arg)}';
      try {
        await _step(op, arg);
        log('ok $what');
      } catch (e) {
        log('FALHOU $what: ${e is _StepFail ? e.message : e}');
        try {
          final png = await capture();
          if (png != null) await save(failShot, png);
        } catch (_) {}
        log('FIM falhou');
        return 1;
      }
      if (op == 'close') break;
    }
    log('FIM ok');
    return 0;
  }

  String _describe(String op, Object? arg) => switch (op) {
    'close' || 'save' || 'doctor' || 'run' || 'stop' => '',
    'newProject' => ' ${(arg as Map)['name']}',
    'addComponent' => ' ${(arg as Map)['type']}',
    _ => ' $arg',
  };

  List<(String, Object?)> _parse() {
    final Object? json;
    try {
      json = jsonDecode(script);
    } on FormatException {
      throw const FormatException('o guião não é JSON');
    }
    final list = json is Map ? json['steps'] : json;
    if (list is! List) throw const FormatException('o guião é uma lista de passos (ou {"steps": [...]})');
    final out = <(String, Object?)>[];
    for (final (i, s) in list.indexed) {
      if (s is! Map || s.length != 1) throw FormatException('passo ${i + 1}: um objeto com uma ação');
      final op = s.keys.single as String;
      final arg = s.values.single;
      if (!_ops.contains(op)) throw FormatException('passo ${i + 1}: ação desconhecida "$op"');
      final okArg = switch (op) {
        'newProject' => arg is Map && arg['name'] is String && arg['dir'] is String,
        'addComponent' => arg is Map && arg['type'] is String,
        'open' ||
        'expectMessage' ||
        'expectVisible' ||
        'screenshot' ||
        'build' ||
        'helpTables' ||
        'menu' ||
        'openFile' ||
        'cursor' ||
        'openFlutter' ||
        'expectDebug' ||
        'projectWidget' ||
        'expectEditor' ||
        'expectCompletion' ||
        'expectSignature' ||
        'select' => arg is String,
        'setProp' => arg is Map && arg['name'] is String && arg['prop'] is String && arg.containsKey('value'),
        'dragLayer' => arg is Map && arg['name'] is String && arg['dx'] is num && arg['dy'] is num,
        'wait' => arg is int && arg >= 0,
        'lang' => arg is String && ideLanguages.containsKey(arg),
        'writeFile' => arg is Map && arg['path'] is String && arg['text'] is String,
        'expectFile' => arg is Map && arg['path'] is String && arg['contains'] is String,
        'expectTrusted' => arg is bool,
        'gitCommit' => arg is Map && arg['message'] is String && arg['paths'] is List,
        'gitRename' => arg is Map && arg['from'] is String && arg['to'] is String,
        'expectGit' => arg is Map && (arg['changed'] is int || arg['commits'] is int),
        'breakpoint' => arg is Map && arg['file'] is String && (arg['line'] is int || arg['text'] is String),
        'rename' => arg is Map && arg['to'] is String,
        'quickFix' => arg is Map && arg['title'] is String,
        'trustExecution' => arg == true,
        'projectTheme' => arg is Map && arg['seed'] is String,
        'debugStart' => arg == true || (arg is Map && (arg['limite'] == null || (arg['limite'] is int && arg['limite'] > 0))),
        _ => true,
      };
      if (!okArg) throw FormatException('passo ${i + 1}: argumento inválido para "$op"');
      out.add((op, arg));
    }
    return out;
  }

  /// As mensagens de erro desde [from] (para dizer porque falhou um passo).
  String _errorsSince(int from) {
    final errs = [
      for (final m in ctl.messages.skip(from))
        if (m.kind == MsgKind.error) m.text,
    ];
    return errs.isEmpty ? 'sem nenhuma mensagem de erro do IDE' : errs.last;
  }

  /// Marca o projeto do guião, numa loja só do guião (nunca na do perfil verdadeiro do utilizador).
  /// Só marca um projeto que esteja dentro da pasta temporária do guião: um guião não dá confiança a um
  /// projeto do utilizador noutro sítio (o passo falha, como falharia um Executar sem confiança).
  Future<void> _markDriveProject() async {
    ctl.executionTrustStore ??= driveTrustStorePath(Platform.environment);
    final dir = ctl.project?.dir;
    if (dir == null) return;
    // Falha já: sem confiança, o Executar abria o diálogo que ninguém responde e o guião ficava parado até o
    // guiao_ide o cortar aos 20 min, sem nenhuma linha no registo (m5-ide-1-3-60).
    if (!driveMayTrust(dir)) throw _StepFail('o guião não confia em $dir: só nos projetos dentro da pasta temporária');
    await ctl.trustCreatedProject();
  }

  Future<void> _step(String op, Object? arg) async {
    final before = ctl.messages.length;
    switch (op) {
      case 'newProject':
        final m = arg! as Map;
        final ok = await ctl.newProject(m['name'] as String, m['dir'] as String, sample: m['sample'] == true);
        if (!ok || ctl.project == null) throw _StepFail('não criou o projeto (${_errorsSince(before)})');
      case 'open':
        if (!await ctl.openProject(arg! as String)) throw _StepFail('não abriu (${_errorsSince(before)})');
      case 'addComponent':
        final m = arg! as Map;
        final d = ctl.active;
        if (d == null) throw _StepFail('não há formulário aberto');
        // Com "parent", dentro desse contentor (o nome dele); sem ele, no formulário.
        final parentName = m['parent'];
        final parent = parentName is String ? d.root.find(parentName) : d.root;
        if (parent == null) throw _StepFail('não há o contentor $parentName');
        final c = ctl.addComponent(
          m['type'] as String,
          parent,
          Offset(((m['x'] as num?) ?? 20).toDouble(), ((m['y'] as num?) ?? 20).toDouble()),
        );
        if (c == null) throw _StepFail('o componente ${m['type']} não ficou no formulário');
      case 'select':
        final c = ctl.active?.root.find(arg! as String);
        if (c == null) throw _StepFail('não há o componente $arg');
        ctl.select(c);
      case 'setProp':
        final m = arg! as Map;
        final c = ctl.active?.root.find(m['name'] as String);
        if (c == null) throw _StepFail('não há o componente ${m['name']}');
        final pd = c.meta.prop(m['prop'] as String);
        if (pd == null) throw _StepFail('o ${c.type} não tem a propriedade ${m['prop']}');
        ctl.setProp(c, pd, m['value']);
      case 'dragLayer':
        // Como o designer: o retângulo desenhado da camada, deslocado, pelas regras do Produto (nada salta).
        final m = arg! as Map;
        final d = ctl.active;
        final c = d?.root.find(m['name'] as String);
        final panel = c?.parent;
        if (d == null || c == null || panel == null || panel.type != 'TLayerPanel') {
          throw _StepFail('${m['name']} não é uma camada de um TLayerPanel');
        }
        final pr = d.mirror[panel], rt = d.mirror[c];
        final r = pr is TLayerPanel && rt is TControl ? pr.layerRectOf(rt) : null;
        if (r == null) throw _StepFail('a camada ${m['name']} ainda não foi desenhada');
        final dx = (m['dx'] as num).toDouble(), dy = (m['dy'] as num).toDouble();
        ctl.setLayerBounds(
          c,
          (left: r.left + dx, top: r.top + dy, width: r.width, height: r.height),
          (width: panel.numProp('Width'), height: panel.numProp('Height')),
        );
      case 'save':
        if (!await ctl.saveAll(quiet: true)) throw _StepFail('a gravação falhou (${_errorsSince(before)})');
      case 'build':
        await ctl.saveAll(quiet: true); // o hash só existe com o projeto gravado
        await _markDriveProject(); // o guião é do próprio programador (--dartrad-drive): marca o projeto do guião
        await ctl.build(arg! as String);
        final errs = ctl.messages.skip(before).where((x) => x.kind == MsgKind.error).toList();
        if (errs.isNotEmpty) throw _StepFail('a compilação deu erro: ${errs.last.text}');
      case 'run':
        // F9: a app arranca no destino do projeto. Falha se não ficar a correr.
        await ctl.saveAll(quiet: true);
        await _markDriveProject(); // idem (guião do programador)
        await ctl.run();
        if (!ctl.running) throw _StepFail('a app não ficou a correr (${_errorsSince(before)})');
      case 'stop':
        await ctl.stop();
        if (ctl.running) throw _StepFail('a app não parou');
      case 'doctor':
        await ctl.doctor();
      case 'expectMessage':
        final want = arg! as String;
        if (!ctl.messages.any((x) => x.text.contains(want))) throw _StepFail('nenhuma mensagem com "$want"');
      case 'expectVisible':
        // O ecrã já desenhado com o que o passo anterior mudou (sem frames, como nos testes, não espera).
        // Aceita alternativas ("MessagesView|AlertDialog") e espera até [visibleWait] que uma apareça
        // (a janela do doctor abre quando ele acaba).
        final names = (arg! as String).split('|');
        final until = DateTime.now().add(visibleWait);
        while (true) {
          await WidgetsBinding.instance.endOfFrame.timeout(const Duration(seconds: 2), onTimeout: () {});
          if (names.any(isVisible)) break;
          if (DateTime.now().isAfter(until)) throw _StepFail('"$arg" não está no ecrã');
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }
      case 'menu':
        // Como o clique no menu: corre a ação sem esperar que uma janela que ela abra se feche.
        final action = (menuActions ?? ideDriveMenu)[arg! as String];
        if (action == null) throw _StepFail('não há a ação de menu "$arg"');
        unawaited(action());
        await Future<void>.delayed(const Duration(milliseconds: 300));
      case 'helpTables':
        final text = await helpPage(arg! as String);
        if (text == null) throw _StepFail('não há a página "$arg" no manual');
        if (!helpTablesRender(text)) throw _StepFail('as tabelas de "$arg" aparecem em markdown cru');
      case 'projectTheme':
        // Como Projeto ▸ Tema com OK: só a semente muda; o resto do tema e o arranque ficam, e nada se grava.
        final seed = (arg! as Map)['seed'] as String;
        if (!RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(seed)) throw _StepFail('a semente tem de ser #RRGGBB: "$seed"');
        final proj = ctl.project;
        if (proj == null) throw _StepFail('não há projeto aberto');
        ctl.setProjectTheme(
          seedColor: seed,
          secondaryColor: proj.secondaryColor,
          fontFamily: proj.fontFamily,
          themeMode: proj.themeMode,
          startup: proj.startup,
        );
        await frame();
      case 'lang':
        // Como escolher a língua nas Opções: o IDE refaz-se nela (o settings não muda).
        ideLanguage.value = arg! as String;
        await frame();
      case 'wait':
        await Future<void>.delayed(Duration(milliseconds: arg! as int));
      case 'screenshot':
        // A captura tem de mostrar o IDE: em 08/12 o f2-feito.png saiu com a escolha do estilo à frente,
        // e o registo dizia "ok".
        if (!isVisible('StudioPage')) throw _StepFail('o ecrã do IDE não está à vista (a captura não provaria nada)');
        await frame();
        final png = await capture();
        if (png == null) throw _StepFail('não consegui capturar o ecrã');
        await save(arg! as String, png);
      case 'close':
        break;
      case 'writeFile':
        final m = arg! as Map;
        final f = File(_inProject(m['path'] as String));
        // Antes de criar pastas: a parte que já existe do caminho tem de ficar, de verdade, no projeto
        // (uma junção no meio levaria o createSync a criar a pasta lá fora).
        _checkRealInside(f.parent.path, m['path'] as String);
        f.parent.createSync(recursive: true);
        // Pela gravação do projeto: atómica, e recusa se uma ligação ou junção levar para fora dele.
        try {
          f.writeProjectText(ctl.project!.dir, m['text'] as String);
        } on FileSystemException catch (e) {
          throw _StepFail('${m['path']}: ${e.message}');
        }
      case 'expectEditor':
        // O texto do editor aberto (o que o utilizador vê), não o do ficheiro em disco.
        // Espera pelo conteúdo (até [visibleWait]), não por um tempo fixo.
        final want = arg! as String;
        final until = DateTime.now().add(visibleWait);
        while (!((ctl.activeFile?.code ?? ctl.active?.code)?.text.contains(want) ?? false)) {
          if (DateTime.now().isAfter(until)) {
            final open = ctl.activeFile?.code ?? ctl.active?.code;
            throw _StepFail(open == null ? 'não há editor aberto' : 'o editor não mostra "$want"');
          }
          await Future<void>.delayed(const Duration(milliseconds: 50));
        }
      case 'expectFile':
        final m = arg! as Map;
        final f = File(_inProject(m['path'] as String));
        final want = m['contains'] as String;
        if (!f.existsSync() || !f.readAsStringSync().contains(want)) {
          throw _StepFail('${m['path']} não tem "$want"');
        }
      case 'openFile':
        if (!ctl.openFile(_inProject(arg! as String))) throw _StepFail('não abriu $arg');
      case 'cursor':
        final code = ctl.activeFile?.code ?? ctl.active?.code;
        if (code == null) throw _StepFail('não há editor aberto');
        final at = code.text.indexOf(arg! as String);
        if (at < 0) throw _StepFail('"$arg" não está no editor');
        code.selection = TextSelection.collapsed(offset: at + 1);
      case 'openFlutter':
        if (!await ctl.openFlutterProject(arg! as String)) throw _StepFail('não abriu (${_errorsSince(before)})');
      case 'trust':
        await ctl.trustProject();
      case 'expectTrusted':
        if (ctl.projectTrusted != arg) throw _StepFail('a confiança é ${ctl.projectTrusted}, esperava-se $arg');
      case 'gitInit':
        if (!(await ctl.git?.init(withGitignore: true) ?? false)) throw _StepFail('o git não iniciou');
        // A identidade só deste repositório temporário (o commit do guião não depende da máquina).
        if (!guiaoGitIdentity(ctl.project!.dir)) throw _StepFail('sem .git/config no projeto');
        await ctl.refreshGit();
      case 'gitCommit':
        final m = arg! as Map;
        final g = ctl.git;
        if (g == null) throw _StepFail('sem git');
        final r = await g.commit([for (final x in m['paths'] as List) '$x'], m['message'] as String);
        if (!r.ok) throw _StepFail('o commit falhou: ${r.output}');
      case 'gitRename':
        final m = arg! as Map;
        if (ctl.renamePath(_inProject(m['from'] as String), m['to'] as String) == null) {
          throw _StepFail('não mudou o nome de ${m['from']}');
        }
        await ctl.refreshGit();
      case 'expectGit':
        final m = arg! as Map;
        final g = ctl.git;
        if (g == null) throw _StepFail('sem git');
        await g.refresh();
        final changed = m['changed'];
        if (changed is int && g.inside.length != changed) {
          throw _StepFail('${g.inside.length} ficheiro(s) mudado(s), esperavam-se $changed');
        }
        final commits = m['commits'];
        if (commits is int && (await g.history()).length != commits) throw _StepFail('o histórico não tem $commits');
      case 'breakpoint':
        final m = arg! as Map;
        final file = _inProject(m['file'] as String);
        var line = m['line'] as int?;
        // Ou a linha onde está um texto (o código gerado muda de linhas).
        final text = m['text'] as String?;
        if (text != null) {
          final lines = File(file).existsSync() ? File(file).readAsLinesSync() : const <String>[];
          final i = lines.indexWhere((l) => l.contains(text));
          if (i < 0) throw _StepFail('"$text" não está em ${m['file']}');
          line = i + 1;
        }
        ctl.toggleBreakpoint(file, line!);
      case 'debugStart':
        // Com limite (5 min, ou {"limite": segundos}): num projeto de fora ficava à espera do aviso de confiança.
        final limite = arg is Map && arg['limite'] is int
            ? Duration(seconds: arg['limite'] as int)
            : const Duration(minutes: 5);
        try {
          await ctl.debugStart().timeout(limite);
        } on TimeoutException {
          throw _StepFail(ctl.awaitingExecutionTrust
              ? 'à espera da confiança para executar (o aviso de um projeto de fora): põe {"trustExecution": true} '
                    'antes, ou responde ao aviso'
              : 'o depurador não arrancou em ${limite.inSeconds} s (estado ${ctl.debugger?.state.name})');
        }
      case 'trustExecution':
        if (release) throw _StepFail('o passo trustExecution não existe numa build release');
        // A regra de sempre do guião: só projetos dentro da pasta temporária (nunca um projeto do utilizador
        // noutro sítio, nem um descarregado: confiar executa-o, e com artefactos de fora apagava o build).
        final dir = ctl.project?.dir;
        if (dir == null || !driveMayTrust(dir)) {
          throw _StepFail('o guião só confia em projetos dentro da pasta temporária: ${dir ?? 'sem projeto'} não serve');
        }
        // A marca vai para o ficheiro de confiança do guião, nunca para o do utilizador.
        ctl.executionTrustStore ??= driveTrustStorePath(Platform.environment);
        if (!await ctl.trustExecutionForScript()) {
          throw _StepFail('a confiança para executar não ficou dada (${_errorsSince(before)})');
        }
      case 'expectDebug':
        // Espera (a compilação em depuração demora): até 20 vezes o [visibleWait].
        final want = DebugState.values.byName(arg! as String);
        final until = DateTime.now().add(visibleWait * 20);
        while (ctl.debugger?.state != want) {
          if (DateTime.now().isAfter(until)) throw _StepFail('o depurador está ${ctl.debugger?.state}, não $want');
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      case 'debugStop':
        await ctl.debugStop();
      case 'rename':
        final m = arg! as Map;
        final code = ctl.activeFile?.code ?? ctl.active?.code;
        if (code == null) throw _StepFail('não há editor aberto');
        final off = code.selection.baseOffset;
        final prep = await ctl.prepareSymbolRename(code, off);
        if (prep.name == null) throw _StepFail('o F2 recusou: ${prep.refusal}');
        final plan = await ctl.planSymbolRename(code, off, m['to'] as String);
        final why = plan.refusal ?? ctl.applySymbolRename(plan);
        if (why != null) throw _StepFail('o F2 não aplicou: $why');
      case 'quickFix':
        final m = arg! as Map;
        final code = ctl.activeFile?.code ?? ctl.active?.code;
        if (code == null) throw _StepFail('não há editor aberto');
        final want = m['title'] as String;
        // O servidor reanalisa: pede-se outra vez, até [visibleWait], até a correção aparecer.
        final until = DateTime.now().add(visibleWait);
        while (true) {
          final list = await ctl.codeActionsAt(code, code.selection.baseOffset);
          final a = list.where((x) => x.title.contains(want)).firstOrNull;
          if (a != null) {
            final why = await ctl.applyCodeAction(a);
            if (why != null) throw _StepFail('a correção não aplicou: $why');
            break;
          }
          if (DateTime.now().isAfter(until)) throw _StepFail('nenhuma correção com "$want"');
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      case 'expectCompletion':
        // As sugestões do servidor no cursor do editor aberto; o servidor reanalisa, por isso pede-se outra
        // vez até [visibleWait].
        final code = ctl.activeFile?.code ?? ctl.active?.code;
        if (code == null) throw _StepFail('não há editor aberto');
        final want = arg! as String;
        final until = DateTime.now().add(visibleWait);
        while (true) {
          final list = await ctl.serverCompletions(code, code.selection.baseOffset);
          if (list.any((m) => m.name.contains(want))) break;
          if (DateTime.now().isAfter(until)) throw _StepFail('nenhuma sugestão do servidor com "$want"');
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      case 'expectSignature':
        final code = ctl.activeFile?.code ?? ctl.active?.code;
        if (code == null) throw _StepFail('não há editor aberto');
        final want = arg! as String;
        final until = DateTime.now().add(visibleWait);
        while (true) {
          final sig = await ctl.signatureAt(code, code.selection.baseOffset);
          if (sig != null && sig.contains(want)) break;
          if (DateTime.now().isAfter(until)) throw _StepFail('a ajuda de assinatura não mostra "$want"');
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      case 'scanWidgets':
        await ctl.rescanProjectWidgets();
      case 'projectWidget':
        final w = ctl.projectPaletteWidgets.where((x) => x.className == arg).firstOrNull;
        if (w == null) throw _StepFail('"$arg" não está na página Projeto da paleta');
        if (ctl.addProjectWidget(w) == null) throw _StepFail('"$arg" não ficou no formulário');
    }
  }

  /// Falha o passo se o antepassado de [dir] que já existe, resolvidas as ligações, sai do projeto.
  void _checkRealInside(String dir, String rel) {
    final root = realPath(ctl.project!.dir);
    var at = dir;
    while (!Directory(at).existsSync() && p.dirname(at) != at) {
      at = p.dirname(at);
    }
    final real = realPath(at);
    if (real != root && !p.isWithin(root, real)) {
      throw _StepFail('$rel: o destino real fica fora da pasta do projeto (uma ligação ou junção)');
    }
  }

  /// [rel] dentro da pasta do projeto aberto (o guião nunca escreve fora dela).
  String _inProject(String rel) {
    final proj = ctl.project;
    if (proj == null) throw _StepFail('não há projeto aberto');
    final full = p.normalize(p.join(proj.dir, rel));
    if (!p.isWithin(p.normalize(proj.dir), full)) throw _StepFail('"$rel" fica fora do projeto');
    return full;
  }
}
