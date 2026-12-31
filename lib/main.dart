// DartRAD IDE — IDE visual ao estilo Delphi para Dart/Flutter.
//
// Argumentos (úteis para atalhos e testes):
//   --open <projeto.radproj>   abre um projeto
//   --select <Nome>            seleciona um componente
//   --view design|code|generated
//   --screenshot <ficheiro.png> grava uma imagem da janela e fecha (sem caminhos do disco à vista:
//                              a barra de estado só com o nome do projeto, as Mensagens limpas)
//   --message "texto"          com --screenshot, a única linha das Mensagens
//   --ask <texto>              envia uma mensagem ao assistente ao arrancar
//   --theme light|dark|system  tema só para esta sessão
//   --help [página]            abre a Ajuda (ex.: faq, referencia/TEdit)
//   --lang pt|en|system        língua do IDE só para esta sessão
//   --style classic|modern     estilo do IDE só para esta sessão
//   --first-run                mostra a escolha do estilo, como numa instalação nova
//   --files                    mostra a árvore dos ficheiros do projeto
//   --open-file <lib/x.dart>   abre esse ficheiro do projeto num separador
// Variável DARTRAD_API_URL: outro endereço para a API do Claude (testes).
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart' show XTypeGroup, openFile;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart' as ul;

import 'assistant/agent_bridge.dart';
import 'assistant/assistant.dart';
import 'assistant/assistant_settings.dart';
import 'assistant/jarvis.dart';
import 'core/atomic_write.dart' show removeStaleAtomicTemps;
import 'core/dap_cliente.dart';
import 'core/flutter_tool.dart';
import 'core/job_kill.dart';
import 'core/lsp_cliente.dart' show killProcessTree;
import 'core/git_local.dart' show findGitChecked;
import 'core/meta.dart';
import 'core/project_io.dart';
import 'ide/atualizacoes_auto.dart';
import 'ide/code_insight.dart';
import 'core/flow.dart' show flowCodeLanguage;
import 'core/windows_tools.dart';
import 'ide/controller.dart';
import 'ide/project_files.dart' show missingDartWarning;
import 'ide/ide_drive.dart';
import 'ide/depurador.dart';
import 'ide/window_title.dart';
import 'l10n/ide_l10n.dart';
import 'core/loja.dart';
import 'core/perfil_lala_captura.dart';
import 'ui/capture_dialogs.dart';
import 'ui/cpp_tools_notice.dart' show readEnvironmentInBackground;
import 'ui/dialogs.dart';
import 'ui/flutter_em_falta.dart';
import 'ui/help_view.dart';
import 'ui/studio_page.dart';
import 'ui/modern/style_choice.dart';
import 'ui/theme.dart';

/// Tira dos projetos recentes os caminhos relativos (de versões antigas): com a pasta atual na da
/// instalação, um relativo apontaria para outro sítio, e não há como saber de que pasta veio.
void dropRelativeRecents(List<String> recent) => recent.removeWhere((r) => !p.isAbsolute(r));

/// Se o IDE abre na escolha do estilo: numa instalação nova ([settingsFirstRun]) ou com --first-run.
/// O modo de captura e o guião (--dartrad-drive, com a sua pasta de definições nova) não a mostram,
/// a não ser que se peça: no guião, o ecrã do IDE (e as ações de menu dele) tem de estar montado.
bool startsWithStyleChoice(LaunchOptions o, {required bool settingsFirstRun}) =>
    o.firstRun || (settingsFirstRun && o.screenshot == null && o.drive == null);

class LaunchOptions {
  String? open, select, view, screenshot, ask, theme, help, lang, style, message;

  /// Só nas capturas: `--dialog <nome>` abre esse diálogo com dados de demonstração;
  /// `--messages-file <txt>` põe as linhas do ficheiro nas Mensagens (o relatório de uma conversão).
  String? dialog, messagesFile;
  bool firstRun = false;

  /// `--files`: a árvore dos ficheiros à vista; `--open-file lib/x.dart`: abre esse ficheiro do projeto.
  bool showFiles = false;
  String? openFile;

  /// O guião do próprio IDE (--dartrad-drive), só fora de release.
  String? drive;

  static LaunchOptions parse(List<String> args) {
    final o = LaunchOptions()..drive = ideDriveFile(args);
    for (var i = 0; i < args.length; i++) {
      final a = args[i];
      String? next() => i + 1 < args.length ? args[++i] : null;
      switch (a) {
        case '--open':
          o.open = next();
        case '--select':
          o.select = next();
        case '--view':
          o.view = next();
        case '--screenshot':
          o.screenshot = next();
        case '--message':
          o.message = next();
        case '--dialog':
          o.dialog = next();
        case '--messages-file':
          o.messagesFile = next();
        case '--ask':
          o.ask = next();
        case '--theme':
          o.theme = next();
        case '--lang':
          o.lang = next();
        case '--style':
          o.style = next();
        case '--first-run':
          o.firstRun = true;
        case '--files':
          o.showFiles = true;
        case '--open-file':
          o.openFile = next();
        case '--help':
          // A página é opcional: '--help' sozinho abre o manual.
          o.help = (i + 1 < args.length && !args[i + 1].startsWith('--')) ? args[++i] : '01-comecar';
        default:
          // O guião (fora de release): já lido pelo ideDriveFile; salta-se o ficheiro que o segue.
          if (isIdeDriveFlag(a)) {
            next();
          } else if (a.toLowerCase().endsWith('.radproj')) {
            o.open = a;
          }
      }
    }
    return o;
  }

  /// Os caminhos dos argumentos ficam absolutos, ainda com a pasta atual de quem abriu o IDE:
  /// a seguir ela passa a ser a da instalação ([useInstallDirAsCurrent]).
  void resolvePaths() {
    String? abs(String? s) => s == null || s.isEmpty ? s : p.absolute(s);
    open = abs(open);
    screenshot = abs(screenshot);
    messagesFile = abs(messagesFile);
  }
}

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  final runtime = await rootBundle.loadString('lib/runtime/dartrad.dart');
  final opts = LaunchOptions.parse(args)..resolvePaths();
  // Antes de qualquer processo: aberto um .radproj pelo Explorador, a pasta atual seria a do
  // projeto, e um programa chamado só pelo nome procura-se também lá (candidata 1.0.0+14).
  useInstallDirAsCurrent();
  // Um guião (--dartrad-drive, fora de release) usa a pasta de definições que o guiao_ide.dart lhe dá:
  // os projetos de confiança e os recentes do utilizador não mudam.
  applyDriveSettingsDir(drive: opts.drive, env: Platform.environment);
  // A build portátil guarda as definições ao lado do seu .exe (só nela; ver installer/portatil).
  applyPortatilSettingsDir(portatil: kBuildPortatil, env: Platform.environment);
  final settings = StudioSettings.load();
  // Os temporários das definições que uma gravação a meio deixou (de instâncias que já fecharam): nunca os
  // de outra instância viva, e sem esperar nem falhar o arranque.
  if (opts.screenshot == null) unawaited(removeStaleAtomicTemps(dartradDataDir())); // o modo de captura não mexe
  dropRelativeRecents(settings.recent);
  // O modo de captura não grava definições nem mexe nos projetos recentes.
  if (opts.screenshot != null) settings.persist = false;
  final units = {
    for (final e in radUnits.entries) e.key: await rootBundle.loadString('lib/runtime/${e.value.file}'),
    for (final u in radUnits.values)
      for (final x in u.extra) x: await rootBundle.loadString('lib/runtime/$x'),
  };
  // Code Insight (o servidor de linguagem do Dart): nunca no modo de captura. Na primeira vez decide-se
  // pela RAM (com menos de 8 GB fica desligado, com aviso) e a escolha fica nas definições.
  StudioController? ctlRef;
  final insight = opts.screenshot != null
      ? null
      : CodeInsight(log: (t, {warning = false}) => ctlRef?.log(t, warning ? MsgKind.warning : MsgKind.info));
  var lowRam = false;
  if (insight != null && settings.codeInsight == null) {
    final ram = await totalRamBytes();
    settings.codeInsight = codeInsightDefault(null, ram);
    lowRam = settings.codeInsight == false;
    settings.save();
  }
  if (insight != null && settings.codeInsight == false) await insight.setEnabled(false);
  // O depurador (Shift+F9): nunca no modo de captura. Parar mata a árvore toda (a app incluída).
  final flutterCmd = FlutterTool.detect(settings.flutterPath);
  final debugger = opts.screenshot != null
      ? null
      : Debugger(
          client: DebugClient(
            flutterExecutable: flutterCmd,
            killTree: killProcessTree,
            // Um job por sessão (o do Produto): o Parar mata a árvore a pedido; se o IDE fechar ou
            // cair, o Windows mata-a também. Fora do Windows, o killTree.
            startJob: startJobSession,
            killJob: (s) => killJobTree(s as JobSession),
          ),
        );
  // O git que serve (versão mínima: sem ela a proteção contra a configuração do repositório não vale).
  final git = opts.screenshot != null ? (exe: null, reason: null) : findGitChecked();
  final ctl =
      StudioController(
          settings: settings,
          runtimeSource: runtime,
          unitSources: units,
          insight: insight,
          debugger: debugger,
          gitExe: opts.screenshot != null ? null : git.exe,
          gitProblem: opts.screenshot != null ? null : git.reason,
        )
        ..captureMode = opts.screenshot != null
        ..webOpenUrl = ((u) => ul.launchUrl(u, mode: ul.LaunchMode.externalApplication))
        ..procuraAutomaticaPermitida = procuraAutomaticaPermitida(
          captura: opts.screenshot != null,
          guiao: opts.drive != null,
          env: Platform.environment,
        )
        ..showFilesOnStart = opts.showFiles;
  // O alvo Web escolhe o navegador pelo que o próprio Flutter lista (m5-ide-1-3-71).
  ctl.webBrowserProbe = ctl.webBrowserFromFlutter;
  ctlRef = ctl;
  ideDarkMode.init(settings.theme, override: opts.theme);
  ideLanguage.value = resolveIdeLanguage(opts.lang ?? settings.language);
  if (lowRam) {
    ctl.log(
      tr(
        'Code Insight desligado: este computador tem menos de 8 GB de RAM e o servidor de linguagem ocupa '
        'cerca de 1 GB. Liga-o em Ferramentas ▸ Opções.',
      ),
      MsgKind.warning,
    );
  }
  // Os comentários do código gerado (uma ação por completar) seguem a língua do IDE.
  flowCodeLanguage = ideLanguage.value;
  ideLanguage.addListener(() => flowCodeLanguage = ideLanguage.value);
  ideDarkMode.onSaved = (m) {
    settings.theme = m;
    settings.save();
  };
  ideStyle.init(settings.ideStyle, override: opts.style);
  ideStyle.onSaved = (s) {
    settings.ideStyle = s;
    settings.save();
  };
  final aset = AssistantSettings.load();
  final apiUrl = Platform.environment['DARTRAD_API_URL'];
  if (apiUrl != null && apiUrl.isNotEmpty) aset.baseUrl = apiUrl;
  final library = JarvisLibrary(
    root: aset.jarvisRoot,
    // A build da Store não leva o LaLa: o compilar_msix.ps1 tira estes dois scripts do pacote.
    scriptSource: kBuildLoja ? '' : await rootBundle.loadString('tool/jarvis_biblioteca.py'),
    indexScriptSource: kBuildLoja ? '' : await rootBundle.loadString('tool/jarvis_indexar.py'),
  );
  final services = AssistantServices(Assistant(ctl, aset, library: library));
  if (opts.screenshot == null) unawaited(services.applyServer());
  runApp(DartRadStudio(ctl: ctl, opts: opts, services: services));
}

/// Nas capturas de ecrã: as Mensagens sem caminhos do disco (limpas) e, com --message, só essa linha,
/// seguida das linhas do [report] (--messages-file).
void prepareCaptureMessages(StudioController ctl, String? message, {List<String> report = const []}) {
  ctl.clearMessages();
  if (message != null && message.isNotEmpty) ctl.log(message, MsgKind.success);
  for (final l in report) {
    ctl.log(l, MsgKind.info);
  }
}

/// O diálogo a abrir na captura: só com --screenshot e um nome conhecido (fora disso, null).
/// Um nome desconhecido avisa no stderr (um erro no guião não pode dar uma captura sem o diálogo).
/// Porque é que o --ask de uma captura não pode ir ao LaLa (sem um OPENJARVIS_HOME de demonstração, a resposta
/// viria do perfil do utilizador, com a memória dele); null se pode, ou se não é uma captura com --ask.
String? captureAskRefusal(LaunchOptions o, Map<String, String> env) {
  if (o.screenshot == null || o.ask == null) return null;
  return motivoPerfilLalaRecusado(env);
}

String? captureDialogOf(LaunchOptions o) {
  final d = o.dialog;
  if (o.screenshot == null || d == null) return null;
  if (captureDialogsAll.contains(d)) return d;
  stderr.writeln('--dialog: "$d" não existe (${captureDialogsAll.join(', ')})');
  return null;
}

/// As linhas não vazias de --messages-file, só com --screenshot. O ficheiro tem de vir limpo de
/// caminhos pessoais: vai tal e qual para as Mensagens. Se não se ler, avisa no stderr e fica vazio.
List<String> captureReportOf(LaunchOptions o, {String Function(String path)? read}) {
  final f = o.messagesFile;
  if (o.screenshot == null || f == null) return const [];
  try {
    final text = (read ?? (x) => File(x).readAsStringSync())(f);
    return [
      for (final l in const LineSplitter().convert(text))
        if (l.trim().isNotEmpty) l.trimRight(),
    ];
  } on FileSystemException catch (e) {
    stderr.writeln('--messages-file: não foi possível ler $f (${e.message})');
    return const [];
  }
}

class DartRadStudio extends StatefulWidget {
  const DartRadStudio({super.key, required this.ctl, required this.opts, this.services});
  final StudioController ctl;
  final LaunchOptions opts;
  final AssistantServices? services;

  @override
  State<DartRadStudio> createState() => _DartRadStudioState();
}

class _DartRadStudioState extends State<DartRadStudio> with WidgetsBindingObserver {
  final _shotKey = GlobalKey();
  final _navKey = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _life;
  late final IdeWindowTitle _windowTitle;

  /// A mostrar a escolha do estilo: só numa instalação nova (não havia settings.json) ou com
  /// --first-run. O modo de captura não a mostra, a não ser que se peça.
  late bool _choosingStyle = startsWithStyleChoice(widget.opts, settingsFirstRun: widget.ctl.settings.firstRun);

  void _styleChosen(String style) {
    ideStyle.setStyle(style);
    // Grava mesmo que o estilo não mude: a escolha não volta a aparecer.
    widget.ctl.settings
      ..ideStyle = style
      ..save();
    setState(() => _choosingStyle = false);
  }

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onExitRequested: _onExit);
    _windowTitle = IdeWindowTitle(widget.ctl);
    widget.services?.assistant.tools.confirmRun = _confirmAssistantRun;
    widget.services?.assistant.tools.confirmEdit = _confirmExternalEdit;
    WidgetsBinding.instance.addObserver(this);
    // O guião (fora de release) abre o aviso do Flutter em falta com um flutter.bat que não existe.
    if (ideDriveAvailable) {
      ideDriveMenu['avisoFlutterEmFalta'] = () => _warnMissingFlutter(r'C:\nao-existe\flutter\bin\flutter.bat');
    }
    _startup();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _windowTitle.dispose();
    _life.dispose();
    super.dispose();
  }

  /// O Windows mudou entre claro e escuro (conta no modo "seguir o Windows").
  @override
  void didChangePlatformBrightness() => ideDarkMode.refresh();

  /// O assistente (ou um agente pela API local) quer executar a app: pergunta-se sempre.
  Future<bool> _confirmAssistantRun() async {
    final ctx = _navKey.currentState?.overlay?.context; // o do Navigator em si não abre diálogos
    if (ctx == null || !ctx.mounted) return false;
    return await confirmAssistantRun(ctx) ?? false;
  }

  /// Um agente externo (API local ou MCP) quer escrever código no projeto: pergunta-se sempre.
  Future<bool> _confirmExternalEdit(String agent, String preview) async {
    final ctx = _navKey.currentState?.overlay?.context;
    if (ctx == null || !ctx.mounted) return false;
    return await confirmAssistantEdit(ctx, agent, preview) ?? false;
  }

  Future<ui.AppExitResponse> _onExit() async {
    final ctl = widget.ctl;
    final ctx = _navKey.currentState?.overlay?.context; // o do Navigator em si não abre diálogos
    if (ctl.anyDirty && ctx != null) {
      final r = await confirmSave(ctx);
      if (r == null) return ui.AppExitResponse.cancel;
      // Se a gravação falhar (por ex. o pubspec por gravar), não se sai: as alterações perdiam-se.
      if (r && (!ctx.mounted || !await saveAllOrExplain(ctx, ctl))) return ui.AppExitResponse.cancel;
    }
    if (ctl.running) await ctl.stop();
    await ctl.insight?.shutdown(); // o servidor de linguagem não fica órfão
    await ctl.debugger?.shutdown(); // nem o depurador nem a app que ele lançou
    await widget.services?.server.stop();
    return ui.AppExitResponse.exit;
  }

  /// Ao abrir, sem Flutter SDK (m5-ide-1-1-1): a caixa `missing-flutter` e uma linha nas Mensagens.
  /// [flutterCmd] só muda no guião (a ação `avisoFlutterEmFalta`); ao abrir é o do FlutterTool.detect.
  Future<bool> _warnMissingFlutter([String? flutterCmd]) async {
    await WidgetsBinding.instance.endOfFrame;
    final ctx = _navKey.currentState?.overlay?.context;
    final cmd = flutterCmd ?? widget.ctl.tool.flutterCmd;
    if (ctx == null || !ctx.mounted) {
      final w = missingFlutterWarning(cmd);
      if (w != null) widget.ctl.log(w, MsgKind.warning);
      return w != null;
    }
    return warnMissingFlutter(
      ctx,
      flutterCmd: cmd,
      log: (w) => widget.ctl.log(w, MsgKind.warning),
      choose: _chooseFlutterBat,
      openSite: (uri) async {
        await ul.launchUrl(uri, mode: ul.LaunchMode.externalApplication);
      },
    );
  }

  /// «Escolher o flutter.bat…» usa a validação e a gravação das Opções (setFlutterPath).
  Future<void> _chooseFlutterBat() async {
    final f = await openFile(acceptedTypeGroups: [
      XTypeGroup(label: 'flutter.bat', extensions: const ['bat']),
    ]);
    if (f == null) return;
    widget.ctl.setFlutterPath(f.path);
  }

  /// Ao abrir: se o Flutter configurado não tem o dart.exe (um antivírus pode apagá-lo), diz-se
  /// logo numa caixa (no ecrã de boas-vindas ainda não há Mensagens) e também nas Mensagens.
  Future<void> _warnMissingDart() async {
    // Sem o flutter.bat nem se procura o dart.exe: o aviso é o do Flutter em falta.
    if (await _warnMissingFlutter()) return;
    final w = missingDartWarning(widget.ctl.tool.flutterCmd);
    if (w == null) return;
    widget.ctl.log(w, MsgKind.warning);
    await WidgetsBinding.instance.endOfFrame;
    final ctx = _navKey.currentState?.overlay?.context;
    if (ctx == null || !ctx.mounted) return;
    await showIdeDialog<void>(
      ctx,
      (c) => AlertDialog(
        key: const ValueKey('missing-dart'),
        title: Text(tr('Falta o dart.exe do Flutter')),
        content: SizedBox(width: 520, child: Text(w)),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('OK')))],
      ),
    );
  }

  /// Corre o guião do IDE (--dartrad-drive): o `.log` e as capturas ficam ao lado do guião, e o IDE
  /// sai com 0 (passou), 1 (um passo falhou) ou 2 (guião inválido).
  Future<void> _runDrive(String path) async {
    final file = File(path).absolute;
    final dir = file.parent.path;
    final base = p.basenameWithoutExtension(file.path);
    final logFile = driveLogFile(file.path);
    if (logFile == null) {
      stderr.writeln('INVALIDO não consigo escrever o registo do guião ao lado de "${file.path}"');
      exit(2);
    }
    void line(String l) {
      stdout.writeln(l);
      logFile.writeAsStringSync('$l\n', mode: FileMode.append, flush: true);
    }

    var code = 2;
    try {
      await WidgetsBinding.instance.endOfFrame;
      code = await IdeDrive(
        script: file.readAsStringSync(),
        ctl: widget.ctl,
        log: line,
        save: (rel, png) async {
          final out = File(p.join(dir, rel));
          out.parent.createSync(recursive: true);
          out.writeAsBytesSync(png, flush: true);
        },
        capture: () async {
          final b = _shotKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
          if (b == null) return null;
          final img = await b.toImage(pixelRatio: 1.0);
          final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
          return bytes?.buffer.asUint8List();
        },
        failShot: '$base.falha.png',
      ).run();
    } on FileSystemException catch (e) {
      line('INVALIDO não consigo ler o guião "$path": ${e.message}');
    } finally {
      exit(code);
    }
  }

  Future<void> _startup() async {
    final o = widget.opts;
    final drive = o.drive;
    if (drive != null && ideDriveAvailable) unawaited(_runDrive(drive));
    final ctl = widget.ctl;
    if (o.screenshot == null) unawaited(_warnMissingDart());
    if (o.open != null) {
      await ctl.openProject(o.open!);
      final root = ctl.active?.root;
      if (o.select != null && root != null) {
        ctl.selectMany([for (final n in o.select!.split(',')) ?root.find(n.trim())]);
      }
      switch (o.view) {
        case 'code':
          ctl.setView(EditorView.code);
        case 'generated':
          ctl.setView(EditorView.generated);
      }
    }
    final proj = ctl.project;
    if (o.openFile != null && proj != null) ctl.openFile(p.join(proj.dir, o.openFile!));
    if (o.screenshot != null) prepareCaptureMessages(ctl, o.message, report: captureReportOf(o));
    final a = widget.services?.assistant;
    final askRefused = captureAskRefusal(o, Platform.environment);
    if (askRefused != null) stderr.writeln('--ask recusado na captura: $askRefused');
    if (o.ask != null && a != null && askRefused == null) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await a.send(o.ask!);
    }
    if (o.help != null) await WidgetsBinding.instance.endOfFrame; // o Navigator já existe
    final ctx = _navKey.currentState?.overlay?.context; // o do Navigator em si não abre diálogos
    if (o.help != null && ctx != null && ctx.mounted) unawaited(showHelp(ctx, page: o.help));
    final dialog = captureDialogOf(o);
    if (dialog != null) {
      await WidgetsBinding.instance.endOfFrame;
      final c = _navKey.currentState?.overlay?.context;
      if (c != null && c.mounted) unawaited(openCaptureDialog(c, ctl, dialog, assistant: widget.services?.assistant));
    }
    if (o.screenshot != null) {
      // A resposta do modelo (--dialog descricao) antes da captura; no máximo 5 minutos.
      await captureReady().timeout(const Duration(minutes: 5), onTimeout: () {});
      await Future<void>.delayed(const Duration(milliseconds: 1800));
      final boundary = _shotKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary != null) {
        final img = await boundary.toImage(pixelRatio: 1.0);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File(o.screenshot!).writeAsBytesSync(bytes!.buffer.asUint8List());
      }
      exit(0);
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: ideLanguage,
    builder: (context, lang, _) => ListenableBuilder(
      listenable: Listenable.merge([ideDarkMode, ideStyle]),
      builder: (context, _) => MaterialApp(
        title: 'DartRAD IDE',
        debugShowCheckedModeBanner: false,
        theme: ideTheme(),
        darkTheme: ideTheme(dark: true),
        themeMode: ideDarkMode.value ? ThemeMode.dark : ThemeMode.light,
        navigatorKey: _navKey,
        // A captura (--screenshot) inclui os diálogos abertos (ex.: --help).
        builder: (context, child) => RepaintBoundary(key: _shotKey, child: child),
        // Mudar de língua refaz o IDE inteiro (o texto vem de tr(), que não avisa ninguém).
        home: KeyedSubtree(
          key: ValueKey(lang),
          child: _choosingStyle
              ? StyleChoicePage(
                  onContinue: _styleChosen,
                  initialAutoUpdates: widget.ctl.settings.atualizacoesAutomaticas,
                  onAutoUpdates: (v) => widget.ctl.settings.atualizacoesAutomaticas = v, // _styleChosen grava
                )
              : StudioPage(
                  ctl: widget.ctl,
                  assistant: widget.services,
                  readCppTools: Platform.isWindows ? readEnvironmentInBackground : null,
                ),
        ),
      ),
    ),
  );
}
