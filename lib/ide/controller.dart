// Estado do IDE: projeto aberto, formulários, seleção, operações do designer,
// gravação, execução e compilação.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/route_map.dart';
import '../core/modo_programador.dart' as devmode;
import '../core/android_publish.dart';
import '../core/app_icon.dart';
import '../core/codegen.dart';
import '../core/confianca_execucao.dart';
import '../core/dados_desenho.dart';
import '../core/design_tokens.dart';
import '../core/flow.dart';
import '../core/dap_cliente.dart';
import '../core/insight.dart';
import '../core/atomic_write.dart';
import '../core/lsp_cliente.dart';
import '../core/flutter_import.dart';
import '../core/flutter_check.dart';
import '../core/footer_check.dart';
import '../core/flutter_tool.dart';
import '../core/git_local.dart' show createdProjectOwnsTrust, gitTrustKey, gitTrustRoot;
import '../core/host_args.dart';
import '../core/host_builder.dart';
import '../core/layer_geometry.dart';
import '../core/project_widgets.dart';
import '../core/meta.dart';
import '../core/model.dart';
import '../core/modelos.dart';
import '../core/project_assets.dart' show kMaxAssets, kMaxAssetTotalBytes;
import '../core/project_assets_copy.dart';
import '../core/project_io.dart';
import '../core/project_theme.dart';
import '../core/redacao.dart';
import '../core/run_target.dart';
import '../core/web_browser.dart';
import 'project_files.dart';
import 'theme_roles.dart';
import '../runtime/dartrad.dart';
import 'code_highlight.dart';
import 'code_insight.dart';
import 'symbol_rename.dart';
import 'depurador.dart';
import 'git_state.dart';
import 'registry_ui.dart';
import 'supporters.dart';
import '../core/windows_tools.dart';
import 'camadas_editor.dart';
import '../l10n/ide_l10n.dart';

enum EditorView { design, code, generated }

enum MsgKind { info, cmd, error, warning, success }

class Msg {
  Msg(this.text, this.kind, [this.action, this.onClose, this.linkText, this.closeHint]);
  final String text;
  final MsgKind kind;
  final VoidCallback? action;

  /// Com ele, a linha tem um × que a fecha (corre isto); [closeHint] é a dica do ×.
  final VoidCallback? onClose;
  final String? closeHint;

  /// Com ele, só este texto (a seguir ao [text]) é a ligação que corre a [action].
  final String? linkText;

  static final _srcRe =
      RegExp(r'lib[\\/]forms[\\/]([\w]+?)(\.g)?\.dart:(\d+):(\d+)');
  RegExpMatch? get sourceLink => _srcRe.firstMatch(text);
}

/// Uma linha do editor de menus.
class MenuRow {
  MenuRow({
    this.original,
    required this.caption,
    required this.name,
    this.shortCut = '',
    this.checked = false,
    this.enabled = true,
    this.depth = 0,
  });
  final CompModel? original;
  String caption, name, shortCut;
  bool checked, enabled;
  int depth;
}

/// Um formulário aberto no IDE: o desenho, o código e o espelho do runtime.
class FormDoc {
  FormDoc({required this.root, required String code, this.m3Metrics = false})
      : code = DartCodeController(text: code),
        _savedCode = code {
    rebuildMirror();
  }

  CompModel root;
  bool m3Metrics;

  /// O último aviso de ações do rodapé fora da janela (null se não há problema), para não o repetir.
  String? footerWarned;
  final DartCodeController code;
  final FocusNode codeFocus = FocusNode(debugLabel: 'code');
  String _savedCode;

  late TForm mirrorForm;
  final Map<CompModel, TComponent> mirror = Map.identity();
  final Map<TComponent, CompModel> modelOf = Map.identity();

  /// Componentes selecionados; o último é o principal (o do inspetor).
  final List<CompModel> selection = [];
  CompModel? get selected => selection.isEmpty ? null : selection.last;
  set selected(CompModel? c) {
    selection.clear();
    if (c != null) selection.add(c);
  }

  bool isSelected(CompModel c) => selection.any((s) => identical(s, c));
  bool get multi => selection.length > 1;

  bool formDirty = false;
  final List<String> undoStack = [];
  final List<String> redoStack = [];

  String get name => root.name;
  bool get codeDirty => code.text != _savedCode;
  bool get dirty => formDirty || codeDirty;

  void markSaved() {
    _savedCode = code.text;
    formDirty = false;
  }

  void rebuildMirror() {
    mirror.clear();
    modelOf.clear();
    root.material3Layout = m3Metrics && !radClassic;
    mirrorForm = TForm()..m3Metrics = m3Metrics;
    _link(root, mirrorForm);
    _applyAll(root, mirrorForm);
    for (final k in root.children) {
      _addMirror(k, mirrorForm);
    }
    // O alvo pode vir depois da faixa. Só ligar quando já existir todo o espelho.
    for (final m in mirror.keys) {
      if (m.type == 'TNavigationRail') _linkRail(m);
    }
  }

  void _linkRail(CompModel m) {
    final rail = mirror[m] as TNavigationRail;
    for (final key in ['Leading', 'Trailing']) {
      final name = m.props[key];
      final target = name is String ? mirror[root.find(name)] : null;
      rail.setProperty(lowerFirst(key), target is TControl ? target : null);
    }
  }

  void _link(CompModel m, TComponent rt) {
    mirror[m] = rt;
    modelOf[rt] = m;
  }

  void _applyAll(CompModel m, TComponent rt) {
    rt.name = m.name;
    for (final d in m.meta.props) {
      if (d.designOnly) continue;
      applyToMirror(rt, d, d.key == 'LabelType' ? m.prop(d.key) : m.props[d.key]);
    }
  }

  /// Passa uma propriedade do modelo para o componente de desenho. As ligações entre
  /// componentes não se fazem no designer (são código gerado); o componente fica só a saber
  /// o nome do que lhe está ligado (`dataSourceName`), para o desenho o poder mostrar.
  static void applyToMirror(TComponent rt, PropDesc pd, Object? json) {
    final tileHeight = rt is TListTile && pd.key == 'Height';
    final iconSize = (rt is TButton || rt is TIconButton) && (pd.key == 'Height' || pd.key == 'Width');
    final railWidth = rt is TNavigationRail && pd.key == 'Width';
    final progressSize = (rt is TProgressBar && const {'Width', 'Height'}.contains(pd.key)) ||
        (rt.className == 'TActivityIndicator' && const {'Width', 'Height', 'Size'}.contains(pd.key));
    final materialHeight = (rt is TComboBox || rt is TTrackBar || rt is TSwitch) && pd.key == 'Height';
    final tabHeight = rt is TPageControl && pd.key == 'TabBarHeight';
    final cardSize = rt is TFlowPanel && const {'Margin', 'Elevation', 'BorderRadius', 'Padding'}.contains(pd.key);
    final lineSize = rt.className == 'TDivider' && (pd.key == 'Height' || pd.key == 'Width');
    final separatorSize = rt is TItemList && pd.key == 'SeparatorSize';
    // O TRadioButton está numa unidade opcional. Distinguir medidas apagadas de 75 × 25.
    final optionHeight = (pd.key == 'Height' || pd.key == 'Width') &&
        (rt.className == 'TCheckBox' || rt.className == 'TRadioButton');
    // No TEdit, apagar Height repõe a altura natural.
    final editHeight = rt is TEdit && rt.className == 'TEdit' && pd.key == 'Height';
    final barHeight = (rt is TNavigationBar && pd.key == 'Height') || (rt is TForm && pd.key == 'TitleBarHeight');
    if (json == null &&
        (tileHeight || iconSize || railWidth || materialHeight || tabHeight || cardSize || lineSize || separatorSize || progressSize ||
            optionHeight || editHeight || barHeight)) {
      rt.setProperty(pd.dart, null);
      return;
    }
    rt.setProperty(pd.dart, jsonToRuntime(pd, json));
    if (pd.type == PType.component) rt.setProperty('${pd.dart}Name', json is String ? json : '');
  }

  /// Cria o espelho de [m] (e dos filhos) e põe-no dentro de [into].
  void _addMirror(CompModel m, TContainer into) {
    final rt = createRuntime(m.type);
    _link(m, rt);
    _applyAll(m, rt);
    into.add(rt);
    if (rt is TContainer) {
      for (final k in m.children) {
        _addMirror(k, rt);
      }
    }
  }

  void _removeMirror(CompModel m) {
    for (final k in m.descendants) {
      final rt = mirror.remove(k);
      if (rt != null) modelOf.remove(rt);
    }
    final rt = mirror.remove(m);
    if (rt != null) {
      modelOf.remove(rt);
      final parent = rt.parent;
      if (parent is TContainer) parent.remove(rt);
    }
  }
}

/// A partir de quantos caracteres a pasta de um projeto leva um aviso. É uma margem, não um
/// número exato: o limite do Windows é de 260 caracteres por caminho e a compilação para
/// Windows cria, dentro de build\, caminhos com mais de 150 (um por plugin).
const longProjectPath = 100;

/// O aviso para um projeto numa pasta de caminho comprido, ou null se não for preciso.
String? longPathWarning(String dir) => dir.length < longProjectPath
    ? null
    : trf(
        'A pasta do projeto tem {0} caracteres. Num caminho comprido a compilação para Windows pode falhar '
        '(erro FTK1011): se acontecer, passa o projeto para uma pasta curta.',
        [dir.length]);

class StudioController extends ChangeNotifier {
  /// [tool]: outro Flutter (nos testes, um que não corre nada).
  /// [insight]: o Code Insight (só o IDE a sério o passa; nos testes e na captura não há servidor).
  StudioController(
      {required this.settings,
      required String runtimeSource,
      Map<String, String> unitSources = const {},
      FlutterTool? tool,
      this.insight,
      this.debugger,
      this.gitExe,
      this.gitProblem,
      Future<int?> Function()? freeRam,
      Future<int?> Function()? totalRam})
      : tool = tool ?? FlutterTool(FlutterTool.detect(settings.flutterPath)),
        _freeRam = freeRam ?? freeRamBytes,
        _totalRam = totalRam ?? totalRamBytes {
    io = ProjectIO(this.tool, runtimeSource, unitSources: unitSources);
    insight?.addListener(notifyListeners);
    final dbg = debugger;
    if (dbg != null) {
      dbg.addListener(_debuggerChanged);
      // A saída do adaptador passa também pelo reconhecedor do Modo de programador (+15).
      dbg.client.onOutput = (t) {
        if (!_developerModeExplained && isSymlinkPluginError(t)) {
          log(t, MsgKind.error);
          _explainDeveloperMode(duringRun: true);
          return;
        }
        log(t, MsgKind.info);
      };
      // Os avisos do próprio depurador vêm em português com marcas: traduzem-se aqui.
      dbg.client.onNotice = (t, a) => log(trf(t, a), MsgKind.info);
    }
  }

  /// O depurador (o IDE a sério passa-o; nos testes, um com o adaptador falso, ou nenhum).
  final Debugger? debugger;

  /// O git.exe do Git integrado (o MinGit do setup ou o do sistema); null: o menu Git fica cinzento.
  final String? gitExe;

  /// Porque não há git (nenhum encontrado, ou só um antigo demais); o menu Git mostra-o.
  final String? gitProblem;

  /// A memória livre e total do computador, para os avisos ao depurar (os testes passam leitores
  /// instantâneos: os do sistema correm um PowerShell, que com a máquina carregada demora segundos).
  final Future<int?> Function() _freeRam;
  final Future<int?> Function() _totalRam;

  /// O Git do projeto aberto (null sem projeto).
  GitState? git;

  /// Cada chamada ao git (só para os testes que contam processos).
  void Function(List<String> call)? gitOnCall;

  /// Se [dir] é um projeto de confiança para o Git.
  bool gitTrusted(String dir) => settings.gitTrusted.contains(gitTrustKey(gitTrustRoot(dir)));

  /// Liga o Git ao projeto em [dir]. Num projeto que não é de confiança não corre nada (nem o estado):
  /// fica à espera do "Confio neste projeto".
  void startGitFor(String dir) {
    git = GitState(exe: gitExe, projectDir: dir, onCall: gitOnCall, trusted: gitTrusted(dir));
    if (git!.trusted) unawaited(refreshGit());
  }

  /// A confiança no projeto (m5-ide-1-2-7): a mesma do Git. Sem ela não arranca nada que leia a
  /// configuração do projeto e corra programas: o git, o dart language-server (os plugins do
  /// analisador), o depurador. O editor funciona como texto.
  bool get projectTrusted {
    final proj = project;
    return proj != null && gitTrusted(proj.dir);
  }

  // ---------------------------------------------------------------------------
  // A confiança para executar (reports/desenho-aviso-confianca.md): Executar, Compilar e Testes só correm
  // num projeto marcado ou depois de o utilizador aceitar o aviso.
  // ---------------------------------------------------------------------------

  /// Mostra o aviso ao utilizador (o [action] é 'run', 'build', 'test' ou 'import') e devolve se ele
  /// aceita. Sem ele (o assistente, um guião sem o IDE), um projeto sem marca não corre.
  Future<bool> Function(ExecutionTrustReport report, String action)? confirmExecutionTrust;

  /// Onde ficam as marcas (por omissão no perfil do utilizador; só os testes o mudam).
  String? executionTrustStore;

  /// Dentro de um saveAll os saveFile não seguem a marca por si (é o saveAll que a segue, uma vez).
  bool _inSaveAll = false;

  /// O instantâneo dos ficheiros cobertos que corresponde à marca atual (o que a marca viu): quando se marca
  /// ou segue a marca, e quando se abre o projeto. As gravações comparam-se com ele, sem recalcular o hash
  /// no fio da interface; senão, null.
  Map<String, String>? _markedSnapshot;
  String? _markedSnapshotDir;

  void _setMarkedSnapshot(Map<String, String>? s) {
    _markedSnapshot = s;
    _markedSnapshotDir = s == null ? null : project?.dir;
  }

  /// O instantâneo guardado, se ainda corresponde à marca do projeto aberto (sem ler os ficheiros).
  Map<String, String>? _cachedMarkedSnapshot() {
    final proj = project, s = _markedSnapshot;
    if (proj == null || s == null || _markedSnapshotDir != proj.dir) return null;
    final mark = executionTrustMarkOf(proj.dir, store: executionTrustStore);
    return mark != null && executionTrustHashOf(s) == mark ? s : null;
  }

  /// Ao abrir um projeto marcado, lê (fora do fio da interface) o instantâneo que a marca viu.
  Future<void> _primeMarkedSnapshot() async {
    try {
      await _executionSnapshotIfMarked();
    } on Object {
      // sem instantâneo guardado, a primeira gravação pergunta ao disco
    }
  }

  void _logNoHash() => log(
    tr(
      'A confiança não fica guardada (há uma ligação, ficheiros demais ou grandes demais, uma dependência git: '
      'sem commit fixo ou um pubspec que não se lê): volta-se a perguntar de cada vez.',
    ),
    MsgKind.warning,
  );

  /// O instantâneo dos ficheiros cobertos, se o projeto aberto está marcado (senão null: não há marca a
  /// acompanhar). Usa o guardado quando ainda corresponde à marca; senão lê-o do disco, num isolate, e só
  /// o aceita se corresponder à marca.
  Future<Map<String, String>?> _executionSnapshotIfMarked() async {
    final proj = project;
    if (proj == null) return null;
    final mark = executionTrustMarkOf(proj.dir, store: executionTrustStore);
    if (mark == null) {
      _setMarkedSnapshot(null);
      return null;
    }
    final cached = _cachedMarkedSnapshot();
    if (cached != null) return cached;
    final s = await executionTrustSnapshotAsync(proj.dir);
    if (s == null || executionTrustHashOf(s) != mark || project?.dir != proj.dir) return null;
    _setMarkedSnapshot(s);
    return s;
  }

  /// O que uma gravação do projeto pelo IDE escreve (os formulários, o .radproj e o pubspec).
  static bool _projectWrites(String name) {
    final n = name.toLowerCase();
    return n.endsWith('.rform') || n.endsWith('.radproj') || n == 'pubspec.yaml' || n == 'pubspec.lock';
  }

  /// Depois de uma gravação do IDE: a marca acompanha, mas só se os ficheiros cobertos que mudaram desde
  /// [before] são todos de [allowed] (o que o IDE escreveu). Se mais alguma coisa mudou (um pull, outro
  /// editor, um hook novo a meio da gravação), a marca fica e o próximo Executar pergunta.
  Future<void> _followExecutionTrust(
    Map<String, String>? before, {
    required bool Function(String name) allowed,
  }) async {
    final proj = project;
    if (before == null || proj == null) return;
    try {
      final after =
          await followExecutionTrustAsync(proj.dir, before: before, allowed: allowed, store: executionTrustStore);
      if (after != null && project?.dir == proj.dir) _setMarkedSnapshot(after);
    } on Object catch (e) {
      // (o isolate pode lançar o que não é um FileSystemException: a gravação não pode ficar com um erro solto)
      log(trf('Não foi possível atualizar a confiança do projeto: {0}', ['$e']), MsgKind.warning);
    }
  }

  /// O instantâneo da marca, só se o disco ainda é o que a marca viu: se algo mudou por fora desde a marca
  /// (um pull), não há marca a acompanhar e a gravação do IDE não a ratifica.
  Future<Map<String, String>?> _markedSnapshotUnchanged() async {
    final proj = project;
    final cached = await _executionSnapshotIfMarked();
    if (cached == null || proj == null) return null;
    final disk = await executionTrustSnapshotAsync(proj.dir);
    return disk != null && executionTrustChanged(cached, disk).isEmpty ? cached : null;
  }

  /// Se [rel] (relativo ao projeto) pode ser um ficheiro que a marca cobre (uma verificação rápida, só para
  /// não percorrer o projeto a cada Ctrl+S de um ficheiro que não conta).
  static bool _mayBeCovered(String rel) {
    final r = rel.replaceAll(r'\', '/').toLowerCase();
    return r.startsWith('hook/') ||
        r.startsWith('dartrad_design/') ||
        r.startsWith('windows/') ||
        r.startsWith('android/') ||
        r.endsWith('.rform') ||
        r.endsWith('.radproj') ||
        r.startsWith('pubspec') ||
        !r.contains('/') && r.endsWith('.radproj');
  }

  final _savedNames = <String>{};
  Future<void> _followChain = Future<void>.value();

  /// Depois de um Ctrl+S de [saved]: as gravações seguem-se uma a uma (cada uma compara com o instantâneo
  /// que a marca tem, e os ficheiros gravados entretanto contam todos), fora do fio da interface.
  void _queueFollow(String saved) {
    if (!_mayBeCovered(saved)) return;
    _savedNames.add(saved);
    _followChain = _followChain.then((_) async {
      final names = Set<String>.of(_savedNames);
      final before = _cachedMarkedSnapshot();
      if (before == null) return;
      await _followExecutionTrust(before, allowed: names.contains);
      _savedNames.removeAll(names);
    });
    unawaited(_followChain);
  }

  /// O projeto foi criado aqui pelo IDE: marca-se logo.
  Future<void> trustCreatedProject() async {
    final proj = project;
    if (proj == null) return;
    try {
      final s = await trustExecutionSnapshotAsync(proj.dir, store: executionTrustStore);
      if (s != null && project?.dir == proj.dir) _setMarkedSnapshot(s);
    } on FileSystemException catch (e) {
      log(trf('Não foi possível guardar a confiança do projeto: {0}', [e.message]), MsgKind.warning);
    }
  }

  /// No fim de uma importação: o aviso uma vez («Confias neste projeto?»). «Sim» marca; «Não» importa
  /// sem marca (o primeiro Executar pergunta). Sem quem pergunte, não marca.
  Future<void> offerImportTrust() async {
    try {
      await _offerImportTrustInner();
    } on Object catch (e) {
      log(trf('Não foi possível verificar a confiança do projeto: {0}', ['$e']), MsgKind.error);
    }
  }

  Future<void> _offerImportTrustInner() async {
    final proj = project;
    final ask = confirmExecutionTrust;
    if (proj == null || ask == null) return;
    var expected = await executionTrustHashAsync(proj.dir);
    final report = await executionTrustReportAsync(proj.dir);
    if (_trustBlocked(report, MsgKind.warning)) return;
    if (!await ask(report, 'import')) {
      log(tr('Importado sem confiança: o primeiro Executar volta a perguntar.'));
      return;
    }
    // Com .dart_tool/build de fora, o «Sim» também os apaga e faz o pub get antes de marcar.
    if (report.foreignArtifacts) {
      final h = await _clearForeignArtifacts(proj);
      if (!h.ok) {
        log(tr('Importado sem confiança: o primeiro Executar volta a perguntar.'));
        return;
      }
      expected = h.hash;
    }
    if (expected == null) _logNoHash();
    try {
      if (expected != null) {
        final s = await trustExecutionSnapshotAsync(proj.dir, store: executionTrustStore, expectedHash: expected);
        if (s == null) {
          log(tr('O projeto mudou enquanto o via: o primeiro Executar volta a perguntar.'), MsgKind.warning);
        } else if (project?.dir == proj.dir) {
          _setMarkedSnapshot(s);
        }
      }
    } on FileSystemException catch (e) {
      log(trf('Não foi possível guardar a confiança do projeto: {0}', [e.message]), MsgKind.warning);
    }
  }

  /// Se o aviso não pode pedir confiança (caracteres invisíveis, um formulário que não se pôde ler, ou mais
  /// do que se consegue mostrar): diz porquê. Falha fechada: o que o aviso não vê, o utilizador não vê.
  bool _trustBlocked(ExecutionTrustReport report, MsgKind kind) {
    if (!report.blocked) return false;
    log(
      report.unreadable
          ? tr('Um formulário do projeto não se pôde ler (grande demais, estragado ou estranho): não se pede confiança.')
          : report.hidden
              ? tr('O projeto tem caracteres invisíveis ou de direção do texto no código dos formulários: não se pede confiança.')
              : tr('O projeto tem mais Dart livre nos formulários do que o aviso consegue mostrar (mais de 500 coisas, ou um texto cortado): não se pede confiança.'),
      kind,
    );
    return true;
  }

  /// A pasta do SDK do Flutter: pelo caminho completo do flutter ou, se o IDE só tem o nome (vem do PATH),
  /// pela pasta do PATH onde ele está; senão null (os pacotes do SDK deixam de servir: falha fechada).
  String? _flutterSdkDir() => executionFlutterSdkDir(tool.flutterCmd);

  /// Se o .dart_tool/package_config.json só aponta para a cache do pub, o SDK, o projeto e as dependências path:
  /// da marca, e o build/ é o que o IDE deixou no fim do último build (o carimbo no perfil). Num isolate.
  Future<bool> _buildArtifactsClean(RadProject proj) => executionBuildArtifactsClean(
    proj.dir,
    store: executionTrustStore,
    pubCacheDir: executionPubCacheDir(Platform.environment),
    flutterSdkDir: _flutterSdkDir(),
  );

  /// No fim de um build, de uns testes ou de uma execução do IDE: o build/ passa a ser o do IDE.
  Future<void> _stampBuild() async {
    final proj = project;
    if (proj == null) return;
    try {
      await executionStampBuild(proj.dir, store: executionTrustStore);
    } on Object {
      // sem carimbo (o isolate pode lançar o que não é um FileSystemException), o próximo Executar volta a perguntar
    }
  }

  /// Apaga o .dart_tool e o build que vieram com o projeto (o utilizador carregou em «Apagar … e executar»):
  /// artefactos de fora, que um zip pode trazer já feitos. Uma ligação apaga-se a ela, nunca ao destino.
  bool _deleteForeignArtifacts(String dir) {
    // O .dart_tool e o build da raiz e as pastas de compilação de windows/ e android/: tudo o que a marca salta.
    for (final name in executionTrustForeignPaths(dir)) {
      final path = p.join(dir, name);
      try {
        switch (FileSystemEntity.typeSync(path, followLinks: false)) {
          case FileSystemEntityType.link:
            Link(path).deleteSync();
          case FileSystemEntityType.directory:
            Directory(path).deleteSync(recursive: true);
          default:
            break;
        }
      } on FileSystemException catch (e) {
        log(trf('Não foi possível apagar {0}: {1}', [name, e.message]), MsgKind.error);
        return false;
      }
    }
    return true;
  }

  /// Um .dart_tool ou build que vieram com o projeto (um zip pode trazer um package_config.json que
  /// redireciona pacotes, ou um runner já compilado): o IDE apaga-os e refaz o pub get, e a marca só vale
  /// depois dele. O pub get só pode ter mexido no pubspec.lock; se mais alguma coisa mudou, não se marca.
  /// Devolve se correu bem e o hash do projeto como ficou (com o pubspec.lock novo).
  Future<({bool ok, String? hash})> _clearForeignArtifacts(RadProject proj) async {
    log(tr('Há .dart_tool/build vindos de fora: o IDE apaga-os e faz um pub get antes de executar.'), MsgKind.info);
    if (!_deleteForeignArtifacts(proj.dir)) return (ok: false, hash: null);
    final before = await executionTrustSnapshotAsync(proj.dir);
    if (!await _pubGet()) return (ok: false, hash: null);
    final after = await executionTrustSnapshotAsync(proj.dir);
    if (before != null &&
        (after == null || !executionTrustChanged(before, after).every((n) => n == 'pubspec.lock'))) {
      log(tr('O projeto mudou enquanto o via: tenta outra vez.'), MsgKind.warning);
      return (ok: false, hash: null);
    }
    return (ok: true, hash: after == null ? null : executionTrustHashOf(after));
  }

  /// A guarda de Executar, Compilar e Testes: true se o projeto está marcado, ou se o utilizador aceita o
  /// aviso (e então marca-se o que ele viu). Sem quem pergunte, ou com o aviso recusado, false.
  Future<bool> _ensureExecutionTrust(String action, {Future<bool> Function(ExecutionTrustReport, String)? askWith}) async {
    try {
      return await _ensureExecutionTrustInner(action, askWith: askWith);
    } on Object catch (e) {
      // (o isolate do hash pode lançar o que não é um FileSystemException: falha fechada, e diz-se)
      log(trf('Não foi possível verificar a confiança do projeto: {0}', ['$e']), MsgKind.error);
      return false;
    }
  }

  Future<bool> _ensureExecutionTrustInner(String action, {Future<bool> Function(ExecutionTrustReport, String)? askWith}) async {
    final proj = project;
    if (proj == null) return false;
    if (await executionTrustedAsync(proj.dir, store: executionTrustStore)) {
      // A marca vale, mas o .dart_tool e o build não entram nela: têm de ser os que o IDE deixou (com a app a
      // correr, o hot reload não os volta a validar).
      if (running || await _buildArtifactsClean(proj)) return true;
      log(tr('O .dart_tool ou o build não são os que o IDE deixou: volta a perguntar.'), MsgKind.info);
    }
    final ask = askWith ?? confirmExecutionTrust;
    if (ask == null) {
      log(tr('Este projeto não foi criado neste PC e ainda não confiaste nele: não se executa.'), MsgKind.warning);
      return false;
    }
    // O hash calcula-se antes de mostrar: confia-se no que o utilizador viu.
    var expected = await executionTrustHashAsync(proj.dir);
    final report = await executionTrustReportAsync(proj.dir);
    if (_trustBlocked(report, MsgKind.error)) return false;
    awaitingExecutionTrust = true;
    notifyListeners();
    final bool yes;
    try {
      yes = await ask(report, action);
    } finally {
      awaitingExecutionTrust = false;
      notifyListeners();
    }
    if (!yes) {
      log(tr('Cancelado: o projeto não foi executado.'));
      return false;
    }
    // Um .dart_tool ou build que vieram com o projeto (um zip pode trazer um package_config.json que
    // redireciona pacotes, ou um runner já compilado): o botão foi «Apagar .dart_tool e build e executar», por
    // isso o IDE apaga-os e refaz o pub get antes de executar; a marca só vale depois dele. O pub get só pode
    // ter mexido no pubspec.lock; se mais alguma coisa mudou, não se marca.
    if (report.foreignArtifacts) {
      final h = await _clearForeignArtifacts(proj);
      if (!h.ok) return false;
      expected = h.hash;
    }
    if (expected == null) {
      _logNoHash();
    } else {
      try {
        final s = await trustExecutionSnapshotAsync(proj.dir, store: executionTrustStore, expectedHash: expected);
        if (s == null) {
          log(tr('O projeto mudou enquanto o via: tenta outra vez.'), MsgKind.warning);
          return false;
        }
        if (project?.dir == proj.dir) _setMarkedSnapshot(s);
      } on FileSystemException catch (e) {
        log(trf('Não foi possível guardar a confiança do projeto: {0}', [e.message]), MsgKind.warning);
        return false;
      }
    }
    return true;
  }

  /// Se o IDE está à espera de que o utilizador responda ao aviso da confiança para executar (m5-ide-1-2-11: o
  /// guião diz isto quando o debugStart passa do limite).
  bool awaitingExecutionTrust = false;

  /// O passo {"trustExecution": true} do guião do IDE: dá a confiança para executar ao projeto aberto sem o aviso,
  /// e fica escrito nas Mensagens. Nunca numa build release (o guião só corre em depuração). As recusas do aviso
  /// (o que não se consegue mostrar) valem na mesma.
  Future<bool> trustExecutionForScript() async {
    if (kReleaseMode) return false;
    log(tr('O guião deu a confiança para executar a este projeto (passo trustExecution), sem o aviso.'),
        MsgKind.warning);
    return _ensureExecutionTrust('run', askWith: (_, _) async => true);
  }

  /// "Confio neste projeto": guarda a escolha nas definições do utilizador (pela raiz do repositório,
  /// ou pela pasta do projeto pelo caminho real) e liga o Git e o Code Insight de uma vez.
  Future<void> trustProject() async {
    final proj = project;
    final dir = proj?.dir ?? git?.projectDir;
    if (dir == null) return;
    settings.gitTrusted.add(gitTrustKey(gitTrustRoot(dir)));
    settings.save();
    git?.trusted = true;
    notifyListeners();
    await refreshGit();
    if (proj != null) await _startCodeInsight(proj);
    notifyListeners();
  }

  /// O mesmo que [trustProject] (o nome antigo, do Git).
  Future<void> trustGitProject() => trustProject();


  /// Lê o estado do git outra vez (ao abrir, ao gravar e ao voltar à janela; nunca num ciclo).
  Future<void> refreshGit() async {
    await git?.refresh();
    notifyListeners();
  }

  /// O Code Insight (servidor de linguagem do Dart), ou null sem ele.
  final CodeInsight? insight;

  final StudioSettings settings;
  final FlutterTool tool;
  late final ProjectIO io;

  RadProject? project;
  final List<FormDoc> docs = [];
  FormDoc? active;
  String? paletteTool;
  EditorView view = EditorView.design;
  final List<Msg> messages = [];
  bool busy = false;
  /// O texto da barra de estado. Sem nada posto, "Pronto" na língua do IDE do momento (o
  /// controlador nasce antes de a língua estar escolhida, no arranque).
  String get status => _status ?? tr('Pronto');
  set status(String s) => _status = s;
  String? _status;
  String? _lastRunForms;
  String? _clipboard;

  bool get running => tool.isRunning;
  bool get anyDirty => docs.any((d) => d.dirty) || files.any((f) => f.dirty);
  CompModel? get selected => active?.selected;

  // ---------------------------------------------------------------------------
  // Mensagens
  // ---------------------------------------------------------------------------

  void log(
    String text, [
    MsgKind kind = MsgKind.info,
    VoidCallback? action,
    VoidCallback? onClose,
    String? linkText,
    String? closeHint,
  ]) {
    _appendMessage(Msg(text, kind, action, onClose, linkText, closeHint));
    notifyListeners();
  }

  void _appendMessage(Msg message) {
    messages.add(message);
    if (messages.length > 4000) messages.removeRange(0, 1000);
  }

  static final _errRe = RegExp(r'\b(error|Error|ERROR|Exception|FAILURE|failed)\b');
  static final _warnRe = RegExp(r'\b(warning|Warning|WARNING)\b');

  void _toolLine(String line, bool isError) {
    if (line.trim().isEmpty) return;
    if (!_developerModeExplained && isSymlinkPluginError(line)) {
      log(line, MsgKind.error);
      _explainDeveloperMode(duringRun: true);
      return;
    }
    final kind = _errRe.hasMatch(line)
        ? MsgKind.error
        : _warnRe.hasMatch(line)
            ? MsgKind.warning
            : MsgKind.info;
    // (as recusas do flutter_tool vêm em português; o resto do stderr passa como está)
    log(isError ? trLinha(line) : line, kind);
  }

  /// O texto das Mensagens para copiar: com «Copiar sem nomes» ligado, cada linha passa pela redação comum (sem
  /// caminhos absolutos nem a conta; a pasta do projeto vira «`<projeto>`»). As linhas no ecrã não mudam.
  String messagesForCopy() {
    if (!settings.copiarSemNomes) return messages.map((m) => m.text).join('\n');
    final dirs = [?project?.dir];
    final homes = reportHomes();
    return messages
        .map((m) => m.text.split('\n').map((l) => redactForReport(l, projectDirs: dirs, homes: homes)).join('\n'))
        .join('\n');
  }

  /// Liga ou desliga o «Copiar sem nomes» (fica nas definições).
  void setCopiarSemNomes(bool on) {
    settings.copiarSemNomes = on;
    settings.save();
    notifyListeners();
  }

  void clearMessages() {
    messages.clear();
    notifyListeners();
  }

  void _setStatus(String s, {bool? isBusy}) {
    status = s;
    if (isBusy != null) busy = isBusy;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Projeto
  // ---------------------------------------------------------------------------

  void _applyStyle() {
    radStyle = (project?.classic ?? false) ? TRadStyle.rsClassic : TRadStyle.rsMaterial;
    // O designer desenha com o tema do projeto (cor principal e fonte; sempre claro).
    final p = project;
    Color? real(String? s) {
      final c = (s == null || s.trim().isEmpty) ? null : colorFromJson(s.trim());
      return c is TThemeColor ? null : c;
    }

    Application.seedColor = real(p?.seedColor);
    Application.secondaryColor = real(p?.secondaryColor);
    Application.tertiaryColor = real(p?.tertiaryColor);
    Application.errorColor = real(p?.errorColor);
    Application.fontFamily = (p == null || p.fontFamily.trim().isEmpty) ? null : p.fontFamily.trim();
    _applyThemeBlock(p?.theme);
  }

  /// O que o bloco "tema" muda, no designer (os papéis do modo claro, os raios e a densidade).
  void _applyThemeBlock(ProjectTheme? t) {
    final light = t?.light ?? const <String, String>{};
    Application.lightColors = light.isEmpty ? null : (c) => withThemeRoles(c, light);
    Application.controlRadius = t?.controlRadius;
    Application.cardRadius = t?.cardRadius;
    Application.dialogRadius = t?.dialogRadius;
    Application.density = switch (t?.density) {
      'compacta' => VisualDensity.compact,
      'padrao' => VisualDensity.standard,
      'confortavel' => VisualDensity.comfortable,
      _ => null,
    };
  }

  static bool _sameThemeBlock(ProjectTheme? a, ProjectTheme? b) =>
      identical(a, b) || (a != null && b != null && jsonEncode(a.toJson()) == jsonEncode(b.toJson()));

  /// Muda o tema e o arranque do projeto (Projeto ▸ Opções do projeto).
  /// [tertiaryColor] e [errorColor] a null ficam como estão; [block] a null deixa o bloco "tema" como está
  /// (para o tirar passa-se `(value: null)`).
  void setProjectTheme({
    required String seedColor,
    required String secondaryColor,
    required String fontFamily,
    required String themeMode,
    required String startup,
    String? tertiaryColor,
    String? errorColor,
    ({ProjectTheme? value})? block,
  }) {
    final proj = project;
    if (proj == null) return;
    tertiaryColor ??= proj.tertiaryColor;
    errorColor ??= proj.errorColor;
    final theme = block == null ? proj.theme : block.value;
    if (_sameThemeBlock(proj.theme, theme) &&
        proj.seedColor == seedColor &&
        proj.secondaryColor == secondaryColor &&
        proj.tertiaryColor == tertiaryColor &&
        proj.errorColor == errorColor &&
        proj.fontFamily == fontFamily &&
        proj.themeMode == themeMode &&
        proj.startup == startup) {
      return;
    }
    proj
      ..seedColor = seedColor
      ..secondaryColor = secondaryColor
      ..tertiaryColor = tertiaryColor
      ..errorColor = errorColor
      ..fontFamily = fontFamily
      ..themeMode = themeMode
      ..startup = startup
      ..theme = theme;
    _applyStyle();
    for (final d in docs) {
      d.formDirty = true;
    }
    notifyListeners();
  }

  /// Aplica o tema vindo de design tokens (Ferramentas ▸ Importar tema): os lugares
  /// que a proposta ocupa substituem os do projeto, pelo mesmo caminho das Opções
  /// do projeto (fica por gravar, como quando se muda o tema à mão).
  void applyDesignTokens(TokenImportPlan plan) {
    final proj = project;
    if (proj == null) return;
    final v = plan.apply(projectThemeOf(proj));
    setProjectTheme(
      seedColor: v.seedColor,
      secondaryColor: v.secondaryColor,
      tertiaryColor: v.tertiaryColor,
      errorColor: v.errorColor,
      fontFamily: v.fontFamily,
      themeMode: v.themeMode,
      startup: proj.startup,
    );
    final n = plan.used.length;
    log(trf('Tema importado de {0} ({1}): {2} tokens aplicados.', [plan.file.format.label, plan.mode ?? '-', n]),
        MsgKind.success);
  }

  /// Projeto ▸ Ícone da app…: escreve o ícone [c] no Windows, no Android e na Web do projeto e guarda a
  /// escolha em dartrad/app_icon.json. Só corre por escolha do utilizador. Devolve o motivo (já
  /// traduzido) se não pôde, e aí nada se escreveu.
  Future<String?> applyAppIcon(AppIconChoice c) async {
    final proj = project;
    if (proj == null) return null;
    try {
      final written = await writeAppIcons(proj.dir, c);
      saveAppIconChoice(proj.dir, c);
      log(
          c.kind == AppIconKind.flutter
              ? trf('Ícone da app: repostos os de origem do Flutter ({0} ficheiros).', [written.length])
              : trf('Ícone da app: {0} ficheiros escritos (Windows, Android e Web).', [written.length]),
          MsgKind.success);
      return null;
    } on Object catch (e) {
      // AppIconError e FileSystemException trazem a mensagem; outra falha (do codec, por exemplo) também
      // se mostra, nunca em silêncio. Os ícones escrevem-se todos ou nenhum (.tmp e depois os renames).
      final why = trf('O ícone da app não mudou: {0}', [
        switch (e) {
          AppIconError() => trLinha(e.message),
          FileSystemException() => e.message,
          _ => '$e',
        },
      ]);
      log(why, MsgKind.error);
      return why;
    }
  }

  /// Muda o estilo visual do projeto ('material' ou 'classic').
  void setProjectStyle(String style) {
    final proj = project;
    if (proj == null || proj.style == style) return;
    proj.style = style;
    _applyStyle();
    _refreshProjectLayout(proj);
  }

  void setProjectM3Metrics(bool enabled) {
    final proj = project;
    if (proj == null || proj.m3Metrics == enabled) return;
    proj.m3Metrics = enabled;
    _refreshProjectLayout(proj);
  }

  void _refreshProjectLayout(RadProject proj) {
    for (final d in docs) {
      final names = [for (final c in d.selection) c.name];
      d.m3Metrics = proj.m3Metrics;
      d.rebuildMirror();
      d.selection
        ..clear()
        ..addAll([for (final n in names) ?d.root.find(n)]);
      if (d.selection.isEmpty) d.selected = d.root;
      d.formDirty = true;
    }
    notifyListeners();
  }

  // Registar uma vez na abertura, nunca ao reconstruir o espelho ou desenhar.
  // A notificação do fim da abertura mostra as notas todas de uma só vez.
  void _loadForms(List<FormSource> forms, {required bool m3Metrics}) {
    docs
      ..clear()
      ..addAll([for (final f in forms) FormDoc(root: f.root, code: f.code, m3Metrics: m3Metrics)]);
    for (final doc in docs) {
      for (final path in nullPropertyPaths(doc.root)) {
        _appendMessage(Msg(trf('A propriedade {0} está nula. Foi usado o valor por omissão.', [path]), MsgKind.warning));
      }
    }
  }

  void _load(RadProject proj, List<FormSource> forms) {
    _closeFiles();
    _webBrowserAsked = null; // a cache do navegador do alvo Web vale só para o projeto aberto
    project = proj;
    _applyStyle();
    _loadForms(forms, m3Metrics: proj.m3Metrics);
    active = docs.firstWhere((d) => d.name == proj.mainForm,
        orElse: () => docs.first);
    active!.selected = active!.root;
    view = EditorView.design;
    paletteTool = null;
    _lastRunForms = null;
    // Sempre absoluto: a pasta atual muda no arranque (candidata 1.0.0+14).
    settings.addRecent(p.absolute(proj.file));
    _setMarkedSnapshot(null);
    unawaited(_primeMarkedSnapshot()); // num projeto marcado, lê já o instantâneo que a marca viu
    notifyListeners();
  }

  /// Usado nos testes: abre um projeto sem tocar no disco.
  void loadInMemory(RadProject proj, List<FormSource> forms) {
    _webBrowserAsked = null;
    project = proj;
    _applyStyle();
    _loadForms(forms, m3Metrics: proj.m3Metrics);
    active = docs.first;
    active!.selected = active!.root;
    notifyListeners();
  }

  /// A última falha do Criar projeto (para o diálogo: no ecrã de boas-vindas não há painel Mensagens).
  ToolFailure? lastCreateFailure;

  /// Cria um projeto novo: vazio, o de exemplo, a galeria ou a partir de um [template]. Se falhar, fica
  /// em [lastCreateFailure] o código, as últimas linhas da saída e o caminho, e a pasta que se criou
  /// para o projeto sai (uma que já existia fica como estava).
  Future<bool> newProject(String name, String parentDir,
      {bool sample = false, bool gallery = false, ProjectTemplate? template}) async {
    if (busy) return false;
    lastCreateFailure = null;
    final dir = p.join(parentDir, name);
    // Sem o flutter.bat ou sem o dart.exe do SDK nem se começa: nada se cria nem se fecha.
    final missing = flutterProblem(tool.flutterCmd);
    if (missing != null) {
      return _createFailed(ToolFailure(message: _missingMessage(missing), dir: dir, path: missing.path));
    }
    final existed = Directory(dir).existsSync();
    final lines = <String>[];
    void collect(String line, bool isError) {
      lines.add(line);
      if (lines.length > toolFailureLines) lines.removeAt(0);
      _toolLine(line, isError);
    }

    _setStatus(tr('A criar o projeto…'), isBusy: true);
    // Depois de o createProject acabar, o projeto existe: uma falha a seguir (ao carregá-lo) mostra-se,
    // mas a pasta nunca se apaga.
    var created = false;
    try {
      await closeProject();
      final (proj, forms) = await io.createProject(
          name: name, parentDir: parentDir, log: collect, sample: sample, gallery: gallery, template: template,
          lang: ideLanguage.value);
      created = true;
      settings.lastDir = parentDir;
      // Criado aqui pelo IDE: é de confiança para o Git, mas só se o repositório for o dele (um
      // repositório numa pasta acima não foi criado aqui e pede a confiança à parte).
      if (createdProjectOwnsTrust(proj.dir)) settings.gitTrusted.add(gitTrustKey(gitTrustRoot(proj.dir)));
      _load(proj, forms);
      await trustCreatedProject(); // criado aqui: a marca da execução vai logo
      log(trf('Projeto criado em {0}', [proj.dir]), MsgKind.success);
      _warnLongPath(proj.dir);
      unawaited(_startInsight(proj));
      if (template != null) {
        log(trf('Modelo "{0}": {1} formulários. Carrega em F9 para o executar.',
            [tr(template.name), proj.forms.length]));
      }
      return true;
    } catch (e) {
      if (!existed && !created) _removeFailedDir(parentDir, dir);
      final message = e is ProcessException ? '${e.executable}: ${e.message}' : '$e';
      final code = RegExp(r'\(código (-?\d+)\)').firstMatch(message)?[1];
      return _createFailed(ToolFailure(
        message: message,
        code: code == null ? null : int.tryParse(code),
        lines: List.unmodifiable(lines),
        dir: dir,
        path: tool.flutterCmd,
      ));
    } finally {
      _setStatus(tr('Pronto'), isBusy: false);
    }
  }

  bool _createFailed(ToolFailure f) {
    lastCreateFailure = f;
    log(trf('Não foi possível criar o projeto: {0}', [f.message]), MsgKind.error);
    return false;
  }

  /// A mensagem quando falta o flutter.bat ou o dart.exe do SDK.
  String _missingMessage(({String what, String path}) m) => m.what.startsWith('dart')
      ? trf('Falta o {0} do Flutter ({1}). Um antivírus pode tê-lo retirado: põe a pasta do Flutter nas '
          'exceções do antivírus e volta a instalar o DartRAD IDE (ou o Flutter).', [m.what, m.path])
      : trf('Não se encontrou o Flutter ({0}). Escolhe o flutter.bat em Ferramentas ▸ Opções….', [m.path]);

  /// Apaga a pasta do projeto que falhou: só a que se criou agora, dentro da pasta escolhida.
  void _removeFailedDir(String parentDir, String dir) {
    final d = Directory(dir);
    if (!p.isWithin(parentDir, dir) || !d.existsSync()) return;
    try {
      d.deleteSync(recursive: true);
    } on Object catch (e) {
      // Nunca por cima da falha que se está a mostrar: só um aviso.
      log(trf('A pasta {0} ficou para trás: {1}', [dir, e is FileSystemException ? e.message : '$e']),
          MsgKind.warning);
    }
  }

  /// Apaga os temporários da gravação atómica que ficaram esquecidos (o key.properties tem palavras-
  /// passe): só os com o nosso nome, dentro do projeto.
  void _dropAtomicTemps(String dir) {
    final n = removeAtomicTemps(dir);
    if (n > 0) log(trf('{0} ficheiro(s) temporário(s) de gravações interrompidas apagado(s).', [n]), MsgKind.info);
  }

  void _warnLongPath(String dir) {
    final w = longPathWarning(dir);
    if (w != null) log(w, MsgKind.warning);
  }

  Future<bool> openProject(String radproj) async {
    try {
      await closeProject();
      final (proj, forms) = await io.openProject(radproj,
          log: (l, isError) => log(trLinha(l), isError ? MsgKind.warning : MsgKind.info));
      _load(proj, forms);
      _dropAtomicTemps(proj.dir);
      log(trf('Projeto aberto: {0}', [proj.file]), MsgKind.success);
      _warnLongPath(proj.dir);
      // Os widgets da app (só lidos, nada corre; num isolate): a paleta do projeto e os avisos.
      unawaited(_loadProjectWidgets(proj.dir));
      unawaited(_startInsight(proj));
      return true;
    } catch (e) {
      log(trf('Não foi possível abrir o projeto: {0}', [e]), MsgKind.error);
      return false;
    }
  }

  /// Importa ecrãs Flutter (ficheiros .dart com widgets) para o projeto aberto:
  /// um formulário por ecrã, com relatório nas Mensagens e em importacao_*.md.
  /// Os formulários do projeto que já vieram de ecrãs de [files] (ver [originOf]): para perguntar se se
  /// substituem.
  List<String> alreadyImported(List<String> files) {
    final out = <String>{};
    for (final f in files) {
      final src = File(f).existsSync() ? File(f).readAsStringSync() : '';
      for (final m in RegExp(r'class\s+(\w+)\s+extends\s+(?:State<|StatelessWidget\b)').allMatches(src)) {
        for (final d in docs) {
          if (originOf(d.code.text) == m[1]) out.add(d.root.name);
        }
      }
    }
    return out.toList()..sort();
  }

  Future<bool> importFlutterScreens(List<String> files, {bool replaceExisting = false}) async {
    final proj = project;
    if (proj == null || files.isEmpty) return false;
    try {
      await saveAll(quiet: true);
      final forms = <FormSource>[for (final d in docs) (root: d.root, code: d.code.text)];
      final before = proj.forms.length;
      final report = await importScreensIntoProject(
        io,
        proj,
        forms,
        files,
        replaceExisting: replaceExisting,
        lang: ideLanguage.value,
      );
      await openProject(proj.file);
      final added = (project?.forms.length ?? before) - before;
      await offerImportTrust(); // «Confias neste projeto?», uma vez, com a lista do Dart livre
      log(trf('Importados {0} ecrã(s) Flutter. Relatório em {1}', [added, '${proj.dir}\\importacao_*.md']),
          MsgKind.success);
      for (final l in report.split('\n')) {
        final t = l.trim();
        if (t.startsWith('## ') || t.startsWith('- Componentes') ||
            t.startsWith('- DartRAD components') || // sem-tr: prefixo do relatório, não é texto de interface
            t.startsWith('- [ ]') ||
            t.startsWith('- Aviso') ||
            t.startsWith('- Warning')) {
          log(t.replaceFirst('## ', '').replaceFirst('- [ ] ', tr('A rever: ')), t.startsWith('- [ ]') ? MsgKind.warning : MsgKind.info);
        }
      }
      return true;
    } catch (e) {
      log(trf('Não foi possível importar: {0}', [e]), MsgKind.error);
      return false;
    }
  }

  /// Abre um projeto Flutter feito fora do DartRAD (pasta com pubspec.yaml). O
  /// DartRAD só gere lib/forms e lib/rad; o main.dart e o resto ficam como estão.
  Future<bool> openFlutterProject(String dir) async {
    try {
      await closeProject();
      final (proj, forms) = await io.adoptProject(dir);
      _load(proj, forms);
      _dropAtomicTemps(proj.dir);
      log(trf('Projeto Flutter aberto: {0}', [proj.file]), MsgKind.success);
      _warnLongPath(proj.dir);
      unawaited(_startInsight(proj));
      if (proj.adopted) {
        log(tr('Modo adotado: o teu lib/main.dart não é tocado. Para mostrar um formulário na tua app: '
            'Navigator.push(context, MaterialPageRoute(builder: (_) => TForm1().widget())); e no MaterialApp '
            'põe navigatorKey: radNavigatorKey (import "rad/dartrad.dart") para o showMessage e o show() funcionarem.'));
      }
      return true;
    } catch (e) {
      log(trf('Não foi possível abrir o projeto Flutter: {0}', [e]), MsgKind.error);
      return false;
    }
  }

  Future<void> closeProject() async {
    if (running) await stop();
    await debugger?.projectClosed(); // a sessão de depuração para, sem órfãos
    git = null;
    final ins = insight;
    if (ins != null) {
      for (final d in docs) {
        ins.untrack(_unitPathOf(d));
      }
      await ins.projectClosed();
    }
    _closeFiles();
    project = null;
    _renameUndo = null; // o desfazer do F2 era do projeto fechado
    docs.clear();
    active = null;
    paletteTool = null;
    notifyListeners();
  }

  /// Como o "uses" do Delphi: se uma unidade usa TForm2, junta o import.
  void ensureFormImports() {
    for (final d in docs) {
      for (final other in docs) {
        if (identical(d, other)) continue;
        final cls = formClassName(other.name);
        final imp = "import '${unitName(other.name)}.dart';";
        final text = d.code.text;
        if (!RegExp('\\b$cls\\b').hasMatch(text) || text.contains(imp)) continue;
        final last = RegExp(r'^import .*;[ \t]*$', multiLine: true).allMatches(text).lastOrNull;
        final at = last?.end ?? 0;
        d.code.text = text.replaceRange(at, at, at == 0 ? '$imp\n' : '\n$imp');
        log(trf('Acrescentado {0} a {1}.dart (como o uses do Delphi).', [imp, unitName(d.name)]));
      }
    }
  }

  Future<bool> saveAll({bool quiet = false}) async {
    // A marca acompanha as gravações do IDE, mas só se o disco estava na marca antes (uma mudança por
    // fora, como um pull, fica de fora e o próximo Executar pergunta).
    final before = await _markedSnapshotUnchanged();
    final nested = _inSaveAll;
    _inSaveAll = true;
    final bool ok;
    try {
      ok = await _saveAll(quiet: quiet);
    } finally {
      _inSaveAll = nested;
    }
    if (ok) await _followExecutionTrust(before, allowed: _projectWrites);
    return ok;
  }

  Future<bool> _saveAll({bool quiet = false}) async {
    final proj = project;
    if (proj == null) return false;
    ensureFormImports();
    // "Obter pacotes" oferece-se uma vez no fim, se o pubspec mudou (pelo separador ou pelo projeto),
    // também quando a gravação do projeto falha a meio.
    final pubspecBefore = _pubspecText(proj);
    try {
      // Primeiro os ficheiros abertos com alterações (os que mudaram fora do IDE esperam pela
      // pergunta): o saveProject pode juntar coisas ao pubspec.yaml e tem de partir do que se escreveu.
      var filesOk = true;
      var pubspecPending = false;
      for (final f in files) {
        // Os só de leitura não se gravam (o saveFile também os salta): não contam como por gravar.
        if (!f.dirty || f.readOnly) continue;
        final isPubspec = relPath(f.path) == 'pubspec.yaml';
        if (f.changedOnDisk) {
          // Fica por gravar até se escolher qual versão fica: o gravar tudo não está completo.
          log(trf('{0} mudou fora do IDE e tem alterações por gravar: escolhe qual fica.', [relPath(f.path)]),
              MsgKind.warning);
        } else if (saveFile(f, quiet: true, offerPubGet: false)) {
          continue;
        }
        filesOk = false;
        if (isPubspec) pubspecPending = true;
      }
      // Com o pubspec.yaml por gravar, o projeto não se grava: o saveProject juntava pacotes ao do disco, e
      // a gravação seguinte do separador apagava-os. Os formulários ficam por gravar (não se perdem).
      if (pubspecPending) {
        log(tr('O projeto não foi gravado: o pubspec.yaml tem alterações por gravar.'), MsgKind.warning);
        notifyListeners();
        return false;
      }
      // Os avisos da gravação (os problemas do mapa de rotas) vão para as Mensagens.
      await io.saveProject(proj, [for (final d in docs) (root: d.root, code: d.code.text)],
          log: (l, isError) => log(trLinha(l), isError ? MsgKind.warning : MsgKind.info));
      for (final d in docs) {
        d.markSaved();
      }
      // O que o saveProject mudou nos ficheiros abertos e sem alterações (o pubspec.yaml) vê-se já.
      for (final f in files) {
        if (!f.readOnly && !f.dirty && relPath(f.path) == 'pubspec.yaml') _syncPubspecTab(f);
      }
      if (_pubspecText(proj) != pubspecBefore) _offerPubGet();
      if (filesOk && !quiet) log(tr('Projeto gravado.'), MsgKind.success);
      notifyListeners();
      unawaited(refreshGit()); // as marcas do git acompanham a gravação
      return filesOk;
    } catch (e) {
      log(trf('Erro ao gravar: {0}', [e]), MsgKind.error);
      if (_pubspecText(proj) != pubspecBefore) _offerPubGet();
      notifyListeners();
      return false;
    }
  }

  /// Depois do saveProject, o separador do pubspec.yaml (sem alterações): o que o projeto juntou
  /// (pacotes, assets, fontes) vê-se já, e o ficheiro volta ao fim de linha que tinha (o saveProject
  /// escreve-o com \n). Compara pelo conteúdo: duas escritas no mesmo instante podem deixar a mesma
  /// data. É o único ficheiro editável que o saveProject muda.
  void _syncPubspecTab(FileDoc f) {
    try {
      final file = File(f.path);
      if (!file.existsSync()) return;
      final raw = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
      final mine = f.eol == '\n' ? f.code.text : f.code.text.replaceAll('\n', f.eol);
      if (raw == mine) {
        // O saveProject reescreveu-o igual: a data nova não é uma mudança de fora do IDE.
        f.diskTime = file.lastModifiedSync();
        return;
      }
      if (raw.replaceAll('\r\n', '\n') != f.code.text) f.reload();
      if (f.eol != '\n') f.save(project?.dir ?? '');
    } on FileSystemException catch (e) {
      log(trf('Erro ao gravar: {0}', [e.message]), MsgKind.error);
    }
  }

  void setProjectTitle(String title) {
    final proj = project;
    if (proj == null || title.trim().isEmpty) return;
    proj.title = title.trim();
    active?.formDirty = true;
    notifyListeners();
  }

  /// O nome do próximo formulário novo (Form2, Form3…).
  String nextFormName() {
    final forms = project?.forms ?? const <String>[];
    var n = docs.length + 1;
    while (forms.any((f) => f.toLowerCase() == 'form$n')) {
      n++;
    }
    return 'Form$n';
  }

  /// Junta ao projeto um formulário já desenhado (por ex. gerado a partir de uma descrição).
  /// Devolve uma mensagem de erro, ou null.
  String? addFormFrom(CompModel root, String code, {List<String> warnings = const []}) {
    final proj = project;
    if (proj == null) return tr('Não há nenhum projeto aberto.');
    final name = root.name;
    if (!isIdentifier(name)) return trf('Nome inválido: "{0}".', [name]);
    if (proj.forms.any((f) => f.toLowerCase() == name.toLowerCase())) return trf('Já existe o formulário {0}.', [name]);
    proj.forms.add(name);
    final d = FormDoc(root: root, code: code, m3Metrics: proj.m3Metrics);
    d.formDirty = true;
    d.selected = d.root;
    docs.add(d);
    active = d;
    view = EditorView.design;
    log(trf(
        'Novo formulário {0} a partir da descrição ({1} componentes). '
        'O código dos eventos foi verificado só na sintaxe: ao correr (F9), o compilador aponta o resto.',
        [name, root.descendants.length]));
    for (final w in warnings) {
      log(w, MsgKind.warning);
    }
    notifyListeners();
    return null;
  }

  void addForm() {
    final proj = project;
    if (proj == null) return;
    final name = nextFormName();
    proj.forms.add(name);
    final d = FormDoc(root: newFormModel(name), code: initialUserUnit(name), m3Metrics: proj.m3Metrics);
    d.formDirty = true;
    d.selected = d.root;
    docs.add(d);
    active = d;
    view = EditorView.design;
    log(trf('Novo formulário {0}. Para o abrir em código: {1} e depois {2}',
        [name, "import '${unitName(name)}.dart';", '${formClassName(name)}().show();']));
    notifyListeners();
  }

  void setMainForm(String name) {
    final proj = project;
    if (proj == null) return;
    proj.mainForm = name;
    active?.formDirty = true;
    notifyListeners();
  }

  // ------------------------------------------------------------------ Mapa de rotas (m7-importador-100-7)

  /// O mapa de rotas do projeto (o rotas.json, ao lado do .radproj): as rotas e os problemas dele. Só se lê
  /// um ficheiro de verdade (uma ligação não se segue). Sem projeto ou sem o ficheiro, `exists` é false.
  ({bool exists, List<RadRoute> routes, List<String> problems}) routeMap() {
    final proj = project;
    const none = (exists: false, routes: <RadRoute>[], problems: <String>[]);
    if (proj == null) return none;
    final path = p.join(proj.dir, routesFile);
    if (FileSystemEntity.typeSync(path, followLinks: false) != FileSystemEntityType.file) return none;
    try {
      // Um rotas.json enorme (de um projeto de fora) não se lê: prendia o IDE ao abrir a janela.
      final file = File(path);
      if (file.lengthSync() > _routeMapMaxBytes) {
        return (
          exists: true,
          routes: <RadRoute>[],
          problems: [trf('o {0} tem mais de 1 MB: não se lê.', [routesFile])],
        );
      }
      final routes = decodeRouteMap(file.readAsStringSync());
      return (exists: true, routes: routes, problems: validateRouteMap(routes, proj.forms.toSet()));
    } on FormatException catch (e) {
      return (exists: true, routes: <RadRoute>[], problems: [e.message]);
    } on FileSystemException catch (e) {
      return (exists: true, routes: <RadRoute>[], problems: [e.message]);
    }
  }

  /// O tamanho máximo do rotas.json que o IDE lê (1 MB).
  static const _routeMapMaxBytes = 1024 * 1024;

  /// Abre o formulário da rota [r] no designer. false (e diz porquê) se o projeto não tem esse formulário.
  bool openRouteForm(RadRoute r) {
    final d = docs.where((d) => d.name == r.form).firstOrNull;
    if (d == null) {
      log(trf('A rota {0} abre o {1}, que não está no projeto.', [r.path, r.form]), MsgKind.warning);
      return false;
    }
    activate(d);
    return true;
  }

  void activate(FormDoc d) {
    active = d;
    activeFile = null;
    if (d.selection.isEmpty) d.selected = d.root;
    paletteTool = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Seleção e paleta
  // ---------------------------------------------------------------------------

  void select(CompModel? c) {
    final d = active;
    if (d == null) return;
    d.selected = c ?? d.root;
    notifyListeners();
  }

  /// Shift/Ctrl+clique: junta ou tira da seleção (só irmãos, como no Delphi).
  void toggleSelect(CompModel c) {
    final d = active;
    if (d == null) return;
    if (c.isRoot || d.selection.isEmpty || d.selected!.isRoot ||
        !identical(d.selection.first.parent, c.parent)) {
      d.selected = c;
    } else if (d.isSelected(c)) {
      if (d.multi) d.selection.removeWhere((s) => identical(s, c));
    } else {
      d.selection.add(c);
    }
    notifyListeners();
  }

  void selectMany(List<CompModel> list) {
    final d = active;
    if (d == null) return;
    d.selection
      ..clear()
      ..addAll(list.isEmpty ? [d.root] : list);
    notifyListeners();
  }

  /// Ctrl+A: todos os irmãos do componente selecionado.
  void selectAll() {
    final d = active;
    if (d == null) return;
    final s = d.selected ?? d.root;
    final parent = s.isRoot ? s : (s.parent ?? d.root);
    selectMany([...parent.children]);
  }

  void setTool(String? type) {
    paletteTool = type;
    notifyListeners();
  }

  void setView(EditorView v) {
    view = v;
    notifyListeners();
  }

  void toggleView() =>
      setView(view == EditorView.design ? EditorView.code : EditorView.design);

  // ---------------------------------------------------------------------------
  // Operações no formulário (todas passam por aqui: modelo + espelho + undo)
  // ---------------------------------------------------------------------------

  void _snapshot(FormDoc d) => _pushUndo(d, jsonEncode(d.root.toJson()));

  /// Um passo novo no desfazer (um instantâneo do formulário ou um passo de código): até 100, e o
  /// refazer esvazia-se.
  void _pushUndo(FormDoc d, String entry) {
    d.undoStack.add(entry);
    if (d.undoStack.length > 100) d.undoStack.removeAt(0);
    d.redoStack.clear();
  }

  void _restore(FormDoc d, String json) {
    final names = [for (final c in d.selection) c.name];
    d.root = CompModel.fromJson(jsonDecode(json) as Map<String, Object?>);
    d.rebuildMirror();
    d.selection
      ..clear()
      ..addAll([for (final n in names) ?d.root.find(n)]);
    if (d.selection.isEmpty) d.selected = d.root;
    d.formDirty = true;
    notifyListeners();
  }

  void undo() {
    final d = active;
    if (d == null || d.undoStack.isEmpty) return;
    final top = d.undoStack.removeLast();
    if (top.startsWith(_codeStepMark)) return _codeStep(d, top, undo: true);
    d.redoStack.add(jsonEncode(d.root.toJson()));
    _restore(d, top);
  }

  void redo() {
    final d = active;
    if (d == null || d.redoStack.isEmpty) return;
    final top = d.redoStack.removeLast();
    if (top.startsWith(_codeStepMark)) return _codeStep(d, top, undo: false);
    d.undoStack.add(jsonEncode(d.root.toJson()));
    _restore(d, top);
  }

  /// Marca, no histórico do designer, um passo de código (a edição de um argumento do builder de um
  /// host importado): `\u0001` e o passo em JSON. O resto do histórico são instantâneos do formulário.
  static const _codeStepMark = '\u0001';

  /// Desfaz ou refaz um passo de código: só troca o literal se, na posição, ainda estiver o esperado
  /// (o utilizador pode ter escrito na unidade entretanto). Senão recusa com aviso e larga o passo.
  void _codeStep(FormDoc d, String entry, {required bool undo}) {
    final j = jsonDecode(entry.substring(_codeStepMark.length)) as Map<String, Object?>;
    final step = (
      at: j['at'] as int,
      old: j['old'] as String,
      now: j['now'] as String,
      pre: j['pre'] as String? ?? '',
      post: j['post'] as String? ?? '',
    );
    final text = undo ? undoHostCodeStep(d.code.text, step) : redoHostCodeStep(d.code.text, step);
    if (text == null) {
      log(tr('Não se desfez nem refez a edição do código do host: o texto nessa posição da unidade já mudou.'),
          MsgKind.warning);
      return;
    }
    (undo ? d.redoStack : d.undoStack).add(entry);
    _setUnitText(d, text, changedAt: step.at);
  }

  /// Muda o texto da unidade (o editor de código mostra o mesmo). O cursor fica onde estava (e anda com
  /// o texto se a mudança, em [changedAt], foi antes dele); sem cursor, continua sem cursor.
  void _setUnitText(FormDoc d, String text, {required int changedAt}) {
    final sel = d.code.selection;
    final delta = text.length - d.code.text.length;
    final selection = !sel.isValid
        ? sel
        : TextSelection.collapsed(
            offset: (sel.baseOffset > changedAt ? sel.baseOffset + delta : sel.baseOffset).clamp(0, text.length));
    d.code.value = TextEditingValue(text: text, selection: selection);
    notifyListeners();
  }

  /// Muda um argumento literal do builder de um host importado, na unidade (o inspetor do código nos
  /// hosts, fatia 2): só o pedaço do argumento, num passo do mesmo histórico do designer. [b] e
  /// [analyzed] são a leitura que o inspetor mostrou; se a unidade mudou desde então, recusa. Devolve o
  /// motivo da recusa (já traduzido), ou null.
  String? setHostBuilderArg(HostBuilder b, HostArgs analyzed, HostArg arg, Object value) {
    final d = active;
    if (d == null) return null;
    return _applyHostCodeStep(d, editHostBuilderArg(d.code.text, b, analyzed, arg, value));
  }

  /// Troca o código inteiro do builder de um host importado, na unidade (o editor do código do host,
  /// fatia 3): só a expressão, validada pelo analisador, num passo do mesmo histórico. [b] é a leitura
  /// que o inspetor mostrou. Devolve o motivo da recusa (já traduzido), ou null.
  String? setHostBuilderCode(HostBuilder b, String code) {
    final d = active;
    if (d == null) return null;
    return _applyHostCodeStep(d, editHostBuilderCode(d.code.text, b, code));
  }

  /// Aplica uma edição do código de um host na unidade: o passo vai para o desfazer e a unidade muda.
  String? _applyHostCodeStep(FormDoc d, ({String? unit, String? reason, HostCodeStep? step}) r) {
    final unit = r.unit, step = r.step;
    if (unit == null || step == null) return tr(r.reason ?? '');
    _pushUndo(
      d,
      _codeStepMark +
          jsonEncode({'at': step.at, 'old': step.old, 'now': step.now, 'pre': step.pre, 'post': step.post}),
    );
    _setUnitText(d, unit, changedAt: step.at);
    return null;
  }

  void _changed(FormDoc d) {
    d.formDirty = true;
    _checkFooter(d);
    notifyListeners();
  }

  /// m5-ide-1-3-63: avisa uma vez quando as ações do rodapé persistente (o primeiro TFlowPanel com Footer de
  /// um formulário Material) não cabem na janela escolhida (a Width e a Height do formulário): [footerActionsOffscreen].
  void _checkFooter(FormDoc d) {
    final root = d.root;
    final panel = root.prop('PageStyle') == 'psMaterial'
        ? root.children.where((c) => c.type == 'TFlowPanel' && c.prop('Footer') != 'ffNone').firstOrNull
        : null;
    final width = root.numProp('Width'), height = root.numProp('Height');
    final offscreen = panel == null
        ? 0
        : footerActionsOffscreen(
            actions: [
              for (final c in panel.children)
                if (!c.meta.nonVisual && c.prop('Visible') != false) (width: c.numProp('Width'), height: c.numProp('Height')),
            ],
            windowWidth: width,
            windowHeight: height,
          );
    if (offscreen == 0) {
      d.footerWarned = null;
      return;
    }
    final text = trf(
      'Rodapé: {0} ações ficam fora da janela de {1}. Com esta largura passam a coluna e as últimas ficam abaixo do ecrã. Alargue a janela ou tire ações do rodapé.',
      [offscreen, '${width.round()}×${height.round()}'],
    );
    if (text == d.footerWarned) return;
    d.footerWarned = text;
    log(text, MsgKind.warning);
  }

  void _setPropRaw(FormDoc d, CompModel c, PropDesc pd, Object? json) {
    if (c.type == 'TNavigationRail' && pd.key == 'LabelType') c.props.remove('RailLabels');
    if (json == null) {
      c.props.remove(pd.key);
    } else {
      c.props[pd.key] = json;
    }
    if (!pd.designOnly) {
      final rt = d.mirror[c];
      if (rt is TNavigationRail && pd.enumType == 'TControl') {
        d._linkRail(c);
      } else if (rt != null) {
        FormDoc.applyToMirror(rt, pd, c.props[pd.key]);
      }
    }
  }

  void setProp(CompModel c, PropDesc pd, Object? json, {bool snapshot = true}) {
    final d = active;
    if (d == null) return;
    if (_refusesNonFinite(json)) return;
    if (deepEquals(c.prop(pd.key), json) && c.props.containsKey(pd.key)) return;
    if (snapshot) _snapshot(d);
    _setPropRaw(d, c, pd, json);
    _changed(d);
  }

  /// Os widgets da app (o catálogo, m7-importador-100-11): lidos ao abrir o projeto, sem correr nada.
  List<ProjectWidget> projectWidgets = const [];

  /// A página "Projeto" da paleta (m7-importador-100-11, fatia 3): os widgets da app que se podem pôr
  /// (os obrigatórios são de tipos literais), por nome.
  List<ProjectWidget> get projectPaletteWidgets => _paletteWidgets ??= List.unmodifiable(
        [for (final w in projectWidgets) if (w.usable) w]..sort((a, b) => a.className.compareTo(b.className)),
      );

  /// A lista da página Projeto, feita uma vez por catálogo (a paleta pergunta a cada desenho).
  List<ProjectWidget>? _paletteWidgets;

  /// Põe [w] no formulário: um TWidgetHost com o código ([projectWidgetCode]), o import e a ProjectClass,
  /// onde o addAtDefault poria um componente, num só passo do desfazer. O código do widget fica na app.
  CompModel? addProjectWidget(ProjectWidget w) {
    final d = active;
    if (d == null) return null;
    final sel = d.selected ?? d.root;
    final target = sel.isRoot || sel.meta.container ? sel : (sel.parent ?? d.root);
    final n = target.children.length;
    // As props entram antes de o componente se juntar ao formulário: quem ouve nunca vê o host sem
    // o código (nem um aviso de "classe em falta" por um instante).
    final m = addComponent('TWidgetHost', target, Offset(16.0 + 16 * (n % 8), 16.0 + 16 * (n % 8)), init: (m) {
      m.props['WidgetCode'] = projectWidgetCode(w);
      m.props['Imports'] = [w.importUri];
      m.props[projectClassKey] = w.className;
    });
    if (m == null) return null;
    _projectProblems.clear();
    return m;
  }

  /// Lê o catálogo da app em [dir] fora da interface (num isolate: são até milhares de ficheiros) e põe-no.
  /// Uma falha só avisa: o projeto já está aberto e continua.
  /// Lê outra vez os widgets da app (o guião, depois de escrever um ficheiro com um widget).
  Future<void> rescanProjectWidgets() async {
    final proj = project;
    if (proj != null) await _loadProjectWidgets(proj.dir);
  }

  Future<void> _loadProjectWidgets(String dir) async {
    try {
      final widgets = await Isolate.run(() => scanProjectWidgets(dir));
      if (project?.dir == dir) setProjectWidgets(widgets);
    } on Object catch (e) {
      log(trf('Não se leram os widgets da app: {0}', ['$e']), MsgKind.warning);
    }
  }

  /// Põe o catálogo dos widgets da app e avisa, no registo, dos hosts que já não batem com ele (a classe
  /// sumiu, um argumento mudou de nome, falta um obrigatório) e das classes com o mesmo nome em dois
  /// ficheiros. Os formulários abrem sempre.
  void setProjectWidgets(List<ProjectWidget> widgets) {
    projectWidgets = List.unmodifiable(widgets);
    _paletteWidgets = null;
    _projectProblems.clear();
    final seen = <String>{};
    for (final w in widgets) {
      if (!seen.add(w.className)) {
        log(trf('Há duas classes {0} na app: vale a primeira ({1}).', [w.className, _projectWidgetOfName(w.className)?.importUri]),
            MsgKind.warning);
      }
    }
    for (final d in docs) {
      for (final c in d.root.descendants) {
        for (final why in projectProblems(c)) {
          log(why, MsgKind.warning);
        }
      }
    }
    notifyListeners();
  }

  /// Os problemas já calculados, pela classe e pelo código (o designer pede-os a cada desenho).
  final Map<String, List<String>> _projectProblems = {};

  /// Os problemas do host [c] contra o catálogo (vazio se não é um widget do projeto ou se está certo).
  List<String> projectProblems(CompModel c) {
    final cls = c.props[projectClassKey];
    if (cls is! String || cls.isEmpty) return const [];
    final key = '$cls\u0000${c.name}\u0000${c.props['WidgetCode']}';
    return _projectProblems.putIfAbsent(key, () => projectWidgetProblems(c, projectWidgets));
  }

  ProjectWidget? _projectWidgetOfName(String cls) => projectWidgets.where((w) => w.className == cls).firstOrNull;

  ProjectWidget? _projectWidgetOf(CompModel c) {
    final cls = c.props[projectClassKey];
    return cls is String ? _projectWidgetOfName(cls) : null;
  }

  /// Os parâmetros da assinatura do widget do projeto [c] que se podem acrescentar (os nomeados, de tipo
  /// literal, que o código ainda não tem).
  List<ProjectWidgetParam> projectArgsToAdd(CompModel c) {
    final w = _projectWidgetOf(c);
    if (w == null) return const [];
    final a = hostArgs(c.prop('WidgetCode') as String? ?? '');
    return a.error == null ? addableProjectArgs(w, a) : const [];
  }

  /// Acrescenta ao código do widget do projeto [c] o parâmetro [p], com a omissão da assinatura: só os
  /// da assinatura lida (um que não esteja nela recusa-se), só esse pedaço do código, e num passo do
  /// desfazer. Devolve o motivo da recusa (já traduzido), ou null.
  String? addProjectArg(CompModel c, ProjectWidgetParam p) {
    final pd = c.meta.prop('WidgetCode');
    final offered = projectArgsToAdd(c).where((x) => x.name == p.name).firstOrNull;
    if (pd == null || offered == null) return tr('Este parâmetro não é da assinatura lida do widget.');
    final code = c.prop('WidgetCode') as String? ?? '';
    final r = editHostAddArg(hostArgs(code), code, offered.name, projectArgValue(offered));
    final out = r.code;
    if (out == null) return tr(r.reason ?? '');
    setProp(c, pd, out);
    return null;
  }

  /// Muda um argumento literal do WidgetCode de um TWidgetHost (o inspetor do código nos hosts): só o
  /// intervalo do argumento, num passo do desfazer. [analyzed] é a leitura que o inspetor mostrou; se o
  /// código mudou desde então, recusa. Devolve o motivo da recusa (já traduzido), ou null.
  String? setHostArg(CompModel c, HostArgs analyzed, HostArg arg, Object value) {
    final pd = c.meta.prop('WidgetCode');
    if (c.type != 'TWidgetHost' || pd == null) return tr('Só o código de um TWidgetHost se edita aqui.');
    final r = editHostArg(analyzed, c.prop('WidgetCode') as String? ?? '', arg, value);
    final code = r.code;
    if (code == null) return tr(r.reason ?? '');
    setProp(c, pd, code);
    return null;
  }

  /// Se [json] tem um número que não é finito (Infinity, NaN): recusa-o, com um aviso. No modelo
  /// vivo partia o espelho (`toInt`) e o desfazer/refazer (DECISÃO do Líder, 10/12).
  bool _refusesNonFinite(Object? json) {
    if (isFiniteJson(json)) return false;
    log(tr('Não é um número.'), MsgKind.warning);
    return true;
  }

  /// Com vários componentes selecionados: muda a propriedade em todos.
  void setPropAll(String key, Object? json) {
    final d = active;
    if (d == null) return;
    if (_refusesNonFinite(json)) return;
    final targets = [
      for (final c in d.selection)
        if (c.meta.prop(key) != null) c,
    ];
    if (targets.isEmpty) return;
    _snapshot(d);
    for (final c in targets) {
      _setPropRaw(d, c, c.meta.prop(key)!, json);
    }
    _changed(d);
  }

  void beginGeometryChange() {
    final d = active;
    if (d != null) _snapshot(d);
  }

  /// Muda posição e tamanho (sem guardar no undo: usar beginGeometryChange).
  void setBounds(CompModel c, Rect r, {bool notify = true}) {
    final d = active;
    if (d == null || c.meta.fixed) return;
    final keys = c.isRoot
        ? {'Width': r.width, 'Height': r.height}
        : c.meta.nonVisual
            ? {'Left': r.left, 'Top': r.top}
            : {'Left': r.left, 'Top': r.top, 'Width': r.width, 'Height': r.height};
    for (final e in keys.entries) {
      final pd = c.meta.prop(e.key)!;
      final v = e.value.round();
      // Deslocar o controlo ou mudar só a largura não fixa a altura natural.
      if (e.key == 'Height' && c.props['Height'] == null &&
          CompModel.flutterPaletteHeights.containsKey(c.type) && c.material3Default('Height') == v) {
        continue;
      }
      c.props[e.key] = v;
      if (!pd.designOnly) d.mirror[c]?.setProperty(pd.dart, v.toDouble());
    }
    if (notify) _changed(d);
  }

  /// [m] acabou de entrar no painel de camadas: fica posicionada onde se largou ([pos]), com o tamanho
  /// dela (PASSAGEM-PRODUTO.md, regra 4). O Left/Top/Width/Height ficam gravados, sem contar.
  /// [size]: o tamanho com que se via antes (de outro painel de camadas, o medido); sem ele, o Width/Height.
  void _enterLayers(FormDoc d, CompModel m, Offset pos, {Size? size}) {
    // As de um painel de camadas de antes (LayerRight, LayerAlign…) não ficam: só as de agora.
    _setLayerProps(d, m, {for (final k in layerChildProps) k: layerNone});
    _setLayerProps(d, m, {
      'LayerLeft': pos.dx.round(),
      'LayerTop': pos.dy.round(),
      'LayerWidth': (size?.width ?? m.numProp('Width')).round(),
      'LayerHeight': (size?.height ?? m.numProp('Height')).round(),
    });
  }

  void _setLayerProps(FormDoc d, CompModel m, Map<String, int> values) {
    for (final e in values.entries) {
      final pd = m.meta.prop(e.key);
      if (pd == null) continue;
      if (e.value == layerNone) {
        m.props.remove(e.key);
      } else {
        m.props[e.key] = e.value;
      }
      d.mirror[m]?.setProperty(pd.dart, e.value.toDouble());
    }
  }

  /// Arrastar ou redimensionar uma camada de um TLayerPanel até ficar desenhada em [to] (relativo às
  /// camadas, num painel de tamanho [panel]): as Layer* mudam pelas regras do [layerGeometry], para nada
  /// saltar. [edgeX]/[edgeY]: a aresta puxada (-1 início, 1 fim), ou 0 a arrastar.
  void setLayerBounds(CompModel m, LayerBox to, LayerPanelSize panel,
      {int edgeX = 0, int edgeY = 0, bool notify = true}) {
    final d = active;
    if (d == null || m.parent?.type != 'TLayerPanel') return;
    _setLayerProps(d, m, layerGeometry(m.props, to, panel, edgeX: edgeX, edgeY: edgeY));
    if (notify) _changed(d);
  }

  Rect boundsOf(CompModel c) => Rect.fromLTWH(c.numProp('Left'),
      c.numProp('Top'), c.numProp('Width'), c.numProp('Height'));

  /// A altura da faixa das abas de um TPageControl: as abas mais as margens de cima e de baixo.
  static double tabStripOf(CompModel pc) {
    final h = pc.numProp('TabBarHeight');
    final tabs = pc.prop('TabIconPosition') == 'tipTop' ? math.max(72.0, h) : h;
    return tabs + pc.numProp('TabBarMarginTop') + pc.numProp('TabBarMarginBottom');
  }

  /// Tamanho interior de um contentor (para centrar e para as âncoras).
  Size containerSize(CompModel p) {
    if (p.type == 'TTabSheet' && p.parent != null) {
      return Size(p.parent!.numProp('Width') - 4,
          p.parent!.numProp('Height') - tabStripOf(p.parent!) - 4);
    }
    return Size(p.numProp('Width'), p.numProp('Height'));
  }

  String uniqueName(String base, [Set<String> extra = const {}]) {
    final d = active!;
    final used = {
      d.root.name.toLowerCase(),
      for (final c in d.root.descendants) c.name.toLowerCase(),
      ...extra.map((e) => e.toLowerCase()),
    };
    var n = 1;
    while (used.contains('$base$n'.toLowerCase())) {
      n++;
    }
    return '$base$n';
  }

  CompModel? _activeSheet(CompModel pc) {
    if (pc.children.isEmpty) return null;
    final i = (pc.prop('ActivePageIndex') as num? ?? 0).toInt();
    return pc.children[i.clamp(0, pc.children.length - 1)];
  }

  /// A página onde entra o que se larga, arrasta ou cola num TPageControl: a ativa, ou null (com
  /// aviso) se ele tem TabsOnly, que não mostra páginas (o que lá entrasse não se via).
  CompModel? _dropSheet(CompModel pc) {
    if (pc.prop('TabsOnly') == true) {
      log(trf('O {0} tem TabsOnly: só mostra as abas, não as páginas.', [pc.name]), MsgKind.warning);
      return null;
    }
    return _activeSheet(pc);
  }

  CompModel _newModel(String type, Offset pos, {bool fromPalette = false}) {
    final meta = metaOf(type);
    final name = uniqueName(meta.baseName);
    // O TComboBox já usava a altura natural também na LaLa e no guião.
    // Se a altura do meta já é a certa (TNavigationBar), mantê-la ao desligar a opção.
    final height = CompModel.flutterPaletteHeights[type];
    final natural = (project?.m3Metrics ?? false) && !radClassic &&
        (fromPalette || type == 'TComboBox') && height != null && height != meta.height;
    double snap(double v) => (math.max(0.0, v) / 8).roundToDouble() * 8;
    return CompModel(type: type, name: name, props: {
      if (!meta.fixed) 'Left': snap(pos.dx).toInt(),
      if (!meta.fixed) 'Top': snap(pos.dy).toInt(),
      if (!meta.nonVisual && !meta.fixed) 'Width': meta.width.toInt(),
      if (!meta.nonVisual && !meta.fixed && !natural) 'Height': meta.height.toInt(),
      if (natural && type == 'TEdit') 'FlutterMetrics': true,
      if (type == 'TSplitter') 'Align': 'alLeft',
      if (type == 'TToolBar') 'Align': 'alTop',
      if (type == 'TStatusBar') 'Align': 'alBottom',
      if (meta.nameProp != null)
        meta.nameProp!: meta.prop(meta.nameProp!)!.type == PType.strings
            ? [name]
            : name,
    });
  }

  void _attach(FormDoc d, CompModel m, CompModel parent) {
    m.parent = parent;
    parent.children.add(m);
    d._addMirror(m, d.mirror[parent]! as TContainer);
  }

  /// [init]: o que se põe no componente novo antes de ele entrar no formulário (e de alguém ser avisado).
  CompModel? addComponent(String type, CompModel parent, Offset pos, {void Function(CompModel m)? init, bool fromPalette = false}) {
    final d = active;
    if (d == null) return null;
    final meta = metaOf(type);
    if (meta.nonVisual) parent = d.root;
    if (!parent.isRoot && !parent.meta.container) parent = parent.parent ?? d.root;
    // Numa barra de navegação só entram destinos (TNavItem).
    if (type == 'TNavItem' && !isNavigationContainer(parent.type)) return null;
    if (type != 'TNavItem' && isNavigationContainer(parent.type)) parent = parent.parent ?? d.root;
    if (type == 'TTabSheet') {
      if (parent.type != 'TPageControl') return null;
    } else if (parent.type == 'TPageControl') {
      // Num TPageControl os componentes vão para a página ativa.
      if (parent.prop('TabsOnly') == true) return _dropSheet(parent);
      final sheet = _activeSheet(parent);
      if (sheet == null) {
        log(trf('O {0} não tem páginas: botão direito ▸ Nova página.', [parent.name]), MsgKind.warning);
        return null;
      }
      parent = sheet;
      pos -= Offset(2, tabStripOf(sheet.parent ?? sheet) + 2);
    }
    _snapshot(d);
    final m = _newModel(type, pos, fromPalette: fromPalette);
    init?.call(m);
    _attach(d, m, parent);
    if (parent.type == 'TLayerPanel') _enterLayers(d, m, pos);
    if (type == 'TPageControl') {
      for (var i = 0; i < 2; i++) {
        _attach(d, _newModel('TTabSheet', Offset.zero), m);
      }
    }
    if (isNavigationContainer(type)) {
      for (final (caption, icon) in [
        (tr('Início'), 'home_outlined'),
        (tr('Pesquisar'), 'search'),
        (tr('Definições'), 'settings_outlined'),
      ]) {
        final it = _newModel('TNavItem', Offset.zero)
          ..props['Caption'] = caption
          ..props['Icon'] = icon;
        _attach(d, it, m);
      }
    }
    d.selected = m;
    paletteTool = null;
    _changed(d);
    return m;
  }

  /// Novo destino na barra ou na faixa lateral (fica escolhido no inspetor).
  void addNavItem(CompModel bar) {
    final d = active;
    if (d == null || !isNavigationContainer(bar.type)) return;
    _snapshot(d);
    final it = _newModel('TNavItem', Offset.zero)..props['Icon'] = 'circle_outlined';
    _attach(d, it, bar);
    d.selected = it;
    _changed(d);
  }

  /// Nova página num TPageControl (fica ativa).
  void addPage(CompModel pc) {
    final d = active;
    if (d == null || pc.type != 'TPageControl') return;
    _snapshot(d);
    final sheet = _newModel('TTabSheet', Offset.zero);
    _attach(d, sheet, pc);
    _setPropRaw(d, pc, pc.meta.prop('ActivePageIndex')!, pc.children.length - 1);
    d.selected = sheet;
    _changed(d);
  }

  // ---------------------------------------------------------------------------
  // Menus
  // ---------------------------------------------------------------------------

  /// Linhas do editor de menus a partir do modelo.
  List<MenuRow> menuRows(CompModel menu) {
    final out = <MenuRow>[];
    void walk(CompModel m, int depth) {
      for (final c in m.children) {
        out.add(MenuRow(
          original: c,
          caption: c.prop('Caption') as String? ?? '',
          name: c.name,
          shortCut: c.prop('ShortCut') as String? ?? '',
          checked: c.prop('Checked') == true,
          enabled: c.prop('Enabled') != false,
          depth: depth,
        ));
        walk(c, depth + 1);
      }
    }

    walk(menu, 0);
    return out;
  }

  /// Nome a partir do texto do item: '&Abrir…' → 'Abrir1'.
  String menuItemName(String caption, Set<String> taken) {
    const acc = {'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'é': 'e', 'ê': 'e', 'í': 'i', // sem-tr
      'ó': 'o', 'ô': 'o', 'õ': 'o', 'ú': 'u', 'ç': 'c'}; // sem-tr
    var base = caption.trim() == '-' ? 'N' : '';
    if (base.isEmpty) {
      for (final ch in caption.split('')) {
        final l = ch.toLowerCase();
        final r = acc[l] != null ? (ch == l ? acc[l]! : acc[l]!.toUpperCase()) : ch;
        if (RegExp(r'[A-Za-z0-9]').hasMatch(r)) base += r;
      }
    }
    if (base.isEmpty || RegExp(r'^\d').hasMatch(base)) base = 'MenuItem$base';
    return uniqueName(upperFirst(base), taken);
  }

  /// Aplica o que se fez no editor de menus (devolve um erro ou null).
  String? setMenuItems(CompModel menu, List<MenuRow> rows) {
    final d = active;
    if (d == null) return null;
    final others = [d.root, ...d.root.descendants]
        .where((c) => c.type != 'TMenuItem' || !rows.any((r) => identical(r.original, c)))
        .where((c) => !(c.type == 'TMenuItem' && _inside(c, menu)))
        .map((c) => c.name.toLowerCase())
        .toSet();
    final seen = <String>{};
    for (final r in rows) {
      final n = r.name.trim();
      if (!isIdentifier(n) || dartReserved.contains(lowerFirst(n)) || formMembers.contains(lowerFirst(n))) {
        return trf('Nome inválido: "{0}".', [n]);
      }
      if (others.contains(n.toLowerCase()) || !seen.add(n.toLowerCase())) {
        return trf('Nome repetido: "{0}".', [n]);
      }
    }
    _snapshot(d);
    menu.children.clear();
    final parents = <CompModel>[menu];
    for (final r in rows) {
      final m = r.original ?? CompModel(type: 'TMenuItem', name: r.name.trim());
      m.name = r.name.trim();
      m.children.clear();
      void put(String k, Object? v, Object? def) => v == def ? m.props.remove(k) : m.props[k] = v;
      put('Caption', r.caption, '');
      put('ShortCut', r.shortCut.trim(), '');
      put('Checked', r.checked, false);
      put('Enabled', r.enabled, true);
      final depth = r.depth.clamp(0, parents.length - 1);
      final parent = parents[depth];
      m.parent = parent;
      parent.children.add(m);
      parents
        ..removeRange(depth + 1, parents.length)
        ..add(m);
    }
    d.rebuildMirror();
    d.selected = menu;
    _changed(d);
    return null;
  }

  bool _inside(CompModel c, CompModel ancestor) {
    for (CompModel? p = c.parent; p != null; p = p.parent) {
      if (identical(p, ancestor)) return true;
    }
    return false;
  }

  /// Arrastar para dentro de outro contentor: muda o pai (o undo já foi
  /// guardado no início do arrasto).
  void reparent(Map<CompModel, Offset> positions, CompModel target, {Map<CompModel, Size> sizes = const {}}) {
    final d = active;
    if (d == null) return;
    if (target.type == 'TPageControl') {
      final s = _dropSheet(target);
      if (s == null) return;
      target = s;
    }
    final moved = <String>[];
    for (final e in positions.entries) {
      final m = e.key;
      if (m.meta.fixed || m.meta.nonVisual || identical(m, target) || _inside(target, m)) continue;
      final fromLayers = m.parent?.type == 'TLayerPanel';
      d._removeMirror(m);
      m.parent?.children.remove(m);
      double snap(double v) => (math.max(0.0, v) / 8).roundToDouble() * 8;
      m.props['Left'] = snap(e.value.dx).toInt();
      m.props['Top'] = snap(e.value.dy).toInt();
      // Ao sair de um painel de camadas: o tamanho com que se via, e as Layer* deixam de se gravar.
      if (fromLayers && target.type != 'TLayerPanel') {
        final size = sizes[m];
        if (size != null) {
          m.props['Width'] = size.width.round();
          m.props['Height'] = size.height.round();
        }
        m.props.removeWhere((k, _) => layerChildProps.contains(k));
      }
      _attach(d, m, target);
      if (target.type == 'TLayerPanel') _enterLayers(d, m, Offset(snap(e.value.dx), snap(e.value.dy)), size: sizes[m]);
      moved.add(m.name);
    }
    if (moved.isEmpty) return;
    d.selection
      ..clear()
      ..addAll([for (final n in moved) ?d.root.find(n)]);
    status = '${moved.join(', ')} → ${target.name}';
    _changed(d);
  }

  /// Põe [models] dentro do contentor que flui [target], a partir da posição
  /// [index], contada entre os filhos que lá ficam (sem os que se movem). Serve para mudar a ordem dentro do mesmo
  /// contentor e para trazer componentes de outro. Sem [snapshot], o undo já
  /// foi guardado (no início do arrasto).
  void moveInto(List<CompModel> models, CompModel target, int index, {bool snapshot = false}) {
    final d = active;
    if (d == null || !target.meta.flow) return;
    final list = [
      for (final m in models)
        if (!m.isRoot && !m.meta.fixed && !m.meta.nonVisual && !identical(m, target) && !_inside(target, m)) m,
    ];
    if (list.isEmpty) return;
    if (snapshot) _snapshot(d);
    var i = index;
    for (final m in list) {
      d._removeMirror(m);
      m.parent?.children.remove(m);
    }
    final prt = d.mirror[target]! as TContainer;
    for (final m in list) {
      final at = i.clamp(0, target.children.length);
      _attach(d, m, target); // acrescenta no fim (modelo e runtime)...
      target.children
        ..remove(m)
        ..insert(at, m); // ...e passa para o lugar certo
      prt.insert(at, d.mirror[m]!);
      i = at + 1;
    }
    d.selection
      ..clear()
      ..addAll(list);
    status = trf('{0} → {1} (posição {2})', [list.map((m) => m.name).join(', '), target.name, index + 1]);
    _changed(d);
  }

  /// Muda a ordem de um componente num contentor que flui (setas do teclado).
  void shiftInFlow(CompModel m, int delta) {
    final p = m.parent;
    if (p == null || !p.meta.flow) return;
    final i = p.children.indexOf(m);
    final j = (i + delta).clamp(0, p.children.length - 1);
    if (i == j) return;
    moveInto([m], p, j, snapshot: true);
  }

  /// O utilizador clicou num separador do TPageControl no designer.
  void pageClicked(CompModel pc, int index) {
    final d = active;
    if (d == null) return;
    setProp(pc, pc.meta.prop('ActivePageIndex')!, index);
    // Com TabsOnly a página não está no ecrã: fica selecionado o TPageControl.
    if (pc.prop('TabsOnly') == true) {
      select(pc);
    } else if (index >= 0 && index < pc.children.length) {
      select(pc.children[index]);
    }
  }

  /// Duplo clique na paleta: põe o componente no contentor selecionado.
  void addAtDefault(String type) {
    final d = active;
    if (d == null) return;
    final sel = d.selected ?? d.root;
    var target = sel.isRoot || sel.meta.container ? sel : (sel.parent ?? d.root);
    final n = target.children.length;
    var pos = Offset(16.0 + 16 * (n % 8), 16.0 + 16 * (n % 8));
    if (target.type == 'TPageControl') pos += Offset(2, tabStripOf(target) + 2);
    addComponent(type, target, pos, fromPalette: true);
  }

  /// Seleção sem o formulário e sem componentes "filhos de selecionados".
  List<CompModel> _editable(FormDoc d) => [
        for (final c in d.selection)
          if (!c.isRoot) c,
      ];

  /// As propriedades que apontam para outro componente (DataSource, DataSet…) seguem o
  /// nome dele quando muda, e ficam vazias quando é apagado.
  void _relink(FormDoc d, String Function(String) map, {String? oldField, String? newField}) {
    for (final m in [d.root, ...d.root.descendants]) {
      for (final e in m.flows.entries.toList()) {
        final f = EventFlow.fromJson(e.value);
        if (relinkFlow(f, map, oldField: oldField, newField: newField)) m.flows[e.key] = f.toJson();
      }
    }
    for (final m in d.root.descendants) {
      for (final pd in m.meta.props) {
        if (pd.type != PType.component) continue;
        final v = m.props[pd.key];
        if (v is! String || v.isEmpty) continue;
        final nv = map(v);
        if (nv == v) continue;
        if (nv.isEmpty) {
          m.props.remove(pd.key);
        } else {
          m.props[pd.key] = nv;
        }
        if (m.type == 'TNavigationRail' && pd.enumType == 'TControl') d._linkRail(m);
      }
    }
  }

  void deleteSelected() {
    final d = active;
    if (d == null) return;
    final list = _editable(d);
    if (list.isEmpty) return;
    _snapshot(d);
    final parent = list.last.parent ?? d.root;
    final gone = {for (final c in list) ...[c.name, for (final k in c.descendants) k.name]};
    for (final c in list) {
      d._removeMirror(c);
      c.parent?.children.remove(c);
    }
    _relink(d, (n) => gone.contains(n) ? '' : n);
    // Se apagou uma página, a página ativa pode ter deixado de existir.
    if (parent.type == 'TPageControl') {
      final pd = parent.meta.prop('ActivePageIndex')!;
      final i = (parent.prop('ActivePageIndex') as num).toInt();
      if (i >= parent.children.length) {
        _setPropRaw(d, parent, pd, math.max(0, parent.children.length - 1));
      }
    }
    d.selected = parent;
    _changed(d);
  }

  String? rename(CompModel c, String newName) {
    final d = active;
    if (d == null) return null;
    newName = newName.trim();
    if (newName == c.name) return null;
    if (c.isRoot) return tr('O nome do formulário não se muda aqui.');
    if (!isIdentifier(newName)) return trf('Nome inválido: "{0}".', [newName]);
    final f = lowerFirst(newName);
    if (dartReserved.contains(f) || formMembers.contains(f)) {
      return trf('"{0}" é uma palavra reservada.', [newName]);
    }
    final clash = [d.root, ...d.root.descendants].any(
        (o) => !identical(o, c) && o.name.toLowerCase() == newName.toLowerCase());
    if (clash) return trf('Já existe um componente chamado "{0}".', [newName]);
    _snapshot(d);
    final pd = c.meta.nameProp == null ? null : c.meta.prop(c.meta.nameProp!);
    // Como no Delphi: se o Caption era igual ao nome, acompanha a mudança.
    if (pd != null && pd.type == PType.string && c.prop(pd.key) == c.name) {
      c.props[pd.key] = newName;
      d.mirror[c]?.setProperty(pd.dart, newName);
    }
    final old = c.name;
    c.name = newName;
    d.mirror[c]?.name = newName;
    _relink(d, (n) => n == old ? newName : n, oldField: fieldName(old), newField: fieldName(newName));
    _changed(d);
    return null;
  }

  /// Sobe ([up]) ou desce uma camada de um TLayerPanel um lugar (a última dos filhos é a de cima). false se
  /// não é uma camada ou já está no extremo.
  bool moveLayer(CompModel m, {required bool up}) {
    final d = active, p = m.parent;
    if (d == null || p == null || p.type != layerPanelType) return false;
    final i = p.children.indexOf(m);
    // Um modelo inconsistente (o parent certo, mas fora dos filhos): recusa, sem lançar.
    if (i < 0) return false;
    final j = up ? i + 1 : i - 1;
    if (j < 0 || j >= p.children.length) return false;
    _snapshot(d);
    p.children
      ..removeAt(i)
      ..insert(j, m);
    // O espelho pela mesma ordem: cada filho para a frente, do primeiro ao último.
    final prt = d.mirror[p];
    if (prt is TContainer) {
      for (final ch in p.children) {
        final rt = d.mirror[ch];
        if (rt != null) prt.bringToFront(rt);
      }
    }
    _changed(d);
    return true;
  }

  void bringToFront() => _reorder(true);
  void sendToBack() => _reorder(false);

  void _reorder(bool front) {
    final d = active;
    if (d == null) return;
    final list = _editable(d);
    if (list.isEmpty) return;
    _snapshot(d);
    for (final c in front ? list : list.reversed) {
      final parent = c.parent!;
      parent.children.remove(c);
      front ? parent.children.add(c) : parent.children.insert(0, c);
      final rt = d.mirror[c]!;
      final prt = d.mirror[parent]! as TContainer;
      front ? prt.bringToFront(rt) : prt.sendToBack(rt);
    }
    _changed(d);
  }

  void nudge(double dx, double dy, {bool resize = false}) {
    final d = active;
    if (d == null) return;
    final list = [for (final c in _editable(d)) if (!c.meta.fixed) c];
    if (list.isEmpty) return;
    // Num contentor que flui não há posição: as setas mudam a ordem.
    if (!resize && list.length == 1 && (list.single.parent?.meta.flow ?? false)) {
      shiftInFlow(list.single, (dx + dy) > 0 ? 1 : -1);
      return;
    }
    _snapshot(d);
    for (final c in list) {
      final r = boundsOf(c);
      setBounds(
          c,
          resize
              ? Rect.fromLTWH(r.left, r.top, (r.width + dx).clamp(4, 9999),
                  (r.height + dy).clamp(4, 9999))
              : r.shift(Offset(dx, dy)),
          notify: false);
    }
    _changed(d);
  }

  /// Alinhar e dimensionar a seleção (o primeiro selecionado é a referência).
  void alignSelection(String how) {
    final d = active;
    if (d == null) return;
    final sel = [
      for (final c in _editable(d))
        if (!c.meta.fixed && !c.meta.nonVisual) c,
    ];
    final single = how == 'centerH' || how == 'centerV';
    final minN = how == 'spaceH' || how == 'spaceV' ? 3 : 2;
    if (sel.isEmpty || (!single && sel.length < minN)) {
      status = single
          ? tr('Seleciona pelo menos um componente')
          : trf('Seleciona pelo menos {0} componentes (Shift+clique)', [minN]);
      notifyListeners();
      return;
    }
    _snapshot(d);
    final ref = boundsOf(sel.first);
    final out = <CompModel, Rect>{};
    switch (how) {
      case 'spaceH' || 'spaceV':
        final h = how == 'spaceH';
        final sorted = [...sel]..sort((a, b) => h
            ? boundsOf(a).left.compareTo(boundsOf(b).left)
            : boundsOf(a).top.compareTo(boundsOf(b).top));
        final first = boundsOf(sorted.first), last = boundsOf(sorted.last);
        final total = sorted.fold<double>(
            0, (s, c) => s + (h ? boundsOf(c).width : boundsOf(c).height));
        final span = h ? last.right - first.left : last.bottom - first.top;
        final gap = (span - total) / (sorted.length - 1);
        var at = h ? first.left : first.top;
        for (final c in sorted) {
          final r = boundsOf(c);
          out[c] = h
              ? Rect.fromLTWH(at.roundToDouble(), r.top, r.width, r.height)
              : Rect.fromLTWH(r.left, at.roundToDouble(), r.width, r.height);
          at += (h ? r.width : r.height) + gap;
        }
      default:
        for (final c in sel) {
          final r = boundsOf(c);
          final ps = containerSize(c.parent ?? d.root);
          out[c] = switch (how) {
            'left' => Rect.fromLTWH(ref.left, r.top, r.width, r.height),
            'right' => Rect.fromLTWH(ref.right - r.width, r.top, r.width, r.height),
            'hcenter' => Rect.fromLTWH((ref.center.dx - r.width / 2).roundToDouble(), r.top, r.width, r.height),
            'top' => Rect.fromLTWH(r.left, ref.top, r.width, r.height),
            'bottom' => Rect.fromLTWH(r.left, ref.bottom - r.height, r.width, r.height),
            'vcenter' => Rect.fromLTWH(r.left, (ref.center.dy - r.height / 2).roundToDouble(), r.width, r.height),
            'width' => Rect.fromLTWH(r.left, r.top, ref.width, r.height),
            'height' => Rect.fromLTWH(r.left, r.top, r.width, ref.height),
            'centerH' => Rect.fromLTWH(((ps.width - r.width) / 2).roundToDouble(), r.top, r.width, r.height),
            'centerV' => Rect.fromLTWH(r.left, ((ps.height - r.height) / 2).roundToDouble(), r.width, r.height),
            _ => r,
          };
        }
    }
    for (final e in out.entries) {
      setBounds(e.key, e.value, notify: false);
    }
    _changed(d);
  }

  void copySelected() {
    final d = active;
    if (d == null) return;
    final list = _editable(d);
    if (list.isEmpty) return;
    _clipboard = jsonEncode([for (final c in list) c.toJson()]);
    status = list.length == 1 ? trf('{0} copiado', [list.first.name]) : trf('{0} componentes copiados', [list.length]);
    notifyListeners();
  }

  void cutSelected() {
    copySelected();
    deleteSelected();
  }

  void paste() {
    final d = active;
    final clip = _clipboard;
    if (d == null || clip == null) return;
    final sel = d.selected ?? d.root;
    var target = sel.isRoot || sel.meta.container ? sel : (sel.parent ?? d.root);
    final decoded = jsonDecode(clip);
    final items = [
      for (final j in decoded is List ? decoded : [decoded])
        CompModel.fromJson(Map<String, Object?>.from(j as Map)),
    ];
    if (items.any((m) => m.type == 'TMenuItem')) {
      log(tr('Os itens de menu editam-se no editor de menus (duplo clique no MainMenu).'), MsgKind.warning);
      items.removeWhere((m) => m.type == 'TMenuItem');
    }
    final sheets = items.where((m) => m.type == 'TTabSheet').toList();
    if (sheets.isNotEmpty && target.type != 'TPageControl') {
      log(tr('As páginas (TTabSheet) só se colam num TPageControl.'), MsgKind.warning);
      items.removeWhere((m) => m.type == 'TTabSheet');
    }
    if (target.type == 'TPageControl' && items.any((m) => m.type != 'TTabSheet')) {
      final sheet = _dropSheet(target);
      if (sheet == null) return;
      target = sheet;
    }
    if (items.isEmpty) return;
    _snapshot(d);
    final taken = <String>{};
    final pasted = <CompModel>[];
    for (final m in items) {
      for (final c in [m, ...m.descendants]) {
        final exists = [d.root, ...d.root.descendants]
            .any((o) => o.name.toLowerCase() == c.name.toLowerCase());
        if (exists || taken.contains(c.name.toLowerCase())) {
          c.name = uniqueName(c.meta.baseName, taken);
        }
        taken.add(c.name.toLowerCase());
      }
      if (!m.meta.fixed) {
        m.props['Left'] = (m.numProp('Left') + 8).round();
        m.props['Top'] = (m.numProp('Top') + 8).round();
      }
      _attach(d, m, target);
      pasted.add(m);
    }
    d.selection
      ..clear()
      ..addAll(pasted);
    _changed(d);
  }

  // ---------------------------------------------------------------------------
  // Eventos e código
  // ---------------------------------------------------------------------------

  /// Liga o evento a [handler] (ou desliga, se vazio). Se o procedimento não
  /// existir, é criado e o editor de código abre lá.
  void assignEvent(CompModel c, String event, String handler) {
    final d = active;
    if (d == null) return;
    handler = handler.trim();
    if (handler.isEmpty) {
      if (!c.events.containsKey(event)) return;
      _snapshot(d);
      c.events.remove(event);
      _changed(d);
      return;
    }
    editEvent(c, event, handler: handler);
  }

  /// Duplo clique: cria (se preciso) o procedimento do evento e abre o código.
  void editEvent(CompModel c, String event, {String? handler}) {
    final d = active;
    if (d == null) return;
    if (handler == null && c.flows.containsKey(event)) {
      unawaited(editFlow(c, event));
      return;
    }
    final h = handler ?? c.events[event] ?? handlerDefault(c, event);
    if (!isIdentifier(h) || dartReserved.contains(h)) {
      log(trf('Nome de procedimento inválido: "{0}"', [h]), MsgKind.error);
      return;
    }
    if (c.events[event] != h) {
      _snapshot(d);
      c.events[event] = h;
      d.formDirty = true;
    }
    final r = ensureHandler(d.code.text, formClassName(d.name), h);
    if (r.code != d.code.text) d.code.text = r.code;
    showCodeAt(d, r.caret);
  }

  // ---------------------------------------------------------------------------
  // Lógica em fluxograma
  // ---------------------------------------------------------------------------

  /// Mostra o editor de fluxogramas (posto pela interface). Devolve o fluxograma novo, ou
  /// null se cancelar; [FlowEditorResult.toCode] pede para o passar a código.
  Future<FlowEditorResult?> Function(CompModel c, String event, EventFlow flow)? flowEditor;

  /// Abre o fluxograma do evento (novo, se ainda não houver).
  Future<void> editFlow(CompModel c, String event) async {
    final d = active;
    final ed = flowEditor;
    if (d == null || ed == null) return;
    final r = await ed(c, event, EventFlow.fromJson(c.flows[event]));
    if (r == null) return;
    if (r.remove) {
      removeFlow(c, event);
    } else if (r.toCode) {
      setFlow(c, event, r.flow);
      flowToCode(c, event);
    } else {
      setFlow(c, event, r.flow);
    }
  }

  /// Guarda o fluxograma do evento. O procedimento passa a ser gerado no .g.dart; se a
  /// unidade já tiver um procedimento com esse nome, o do fluxograma leva "Fluxo" no fim.
  /// Os procedimentos que ele chama ganham o esqueleto na unidade.
  void setFlow(CompModel c, String event, EventFlow flow) {
    final d = active;
    if (d == null) return;
    _snapshot(d);
    var h = c.events[event] ?? handlerDefault(c, event);
    if (!c.flows.containsKey(event) && findHandler(d.code.text, h) != null) {
      h = '${h}Fluxo'; // sem-tr
      var i = 2;
      while (findHandler(d.code.text, h) != null) {
        h = '${handlerDefault(c, event)}Fluxo${i++}'; // sem-tr
      }
    }
    c.events[event] = h;
    c.flows[event] = flow.toJson();
    var code = d.code.text;
    for (final pr in flowProcs(flow)) {
      if (findHandler(code, pr) != null) continue;
      code = ensureHandler(code, formClassName(d.name), pr).code.replaceFirst(
            'void $pr(TComponent sender) {', // sem-tr
            'Future<void> $pr(TComponent sender) async {', // sem-tr
          );
    }
    if (code != d.code.text) d.code.text = code;
    d.formDirty = true;
    log(trf('Fluxograma de {0}.{1}: {2} ações (procedimento {3}, gerado).',
        [c.isRoot ? d.name : c.name, event, flow.all.length, h]));
    _changed(d);
  }

  /// Tira o fluxograma (e a ligação do evento).
  void removeFlow(CompModel c, String event) {
    final d = active;
    if (d == null || !c.flows.containsKey(event)) return;
    _snapshot(d);
    c.flows.remove(event);
    c.events.remove(event);
    d.formDirty = true;
    _changed(d);
  }

  /// Passa o fluxograma a código Dart na unidade (deixa de ser fluxograma) e mostra-o.
  void flowToCode(CompModel c, String event) {
    final d = active;
    if (d == null || !c.flows.containsKey(event)) return;
    _snapshot(d);
    final flow = EventFlow.fromJson(c.flows.remove(event));
    final h = c.events[event] ?? handlerDefault(c, event);
    c.events[event] = h;
    final r = ensureHandler(d.code.text, formClassName(d.name), h);
    final body = flowToDart(flow, d.root).trimLeft().trimRight();
    var code = r.code.substring(0, r.caret) + body + r.code.substring(r.caret);
    // sem-tr: código Dart.
    code = code.replaceFirst('void $h(TComponent sender) {', 'Future<void> $h(TComponent sender) async {'); // sem-tr
    d.code.text = code;
    d.formDirty = true;
    _changed(d);
    showCodeAt(d, r.caret);
  }

  void editDefaultEvent(CompModel c) {
    final e = c.meta.defaultEvent;
    if (e != null) editEvent(c, e);
  }

  void showCodeAt(FormDoc d, int caret) {
    active = d;
    view = EditorView.code;
    notifyListeners();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      d.codeFocus.requestFocus();
      d.code.selection = TextSelection.collapsed(
          offset: caret.clamp(0, d.code.text.length));
    });
  }

  void gotoSource(String unit, bool generated, int line, int col) {
    final d = docs.where((x) => unitName(x.name) == unit).firstOrNull;
    if (d == null) return;
    if (generated) {
      active = d;
      view = EditorView.generated;
      notifyListeners();
      return;
    }
    final lines = d.code.text.split('\n');
    var off = 0;
    for (var i = 0; i < line - 1 && i < lines.length; i++) {
      off += lines[i].length + 1;
    }
    showCodeAt(d, off + col - 1);
  }

  // ---------------------------------------------------------------------------
  // Imagens
  // ---------------------------------------------------------------------------

  void importPicture(CompModel c, PropDesc pd, String file) {
    final proj = project;
    if (proj == null) return;
    try {
      final rel = io.importImage(proj, file);
      setProp(c, pd, rel);
      log(trf('Imagem copiada para {0}', [rel]), MsgKind.success);
    } catch (e) {
      log(trf('Não foi possível usar a imagem: {0}', [e]), MsgKind.error);
    }
  }

  // ---------------------------------------------------------------------------
  // Ficheiros da app (áudio, dados, documentos)
  // ---------------------------------------------------------------------------

  /// Projeto ▸ Adicionar ficheiro à app: copia [source] para assets/[folder]/ do projeto (nome limpo, nunca
  /// sobrepõe) e junta-o à lista do projeto, que fica por gravar. Devolve o caminho da lista, ou null se a
  /// cópia foi recusada (a frase é fixa; a lista e o disco ficam como estavam).
  String? addAssetFile(String source, String folder) {
    final proj = project;
    if (proj == null) return null;
    try {
      if (proj.assets.length >= kMaxAssets) throw const AssetCopyRefused();
      final rel = copyAssetIntoProject(
        projectDir: proj.dir,
        source: source,
        folder: folder,
        usedBytes: _assetsBytes(proj),
      );
      proj.assets = [...proj.assets, rel];
      for (final d in docs) {
        d.formDirty = true;
      }
      notifyListeners();
      log(trf('Ficheiro adicionado à app: {0}', [rel]), MsgKind.success);
      return rel;
    } on AssetCopyRefused catch (e) {
      log(tr(e.message), MsgKind.error);
      return null;
    }
  }

  /// O que a lista de ficheiros da app já ocupa no disco (os que faltam contam zero).
  int _assetsBytes(RadProject proj) {
    var total = 0;
    for (final path in proj.assets) {
      try {
        total += File(p.joinAll([proj.dir, ...path.split('/')])).lengthSync();
      } on FileSystemException {
        continue;
      }
    }
    return total > kMaxAssetTotalBytes ? kMaxAssetTotalBytes : total;
  }

  // ---------------------------------------------------------------------------
  // Executar e compilar
  // ---------------------------------------------------------------------------

  String _formsJson() => jsonEncode([for (final d in docs) d.root.toJson()]);

  /// Um F9 ainda a lançar (gravar, verificar e arrancar o flutter run): um segundo F9 nesse intervalo
  /// lançava outro flutter run, e outra janela da app com o desenho antigo (+15, ponto 3).
  bool _launching = false;

  Future<void> run() async {
    if (_launching) return;
    _launching = true;
    try {
      await _runOnce();
    } finally {
      _launching = false;
    }
  }

  Future<void> _runOnce() async {
    final proj = project;
    if (proj == null || busy) return;
    if (!await saveAll(quiet: true)) return;
    if (running) {
      // Com a app a correr, o hot restart também corre código novo: se a marca se perdeu (um pull), pergunta.
      if (!await _ensureExecutionTrust('run')) return;
      final forms = _formsJson();
      if (forms == _lastRunForms) {
        tool.hotReload();
        log(tr('↻ Recarregamento a quente (r)'), MsgKind.cmd);
      } else {
        tool.hotRestart();
        log(tr('↻ Reinício a quente (R): o desenho do formulário mudou'), MsgKind.cmd);
      }
      _lastRunForms = forms;
      return;
    }
    if (!await _ensureExecutionTrust('run')) return;
    _lastRunForms = _formsJson();
    final device = await _webSafeDevice(proj.runDevice);
    if (device == null) return;
    // E3 (+15): no Windows, um projeto com plugins só compila com o Modo de programador ligado.
    if (device == 'windows' && await developerModeNeeded(proj.dir)) {
      _explainDeveloperMode();
      return;
    }
    _developerModeExplained = false;
    log('> flutter run -d $device', MsgKind.cmd); // sem-tr
    _setStatus(tr('A executar…'));
    // A app que compila e arranca conta como compilada (o passo 12 da +14: a mensagem de apoio não
    // aparecia depois do F9, só depois de Projeto ▸ Compilar).
    var started = false;
    var opened = false;
    final reasons = <String>[];
    void line(String l, bool isError) {
      _toolLine(l, isError);
      if (isError || _errRe.hasMatch(l)) _noteRunReason(reasons, l);
      if (!started && _runStarted.hasMatch(l)) {
        started = true;
        noteBuildSucceeded();
      }
      // O web-server serve a app num endereço local: abre-se uma vez no navegador por omissão.
      final open = webOpenUrl;
      if (device == 'web-server' && !opened && open != null) {
        final url = servedWebUrl(l);
        if (url != null) {
          opened = true;
          unawaited(open(url).catchError((Object _) => false));
        }
      }
    }

    await tool.startRun(proj.dir, device, line, (code) {
      unawaited(_stampBuild());
      // Uma execução que falha pode ser por o navegador já não ser o que o Flutter listava: pergunta-se outra vez.
      if (code != 0) _webBrowserAsked = null;
      if (code != 0 && reasons.isNotEmpty) {
        log(trf('Aplicação terminada com erro (código {0}). Motivo: {1}', [code, reasons.join(' · ')]), MsgKind.warning);
      } else {
        log(trf('Aplicação terminada (código {0}).', [code]), code == 0 ? MsgKind.info : MsgKind.warning);
      }
      _setStatus(tr('Pronto'));
    });
    notifyListeners();
  }

  /// Caracteres invisíveis (largura zero, BOM) e de direção do texto (Trojan Source), que podiam
  /// esconder código no diálogo de confiança.
  static final _hiddenText = RegExp(
    '[${String.fromCharCode(0x200B)}-${String.fromCharCode(0x200F)}'
    '${String.fromCharCode(0x202A)}-${String.fromCharCode(0x202E)}'
    '${String.fromCharCode(0x2066)}-${String.fromCharCode(0x2069)}${String.fromCharCode(0xFEFF)}]',
  );

  // ---------------------------------------------------------------------------
  // Dados de desenho (1-1-20): pré-visualizar um formulário com o dartrad_design/dados.dart
  // ---------------------------------------------------------------------------

  /// Cria o dartrad_design/dados.dart do projeto com o modelo, só se ainda não existir (nunca escreve
  /// por cima das edições do utilizador). Devolve se criou.
  bool createDesignData() {
    final proj = project;
    if (proj == null) return false;
    if (!writeDesignDataTemplate(proj.dir)) {
      log(tr('Os dados de desenho já existem: não se escreve por cima.'), MsgKind.warning);
      return false;
    }
    log(trf('Dados de desenho criados em {0}.', [designDataFile]));
    notifyListeners();
    return true;
  }

  /// Esquece a confiança nos dados de desenho deste projeto (fica guardada fora dele, em [trustStore]):
  /// a próxima pré-visualização volta a mostrar o ficheiro e a perguntar. Devolve se havia.
  bool forgetDesignData({String? trustStore}) {
    final proj = project;
    if (proj == null) return false;
    final bool had;
    try {
      // As duas marcas: a dos dados de desenho e a da execução do projeto.
      final design = forgetDesignDataTrust(proj.dir, store: trustStore);
      final execution = forgetExecutionTrust(proj.dir, store: executionTrustStore);
      had = design || execution;
    } on FileSystemException catch (e) {
      log(trf('Não foi possível esquecer a confiança: {0}', [e.message]), MsgKind.error);
      return false;
    }
    log(had
        ? tr('A confiança nos dados de desenho deste projeto foi esquecida: a próxima pré-visualização volta a perguntar.')
        : tr('Este projeto não tinha confiança dada nos dados de desenho.'));
    return had;
  }

  /// Abre o formulário ativo com os dados de desenho, por ação explícita do utilizador. O dados.dart é
  /// código dele: antes de o correr, o detetor confirma que a app não o importa, a pasta tem de servir
  /// para a linha de comandos e o utilizador tem de ter confiado neste ficheiro tal como está
  /// ([confirmTrust] mostra-lho; a confiança fica fora do projeto, em [trustStore]). O processo corre
  /// sem shell e só com o ambiente que o Flutter precisa. Sem o ficheiro, ou com ele a não servir,
  /// fica um aviso e nada corre.
  Future<void> previewDesignData({
    required Future<bool> Function(String source) confirmTrust,
    String? trustStore,
  }) async {
    final proj = project;
    final doc = active;
    if (proj == null || doc == null || busy) return;
    if (running) {
      log(tr('Pára a aplicação antes de pré-visualizar.'), MsgKind.warning);
      return;
    }
    final data = readDesignData(proj.dir);
    if (!data.exists) {
      log(tr('O projeto não tem dados de desenho: cria-os em Executar ▸ Criar dados de desenho.'), MsgKind.warning);
      return;
    }
    for (final w in [...data.problems, ...designDataWarnings(data, proj.forms)]) {
      log(trLinha(w), MsgKind.warning);
    }
    if (!data.hasEnvolver) return;
    final leaks = designDataLeaks(proj.dir, package: proj.packageName);
    if (leaks.isNotEmpty) {
      log(trf('A app importa os dados de desenho ({0}): não se pré-visualiza.', [leaks.join(', ')]), MsgKind.error);
      return;
    }
    if (!safeForBatch(proj.dir)) {
      log(tr('A pasta do projeto tem caracteres que a linha de comandos interpreta: não se pré-visualiza.'), MsgKind.error);
      return;
    }
    // Grava-se antes de confiar: a gravação pode mexer no pubspec, que a confiança também cobre.
    if (!await saveAll(quiet: true)) return;
    if (!trustedDesignData(proj.dir, store: trustStore)) {
      // O hash calcula-se antes de mostrar: confia-se no que o utilizador viu.
      final expected = designTrustHash(proj.dir);
      String shown;
      try {
        shown = File(p.join(proj.dir, designDataFile)).readAsStringSync();
      } on FileSystemException {
        shown = '';
      } on FormatException {
        shown = '';
      }
      if (expected == null || shown.isEmpty) {
        log(tr('Os dados de desenho não se puderam ler para confiar neles.'), MsgKind.error);
        return;
      }
      // Caracteres invisíveis ou de direção (Trojan Source) podiam esconder código no diálogo.
      if (_hiddenText.hasMatch(shown)) {
        log(tr('Os dados de desenho têm caracteres invisíveis ou de direção do texto: não se pede confiança.'),
            MsgKind.error);
        return;
      }
      if (!await confirmTrust(shown)) {
        log(tr('Pré-visualização cancelada.'));
        return;
      }
      if (running || !trustDesignData(proj.dir, store: trustStore, expectedHash: expected)) {
        log(tr('Os dados de desenho mudaram enquanto os vias: tenta outra vez.'), MsgKind.warning);
        return;
      }
    }
    // A pré-visualização compila e corre o projeto inteiro (não só o dados.dart): também pede a marca. Antes de
    // escrever o main de pré-visualização em .dart_tool: um .dart_tool de fora apaga-se com o «Apagar … e executar».
    if (!await _ensureExecutionTrust('run')) return;
    if (running) return;
    final params = formParameters(doc.code.text, doc.name);
    for (final m in designPreviewMissing(form: doc.name, params: params, data: data)) {
      log(trf('Sem amostra para {0}: o formulário pode não abrir.', [m]), MsgKind.warning);
    }
    String? target;
    try {
      target = writeDesignPreview(
        proj.dir,
        generateDesignPreview(package: proj.packageName, form: doc.name, params: params, data: data),
      );
    } on ArgumentError catch (e) {
      log(trf('Não se pôde gerar a pré-visualização: {0}', ['${e.message}']), MsgKind.error);
      return;
    } on FileSystemException catch (e) {
      log(trf('Não se pôde gerar a pré-visualização: {0}', [e.message]), MsgKind.error);
      return;
    }
    if (target == null || !safeForBatch(target)) {
      log(tr('A pasta .dart_tool do projeto não serve (é um link?): não se pré-visualiza.'), MsgKind.error);
      return;
    }
    // Mesmo antes de correr: a confiança ainda vale (nada mudou desde a pergunta ou desde a última vez).
    if (running || !trustedDesignData(proj.dir, store: trustStore)) {
      log(tr('Os dados de desenho mudaram enquanto os vias: tenta outra vez.'), MsgKind.warning);
      return;
    }
    if (running) return; // o aviso demorou e entretanto a app arrancou
    final device = await _webSafeDevice(proj.runDevice);
    if (device == null) return;
    // E3 da +15: a pré-visualização também compila a app (no Windows, com plugins, pede o Modo de programador).
    if (device == 'windows' && await developerModeNeeded(proj.dir)) {
      _explainDeveloperMode();
      return;
    }
    log('> flutter run -d $device -t ${p.relative(target, from: proj.dir)}', MsgKind.cmd); // sem-tr
    _setStatus(tr('A pré-visualizar…'));
    try {
      await tool.startPreview(proj.dir, device, target, designPreviewEnvironment(Platform.environment), _toolLine,
          (code) {
        unawaited(_stampBuild());
        log(trf('Pré-visualização terminada (código {0}).', [code]), code == 0 ? MsgKind.info : MsgKind.warning);
        _setStatus(tr('Pronto'));
      });
      if (Platform.isWindows && tool.isRunning && !tool.previewBound) {
        log(tr('A pré-visualização não ficou presa ao IDE: se o IDE fechar, ela continua. Use Parar para a fechar.'),
            MsgKind.warning);
      }
    } on ProcessException catch (e) {
      log(trf('Não se pôde gerar a pré-visualização: {0}', [trLinha(e.message)]), MsgKind.error);
      _setStatus(tr('Pronto'));
    }
    notifyListeners();
  }

  void hotReload() {
    if (!running) return;
    saveAll(quiet: true).then((saved) {
      // Sem gravar (por ex. o pubspec por gravar), o recarregamento corria com o código antigo.
      if (!saved) return;
      _ensureExecutionTrust('run').then((trusted) {
        if (!trusted || !running) return;
        tool.hotReload();
        _lastRunForms = _formsJson();
        log(tr('↻ Recarregamento a quente (r)'), MsgKind.cmd);
      });
    });
  }

  Future<void> stop() async {
    if (!running) return;
    log(tr('A parar a aplicação…'), MsgKind.cmd);
    await tool.stop();
    _setStatus(tr('Pronto'));
  }

  Future<void> build(String target) async {
    final proj = project;
    if (proj == null || busy) return;
    if (!await saveAll(quiet: true)) return;
    if (!await _ensureExecutionTrust('build')) return;
    if (target == 'windows' && await developerModeNeeded(proj.dir)) {
      _explainDeveloperMode();
      return;
    }
    _developerModeExplained = false;
    final args = ['build', target, '--release'];
    log('> flutter ${args.join(' ')}', MsgKind.cmd);
    _setStatus(trf('A compilar ({0})…', [target]), isBusy: true);
    final sw = Stopwatch()..start();
    final code = await tool.exec(args, proj.dir, _toolLine);
    await _stampBuild();
    _setStatus(tr('Pronto'), isBusy: false);
    if (code != 0) {
      log(trf('A compilação falhou (código {0}).', [code]), MsgKind.error);
      return;
    }
    final out = switch (target) {
      'windows' => p.join(proj.dir, 'build', 'windows', 'x64', 'runner', 'Release'), // sem-tr
      'apk' => p.join(proj.dir, 'build', 'app', 'outputs', 'flutter-apk'),
      _ => p.join(proj.dir, 'build', 'web'),
    };
    log(trf('Compilado em {0} s → {1}  (clica para abrir a pasta)', [sw.elapsed.inSeconds, out]),
        MsgKind.success, () => openFolder(out));
    noteBuildSucceeded();
  }

  /// Depois de uma compilação bem-sucedida: na primeira desta instalação (e só com o endereço dos
  /// apoios definido), uma linha nas Mensagens com a ligação, que se fecha com um clique. Sem janelas.
  void noteBuildSucceeded() {
    if (supportUrl.isEmpty || settings.supportNoticeShown) return;
    settings
      ..supportNoticeShown = true
      ..save();
    late final Msg m;
    void close() {
      messages.remove(m);
      notifyListeners();
    }

    log(tr('A tua app compilou. O DartRAD IDE é grátis e é pago por quem o usa.'), MsgKind.info, openSupportPage,
        close, tr('Ver como apoiar'), tr('Não mostrar outra vez'));
    m = messages.last;
  }

  /// Projeto ▸ Publicar para Android: a versão no pubspec, a keystore (criar ou confirmar), o
  /// android/key.properties, o .gitignore, o build.gradle e `flutter build appbundle|apk
  /// --release`. Devolve o ficheiro produzido, ou null se não chegou ao fim.
  ///
  /// As palavras-passe de [r] não aparecem nas mensagens: o keytool recebe-as pelo ambiente
  /// do processo e as linhas de saída passam por [redactSecrets].
  Future<String?> publishAndroid(AndroidPublishRequest r) async {
    final proj = project;
    if (proj == null || busy) return null;
    if (!await saveAll(quiet: true)) return null;
    if (!await _ensureExecutionTrust('build')) return null; // o gradle corre o código do projeto
    final secrets = [r.storePassword, r.keyPassword];
    var sdkMissing = false;
    void line(String l, bool isError) {
      if (mentionsMissingAndroidSdk(l)) sdkMissing = true;
      _toolLine(redactSecrets(l, secrets), isError);
    }

    _setStatus(tr('A publicar para Android…'), isBusy: true);
    try {
      // Antes de mexer em ficheiros: o projeto tem Android? Há Android SDK? Há keytool?
      final gradle = findAppGradle(proj.dir);
      if (gradle == null) {
        throw AndroidPublishError(tr('O projeto não tem a pasta android (android/app/build.gradle.kts). Cria-a na pasta do projeto com: flutter create --platforms=android .'));
      }
      if (findAndroidSdk(proj.dir) == null) {
        throw AndroidPublishError(tr('Não encontrei o Android SDK, que é preciso para compilar para Android. Instala o Android Studio (traz o SDK) e vê o que falta em Ferramentas ▸ Flutter doctor.'));
      }
      final keytool = findKeytool();
      if (r.create != null && keytool == null) {
        throw AndroidPublishError(tr('Não encontrei o keytool (vem com o Java e com o Android Studio). Instala o Android Studio ou define a variável JAVA_HOME.'));
      }

      // 1. A versão.
      final pub = File(p.join(proj.dir, 'pubspec.yaml'));
      pub.writeProjectText(proj.dir, writePubspecVersion(pub.readAsStringSync(), r.version));
      log(trf('Versão {0} gravada no pubspec.yaml.', [r.version]));

      // 2. A keystore.
      final ks = r.create;
      if (ks != null) {
        if (File(ks.path).existsSync()) {
          throw AndroidPublishError(trf('Já existe um ficheiro em {0}: não foi substituído. Escolhe "Usar existente" ou outro caminho.', [ks.path]));
        }
        Directory(p.dirname(ks.path)).createSync(recursive: true);
        final args = keytoolGenKeyArgs(ks);
        log('> ${keytoolDisplay('keytool', args)}', MsgKind.cmd);
        final code = await _runKeytool(keytool!, args, keytoolPasswordEnv(ks.password, ks.password), line);
        if (code != 0 || !File(ks.path).existsSync()) {
          throw AndroidPublishError(trf('O keytool não criou a keystore (código {0}).', [code]));
        }
        log(trf('Keystore criada: {0}', [ks.path]), MsgKind.success);
        log(tr('Guarda uma cópia desta keystore e da palavra-passe num sítio seguro (fora deste computador). Se a perderes, não podes publicar atualizações desta app no Google Play.'), MsgKind.warning);
      } else {
        if (!File(r.keystorePath).existsSync()) {
          throw AndroidPublishError(trf('Não encontrei a keystore {0}.', [r.keystorePath]));
        }
        if (keytool != null) {
          final out = <String>[];
          final code = await _runKeytool(keytool, keytoolCheckArgs(r.keystorePath, r.alias),
              keytoolPasswordEnv(r.storePassword, r.keyPassword), (l, _) => out.add(redactSecrets(l, secrets)));
          if (code != 0) {
            for (final l in out) {
              _toolLine(l, true);
            }
            throw AndroidPublishError(trf('A keystore não abriu com essa palavra-passe, ou não tem a chave "{0}".', [r.alias]));
          }
          log(trf('Keystore confirmada: {0} (chave "{1}").', [r.keystorePath, r.alias]));
        }
      }

      // 3. key.properties, .gitignore e build.gradle.
      File(p.join(proj.dir, 'android', 'key.properties')).writeProjectText(proj.dir, keyPropertiesContent(r.signing));
      log(tr('android/key.properties escrito (tem as palavras-passe: fica fora do Git).'));
      final gi = File(p.join(proj.dir, '.gitignore'));
      final giOld = gi.existsSync() ? gi.readAsStringSync() : '';
      final giNew = ensureGitignoreEntries(giOld, signingGitignoreEntries(proj.dir, r.keystorePath));
      if (giNew != giOld) {
        gi.writeProjectText(proj.dir, giNew);
        log(tr('.gitignore atualizado: o key.properties (e a keystore, se estiver no projeto) não vão para o Git.'));
      }
      final rel = p.relative(gradle.path, from: proj.dir);
      final patch = patchAppGradle(File(gradle.path).readAsStringSync(), kotlin: gradle.kotlin);
      switch (patch.status) {
        case GradlePatchStatus.patched:
          writeGradlePatch(gradle.path, patch);
          log(trf('Assinatura release configurada em {0} (cópia do original em {1}).', [rel, '$rel$gradleBackupSuffix']),
              MsgKind.success);
        case GradlePatchStatus.alreadyPatched:
          log(trf('O {0} já lê o key.properties.', [rel]));
        case GradlePatchStatus.customSigning:
          log(trf('O {0} já tem uma assinatura release própria e não foi alterado: o key.properties só conta se essa configuração o ler.', [rel]), MsgKind.warning);
      }

      // 4. Compilar.
      final args = flutterBuildArgs(r.output);
      log('> flutter ${args.join(' ')}', MsgKind.cmd);
      _setStatus(tr('A compilar para Android (release)…'));
      final sw = Stopwatch()..start();
      final code = await tool.exec(args, proj.dir, line);
      if (code != 0) {
        if (sdkMissing) {
          log(tr('O Flutter não encontrou o Android SDK. Corre Ferramentas ▸ Flutter doctor para ver o que falta.'), MsgKind.error);
        }
        log(trf('A compilação falhou (código {0}).', [code]), MsgKind.error);
        return null;
      }
      final out = androidOutputFile(proj.dir, r.output);
      log(trf('Pronto em {0} s: {1}  (clica para abrir a pasta)', [sw.elapsed.inSeconds, out]), MsgKind.success,
          () => openFolder(p.dirname(out)));
      return out;
    } on AndroidPublishError catch (e) {
      log(e.message, MsgKind.error);
      return null;
    } catch (e) {
      log(trf('Não foi possível publicar: {0}', [redactSecrets('$e', secrets)]), MsgKind.error);
      return null;
    } finally {
      _setStatus(tr('Pronto'), isBusy: false);
    }
  }

  /// Corre o keytool com as palavras-passe no ambiente (nunca na linha de comando).
  Future<int> _runKeytool(String keytool, List<String> args, Map<String, String> env, LineSink onLine) async {
    final proc = await startProcess(keytool, args, environment: env);
    // O keytool pode pedir dados pela consola se faltar algum: fecha-se a entrada para não ficar à espera.
    unawaited(proc.stdin.close());
    final a = proc.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((l) => onLine(l, false))
        .asFuture<void>();
    final b = proc.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((l) => onLine(l, true))
        .asFuture<void>();
    final code = await proc.exitCode.timeout(const Duration(minutes: 2), onTimeout: () {
      proc.kill();
      return -1;
    });
    await Future.wait([a, b]).timeout(const Duration(seconds: 5), onTimeout: () => []);
    return code;
  }

  Future<void> pubGet() async {
    await _pubGet();
  }

  /// O pub get; devolve se correu bem.
  Future<bool> _pubGet() async {
    final proj = project;
    if (proj == null || busy) return false;
    _setStatus('flutter pub get…', isBusy: true); // sem-tr
    log('> flutter pub get', MsgKind.cmd); // sem-tr
    final before = await _markedSnapshotUnchanged();
    final code = await tool.exec(['pub', 'get'], proj.dir, _toolLine);
    // O pub get só leva o pubspec.lock: o que mais tenha mudado enquanto corria (um pull) fica de fora.
    if (code == 0) await _followExecutionTrust(before, allowed: (n) => n == 'pubspec.lock');
    _setStatus(tr('Pronto'), isBusy: false);
    log(code == 0 ? tr('Pacotes atualizados.') : trf('pub get falhou ({0}).', [code]),
        code == 0 ? MsgKind.success : MsgKind.error);
    return code == 0;
  }

  /// `flutter test` na pasta do projeto, com o resultado nas Mensagens.
  Future<void> runTests() async {
    final proj = project;
    if (proj == null || busy) return;
    if (!await saveAll(quiet: true)) return;
    if (!await _ensureExecutionTrust('test')) return;
    _setStatus('flutter test…', isBusy: true); // sem-tr
    log('> flutter test', MsgKind.cmd); // sem-tr
    final code = await tool.exec(['test'], proj.dir, _toolLine);
    await _stampBuild();
    _setStatus(tr('Pronto'), isBusy: false);
    log(code == 0 ? tr('Os testes passaram.') : trf('Há testes a falhar (código {0}).', [code]),
        code == 0 ? MsgKind.success : MsgKind.error);
  }

  /// Procura [query] (sem distinguir maiúsculas) nos ficheiros de texto do projeto (sem build,
  /// .dart_tool…) e põe os resultados nas Mensagens: um clique abre o ficheiro nessa linha.
  /// Devolve o número de linhas encontradas.
  int searchProject(String query, {int limit = 200}) {
    final proj = project;
    final q = query.trim().toLowerCase();
    if (proj == null || q.isEmpty) return 0;
    final hits = <(String, int, String)>[];
    void walk(Directory d) {
      List<FileSystemEntity> items;
      try {
        items = d.listSync(followLinks: false);
      } on FileSystemException {
        return;
      }
      items.sort((a, b) => a.path.compareTo(b.path));
      for (final e in items) {
        if (hits.length >= limit) return;
        if (e is Directory) {
          if (!hiddenProjectDirs.contains(p.basename(e.path))) walk(e);
        } else if (e is File && isTextFile(e.path) && e.lengthSync() <= maxEditableBytes) {
          final List<String> lines;
          try {
            // Um ficheiro fora do UTF-8 também se procura (os caracteres que não se leem ficam como �).
            lines = const LineSplitter().convert(utf8.decode(e.readAsBytesSync(), allowMalformed: true));
          } on FileSystemException {
            continue;
          }
          for (var i = 0; i < lines.length && hits.length < limit; i++) {
            if (lines[i].toLowerCase().contains(q)) hits.add((e.path, i + 1, lines[i].trim()));
          }
        }
      }
    }

    walk(Directory(proj.dir));
    log(trf('Procurar "{0}": {1} linhas.', [query.trim(), hits.length]), MsgKind.cmd);
    for (final (path, line, text) in hits) {
      final shown = text.length > 120 ? '${text.substring(0, 117)}…' : text;
      log('${relPath(path)}:$line  $shown', MsgKind.info, () => openFileAt(path, line)); // sem-tr
    }
    if (hits.length >= limit) log(trf('(só as primeiras {0})', [limit]));
    return hits.length;
  }

  /// Abre [path] e põe o cursor no início da linha [line] (os formulários abrem no Código).
  void openFileAt(String path, int line) {
    if (!openFile(path)) return;
    final f = activeFile;
    final TextEditingController code;
    final FocusNode focus;
    if (f != null) {
      code = f.code;
      focus = f.focus;
    } else {
      final d = active;
      if (d == null) return;
      code = d.code;
      focus = d.codeFocus;
    }
    final lines = code.text.split('\n');
    var off = 0;
    for (var i = 0; i < line - 1 && i < lines.length; i++) {
      off += lines[i].length + 1;
    }
    code.selection = TextSelection.collapsed(offset: off.clamp(0, code.text.length));
    focus.requestFocus();
    notifyListeners();
  }

  /// Corre o `flutter doctor` e devolve o código e as linhas (sem projeto aberto não há painel
  /// Mensagens: quem chama mostra-as numa janela). Null se o IDE estava ocupado.
  Future<({int code, List<String> lines})?> doctor() async {
    if (busy) return null;
    _setStatus('flutter doctor…', isBusy: true); // sem-tr
    log('> flutter doctor', MsgKind.cmd); // sem-tr
    final lines = <String>[];
    void collect(String line, bool isError) {
      lines.add(line);
      _toolLine(line, isError);
    }

    try {
      final missing = flutterProblem(tool.flutterCmd);
      if (missing != null) collect(_missingMessage(missing), true);
      final code = await tool.exec(['doctor'], Directory.current.path, collect);
      return (code: code, lines: lines);
    } on Object catch (e) {
      // O Flutter nem arrancou (ProcessException, ou outra falha do Process.start): a janela mostra-o.
      collect(e is ProcessException ? '${e.executable}: ${e.message}' : '$e', true);
      return (code: -1, lines: lines);
    } finally {
      _setStatus(tr('Pronto'), isBusy: false);
    }
  }

  /// Grava o flutter.bat (o campo das Opções e o «Escolher flutter.bat…» do aviso de Flutter em falta).
  /// Vazio volta a procurar automaticamente; o mesmo que já se usa não muda nada. Fora disso só um
  /// caminho absoluto com letra de unidade de um ficheiro que exista e se chame flutter.bat (o IDE executa-o): senão, uma
  /// linha nas Mensagens e não se grava. Devolve se ficou (m5-ide-1-1-1, nota da Segurança).
  bool setFlutterPath(String path) {
    final t = path.trim();
    if (t.isNotEmpty && t != tool.flutterCmd) {
      // Só com letra de unidade (C:\…): um caminho de rede (\\servidor\…) faria o IDE executar da rede, e
      // fica de fora antes de se tocar no disco.
      final ok = RegExp(r'^[A-Za-z]:[\\/]').hasMatch(t) &&
          p.basename(t).toLowerCase() == 'flutter.bat' &&
          File(t).existsSync();
      if (!ok) {
        log(tr('Escolhe o flutter.bat da pasta bin do Flutter'), MsgKind.warning);
        return false;
      }
    } else if (t.isNotEmpty) {
      return true;
    }
    settings.flutterPath = t.isEmpty ? null : t;
    settings.save();
    tool.flutterCmd = FlutterTool.detect(settings.flutterPath);
    log('Flutter: ${tool.flutterCmd}'); // sem-tr
    return true;
  }

  // ---------------------------------------------------------------------------
  // Para o assistente (e para agentes externos)
  // ---------------------------------------------------------------------------

  FormDoc? docNamed(String? name) {
    if (name == null || name.trim().isEmpty) return active;
    for (final d in docs) {
      if (d.name.toLowerCase() == name.trim().toLowerCase()) return d;
    }
    return null;
  }

  /// Fotografia de todos os formulários (desenho + código), para reverter.
  Map<String, ({String form, String code})> captureAll() => {
        for (final d in docs) d.name: (form: jsonEncode(d.root.toJson()), code: d.code.text),
      };

  /// Volta à fotografia (o desenho volta também com Ctrl+Z).
  void restoreAll(Map<String, ({String form, String code})> snap) {
    for (final d in docs) {
      final s = snap[d.name];
      if (s == null) continue;
      if (jsonEncode(d.root.toJson()) != s.form) {
        _snapshot(d);
        final names = [for (final c in d.selection) c.name];
        d.root = CompModel.fromJson(jsonDecode(s.form) as Map<String, Object?>);
        d.rebuildMirror();
        d.selection
          ..clear()
          ..addAll([for (final n in names) ?d.root.find(n)]);
        if (d.selection.isEmpty) d.selected = d.root;
        d.formDirty = true;
      }
      if (d.code.text != s.code) d.code.text = s.code;
    }
    notifyListeners();
  }

  /// Muda várias propriedades de uma vez (um só passo de desfazer).
  void applyProps(Map<CompModel, Map<PropDesc, Object?>> changes) {
    final d = active;
    if (d == null || changes.isEmpty) return;
    _snapshot(d);
    for (final e in changes.entries) {
      for (final pv in e.value.entries) {
        _setPropRaw(d, e.key, pv.key, pv.value);
      }
    }
    _changed(d);
  }

  /// Liga um evento e garante o procedimento, sem mudar de vista.
  /// Se [body] vier preenchido, substitui o corpo do procedimento.
  String bindEvent(FormDoc d, CompModel c, String event, String handler, {String? body}) {
    if (c.events[event] != handler) {
      d.undoStack.add(jsonEncode(d.root.toJson()));
      d.redoStack.clear();
      c.events[event] = handler;
      d.formDirty = true;
    }
    var code = ensureHandler(d.code.text, formClassName(d.name), handler).code;
    if (body != null) code = replaceHandlerBody(code, handler, body) ?? code;
    if (code != d.code.text) d.code.text = code;
    notifyListeners();
    return handler;
  }

  void openFolder(String path) {
    runProcess(systemTool('explorer'), [path]);
  }

  /// O endereço da página de apoios ('' = sem ligação: a entrada do menu e o aviso não aparecem).
  String supportUrl = kSupportUrl;

  // ------------------------------------------------------------------ Modo de programador (E3 da +15)
  // O núcleo é do Produto: estes três campos ligam-se às funções dele no arranque.

  /// true se o projeto em [projectDir] usa plugins e o Modo de programador do Windows está desligado
  /// (o núcleo do Produto, com os tipos dos componentes dos formulários abertos).
  late Future<bool> Function(String projectDir) developerModeNeeded = (dir) => devmode.windowsDeveloperModeNeeded(
        dir,
        componentTypes: {for (final d in docs) ...d.root.descendants.map((c) => c.type)},
        run: developerModeReg,
        windows: developerModeWindows,
      );

  /// Só para os testes: o reg.exe e o "é Windows" do núcleo (null = os de verdade).
  devmode.RegRunner? developerModeReg;
  bool? developerModeWindows;

  /// Reconhece a mensagem do Flutter "Building with plugins requires symlink support".
  bool Function(String line) isSymlinkPluginError = devmode.isSymlinkPluginError;

  /// Abre as definições de programador do Windows (ms-settings:developers), pelo lançador.
  Future<void> Function() openDeveloperSettings = () async {
    await devmode.openWindowsDeveloperSettings();
  };

  /// O diálogo que explica (o ecrã regista-o). O IDE não liga nada sozinho.
  Future<void> Function()? developerModeHelp;

  bool _developerModeExplained = false;

  /// A linha do flutter run que diz que a app compilou e arrancou.
  static final _runStarted = RegExp(r'Syncing files to device|Flutter run key commands');

  void _explainDeveloperMode({bool duringRun = false}) {
    _developerModeExplained = true;
    log(
      tr('Este projeto usa plugins, e o Windows só os compila com o Modo de programador ligado (Definições ▸ Sistema ▸ Para programadores). O DartRAD IDE não o liga sozinho.'),
      MsgKind.warning,
    );
    // Pela mensagem do Flutter, o flutter ainda corre (e diz quando acaba): o estado fica com ele.
    if (!duringRun) _setStatus(tr('Pronto'));
    final help = developerModeHelp;
    if (help != null) unawaited(help());
  }

  // ---- Ficheiros do projeto ---------------------------------------------------------

  /// Os ficheiros abertos que não são formulários (um separador cada, a seguir aos formulários).
  final List<FileDoc> files = [];

  /// O ficheiro no editor, ou null quando está um formulário (o [active]).
  FileDoc? activeFile;

  /// O caminho relativo à pasta do projeto, com /.
  String relPath(String path) {
    final proj = project;
    return proj == null ? path : p.relative(path, from: proj.dir).replaceAll(r'\', '/');
  }

  /// Abre [path]: a unidade de um formulário abre o formulário (o .dart no Código, o .rform no Desenho); um
  /// ficheiro de texto abre num separador (só leitura se for gerado pelo IDE). Devolve se abriu.
  bool openFile(String path) {
    final proj = project;
    if (proj == null) return false;
    final rel = relPath(path);
    final unit = formUnitOf(rel);
    if (unit != null) {
      final d = docs.where((d) => unitName(d.name) == unit).firstOrNull;
      if (d != null) {
        activate(d);
        setView(rel.endsWith('.dart') ? EditorView.code : EditorView.design);
        return true;
      }
    }
    final open = files.where((f) => p.equals(f.path, path)).firstOrNull;
    if (open != null) {
      activateFile(open);
      return true;
    }
    if (!isTextFile(path) || !File(path).existsSync()) {
      log(trf('Este ficheiro não abre no editor: {0}', [rel]), MsgKind.warning);
      return false;
    }
    try {
      final f = FileDoc.read(path, generated: generatedReason(rel));
      files.add(f);
      insight?.track(f.path, f.code);
      activateFile(f);
      return true;
    } on FileSystemException catch (e) {
      log(trf('Não foi possível abrir {0}: {1}', [rel, e.message]), MsgKind.error);
      return false;
    }
  }

  void _closeFiles() {
    for (final f in files) {
      insight?.untrack(f.path);
      f.dispose();
    }
    files.clear();
    activeFile = null;
  }

  void activateFile(FileDoc f) {
    activeFile = f;
    notifyListeners();
  }

  /// Fecha o separador de [f] (quem chama já perguntou se havia alterações por gravar).
  void closeFile(FileDoc f) {
    insight?.untrack(f.path);
    files.remove(f);
    if (identical(activeFile, f)) activeFile = null;
    f.dispose();
    notifyListeners();
  }

  /// Grava [f]. Depois do pubspec.yaml, oferece "Obter pacotes" nas Mensagens ([offerPubGet] false: quem
  /// chama oferece-o, como o gravar tudo, uma vez no fim).
  bool saveFile(FileDoc f, {bool quiet = false, bool offerPubGet = true}) {
    if (f.readOnly) return true;
    final saved = relPath(f.path).replaceAll(r'\', '/');
    try {
      f.save(project?.dir ?? '');
    } on FileSystemException catch (e) {
      log(trf('Erro ao gravar: {0}', [e.message]), MsgKind.error);
      return false;
    }
    // Só o ficheiro que se gravou, e só se pode ser coberto; fora do fio da interface (o hash lê tudo).
    if (!_inSaveAll) _queueFollow(saved);
    if (!quiet) log(trf('{0} gravado.', [relPath(f.path)]), MsgKind.success);
    if (offerPubGet && relPath(f.path) == 'pubspec.yaml') _offerPubGet();
    notifyListeners();
    return true;
  }

  void _offerPubGet() => log(tr('O pubspec.yaml mudou.'), MsgKind.info, pubGet, null, tr('Obter pacotes'));

  /// O texto do pubspec.yaml do projeto (sem contar os fins de linha), ou null se não há.
  String? _pubspecText(RadProject proj) {
    try {
      final f = File(p.join(proj.dir, 'pubspec.yaml'));
      if (!f.existsSync()) return null;
      return utf8.decode(f.readAsBytesSync(), allowMalformed: true).replaceAll('\r\n', '\n');
    } on FileSystemException {
      return null;
    }
  }

  /// Os ficheiros abertos que mudaram fora do IDE: sem alterações por gravar, voltam a ler-se; com
  /// alterações, ficam marcados ([FileDoc.changedOnDisk]) para o IDE perguntar qual fica.
  void checkFilesOnDisk() {
    var changed = false;
    for (final f in files) {
      if (f.changedOnDisk || !f.modifiedOnDisk) continue;
      if (f.dirty) {
        f.changedOnDisk = true;
      } else {
        f.reload();
        log(trf('{0} mudou fora do IDE: voltou a ler-se.', [relPath(f.path)]));
      }
      changed = true;
    }
    if (changed) notifyListeners();
  }

  /// "Mudou fora do IDE": fica a versão daqui (a próxima gravação escreve-a por cima).
  void keepMine(FileDoc f) {
    f
      ..changedOnDisk = false
      ..diskTime = File(f.path).existsSync() ? File(f.path).lastModifiedSync() : f.diskTime;
    notifyListeners();
  }

  /// "Mudou fora do IDE": fica a versão do disco.
  void loadFromDisk(FileDoc f) {
    f.reload();
    notifyListeners();
  }

  /// Cria `dir/<nome>.dart` com uma classe vazia e abre-o. Devolve o caminho, ou null.
  String? newDartFile(String dir, String name) {
    final file = File(p.join(dir, dartFileName(name)));
    if (file.existsSync()) {
      log(trf('Já existe {0}.', [relPath(file.path)]), MsgKind.warning);
      return null;
    }
    file
      ..createSync(recursive: true)
      ..writeProjectText(project?.dir ?? '', newDartFileContent(file.path));
    openFile(file.path);
    return file.path;
  }

  /// Cria a pasta `dir/<nome>`. Devolve o caminho, ou null.
  String? newFolder(String dir, String name) {
    final n = name.trim();
    if (n.isEmpty || n.contains(RegExp(r'[\\/:*?"<>|]'))) return null;
    final d = Directory(p.join(dir, n));
    if (d.existsSync()) return null;
    d.createSync(recursive: true);
    notifyListeners();
    return d.path;
  }

  /// Se [path] é a pasta das unidades dos formulários (lib/forms) ou uma acima dela, e o projeto tem
  /// formulários: mudar-lhe o nome ou eliminá-la deixava o projeto (e os formulários por gravar) a
  /// apontar para caminhos que já não existem.
  bool holdsFormUnits(String path) {
    final proj = project;
    if (proj == null) return false;
    final forms = p.join(proj.dir, 'lib', 'forms');
    if (!p.equals(path, forms) && !p.isWithin(path, forms)) return false;
    if (proj.forms.isNotEmpty) return true;
    try {
      final d = Directory(forms);
      return d.existsSync() && d.listSync().any((e) => e is File && formUnitOf(relPath(e.path)) != null);
    } on FileSystemException {
      return true;
    }
  }

  void _warnFormUnitsFolder(String path) => log(
      trf('A pasta "{0}" contém lib/forms, com as unidades dos formulários: não muda de nome nem se elimina na '
          'árvore.', [relPath(path)]),
      MsgKind.warning);

  /// Muda o nome de [path] (ficheiro ou pasta). As unidades dos formulários não se mudam aqui (o
  /// nome vem do Name do formulário). Devolve o caminho novo, ou null.
  String? renamePath(String path, String newName) {
    final n = newName.trim();
    if (n.isEmpty || n.contains(RegExp(r'[\\/:*?"<>|]'))) return null;
    if (formUnitOf(relPath(path)) != null) {
      log(tr('A unidade de um formulário muda de nome com o Name do formulário.'), MsgKind.warning);
      return null;
    }
    if (holdsFormUnits(path)) {
      _warnFormUnitsFolder(path);
      return null;
    }
    final target = p.join(p.dirname(path), n);
    if (FileSystemEntity.typeSync(target) != FileSystemEntityType.notFound) return null;
    // Os separadores desse ficheiro (ou dentro dessa pasta) fecham-se ao mudar o nome: com alterações
    // por gravar (por ex. a gravação falhou), não se muda, para elas não se perderem.
    if (files.any((f) => f.dirty && (p.equals(f.path, path) || p.isWithin(path, f.path)))) {
      log(tr('Há alterações por gravar: grava antes de mudar o nome.'), MsgKind.warning);
      return null;
    }
    final isDir = FileSystemEntity.isDirectorySync(path);
    try {
      isDir ? Directory(path).renameSync(target) : File(path).renameSync(target);
    } on FileSystemException catch (e) {
      log(trf('Não foi possível mudar o nome: {0}', [e.message]), MsgKind.error);
      return null;
    }
    // Os separadores abertos desse ficheiro (ou dentro dessa pasta) fecham-se: o caminho mudou.
    for (final f in [...files]) {
      if (p.equals(f.path, path) || p.isWithin(path, f.path)) closeFile(f);
    }
    if (!isDir && isTextFile(target)) openFile(target);
    notifyListeners();
    return target;
  }

  /// Como [renamePath], mas antes pergunta ao Code Insight que import mudam (workspace/willRenameFiles)
  /// e aplica-os: nos separadores abertos ficam por gravar; nos outros ficheiros, no disco. Só dentro
  /// da pasta do projeto (as edições de fora recusam-se, com aviso). Sem servidor ou sem resposta em
  /// 5 s, muda o nome como antes e avisa que os import ficaram por corrigir.
  Future<String?> renamePathFixingImports(String path, String newName) async {
    final n = newName.trim();
    final ins = insight;
    if (ins == null || !ins.enabled || n.isEmpty || n.contains(RegExp(r'[\\/:*?"<>|]'))) {
      return renamePath(path, newName);
    }
    final target = p.join(p.dirname(path), n);
    final edits = await ins.renameEdits(path, target);
    // Primeiro muda-se o nome (com todas as recusas de sempre); as edições só se aplicam se mudou,
    // para nunca ficarem import a apontar para um nome que afinal não existe.
    final r = renamePath(path, newName);
    if (r == null) return null;
    if (edits == null) {
      if (_importsMayPoint(r)) {
        log(tr('Os import dos outros ficheiros não foram corrigidos (o Code Insight não respondeu).'),
            MsgKind.warning);
      }
      return r;
    }
    for (final f in edits.refused) {
      log(trf('Code Insight: edição fora da pasta do projeto recusada: {0}', [f]), MsgKind.warning);
    }
    // As edições vêm com os caminhos de antes: os ficheiros que mudaram de nome (ou de pasta) leem-se
    // no caminho novo.
    String moved(String f) => p.equals(f, path)
        ? r
        : p.isWithin(path, f)
            ? p.join(r, p.relative(f, from: path))
            : f;
    final changed = _applyEdits({for (final e in edits.inside.entries) moved(e.key): e.value});
    if (changed > 0) log(trf('Import corrigidos em {0} ficheiro(s).', [changed]), MsgKind.success);
    return r;
  }

  /// Se mudar o nome de [path] pode deixar import errados (um .dart ou uma pasta).
  bool _importsMayPoint(String path) => path.endsWith('.dart') || FileSystemEntity.isDirectorySync(path);

  /// Aplica [edits] (por ficheiro): o que está aberto num separador ou num formulário muda no
  /// editor (fica por gravar); o resto no disco. Devolve quantos ficheiros mudaram.
  int _applyEdits(Map<String, List<LspTextEdit>> edits) {
    var n = 0;
    edits.forEach((path, list) {
      final e = list;
      final open = files.where((f) => p.equals(f.path, path)).firstOrNull;
      final form = docs.where((d) => p.equals(_unitPathOf(d), path)).firstOrNull;
      final code = open?.code ?? form?.code;
      try {
        if (code != null) {
          code.text = applyTextEdits(code.text, e);
        } else {
          final file = File(path);
          if (!file.existsSync()) return;
          file.writeProjectText(project?.dir ?? '', applyTextEdits(file.readAsStringSync(), e));
        }
        n++;
      } on FileSystemException catch (err) {
        log(trf('Não foi possível corrigir os import de {0}: {1}', [relPath(path), err.message]), MsgKind.error);
      } on FormatException catch (err) {
        log(trf('Não foi possível corrigir os import de {0}: {1}', [relPath(path), err.message]), MsgKind.error);
      }
    });
    return n;
  }

  /// O caminho da unidade (.dart) de um formulário.
  String _unitPathOf(FormDoc d) => p.join(project?.dir ?? '', 'lib', 'forms', '${unitName(d.name)}.dart');

  /// Liga o Code Insight ao projeto aberto: os formulários abertos acompanham-se no servidor.
  Future<void> _startInsight(RadProject proj) async {
    debugger?.projectOpened(proj.dir); // só lê os pontos de paragem guardados; não corre nada
    startGitFor(proj.dir);
    if (!gitTrusted(proj.dir)) {
      // Projeto de fora: nem o git nem o language-server (que corria os plugins do analisador).
      log(tr('Projeto de fora: o Git, o Code Insight e o depurador ficam desligados até carregares em '
          '"Confio neste projeto" (no menu Git ou na barra de estado).'), MsgKind.info);
      return;
    }
    await _startCodeInsight(proj);
  }

  /// Os serviços que arrancam ao abrir o projeto (os testes chamam-no sem disco).
  Future<void> startProjectServices(RadProject proj) => _startInsight(proj);

  /// Arranca o Code Insight no projeto (só num projeto de confiança).
  Future<void> _startCodeInsight(RadProject proj) async {
    final ins = insight;
    if (ins == null || !gitTrusted(proj.dir)) return;
    await ins.projectOpened(proj.dir, dartOfFlutter(tool.flutterCmd));
    if (!identical(project, proj)) return;
    for (final d in docs) {
      ins.track(_unitPathOf(d), d.code);
    }
  }

  /// Vai para a definição do que está em [offset] de [code] (F12 ou Ctrl+clique). Dentro do projeto
  /// abre o ficheiro na linha e coluna; fora (SDK, pacotes) diz onde é nas Mensagens. Devolve se abriu.
  // ------------------------------------------------------------------ F2 (m5-ide-1-2-5)

  /// O desfazer da última mudança de nome (o texto de antes de cada ficheiro); só um.
  RenameUndo? _renameUndo;

  /// Os nomes que o desenhador gere: os componentes, os eventos e as classes dos formulários. O F2
  /// recusa-os (mudam-se no Name do Inspetor, que acompanha o código).
  Set<String> _designerNames() => {
    for (final d in docs) ...[
      d.root.name,
      'T${d.root.name}',
      for (final c in [d.root, ...d.root.descendants]) ...[c.name, ...c.events.values],
    ],
  };

  /// O identificador em [offset] de [text] (vazio se não houver).
  String _wordAt(String text, int offset) {
    final isId = RegExp(r'[A-Za-z0-9_$]');
    var a = offset.clamp(0, text.length), b = a;
    while (a > 0 && isId.hasMatch(text[a - 1])) {
      a--;
    }
    while (b < text.length && isId.hasMatch(text[b])) {
      b++;
    }
    return text.substring(a, b);
  }

  /// O caminho do texto de [code] (um separador ou a unidade de um formulário).
  String? _pathOfCode(TextEditingController code) {
    final f = files.where((f) => identical(f.code, code)).firstOrNull;
    if (f != null) return f.path;
    final d = docs.where((d) => identical(d.code, code)).firstOrNull;
    return d == null ? null : _unitPathOf(d);
  }

  /// F2, 1.º: o nome em [offset] de [code] e se se pode mudar. Os do desenhador recusam-se sem
  /// perguntar ao servidor; senão, o servidor diz (prepareRename).
  Future<({String? name, String? refusal})> prepareSymbolRename(TextEditingController code, int offset) async {
    final ins = insight, path = _pathOfCode(code);
    if (ins == null || !ins.enabled || path == null) {
      return (name: null, refusal: tr('O F2 precisa do Code Insight ligado.'));
    }
    final word = _wordAt(code.text, offset);
    final designer = designerNameRefusal(word, _designerNames(), path);
    if (designer != null) return (name: null, refusal: designer);
    final name = await ins.prepareRenameAt(code, offset);
    if (name == null) return (name: null, refusal: tr('Este nome não se pode mudar aqui.'));
    final again = designerNameRefusal(name, _designerNames(), path);
    if (again != null) return (name: null, refusal: again);
    return (name: name, refusal: null);
  }

  /// O texto atual de [path]: o do separador ou do formulário aberto, ou o do disco (null se não
  /// existe ou não se lê como UTF-8).
  String? _currentText(String path) {
    final open = files.where((f) => p.equals(f.path, path)).firstOrNull;
    final form = docs.where((d) => p.equals(_unitPathOf(d), path)).firstOrNull;
    final code = open?.code ?? form?.code;
    if (code != null) return code.text;
    final f = File(path);
    try {
      return f.existsSync() ? f.readAsStringSync() : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null; // não é UTF-8: o F2 não lhe toca
    }
  }

  /// Escreve [text] em [path]: no editor, se estiver aberto (fica por gravar); senão no disco.
  void _writeText(String path, String text) {
    // Sem projeto não há raiz a conferir: não se grava nada (um plano de um projeto já fechado).
    final root = project?.dir;
    if (root == null) throw FileSystemException(tr('não há projeto aberto: não foi gravado'), path);
    final open = files.where((f) => p.equals(f.path, path)).firstOrNull;
    final form = docs.where((d) => p.equals(_unitPathOf(d), path)).firstOrNull;
    final code = open?.code ?? form?.code;
    if (code != null) {
      code.text = text;
    } else {
      // Atómica: um temporário na mesma pasta e um rename (uma falha a meio não corta o ficheiro).
      writeTextAtomic(path, text, projectRoot: root, followLinks: false);
    }
  }

  /// O texto de cada separador e formulário aberto AGORA, e a hora: o que o servidor vê quando se lhe
  /// pede uma mudança. O plano compara com isto (o que se escreveu entretanto recusa tudo).
  ({Map<String, String> open, DateTime at}) _openTexts() => (
    open: {
      for (final f in files) pathKey(f.path): f.code.text,
      for (final d in docs) pathKey(_unitPathOf(d)): d.code.text,
    },
    at: DateTime.now(),
  );

  /// O plano de [edit] com o texto do momento do pedido ([snap]): os abertos pelo que tinham então;
  /// os do disco, se mudaram depois do pedido, recusam tudo.
  RenamePlan _planAt(String root, Object? edit, ({Map<String, String> open, DateTime at}) snap) {
    String? changedOnDisk;
    String? read(String path) {
      // Por pathKey: o servidor pode mandar o caminho noutras maiúsculas (c: em vez de C:).
      final open = snap.open[pathKey(path)];
      if (open != null) return open;
      final f = File(path);
      try {
        if (f.existsSync() && f.lastModifiedSync().isAfter(snap.at)) changedOnDisk ??= path;
      } on FileSystemException {
        // lê-se a seguir (e falha, se não existir)
      }
      return _currentText(path);
    }

    final plan = planRename(root, edit, read);
    final changed = changedOnDisk;
    if (plan.refusal == null && changed != null) {
      return RenamePlan.refused(
        trf('{0} mudou entretanto: a mudança foi recusada inteira (carrega outra vez em F2).', [p.basename(changed)]),
      );
    }
    return plan;
  }

  /// F2, 2.º: o plano de mudar o nome em [offset] de [code] para [newName] (a lista dos ficheiros e
  /// as alterações, para mostrar antes de aplicar). Com `refusal`, não se aplica nada.
  Future<RenamePlan> planSymbolRename(TextEditingController code, int offset, String newName) async {
    final ins = insight, proj = project;
    final n = newName.trim();
    if (!isDartIdentifier(n)) return RenamePlan.refused(trf('"{0}" não é um nome válido em Dart.', [n]));
    if (ins == null || proj == null) return RenamePlan.refused(tr('O F2 precisa do Code Insight ligado.'));
    final snap = _openTexts();
    final edit = await ins.renameAt(code, offset, n);
    if (edit == null) return RenamePlan.refused(tr('O Code Insight não respondeu.'));
    return _planAt(proj.dir, edit, snap);
  }

  /// F2, 3.º: aplica [plan] tudo ou nada (devolve o motivo da recusa, ou null). Guarda o desfazer.
  String? applySymbolRename(RenamePlan plan) => _applyWorkspacePlan(
    plan,
    trf('Nome mudado: {0} alterações em {1} ficheiro(s) (Editar ▸ Desfazer a mudança de nome).', [
      plan.changes,
      plan.files.length,
    ]),
  );

  /// Desfaz a última mudança de nome (um só passo): repõe o texto de antes em todos os ficheiros, tudo
  /// ou nada; recusa se algum mudou depois (e o desfazer fica para quando se repuser).
  bool undoSymbolRename() {
    final u = _renameUndo;
    if (u == null) return false;
    final why = undoRename(u, _currentText, _writeText);
    if (why != null) {
      log(why, MsgKind.warning);
      return false;
    }
    _renameUndo = null;
    log(tr('Mudança de nome desfeita.'), MsgKind.info);
    notifyListeners();
    return true;
  }

  // ------------------------------------------------------------------ Ctrl+. (m5-ide-1-2-5)

  /// Os tipos de ação que o Ctrl+. mostra (decisão A: sem refactor).
  static bool _actionKindOk(String kind) =>
      kind == 'quickfix' || kind.startsWith('quickfix.') || kind == 'source.organizeImports';

  /// Ctrl+.: as correções para o cursor em [offset] de [code] (só quickfix e organizar os import). Cada
  /// uma guarda o texto do momento do pedido (as edições dela são sobre esse texto).
  Future<List<CodeActionItem>> codeActionsAt(TextEditingController code, int offset) async {
    final ins = insight;
    if (ins == null || !ins.enabled) return const [];
    final snap = _openTexts();
    final raw = await ins.codeActionsAt(code, offset);
    return [
      for (final a in raw)
        if (_actionKindOk('${a['kind'] ?? ''}') && (a['edit'] != null || a['command'] is Map))
          CodeActionItem(
            '${a['title'] ?? ''}',
            '${a['kind']}',
            a['edit'],
            (a['command'] as Map?)?.cast<String, Object?>(),
            snap,
          ),
    ];
  }

  /// Aplica [plan] pelas regras do F2 (tudo ou nada) e guarda o desfazer ([merge]: junta-o ao da
  /// aplicação anterior do mesmo comando). Devolve a recusa ou null.
  String? _applyWorkspacePlan(RenamePlan plan, String done, {bool merge = false}) {
    final r = applyRenamePlan(plan, _currentText, _writeText);
    final why = r.refusal;
    if (why != null) {
      log(why, MsgKind.warning);
      return why;
    }
    final prev = _renameUndo;
    _renameUndo = merge && prev != null ? prev.merge(r.undo!) : r.undo;
    log(done, MsgKind.success);
    notifyListeners();
    return null;
  }

  /// Ctrl+.: aplica [a] (só depois do clique do utilizador). Uma ação com edit aplica-se tudo ou nada;
  /// uma com comando corre-o, e as edições que o servidor mandar durante ele passam pelas mesmas regras
  /// (e juntam-se num só desfazer).
  Future<String?> applyCodeAction(CodeActionItem a) async {
    final ins = insight, proj = project;
    if (ins == null || proj == null) return tr('O Ctrl+. precisa do Code Insight ligado.');
    final done = trf('Correção aplicada: {0}', [a.title]);
    if (a.edit != null) return _applyWorkspacePlan(_planAt(proj.dir, a.edit, a.snapshot), done);
    final cmd = a.command;
    final name = cmd?['command'];
    if (cmd == null || name is! String) return tr('O Code Insight não deu nada a mudar.');
    String? refusal;
    var applied = false;
    final snap = _openTexts();
    final ran = await ins.executeCommand(name, (cmd['arguments'] as List?)?.cast<Object?>() ?? const [], (edit) {
      if (refusal != null) return false; // uma recusa no comando recusa o resto dele
      final why = _applyWorkspacePlan(_planAt(proj.dir, edit, applied ? _openTexts() : snap), done, merge: applied);
      refusal = why;
      applied = applied || why == null;
      return why == null;
    });
    if (!ran && !applied) return refusal ?? tr('O Code Insight não respondeu.');
    if (!applied && refusal == null) log(trf('Nada a mudar: {0}', [a.title]), MsgKind.info);
    return refusal;
  }

  /// Se há uma mudança de nome para desfazer.
  bool get canUndoSymbolRename => _renameUndo != null;

  Future<bool> goToDefinition(TextEditingController code, int offset) async {
    final ins = insight, proj = project;
    if (ins == null || proj == null) return false;
    final found = await ins.definitionAt(code, offset);
    if (found.isEmpty) {
      status = tr('Sem definição para ir.');
      notifyListeners();
      return false;
    }
    final at = found.first;
    final outside = !p.isWithin(pathKey(proj.dir), pathKey(at.path));
    if (outside) {
      // Código do SDK ou de um pacote: abre só para leitura, num separador que não é do projeto.
      if (!openExternal(at.path)) {
        log(trf('Definição fora do projeto: {0}', ['$at']), MsgKind.info);
        return false;
      }
    } else if (!openFile(at.path)) {
      return false;
    }
    final target = activeFile?.code ?? active?.code;
    if (target == null) return false;
    final lines = target.text.split('\n');
    var off = 0;
    for (var i = 0; i < at.line && i < lines.length; i++) {
      off += lines[i].length + 1;
    }
    off += at.line < lines.length ? at.column.clamp(0, lines[at.line].length) : 0;
    target.selection = TextSelection.collapsed(offset: off.clamp(0, target.text.length));
    (activeFile?.focus ?? active?.codeFocus)?.requestFocus();
    notifyListeners();
    return true;
  }

  /// Se o Code Insight está ligado (o editor só oferece F12, Ctrl+clique e hover com ele).
  bool get codeInsightOn => (insight?.enabled ?? false) && projectTrusted;

  /// Abre [path], de fora do projeto (SDK, pacotes), só para leitura: não se grava, não vai ao
  /// servidor e não é um ficheiro do projeto (só um separador). Devolve se abriu.
  bool openExternal(String path) {
    final open = files.where((f) => p.equals(f.path, path)).firstOrNull;
    if (open != null) {
      activateFile(open);
      return true;
    }
    if (!File(path).existsSync()) return false;
    try {
      final f = FileDoc.read(path, generated: externalNote);
      files.add(f);
      activateFile(f);
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// As sugestões do servidor em [offset] de [code], como as do DartRAD (vazio sem Code Insight
  /// ou passado o prazo).
  Future<List<Member>> serverCompletions(TextEditingController code, int offset) async {
    final ins = insight;
    if (ins == null || !ins.enabled) return const [];
    return [for (final c in await ins.completeAt(code, offset)) memberOfCompletion(c)];
  }

  /// Depois de inserida a sugestão [m] do servidor em [code]: acrescenta os `import` de que ela
  /// precisa, só na zona dos import do utilizador e nunca num ficheiro gerado (as outras edições
  /// recusam-se). Devolve quantos import pôs.
  Future<int> addImportsFor(TextEditingController code, Member m) async {
    final ins = insight, item = m.source;
    if (ins == null || item is! LspCompletion) return 0;
    final path = ins.pathOf(code);
    if (path == null || generatedReason(relPath(path)) != null || path.endsWith('.g.dart')) return 0;
    final edits = await ins.importsOf(item);
    final ok = [
      for (final e in edits)
        if (isImportZoneEdit(code.text, e) && !code.text.contains(e.newText.trim())) e,
    ];
    if (ok.length < edits.length) {
      status = tr('Code Insight: uma edição fora da zona dos import foi recusada.');
    }
    if (ok.isEmpty) {
      notifyListeners();
      return 0;
    }
    final before = code.text;
    final caret = code.selection.baseOffset;
    final after = applyTextEdits(before, ok);
    // Os import ficam acima do cursor: o cursor anda o que o texto cresceu.
    code.value = TextEditingValue(
      text: after,
      selection: TextSelection.collapsed(offset: (caret + after.length - before.length).clamp(0, after.length)),
    );
    notifyListeners();
    return ok.length;
  }

  /// A assinatura da chamada em [offset] de [code] (null sem Code Insight).
  Future<String?> signatureAt(TextEditingController code, int offset) async => insight?.signatureAt(code, offset);

  /// Encontra onde se usa o que está em [offset] de [code] (Shift+F12): uma linha nas Mensagens por
  /// sítio; um clique abre-o (os do projeto; os de fora, só para leitura).
  Future<int> findReferences(TextEditingController code, int offset) async {
    final ins = insight, proj = project;
    if (ins == null || proj == null) return 0;
    final refs = await ins.referencesAt(code, offset);
    if (refs.isEmpty) {
      status = tr('Sem referências.');
      notifyListeners();
      return 0;
    }
    log(trf('Referências: {0}', [refs.length]), MsgKind.info);
    for (final r in refs) {
      final inside = p.isWithin(pathKey(proj.dir), pathKey(r.path));
      log('  ${inside ? relPath(r.path) : r.path}:${r.line + 1}:${r.column + 1}', MsgKind.info, () {
        if (inside) {
          openFileAt(r.path, r.line + 1);
        } else {
          openExternal(r.path);
        }
      });
    }
    return refs.length;
  }

  /// O texto do hover do que está em [offset] de [code] (null sem Code Insight ou sem nada a dizer).
  Future<String?> hoverAt(TextEditingController code, int offset) async => insight?.hoverAt(code, offset);

  // ---- Depurador (Shift+F9) ---------------------------------------------------------

  String? _lastStop;

  /// Quando a app para, abre o ficheiro e a linha onde parou (os do projeto).
  void _debuggerChanged() {
    final dbg = debugger, proj = project;
    final path = dbg?.stoppedPath, line = dbg?.stoppedLine;
    final at = path == null || line == null ? null : '$path:$line';
    if (at != null && at != _lastStop && proj != null && p.isWithin(pathKey(proj.dir), pathKey(path!))) {
      openFileAt(path, line!);
    }
    _lastStop = at;
    status = switch (dbg?.state) {
      DebugState.starting => tr('A depurar: a arrancar…'),
      DebugState.running => tr('A depurar'),
      DebugState.paused => trf('Parado em {0}', [at == null ? '' : '${relPath(path!)}:$line']),
      _ => _status ?? tr('Pronto'),
    };
    notifyListeners();
  }

  /// Depurar (Shift+F9): grava, avisa se houver pouca memória (deixa continuar) e arranca a app com
  /// os pontos de paragem. Nesta versão só no Windows. O F9 de sempre não muda.
  Future<void> debugStart() async {
    final dbg = debugger, proj = project;
    if (dbg == null || proj == null || busy) return;
    if (!projectTrusted) {
      log(tr('O depurador está desligado neste projeto de fora: carrega em "Confio neste projeto" (menu Git) '
          'para o ligar.'), MsgKind.warning);
      return;
    }
    final device = proj.runDevice;
    if (device != 'windows') {
      log(tr('Nesta versão, a depuração é só no Windows: escolhe o Windows como destino para depurar.'),
          MsgKind.warning);
      return;
    }
    if (!await saveAll(quiet: true)) return;
    if (!await _ensureExecutionTrust('run')) return; // o adaptador compila e corre o projeto
    // E3 da +15: o adaptador compila a app para Windows, e com plugins precisa do Modo de programador.
    if (await developerModeNeeded(proj.dir)) {
      _explainDeveloperMode();
      return;
    }
    _developerModeExplained = false;
    final warnings = debugMemoryWarnings(await _freeRam(), await _totalRam(), insightOn: codeInsightOn);
    for (final w in warnings) {
      log(w, MsgKind.warning);
    }
    log('> flutter debug_adapter (-d $device)', MsgKind.cmd); // sem-tr
    await dbg.start(device);
  }

  Future<void> debugStop() async => debugger?.client.stop();
  Future<void> debugResume() async => debugger?.client.resume();
  Future<void> debugStepOver() async => debugger?.client.stepOver();
  Future<void> debugStepIn() async => debugger?.client.stepIn();
  Future<void> debugStepOut() async => debugger?.client.stepOut();

  /// Se há uma sessão de depuração (o F5 e o F10 só são do depurador enquanto ela existe).
  bool get debugging => debugger?.active ?? false;

  /// Marca ou desmarca o ponto de paragem na linha [line] (a contar de 1) de [path]. Numa zona
  /// gerada recusa e diz porquê.
  void toggleBreakpoint(String path, int line) {
    final why = debugger?.toggle(path, line);
    if (why != null) {
      status = why;
      log(why, MsgKind.warning);
    }
    notifyListeners();
  }

  /// Os pontos de paragem e a linha parada do código que [code] edita (para a margem do editor).
  Set<int> breakpointsOf(TextEditingController code) {
    final path = pathOfCode(code), dbg = debugger;
    return path == null || dbg == null ? const {} : dbg.pointsOf(path);
  }

  int? stoppedLineOf(TextEditingController code) {
    final path = pathOfCode(code), dbg = debugger;
    if (path == null || dbg == null || dbg.stoppedPath == null) return null;
    return p.equals(dbg.stoppedPath!, path) ? dbg.stoppedLine : null;
  }

  /// Um clique na margem do editor de [code], na linha [line] (a contar de 1).
  void toggleBreakpointIn(TextEditingController code, int line) {
    final path = pathOfCode(code);
    if (path != null) toggleBreakpoint(path, line);
  }

  /// O caminho do código que [code] edita (o separador ou a unidade do formulário), ou null.
  String? pathOfCode(TextEditingController code) {
    for (final f in files) {
      if (identical(f.code, code)) return f.path;
    }
    for (final d in docs) {
      if (identical(d.code, code)) return _unitPathOf(d);
    }
    return null;
  }

  /// Liga ou desliga o Code Insight (escolha do utilizador, gravada).
  Future<void> setCodeInsight(bool on) async {
    final ins = insight;
    if (ins == null) return;
    settings.codeInsight = on;
    settings.save();
    await ins.setEnabled(on);
    if (on && project != null) {
      for (final d in docs) {
        ins.track(_unitPathOf(d), d.code);
      }
    }
  }

  /// Manda [path] para a Reciclagem (quem chama já confirmou). As unidades dos formulários não se
  /// eliminam aqui. Devolve se eliminou.
  Future<bool> deletePath(String path) async {
    if (formUnitOf(relPath(path)) != null) {
      log(tr('As unidades dos formulários não se eliminam na árvore dos ficheiros.'), MsgKind.warning);
      return false;
    }
    if (holdsFormUnits(path)) {
      _warnFormUnitsFolder(path);
      return false;
    }
    final err = await recycle(path);
    if (err != null) {
      log(trf('Não foi possível eliminar {0}: {1}', [relPath(path), trLinha(err)]), MsgKind.error);
      return false;
    }
    for (final f in [...files]) {
      if (p.equals(f.path, path) || p.isWithin(path, f.path)) closeFile(f);
    }
    log(trf('{0} foi para a Reciclagem.', [relPath(path)]));
    notifyListeners();
    return true;
  }

  /// Como se elimina (a Reciclagem; nos testes, troca-se).
  Future<String?> Function(String path) recycle = moveToRecycleBin;

  // ---- Alvo do F9 ---------------------------------------------------------------

  /// Onde o F9 pode correr a app: Windows e Chrome sempre; os telemóveis e emuladores depois de
  /// [refreshDevices].
  List<RunDevice> runDevices = List.of(kFixedDevices);

  /// A perguntar ao Flutter pelos dispositivos (a lista mostra "a procurar…").
  bool devicesLoading = false;

  /// O alvo do projeto aberto (Windows sem projeto). Um dispositivo guardado que não está ligado
  /// aparece pelo id, até a lista o encontrar.
  RunDevice get runTarget {
    final id = project?.runDevice ?? kWindowsDevice.id;
    return runDevices.firstWhere((d) => d.id == id, orElse: () => RunDevice(id, id, 'other'));
  }

  /// Que navegador o Flutter lista (m5-ide-1-3-71). Só o IDE de verdade o define ([webBrowserFromFlutter]); sem ele
  /// (os testes) o alvo «chrome» corre como está.
  Future<WebBrowser?> Function()? webBrowserProbe;

  /// O tempo máximo da pergunta ao Flutter pelos navegadores (passado isto, web-server).
  Duration webDevicesTimeout = const Duration(seconds: 15);

  Future<WebBrowser?>? _webBrowserAsked;

  /// Pergunta ao PRÓPRIO Flutter (`flutter devices --machine`, com o ambiente do IDE e um tempo-limite) que navegador
  /// pode usar o alvo Web: chrome, edge ou nenhum. Qualquer falha ou tempo esgotado dá null (web-server). O resultado
  /// fica em cache na sessão e renova-se quando uma execução falha.
  Future<WebBrowser?> webBrowserFromFlutter() {
    final asked = _webBrowserAsked ??= _askFlutterForBrowser();
    // Um resultado nulo (falha, tempo, nenhum navegador) não fica: a próxima execução Web pergunta outra vez.
    return asked.then((r) {
      if (r == null && identical(_webBrowserAsked, asked)) _webBrowserAsked = null;
      return r;
    });
  }

  Future<WebBrowser?> _askFlutterForBrowser() async {
    log(tr('A procurar um navegador para a Web…')); // só quando pergunta de facto (não com a cache)
    try {
      final found = await tool.devices().timeout(webDevicesTimeout, onTimeout: () => const <RunDevice>[]);
      return chooseWebBrowser(found);
    } on Object {
      return null;
    }
  }

  /// Abre um endereço no navegador por omissão (o `web-server`). Só o IDE de verdade o define; sem ele (os testes)
  /// nada se abre.
  Future<bool> Function(Uri url)? webOpenUrl;

  /// O dispositivo com que o F9 corre: o alvo guardado, exceto «chrome» num computador sem Chrome, que passa a
  /// «edge» (com uma nota) ou, sem nenhum dos dois, a «web-server» (o endereço abre-se no navegador por omissão).
  /// O .radproj continua com «chrome».
  Future<String?> _webSafeDevice(String device) async {
    final probe = webBrowserProbe;
    if (device != kChromeDevice.id || probe == null) return device;
    WebBrowser? found = WebBrowser.chrome;
    try {
      found = await probe();
    } on Object {
      // A deteção falhou: corre como estava, o Flutter dirá o que falta.
    }
    switch (found) {
      case WebBrowser.chrome:
        return device;
      case WebBrowser.edge:
        log(tr('O Chrome não foi encontrado: a app abre no Edge.'));
        return 'edge';
      case null:
        log(tr(
            'Não encontrei um navegador que o Flutter possa usar (Chrome ou Edge): a app serve-se neste computador e abre-se no navegador por omissão.'));
        return 'web-server';
    }
  }

  /// As últimas linhas de erro do `flutter run`, limpas de caracteres de controlo e curtas, para dizer porque
  /// terminou. Só as 2 últimas contam.
  void _noteRunReason(List<String> reasons, String line) {
    // O motivo pode ser copiado para um pedido de ajuda: sem caminhos absolutos nem a conta (a pasta do projeto vira
    // «<projeto>»), e limpo de ANSI, controlos, C1 e bidi (Trojan Source); mostra-se sem se interpretar.
    final clean = redactForReport(line, projectDirs: [?project?.dir], homes: reportHomes());
    if (clean.isEmpty) return;
    reasons.add(clean.length <= 160 ? clean : '${clean.substring(0, 159)}…');
    if (reasons.length > 2) reasons.removeAt(0);
  }

  /// Pergunta ao Flutter que dispositivos há (`flutter devices --machine`, alguns segundos).
  Future<void> refreshDevices() async {
    if (devicesLoading) return;
    devicesLoading = true;
    notifyListeners();
    try {
      runDevices = mergeRunDevices(await tool.devices());
    } finally {
      devicesLoading = false;
      notifyListeners();
    }
  }

  /// Muda o alvo do F9 e grava-o no .radproj. Com a app a correr, vale para a próxima vez.
  Future<void> setRunDevice(String id) async {
    final proj = project;
    if (proj == null || proj.runDevice == id) return;
    if (!isSafeRunDevice(id)) {
      log(trf('Dispositivo inválido: {0}', [id]), MsgKind.error);
      return;
    }
    proj.runDevice = id;
    notifyListeners();
    try {
      await io.saveProjectFile(proj);
    } on FileSystemException catch (e) {
      log(trf('Erro ao gravar: {0}', [e.message]), MsgKind.error);
    }
    if (running) log(tr('O alvo novo vale a partir da próxima vez que executares.'));
  }

  /// Modo de captura (--screenshot): o IDE não mostra caminhos do disco (a barra de estado fica só
  /// com o nome do projeto). Fora das capturas é sempre falso.
  bool captureMode = false;

  /// Falso nos arranques automáticos (captura, guião, DARTRAD_SEM_ATUALIZACOES): não procura atualizações
  /// sozinho (ide/atualizacoes_auto.dart).
  bool procuraAutomaticaPermitida = true;

  /// [path] como se mostra no ecrã: no modo de captura sem a pasta do perfil do utilizador.
  String shownPath(String path) => captureMode ? hideUserProfile(path) : path;

  /// Ao abrir a janela, mostrar a árvore dos ficheiros em vez da estrutura (`--files`).
  bool showFilesOnStart = false;

  /// Abre um endereço no navegador (nos testes, troca-se).
  void Function(String url) openUrl = (url) => runProcess(systemTool('explorer'), [url]);

  /// Ajuda ▸ Apoiar o DartRAD IDE.
  void openSupportPage() {
    if (supportUrl.isNotEmpty) openUrl(supportUrl);
  }
}

/// Uma correção do Ctrl+.: o título, o tipo, o que faz (uma edição, ou um comando do servidor) e o
/// texto dos ficheiros abertos no momento do pedido.
class CodeActionItem {
  const CodeActionItem(this.title, this.kind, this.edit, this.command, this.snapshot);
  final String title;
  final String kind;
  final Object? edit;
  final Map<String, Object?>? command;
  final ({Map<String, String> open, DateTime at}) snapshot;
}

/// A pasta do perfil que as capturas mostram em vez da verdadeira.
const capturaPerfil = r'C:\Users\utilizador';

/// [path] com a pasta do perfil do utilizador ([home], por omissão o %USERPROFILE%) trocada por
/// [capturaPerfil], sem olhar a maiúsculas. Só troca a pasta inteira (`C:\Users\ana` não toca em
/// `C:\Users\anabela`).
String hideUserProfile(String path, {String? home}) {
  final h = home ?? Platform.environment['USERPROFILE'];
  if (h == null || h.isEmpty) return path;
  final low = path.toLowerCase(), hl = h.toLowerCase();
  if (!low.startsWith(hl)) return path;
  if (path.length > h.length && path[h.length] != r'\' && path[h.length] != '/') return path;
  return capturaPerfil + path.substring(h.length);
}

/// [text] com cada ocorrência da pasta do perfil do utilizador ([home], por omissão o %USERPROFILE%) trocada por
/// [capturaPerfil], em qualquer sítio do texto, com \ ou / e sem olhar a maiúsculas (as Mensagens e os registos
/// do flutter levam caminhos no meio das linhas). Só troca a pasta inteira (`C:\Users\ana` não toca em
/// `C:\Users\anabela`).
String hideUserProfileIn(String text, {String? home}) {
  final h = home ?? Platform.environment['USERPROFILE'];
  if (h == null || h.trim().isEmpty) return text;
  final parts = h.split(RegExp(r'[\\/]+')).where((s) => s.isNotEmpty).map(RegExp.escape);
  final re = RegExp('${parts.join(r'[\\/]+')}(?![A-Za-z0-9_.-])', caseSensitive: false);
  return text.replaceAll(re, capturaPerfil);
}
