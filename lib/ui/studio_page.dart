// Janela principal do DartRAD IDE.
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../assistant/agent_bridge.dart';
import '../core/ambiente.dart' show AmbienteDetecao, ItemAmbiente;
import '../core/android_publish.dart';
import '../core/app_icon.dart' show readAppIconChoice;
import '../core/git_local.dart' show gitMinVersion;
import '../core/codegen.dart';
import '../core/environment_check.dart' show WindowsEnvironmentFiles;
import '../core/doctor_summary.dart';
import '../core/insight.dart';
import '../core/loja.dart';
import '../core/model.dart';
import '../core/modelos.dart' show ProjectTemplate;
import '../core/project_io.dart';
import '../ide/code_highlight.dart';
import '../core/dap_cliente.dart';
import '../ide/component_icons.dart';
import '../ide/controller.dart';
import 'add_asset_dialog.dart';
import 'app_icon_dialog.dart';
import '../ide/ide_drive.dart' show ideDriveMenu;
import 'assistant_options.dart';
import 'atualizacoes_menu.dart';
import 'assistant_panel.dart';
import 'code_editor.dart';
import 'designer.dart';
import 'confianca_execucao_dialog.dart';
import 'dados_desenho_dialog.dart';
import 'dialogs.dart';
import 'cpp_tools_notice.dart';
import 'environment_dialog.dart';
import 'doc_tabs.dart';
import 'help_view.dart';
import 'inspector.dart';
import 'logo.dart';
import 'panels.dart';
import 'publish_android_dialog.dart';
import 'theme.dart';
import 'flow_editor.dart';
import 'form_description_dialog.dart';
import 'tokens_dialog.dart';
import 'tema_dialog.dart';
import 'tool_failure_dialog.dart';
import '../l10n/ide_l10n.dart';
import 'modern/modern_palette.dart';
import 'modern/modern_widgets.dart';
import 'modern/style_choice.dart';
import '../ide/project_files.dart';
import 'files_view.dart';
import 'git_dialogs.dart';
import 'rename_dialog.dart';
import 'mapa_rotas_dialog.dart';
import 'modo_programador_dialog.dart';
import 'run_target_menu.dart';
import '../core/run_target.dart';

// O estilo Moderno: a mesma página, noutra arrumação.
part 'modern/shell.dart';

/// A dica da contagem das Mensagens («1 erro», «3 avisos») na língua do IDE.
String contagemMensagens(int n, {required bool erro}) => erro
    ? trf(n == 1 ? '{0} erro' : '{0} erros', [n])
    : trf(n == 1 ? '{0} aviso' : '{0} avisos', [n]);

class StudioPage extends StatefulWidget {
  const StudioPage({super.key, required this.ctl, this.assistant, this.readCppTools});
  final StudioController ctl;

  /// O leitor da deteção do ambiente para o aviso das ferramentas de C++ (m5-ide-1-3-70). O IDE passa o real
  /// ([readEnvironmentInBackground]); sem leitor (os testes) não há aviso e a página não lê nada do computador.
  final Future<List<ItemAmbiente>> Function()? readCppTools;

  /// O assistente Claude (null nos testes que não o usam).
  final AssistantServices? assistant;

  @override
  State<StudioPage> createState() => StudioPageState();
}

class StudioPageState extends State<StudioPage> with WidgetsBindingObserver {
  // Tamanhos dos painéis: lembrados nas definições do IDE.
  late double leftW = ctl.settings.size('leftW', 300);
  late double structureH = ctl.settings.size('structureH', 200);
  late double messagesH = ctl.settings.size('messagesH', 150);
  late double assistantW = ctl.settings.size('assistantW', 380);
  late bool showAssistant = ctl.settings.showAssistant;

  /// No painel de cima à esquerda (Clássico) e na coluna da esquerda (Moderno): os ficheiros do
  /// projeto em vez da estrutura.
  late bool showFiles = ctl.showFilesOnStart;

  /// Verifica de vez em quando se os ficheiros abertos mudaram fora do IDE.
  Timer? _diskCheck;

  void _setShowFiles(bool v) => setState(() => showFiles = v);

  /// Ctrl+Shift+F: procura um texto em todos os ficheiros do projeto (resultados nas Mensagens).
  Future<void> searchProject() async {
    if (ctl.project == null) return;
    final q = await showTextPrompt(context, title: tr('Procurar no projeto'), label: tr('Texto a procurar'));
    if (q == null || q.trim().isEmpty) return;
    ctl.searchProject(q);
  }

  final _inspectorKey = GlobalKey<ObjectInspectorState>();

  void _saveLayout() {
    ctl.settings.layout
      ..['leftW'] = leftW
      ..['structureH'] = structureH
      ..['messagesH'] = messagesH
      ..['assistantW'] = assistantW;
    ctl.settings.showAssistant = showAssistant;
    ctl.settings.saveSoon();
  }

  /// F11, como no Delphi: leva o foco ao inspetor de objetos.
  void focusInspector() => _inspectorKey.currentState?.focusList();

  /// A caixa de pesquisa da paleta (Ctrl+Alt+P, como no Delphi).
  final _paletteSearchFocus = FocusNode(debugLabel: 'palette-search');

  /// Ajuda (F1). Sem [page], abre a página do componente selecionado (e destaca a
  /// propriedade ou o evento ativo no inspetor) ou, sem seleção, o manual.
  Future<void> openHelp([String? page]) async {
    String? highlight;
    if (page == null) {
      final sel = ctl.active?.selected;
      if (sel != null) {
        page = 'referencia/${sel.isRoot ? 'TForm' : sel.type}';
        final ins = _inspectorKey.currentState;
        highlight = ins == null ? null : (ins.tab == 0 ? ins.activeProp : ins.activeEvent);
      }
    }
    await showHelp(context, page: page, highlight: highlight, onAsk: widget.assistant == null ? null : askAssistant);
  }

  /// Abre o assistente com [question] na caixa (a pessoa revê e envia).
  void askAssistant(String question) {
    if (!showAssistant) toggleAssistant();
    assistantPrefill.value = question;
  }

  StudioController get ctl => widget.ctl;

  @override
  void initState() {
    super.initState();
    // O guião do IDE (--dartrad-drive) corre as ações do menu pelo mesmo caminho que o clique.
    ideDriveMenu['doctor'] = doctor;
    ideDriveMenu['iconeApp'] = appIconOptions;
    // As janelas dos temas de 08/12, para as capturas dos guiões (m5-ide-1-2-6).
    ideDriveMenu['git:commit'] = () => showCommitDialog(context, ctl);
    ideDriveMenu['git:historico'] = () => showHistoryDialog(context, ctl);
    ideDriveMenu['rotas'] = () => showRouteMapDialog(context, ctl);
    ideDriveMenu['confio'] = () => showTrustGitDialog(context, ctl);
    // E3 da +15: o diálogo do Modo de programador do Windows (o controlador pede-o antes do F9 ou pela
    // mensagem do Flutter).
    ctl.developerModeHelp = () => showDeveloperModeDialog(context, openSettings: ctl.openDeveloperSettings);
    // O aviso de confiança de Executar, Compilar e Testes num projeto que não foi criado neste PC.
    ctl.confirmExecutionTrust = (report, action) async =>
        mounted && await showExecutionTrustDialog(context, report, action);
    // A janela do Modo de programador para a captura da Ajuda (o guião não carrega no botão).
    // O painel do LaLa à vista, para a captura do site (`--dialog lala`).
    ideDriveMenu['assistente:mostrar'] = () async {
      if (!showAssistant) toggleAssistant();
    };
    ideDriveMenu['modoProgramador'] = () => showDeveloperModeDialog(context, openSettings: ctl.openDeveloperSettings);
    // Atualizações automáticas: depois de o primeiro ecrã estar pronto, em segundo plano, nunca no modo de
    // captura. A decisão (definição ligada, chave, um dia) é de procurarAtualizacoesAoArrancar.
    if (ctl.procuraAutomaticaPermitida && !ctl.captureMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && kAtualizacoesProprias) unawaited(procurarAtualizacoesAoArrancar(context, ctl));
      });
    }
    // m5-ide-1-3-70: aviso das ferramentas de C++ ao arrancar e ao voltar ao primeiro plano, lido fora da interface.
    if (!ctl.captureMode && _cppWatcher != null) {
      WidgetsBinding.instance.addObserver(this);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_cppWatcher.refresh());
      });
    }
    _diskCheck = Timer.periodic(const Duration(seconds: 2), (_) {
      if (ctl.files.isNotEmpty) ctl.checkFilesOnDisk();
    });
    // O editor de fluxogramas abre-se a partir do controlador (inspetor, duplo clique).
    ctl.flowEditor = (c, event, flow) {
      final d = ctl.active;
      if (d == null) return Future.value();
      return showFlowEditor(
        context,
        form: d.root,
        comp: c,
        event: event,
        flow: flow,
        forms: ctl.project?.forms ?? [d.name],
        handler: c.events[event] ?? handlerDefault(c, event),
      );
    };
  }

  late final CppToolsWatcher? _cppWatcher = widget.readCppTools == null ? null : CppToolsWatcher(widget.readCppTools!);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_cppWatcher?.refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cppWatcher?.dispose();
    ctl.developerModeHelp = null;
    _diskCheck?.cancel();
    _paletteSearchFocus.dispose();
    super.dispose();
  }

  void toggleAssistant() {
    if (widget.assistant == null) return;
    setState(() => showAssistant = !showAssistant);
    _saveLayout();
  }

  Future<void> assistantOptions() async {
    final s = widget.assistant;
    if (s == null) return;
    await showAssistantOptions(context, s);
    setState(() {});
  }

  /// Cores do tema atual (atualizadas em cada build).
  IdeColors c = IdeColors.light;

  final _gen = DartCodeController();
  FormDoc? _genDoc;

  DartCodeController _generated(FormDoc d) {
    final text = generateFormBase(d.root, m3Metrics: d.m3Metrics);
    if (!identical(_genDoc, d) || _gen.text != text) {
      _genDoc = d;
      _gen.text = text;
    }
    return _gen;
  }

  // ---- Ações com diálogos -----------------------------------------------------

  Future<bool> _okToLeave() async {
    if (!ctl.anyDirty) return true;
    final r = await confirmSave(context);
    if (r == null) return false;
    if (r) return mounted && await saveAllOrExplain(context, ctl);
    return true;
  }

  Future<void> newProject({bool sample = false, bool gallery = false}) async {
    if (!await _okToLeave()) return;
    if (!mounted) return;
    final r = await showNewProjectDialog(
      context,
      ctl.settings.lastDir ?? StudioSettings.defaultProjectsDir(),
      title: sample ? tr('Projeto de exemplo') : gallery ? tr('Galeria de componentes') : tr('Novo projeto'),
      name: sample ? 'OlaDartRAD' : gallery ? 'Galeria' : 'Projeto1',
    );
    if (r == null) return;
    await createProject(r.$1, r.$2, sample: sample, gallery: gallery);
  }

  /// Cria o projeto e, se falhar, mostra porquê numa janela (no ecrã de boas-vindas não há painel
  /// Mensagens): o código, as últimas linhas da saída do Flutter e o caminho.
  Future<bool> createProject(String name, String dir,
      {bool sample = false, bool gallery = false, ProjectTemplate? template}) async {
    final ok = await ctl.newProject(name, dir, sample: sample, gallery: gallery, template: template);
    final f = ctl.lastCreateFailure;
    if (!ok && f != null && mounted) await showCreateFailureDialog(context, f);
    return ok;
  }

  /// Ferramentas ▸ Flutter doctor: sem projeto aberto (sem painel Mensagens), o resultado abre numa
  /// janela.
  Future<void> doctor() async {
    final r = await ctl.doctor();
    if (r == null || !mounted) return;
    if (ctl.project != null) {
      for (final line in doctorSummary(r).split('\n')) {
        ctl.log(line);
      }
      return;
    }
    await showDoctorResult(context, r);
  }

  /// Ferramentas ▸ Preparar o ambiente…: o que falta no computador (Flutter, Git, Visual Studio C++, Android SDK, JDK,
  /// navegador). Só consulta o sistema; não instala nada (m5-ide-1-3-12).
  Future<void> prepareEnvironment() => showEnvironmentDialog(
        context,
        read: () => AmbienteDetecao.verificar(
          const WindowsEnvironmentFiles(),
          flutterCmd: ctl.tool.flutterCmd,
          projectDir: ctl.project?.dir,
        ),
      );

  /// Ficheiro ▸ Novo formulário a partir de descrição: o fornecedor ativo desenha-o.
  /// [description] vem já escrita quando o pedido chega do painel do LaLa (m5-ide-1-4-32).
  Future<void> newFormFromDescription([String description = '']) async {
    final a = widget.assistant?.assistant;
    final proj = ctl.project;
    if (a == null || proj == null) return;
    final r = await showFormFromDescriptionDialog(
      context,
      defaultName: ctl.nextFormName(),
      existing: proj.forms,
      engine: a.backend.label, // a LaLa, o Claude ou o nome do compatível ativo
      generate: a.generateOnce,
      initialDescription: description,
      requestWarning: a.formRequestWarning,
      selectedCatalog: a.backend.selectsFormCatalog,
      localCatalog: a.backend.formCatalogLocal,
    );
    if (r == null || !mounted) return;
    final err = ctl.addFormFrom(r.root, r.code, warnings: r.warnings);
    if (err != null) ctl.log(err, MsgKind.error);
  }

  /// Ficheiro ▸ Novo projeto a partir de modelo: uma app pequena já feita (lista, login, loja, painel).
  Future<void> newProjectFromTemplate() async {
    if (!await _okToLeave()) return;
    if (!mounted) return;
    final r = await showTemplateDialog(context, ctl.settings.lastDir ?? StudioSettings.defaultProjectsDir());
    if (r == null) return;
    await createProject(r.name, r.dir, template: r.template);
  }

  Future<void> openProject([String? path]) async {
    if (!await _okToLeave()) return;
    path ??= (await openFile(
      acceptedTypeGroups: [XTypeGroup(label: tr('Projetos DartRAD'), extensions: ['radproj'])],
      initialDirectory: ctl.settings.lastDir,
    ))?.path;
    if (path == null) return;
    ctl.settings.lastDir = p.dirname(p.dirname(path));
    await ctl.openProject(path);
  }

  /// Importar ecrãs Flutter (.dart) para o projeto aberto.
  Future<void> importFlutterScreens() async {
    if (ctl.project == null) return;
    final files = await openFiles(
      acceptedTypeGroups: [XTypeGroup(label: tr('Ecrãs Flutter (Dart)'), extensions: ['dart'])],
      initialDirectory: ctl.project!.dir,
      confirmButtonText: tr('Importar'),
    );
    if (files.isEmpty) return;
    final paths = [for (final f in files) f.path];
    // Já importados antes: substituir ou deixar a versão nova ao lado para comparar.
    final again = ctl.alreadyImported(paths);
    var replace = false;
    if (again.isNotEmpty) {
      if (!mounted) return;
      final r = await confirmReimport(context, again);
      if (r == null) return;
      replace = r;
    }
    await ctl.importFlutterScreens(paths, replaceExisting: replace);
  }

  /// Abrir um projeto Flutter feito fora do DartRAD (escolhe a pasta).
  Future<void> openFlutterProject() async {
    if (!await _okToLeave()) return;
    final dir = await getDirectoryPath(initialDirectory: ctl.settings.lastDir, confirmButtonText: tr('Abrir'));
    if (dir == null) return;
    ctl.settings.lastDir = p.dirname(dir);
    await ctl.openFlutterProject(dir);
  }

  Future<void> closeProject() async {
    if (!await _okToLeave()) return;
    await ctl.closeProject();
  }

  /// Projeto ▸ Ícone da app…: escolhe o ícone das apps geradas e escreve-o (só aqui, por escolha).
  Future<void> appIconOptions() async {
    final proj = ctl.project;
    if (proj == null) return;
    final r = await showAppIconDialog(context, current: readAppIconChoice(proj.dir), projectName: proj.name);
    if (r == null || !mounted) return;
    await ctl.applyAppIcon(r);
  }

  /// Projeto ▸ Adicionar ficheiro à app…: mostra o nome final e só copia depois do Adicionar.
  Future<void> addAppFile() async {
    if (ctl.project == null) return;
    final r = await showAddAssetDialog(context);
    if (r == null || !mounted) return;
    ctl.addAssetFile(r.source, r.folder);
  }

  Future<void> projectOptions() async {
    final proj = ctl.project;
    if (proj == null) return;
    final r = await showProjectOptions(context,
        title: proj.title,
        style: proj.style,
        m3Metrics: proj.m3Metrics,
        mainForm: proj.mainForm,
        forms: proj.forms,
        seedColor: proj.seedColor,
        secondaryColor: proj.secondaryColor,
        tertiaryColor: proj.tertiaryColor,
        errorColor: proj.errorColor,
        fontFamily: proj.fontFamily,
        themeMode: proj.themeMode,
        startup: proj.startup,
        fonts: ProjectIO.projectFonts(proj.dir).keys.toList());
    if (r == null) return;
    ctl.setProjectTitle(r.title);
    ctl.setMainForm(r.mainForm);
    ctl.setProjectStyle(r.style);
    ctl.setProjectM3Metrics(r.m3Metrics);
    ctl.setProjectTheme(
        seedColor: r.seedColor,
        secondaryColor: r.secondaryColor,
        tertiaryColor: r.tertiaryColor,
        errorColor: r.errorColor,
        fontFamily: r.fontFamily,
        themeMode: r.themeMode,
        startup: r.startup);
  }

  /// Projeto ▸ Tema do projeto…: as cores com as amostras Claro e Escuro e os avisos de contraste (m5-ide-1-2-13).
  Future<void> projectTheme() async {
    final proj = ctl.project;
    if (proj == null) return;
    final r = await showProjectThemeDialog(context,
        seed: proj.seedColor,
        secondary: proj.secondaryColor,
        tertiary: proj.tertiaryColor,
        error: proj.errorColor,
        block: proj.theme,
        fonts: ProjectIO.projectFonts(proj.dir).keys.toList(),
        textFamily: proj.fontFamily);
    if (r == null || !mounted) return;
    ctl.setProjectTheme(
        seedColor: r.colors.seed,
        secondaryColor: r.colors.secondary,
        tertiaryColor: r.colors.tertiary,
        errorColor: r.colors.error,
        fontFamily: proj.fontFamily,
        themeMode: proj.themeMode,
        startup: proj.startup,
        block: (value: r.block));
  }

  /// Projeto ▸ Publicar para Android…: o diálogo, a compilação assinada e o ficheiro no fim.
  Future<void> publishAndroid() async {
    final proj = ctl.project;
    if (proj == null || ctl.busy) return;
    final r = await showPublishAndroidDialog(context, readPublishDefaults(proj.dir));
    if (r == null) return;
    final out = await ctl.publishAndroid(r);
    if (out == null || !mounted) return;
    await showPublishedDialog(context, out, () => ctl.openFolder(p.dirname(out)));
  }

  static List<(String, IconData, String)> get _aligns => [
    ('left', Icons.align_horizontal_left, tr('Alinhar à esquerda')),
    ('hcenter', Icons.align_horizontal_center, tr('Alinhar centros na horizontal')),
    ('right', Icons.align_horizontal_right, tr('Alinhar à direita')),
    ('top', Icons.align_vertical_top, tr('Alinhar em cima')),
    ('vcenter', Icons.align_vertical_center, tr('Alinhar centros na vertical')),
    ('bottom', Icons.align_vertical_bottom, tr('Alinhar em baixo')),
    ('spaceH', Icons.horizontal_distribute, tr('Espaçar igualmente na horizontal (3 ou mais)')),
    ('spaceV', Icons.vertical_distribute, tr('Espaçar igualmente na vertical (3 ou mais)')),
    ('width', Icons.width_normal, tr('Mesma largura')),
    ('height', Icons.height, tr('Mesma altura')),
    ('centerH', Icons.border_vertical, tr('Centrar no contentor (horizontal)')),
    ('centerV', Icons.border_horizontal, tr('Centrar no contentor (vertical)')),
  ];

  Future<void> toolOptions() async {
    final r = await showToolOptions(context,
        flutterPath: ctl.tool.flutterCmd,
        language: ctl.settings.language,
        codeInsight: ctl.insight?.enabled,
        // A build da Store não mostra a secção das atualizações (lib/core/loja.dart).
        autoUpdates: kAtualizacoesProprias ? ctl.settings.atualizacoesAutomaticas : null,
        onCheckNow: kAtualizacoesProprias ? () => procurarAtualizacoesNoMenu(context, ctl) : null);
    if (r == null) return;
    final auto = r.autoUpdates;
    if (auto != null && auto != ctl.settings.atualizacoesAutomaticas) {
      ctl.settings.atualizacoesAutomaticas = auto;
      ctl.settings.save();
    }
    ctl.setFlutterPath(r.flutterPath);
    final insight = r.codeInsight;
    if (insight != null && insight != ctl.insight?.enabled) unawaited(ctl.setCodeInsight(insight));
    // A aparência aplica-se logo (sem reiniciar); cada uma grava-se nas definições.
    if (r.theme != ideDarkMode.mode) ideDarkMode.setMode(r.theme);
    ideStyle.setStyle(r.style);
    if (r.language != ctl.settings.language) {
      ctl.settings.language = r.language;
      ctl.settings.save();
      ideLanguage.value = resolveIdeLanguage(r.language); // refaz o IDE na língua nova
    }
  }


  // ---- Atalhos ----------------------------------------------------------------

  Map<ShortcutActivator, VoidCallback> get _shortcuts => {
        const SingleActivator(LogicalKeyboardKey.f9): ctl.run,
        const SingleActivator(LogicalKeyboardKey.f9, control: true): () => ctl.build('windows'),
        const SingleActivator(LogicalKeyboardKey.f2, control: true): () => ctl.debugging ? ctl.debugStop() : ctl.stop(),
        // Depurador (teclas do Delphi): Shift+F9 depura ou, parada, continua; F8 passo por cima;
        // F7 entra; Shift+F8 sai. O F9 e o Ctrl+F9 ficam como sempre.
        const SingleActivator(LogicalKeyboardKey.f9, shift: true): () =>
            ctl.debugger?.state == DebugState.paused ? ctl.debugResume() : ctl.debugStart(),
        const SingleActivator(LogicalKeyboardKey.f8): () => ctl.debugging ? ctl.debugStepOver() : null,
        const SingleActivator(LogicalKeyboardKey.f7): () => ctl.debugging ? ctl.debugStepIn() : null,
        const SingleActivator(LogicalKeyboardKey.f8, shift: true): () => ctl.debugging ? ctl.debugStepOut() : null,
        const SingleActivator(LogicalKeyboardKey.f12): ctl.toggleView,
        const SingleActivator(LogicalKeyboardKey.keyS, control: true): ctl.saveAll,
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): openProject,
        const SingleActivator(LogicalKeyboardKey.keyN, control: true, shift: true): newProject,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): ctl.undo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): ctl.redo,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): ctl.hotReload,
        const SingleActivator(LogicalKeyboardKey.keyA, control: true, shift: true): toggleAssistant,
        const SingleActivator(LogicalKeyboardKey.keyF, control: true, shift: true): searchProject,
        const SingleActivator(LogicalKeyboardKey.f11): focusInspector,
        const SingleActivator(LogicalKeyboardKey.keyP, control: true, alt: true): _paletteSearchFocus.requestFocus,
        const SingleActivator(LogicalKeyboardKey.f1): openHelp,
      };

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        bindings: _shortcuts,
        child: Focus(
          autofocus: true,
          child: ListenableBuilder(
            listenable: Listenable.merge([ctl, ideDarkMode, ideStyle]),
            builder: (context, _) {
              // O tema é aplicado aqui para poder mudar (claro/escuro) sem
              // reiniciar; os diálogos usam showIdeDialog pelo mesmo motivo.
              final theme = ideTheme(dark: ideDarkMode.value);
              c = theme.extension<IdeColors>()!;
              return Theme(
                data: theme,
                child: Scaffold(
                  body: ideStyle.modern
                      ? Column(children: [
                          _menuBar(),
                          if (_cppWatcher != null) CppToolsNotice(watcher: _cppWatcher, onOpen: prepareEnvironment),
                          Expanded(child: ctl.project == null ? _welcome() : _ModernWorkArea(page: this)),
                          _modernStatusBar(),
                        ])
                      : Column(children: [
                          _menuBar(),
                          if (_cppWatcher != null) CppToolsNotice(watcher: _cppWatcher, onOpen: prepareEnvironment),
                          _toolbarRow(),
                          Expanded(child: ctl.project == null ? _welcome() : _workArea()),
                          _statusBar(),
                        ]),
                ),
              );
            },
          ),
        ),
      );

  // ---- Menus ------------------------------------------------------------------

  Widget _item(String label, VoidCallback? onPressed, {MenuSerializableShortcut? shortcut, IconData? icon}) =>
      MenuItemButton(
        onPressed: onPressed,
        shortcut: shortcut,
        leadingIcon: icon == null
            ? SizedBox(width: IdeDims.icon)
            : Icon(icon, size: IdeDims.icon),
        child: Text(label),
      );

  Widget _menuBar() {
    final has = ctl.project != null;
    final d = ctl.active;
    final sel = d?.selected;
    final canEditSel = sel != null && !sel.isRoot;
    final dark = ideDarkMode.value;
    const sep = Divider(height: 9);
    // No Moderno esta é a barra de topo: os mesmos menus, com o projeto e as ferramentas ao lado.
    final modern = ideStyle.modern;
    return Container(
      height: modern ? 52 : 30,
      decoration: modern
          ? BoxDecoration(color: c.chrome)
          : BoxDecoration(color: c.chrome, border: Border(bottom: BorderSide(color: c.border))),
      child: Row(children: [
        if (modern) ..._modernTopLeading(),
        MenuBar(children: [
          SubmenuButton(menuChildren: [
            _item(tr('Novo projeto…'), newProject, icon: Icons.note_add_outlined,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyN, control: true, shift: true)),
            _item(tr('Novo projeto a partir de modelo…'), newProjectFromTemplate, icon: Icons.view_quilt_outlined),
            _item(tr('Projeto de exemplo…'), () => newProject(sample: true), icon: Icons.lightbulb_outline),
            _item(tr('Galeria de componentes…'), () => newProject(gallery: true), icon: Icons.widgets_outlined),
            _item(tr('Abrir projeto…'), openProject, icon: Icons.folder_open_outlined,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyO, control: true)),
            _item(tr('Abrir projeto Flutter existente…'), openFlutterProject, icon: Icons.drive_folder_upload_outlined),
            _item(tr('Importar ecrãs Flutter…'), ctl.project == null ? null : importFlutterScreens, icon: Icons.input_outlined),
            SubmenuButton(
              leadingIcon: Icon(Icons.history, size: IdeDims.icon),
              menuChildren: [
                if (ctl.settings.recent.isEmpty) _item(tr('(vazio)'), null),
                // Um projeto apagado ou movido fica na lista, desligado e a dizê-lo.
                for (final r in ctl.settings.recent)
                  StudioSettings.recentExists(r)
                      ? _item(r, () => openProject(r))
                      : _item('$r ${tr('(já não existe)')}', null),
              ],
              child: Text(tr('Reabrir')),
            ),
            sep,
            _item(tr('Novo formulário'), has ? ctl.addForm : null, icon: Icons.add_box_outlined),
            _item(tr('Novo formulário a partir de descrição…'), has && widget.assistant != null ? newFormFromDescription : null,
                icon: Icons.auto_awesome_outlined),
            _item(tr('Gravar tudo'), has ? ctl.saveAll : null, icon: Icons.save_outlined,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyS, control: true)),
            _item(tr('Fechar projeto'), has ? closeProject : null),
          ], child: Text(tr('Ficheiro'))),
          SubmenuButton(menuChildren: [
            _item(tr('Desfazer'), (d?.undoStack.isNotEmpty ?? false) ? ctl.undo : null, icon: Icons.undo,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyZ, control: true)),
            _item(tr('Refazer'), (d?.redoStack.isNotEmpty ?? false) ? ctl.redo : null, icon: Icons.redo,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyY, control: true)),
            sep,
            _item(tr('Cortar'), canEditSel ? ctl.cutSelected : null, icon: Icons.content_cut,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyX, control: true)),
            _item(tr('Copiar'), canEditSel ? ctl.copySelected : null, icon: Icons.content_copy,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyC, control: true)),
            _item(tr('Colar'), d != null ? ctl.paste : null, icon: Icons.content_paste,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyV, control: true)),
            _item(tr('Eliminar'), canEditSel ? ctl.deleteSelected : null, icon: Icons.delete_outline,
                shortcut: const SingleActivator(LogicalKeyboardKey.delete)),
            sep,
            _item(tr('Selecionar tudo'), d != null ? ctl.selectAll : null, icon: Icons.select_all,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyA, control: true)),
            SubmenuButton(
              leadingIcon: Icon(Icons.align_horizontal_left, size: IdeDims.icon),
              menuChildren: [
                for (final (k, i, t) in _aligns) _item(t, canEditSel ? () => ctl.alignSelection(k) : null, icon: i),
              ],
              child: Text(tr('Alinhar')),
            ),
            sep,
            _item(tr('Desfazer a mudança de nome'), ctl.canUndoSymbolRename ? () => ctl.undoSymbolRename() : null,
                icon: Icons.undo),
            sep,
            _item(tr('Trazer para a frente'), canEditSel ? ctl.bringToFront : null, icon: Icons.flip_to_front),
            _item(tr('Enviar para trás'), canEditSel ? ctl.sendToBack : null, icon: Icons.flip_to_back),
          ], child: Text(tr('Editar'))),
          SubmenuButton(menuChildren: [
            _item(tr('Alternar formulário/código'), has ? ctl.toggleView : null, icon: Icons.swap_horiz,
                shortcut: const SingleActivator(LogicalKeyboardKey.f12)),
            _item(tr('Código gerado'), has ? () => ctl.setView(EditorView.generated) : null, icon: Icons.lock_outline),
            _item(tr('Limpar mensagens'), ctl.clearMessages, icon: Icons.clear_all),
            if (widget.assistant != null)
              _item(showAssistant ? tr('Esconder o assistente') : tr('Mostrar o assistente'), toggleAssistant,
                  icon: Icons.auto_awesome_outlined,
                  shortcut: const SingleActivator(LogicalKeyboardKey.keyA, control: true, shift: true)),
            sep,
            SubmenuButton(
              leadingIcon: Icon(dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined, size: IdeDims.icon),
              menuChildren: [
                for (final (m, label, icon) in [
                  ('light', tr('Claro'), Icons.light_mode_outlined),
                  ('dark', tr('Escuro'), Icons.dark_mode_outlined),
                  ('system', tr('Seguir o Windows'), Icons.contrast),
                ])
                  MenuItemButton(
                    onPressed: () => ideDarkMode.setMode(m),
                    leadingIcon: Icon(icon, size: IdeDims.icon),
                    trailingIcon: ideDarkMode.mode == m ? Icon(Icons.check, size: IdeDims.icon, color: c.accent) : null,
                    child: Text(label),
                  ),
              ],
              child: Text(tr('Tema')),
            ),
          ], child: Text(tr('Ver'))),
          SubmenuButton(menuChildren: [
            _item(tr('Opções do projeto…'), has ? projectOptions : null, icon: Icons.tune),
            _item(tr('Tema do projeto…'), has ? projectTheme : null, icon: Icons.palette_outlined),
            _item(tr('Ícone da app…'), has ? appIconOptions : null, icon: Icons.apps_outlined),
            _item(tr('Adicionar ficheiro à app…'), has ? addAppFile : null, icon: Icons.attach_file),
            _item(tr('Mapa de rotas…'), has ? () => showRouteMapDialog(context, ctl) : null, icon: Icons.alt_route),
            _item(tr('Tornar formulário principal'), d != null ? () => ctl.setMainForm(d.name) : null,
                icon: Icons.star_outline),
            _item(tr('Obter pacotes (pub get)'), has ? ctl.pubGet : null, icon: Icons.download_outlined),
            _item(tr('Procurar no projeto…'), has ? searchProject : null,
                icon: Icons.manage_search,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyF, control: true, shift: true)),
            _item(tr('Publicar para Android…'), has && !ctl.busy ? publishAndroid : null,
                icon: Icons.rocket_launch_outlined),
            _item(tr('Abrir pasta do projeto'), has ? () => ctl.openFolder(ctl.project!.dir) : null,
                icon: Icons.folder_outlined),
          ], child: Text(tr('Projeto'))),
          // Git (m5-ide-1-2-4): cinzento sem git.exe ou sem projeto; nunca há rede (push, pull…).
          SubmenuButton(menuChildren: [
            // Sem um git que sirva (nenhum, ou só um antigo demais), o menu diz porquê.
            if (ctl.gitExe == null && ctl.gitProblem != null)
              _item(
                ctl.gitProblem!.isEmpty
                    ? tr('Não há git: instala o componente Git do setup.')
                    : trf('O git encontrado é antigo demais (precisa do {0} ou mais novo): {1}. Instala o componente Git do setup.',
                        ['${gitMinVersion.$1}.${gitMinVersion.$2}', ctl.gitProblem]),
                null,
                icon: Icons.info_outline,
              ),
            // Num projeto de fora o Git fica desligado até o utilizador confiar nele (nunca corre antes).
            if (ctl.project != null && !ctl.projectTrusted)
              _item(tr('Confio neste projeto…'), () => showTrustGitDialog(context, ctl), icon: Icons.verified_user_outlined),
            _item(tr('Commit…'), ctl.git?.hasRepo == true ? () => showCommitDialog(context, ctl) : null),
            _item(tr('Histórico'), ctl.git?.hasRepo == true ? () => showHistoryDialog(context, ctl) : null),
            _item(
              tr('Iniciar repositório…'),
              ctl.git != null && ctl.git!.available && ctl.git!.trusted && !ctl.git!.hasRepo
                  ? () => initRepository(context, ctl)
                  : null,
            ),
          ], child: Text(tr('Git'))),
          SubmenuButton(menuChildren: [
            _item(ctl.running ? tr('Aplicar alterações (reinício a quente)') : tr('Executar'), has ? ctl.run : null,
                icon: Icons.play_arrow, shortcut: const SingleActivator(LogicalKeyboardKey.f9)),
            _item(tr('Recarregar a quente'), ctl.running ? ctl.hotReload : null, icon: Icons.bolt,
                shortcut: const SingleActivator(LogicalKeyboardKey.keyR, control: true)),
            _item(tr('Parar'), ctl.running ? ctl.stop : null, icon: Icons.stop,
                shortcut: const SingleActivator(LogicalKeyboardKey.f2, control: true)),
            SubmenuButton(
              key: const ValueKey('menu-run-target'),
              leadingIcon: Icon(Icons.devices_outlined, size: IdeDims.icon),
              onOpen: () {
                if (ctl.runDevices.length <= 2) ctl.refreshDevices();
              },
              menuChildren: runTargetMenuItems(ctl),
              child: Text(trf('Alvo: {0}', [runDeviceLabel(ctl.runTarget)])),
            ),
            _item(tr('Correr os testes (flutter test)'), has && !ctl.busy ? ctl.runTests : null,
                icon: Icons.fact_check_outlined),
            // Os dados de desenho (1-1-20): só por ação explícita, nunca ao abrir o projeto.
            _item(
              tr('Pré-visualizar com dados de desenho'),
              has && ctl.active != null && !ctl.busy && !ctl.running
                  ? () => ctl.previewDesignData(confirmTrust: (src) => showDesignDataTrustDialog(context, src))
                  : null,
              icon: Icons.preview_outlined,
            ),
            _item(tr('Criar dados de desenho'), has ? () => ctl.createDesignData() : null,
                icon: Icons.note_add_outlined),
            _item(tr('Esquecer a confiança nos dados de desenho'), has ? () => ctl.forgetDesignData() : null,
                icon: Icons.gpp_maybe_outlined),
            sep,
            _item(tr('Compilar para Windows (.exe)'), has ? () => ctl.build('windows') : null,
                icon: Icons.desktop_windows_outlined,
                shortcut: const SingleActivator(LogicalKeyboardKey.f9, control: true)),
            _item(tr('Compilar para Android (.apk)'), has ? () => ctl.build('apk') : null, icon: Icons.android),
            _item(tr('Compilar para a Web'), has ? () => ctl.build('web') : null, icon: Icons.language),
          ], child: Text(tr('Executar'))),
          SubmenuButton(menuChildren: [
            _item(tr('Preparar o ambiente…'), prepareEnvironment, icon: Icons.build_circle_outlined),
            _item(tr('Opções…'), toolOptions, icon: Icons.settings_outlined),
            _item(tr('Importar tema (design tokens)…'), has ? () => importDesignTokens(context, ctl) : null,
                icon: Icons.palette_outlined),
            if (widget.assistant != null)
              _item(tr('Assistente… (LaLa, Claude, bibliotecas, agentes, API local)'), assistantOptions,
                  icon: Icons.auto_awesome_outlined),
            _item(tr('Flutter doctor'), doctor, icon: Icons.medical_services_outlined),
          ], child: Text(tr('Ferramentas'))),
          SubmenuButton(menuChildren: [
            _item(tr('Manual'), () => openHelp('01-comecar'), icon: Icons.menu_book_outlined,
                shortcut: const SingleActivator(LogicalKeyboardKey.f1)),
            _item(tr('Ajuda do componente selecionado'), ctl.active?.selected == null ? null : () => openHelp(),
                icon: Icons.help_outline),
            _item(tr('Referência dos componentes'), () => openHelp('referencia/indice'), icon: Icons.widgets_outlined),
            _item(tr('Perguntas frequentes'), () => openHelp('faq'), icon: Icons.quiz_outlined),
            _item(tr('Receitas (exemplos)'), () => openHelp('15-receitas'), icon: Icons.restaurant_menu_outlined),
            _item(tr('Do Delphi para o DartRAD'), () => openHelp('14-do-delphi-para-o-dartrad'),
                icon: Icons.compare_arrows_outlined),
            _item(tr('Atalhos de teclado'), () => openHelp('atalhos'), icon: Icons.keyboard_outlined),
            _item(tr('Novidades'), () => openHelp('novidades'), icon: Icons.new_releases_outlined),
            if (widget.assistant != null)
              _item(tr('Perguntar ao assistente…'), () => askAssistant(''), icon: Icons.auto_awesome_outlined),
            sep,
            _item(tr('Licenças de código aberto'), () => showDartRadLicenses(context), icon: Icons.gavel_outlined),
            if (ctl.supportUrl.isNotEmpty) ...[
              sep,
              _item(tr('Apoiar o DartRAD IDE…'), ctl.openSupportPage, icon: Icons.favorite_border),
            ],
            if (kAtualizacoesProprias)
              _item(tr('Procurar atualizações…'), () => procurarAtualizacoesNoMenu(context, ctl),
                  icon: Icons.system_update_alt),
            _item(tr('Sobre o DartRAD IDE'), () => showAboutDartRad(context), icon: Icons.info_outline),
          ], child: Text(tr('Ajuda'))),
        ]),
        if (modern) ..._modernTopMiddle(),
        if (!modern) const Spacer(),
        if (modern) ..._modernTopTrailing() else ...[
        SmallIconButton(
          icon: dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          size: IdeDims.icon,
          tooltip: dark ? tr('Mudar para o tema claro') : tr('Mudar para o tema escuro'),
          onPressed: ideDarkMode.toggle,
        ),
        const SizedBox(width: IdeDims.gap4),
        ],
      ]),
    );
  }

  // ---- Barra de ferramentas + paleta -------------------------------------------

  /// Duas filas de botões, como no Delphi: em cima o projeto e a edição, em
  /// baixo executar e compilar. A paleta ocupa o resto da largura.
  Widget _toolbarRow() {
    final has = ctl.project != null;
    final d = ctl.active;
    final busy = ctl.busy;
    Widget b(IconData icon, String tooltip, VoidCallback? onPressed, {Color? color, double? size}) =>
        SmallIconButton(
            icon: icon, tooltip: tooltip, onPressed: onPressed, color: color, size: size, extent: IdeDims.toolButton);
    const sep = IdeToolSeparator();
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
      decoration: BoxDecoration(color: c.chrome, border: Border(bottom: BorderSide(color: c.border))),
      child: Row(children: [
        Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisSize: MainAxisSize.min, children: [
            b(Icons.note_add_outlined, tr('Novo projeto (Ctrl+Shift+N)'), busy ? null : newProject),
            b(Icons.folder_open_outlined, tr('Abrir projeto (Ctrl+O)'), busy ? null : openProject),
            b(Icons.save_outlined, tr('Gravar tudo (Ctrl+S)'), has ? ctl.saveAll : null),
            sep,
            b(Icons.undo, tr('Desfazer (Ctrl+Z)'), (d?.undoStack.isNotEmpty ?? false) ? ctl.undo : null),
            b(Icons.redo, tr('Refazer (Ctrl+Y)'), (d?.redoStack.isNotEmpty ?? false) ? ctl.redo : null),
            sep,
            b(Icons.add_box_outlined, tr('Novo formulário'), has ? ctl.addForm : null),
            b(Icons.swap_horiz, tr('Alternar formulário/código (F12)'), has ? ctl.toggleView : null),
            if (widget.assistant != null) ...[
              sep,
              b(Icons.auto_awesome_outlined, tr('Assistente: LaLa ou Claude (Ctrl+Shift+A)'), toggleAssistant, color: c.accent),
            ],
          ]),
          const SizedBox(height: IdeDims.gap2),
          Row(mainAxisSize: MainAxisSize.min, children: [
            b(Icons.play_arrow, ctl.running ? tr('Aplicar alterações à app aberta (F9)') : tr('Executar (F9)'),
                has && !busy ? ctl.run : null,
                color: c.success, size: 22),
            b(Icons.bolt, tr('Recarregar a quente (Ctrl+R)'), ctl.running ? ctl.hotReload : null, color: c.warning),
            b(Icons.stop, tr('Parar (Ctrl+F2)'), ctl.running ? ctl.stop : null, color: c.error),
            const SizedBox(width: IdeDims.gap4),
            RunTargetButton(ctl: ctl),
            sep,
            b(Icons.desktop_windows_outlined, tr('Compilar para Windows (Ctrl+F9)'),
                has && !busy ? () => ctl.build('windows') : null),
            b(Icons.android, tr('Compilar APK Android'), has && !busy ? () => ctl.build('apk') : null),
            b(Icons.language, tr('Compilar para a Web'), has && !busy ? () => ctl.build('web') : null),
          ]),
        ]),
        Container(width: 1, height: 52, color: c.border, margin: const EdgeInsets.symmetric(horizontal: IdeDims.gap8)),
        Expanded(child: ComponentPalette(ctl: ctl, searchFocus: _paletteSearchFocus)),
      ]),
    );
  }

  // ---- Área de trabalho -------------------------------------------------------

  Widget _workArea() {
    final errors = ctl.messages.where((m) => m.kind == MsgKind.error).length;
    final warnings = ctl.messages.where((m) => m.kind == MsgKind.warning).length;
    Widget count(IconData icon, int n, Color color, {required bool erro}) => Tooltip(
          message: contagemMensagens(n, erro: erro),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 3),
            Text('$n', style: TextStyle(fontSize: IdeDims.fontSmall, fontWeight: FontWeight.w600, color: color)),
            const SizedBox(width: IdeDims.gap8),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.all(IdeDims.gap4),
      child: Row(children: [
        SizedBox(
          width: leftW,
          child: Column(children: [
            SizedBox(
              height: structureH,
              // A estrutura do formulário ou os ficheiros do projeto (como o Project Manager do Delphi).
              // (os dois separadores fazem de título)
              child: IdePanel(
                title: '',
                icon: showFiles ? Icons.folder_outlined : Icons.account_tree_outlined,
                actions: [
                  IdeTab(
                      key: const ValueKey('left-tab-structure'),
                      label: tr('Estrutura'),
                      selected: !showFiles,
                      onTap: () => setState(() => showFiles = false)),
                  IdeTab(
                      key: const ValueKey('left-tab-files'),
                      label: tr('Ficheiros'),
                      selected: showFiles,
                      onTap: () => setState(() => showFiles = true)),
                ],
                child: showFiles ? ProjectFilesView(ctl: ctl) : StructureView(ctl: ctl),
              ),
            ),
            IdeSplitter(
                axis: Axis.vertical,
                onDrag: (dy) {
                  setState(() => structureH = (structureH + dy).clamp(80, 500));
                  _saveLayout();
                }),
            Expanded(
              child: IdePanel(title: tr('Inspetor de objetos'), icon: Icons.tune, child: ObjectInspector(key: _inspectorKey, ctl: ctl)),
            ),
          ]),
        ),
        IdeSplitter(
            axis: Axis.horizontal,
            onDrag: (dx) {
              setState(() => leftW = (leftW + dx).clamp(220, 560));
              _saveLayout();
            }),
        Expanded(
          child: Column(children: [
            Expanded(child: _editorArea()),
            IdeSplitter(
                axis: Axis.vertical,
                onDrag: (dy) {
                  setState(() => messagesH = (messagesH - dy).clamp(60, 500));
                  _saveLayout();
                }),
            SizedBox(
              height: messagesH,
              child: IdePanel(
                title: tr('Mensagens'),
                icon: Icons.terminal,
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (errors > 0) count(Icons.error_outline, errors, c.error, erro: true),
                  if (warnings > 0) count(Icons.warning_amber_outlined, warnings, c.warning, erro: false),
                ]),
                actions: [
                  SmallIconButton(
                      icon: Icons.copy_all,
                      size: IdeDims.iconSmall,
                      tooltip: tr('Copiar tudo'),
                      onPressed: ctl.messages.isEmpty ? null : () => MessagesView.copyAll(ctl)),
                  SmallIconButton(
                      key: const ValueKey('messages-copy-names'),
                      icon: Icons.person_off_outlined,
                      size: IdeDims.iconSmall,
                      tooltip: MessagesView.copyNamesHint(ctl),
                      selected: ctl.settings.copiarSemNomes,
                      onPressed: () => ctl.setCopiarSemNomes(!ctl.settings.copiarSemNomes)),
                  SmallIconButton(
                      icon: Icons.clear_all,
                      size: IdeDims.iconSmall,
                      tooltip: tr('Limpar'),
                      onPressed: ctl.messages.isEmpty ? null : ctl.clearMessages),
                ],
                child: MessagesView(ctl: ctl),
              ),
            ),
          ]),
        ),
        if (widget.assistant != null && showAssistant) ...[
          IdeSplitter(
              axis: Axis.horizontal,
              onDrag: (dx) {
                setState(() => assistantW = (assistantW - dx).clamp(280, 760));
                _saveLayout();
              }),
          SizedBox(
            width: assistantW,
            child: IdePanel(
              title: tr('Assistente'),
              icon: Icons.auto_awesome_outlined,
              actions: [
                SmallIconButton(
                    icon: Icons.settings_outlined,
                    size: IdeDims.iconSmall,
                    tooltip: tr('Opções do assistente'),
                    onPressed: assistantOptions),
                SmallIconButton(
                    icon: Icons.close,
                    size: IdeDims.iconSmall,
                    tooltip: tr('Esconder (Ctrl+Shift+A)'),
                    onPressed: toggleAssistant),
              ],
              child: AssistantPanel(services: widget.assistant!, onFormFromDescription: newFormFromDescription),
            ),
          ),
        ],
      ]),
    );
  }

  /// A largura da coluna do editor (Clássico) a partir da qual cabem os separadores e a barra de alinhar inteira.
  static const _alignBarMinWidth = 480.0;

  Widget _editorArea() {
    final d = ctl.active!;
    final proj = ctl.project!;
    final canAlign = d.selected != null && !d.selected!.isRoot;
    return Container(
      decoration: BoxDecoration(color: c.surface, border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Separadores das unidades (um por formulário)
        Container(
          height: IdeDims.tabs,
          decoration: BoxDecoration(color: c.header, border: Border(bottom: BorderSide(color: c.border))),
          child: LayoutBuilder(builder: (context, box) => Row(children: [
            Expanded(
              child: DocTabStrip(ctl: ctl, tabs: [
                for (final doc in ctl.docs)
                  IdeTab(
                    label: '${unitName(doc.name)}.dart',
                    selected: identical(doc, d) && ctl.activeFile == null,
                    onTap: () => ctl.activate(doc),
                    tooltip: [
                      doc.name == proj.mainForm ? trf('{0} (formulário principal)', [doc.name]) : doc.name,
                      if (doc.dirty) tr('por gravar'),
                    ].join(' · '),
                    leading: doc.name == proj.mainForm ? Icon(Icons.star, size: 12, color: c.star) : null,
                    trailing: doc.dirty
                        ? Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(color: c.warning, shape: BoxShape.circle),
                          )
                        : null,
                  ),
                // Os ficheiros abertos que não são formulários, com × para fechar.
                for (final f in ctl.files)
                  IdeTab(
                    key: ValueKey('file-tab-${ctl.relPath(f.path)}'),
                    label: f.name,
                    icon: f.readOnly ? Icons.lock_outline : Icons.description_outlined,
                    selected: identical(f, ctl.activeFile),
                    onTap: () => ctl.activateFile(f),
                    tooltip: [ctl.relPath(f.path), if (f.dirty) tr('por gravar')].join(' · '),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (f.dirty)
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.only(right: 4),
                          decoration: BoxDecoration(color: c.warning, shape: BoxShape.circle),
                        ),
                      InkWell(
                        key: ValueKey('file-tab-close-${ctl.relPath(f.path)}'),
                        onTap: () => closeFileTab(context, ctl, f),
                        child: Icon(Icons.close, size: 12, color: c.textMuted),
                      ),
                    ]),
                  ),
              ]),
            ),
            if (ctl.view == EditorView.design && ctl.activeFile == null) ...[
              // Numa coluna estreita ficam só os seis primeiros (todos estão em Editar ▸ Alinhar).
              for (final (i, (k, icon, t)) in _aligns.take(box.maxWidth < _alignBarMinWidth ? 6 : _aligns.length).indexed) ...[
                if (i == 6 || i == 8 || i == 10) const IdeToolSeparator(height: 14),
                SmallIconButton(
                  icon: icon,
                  size: IdeDims.icon,
                  extent: 24,
                  tooltip: trf('{0} (o 1.º selecionado é a referência)', [t]),
                  onPressed: canAlign ? () => ctl.alignSelection(k) : null,
                ),
              ],
              const SizedBox(width: IdeDims.gap4),
            ],
          ])),
        ),
        if (ctl.view == EditorView.generated && ctl.activeFile == null)
          Container(
            height: IdeDims.row,
            padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
            decoration: BoxDecoration(color: c.surfaceAlt, border: Border(bottom: BorderSide(color: c.line))),
            child: Row(children: [
              Icon(Icons.lock_outline, size: 13, color: c.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  trf('{0}.g.dart · gerado a partir do desenho do formulário. Não se edita: o teu código fica no separador Código.', [unitName(d.name)]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
                ),
              ),
            ]),
          ),
        Expanded(
          child: switch (ctl.view) {
            _ when ctl.activeFile != null => FileEditor(ctl: ctl, file: ctl.activeFile!),
            EditorView.design => DesignSurface(key: ObjectKey(d), ctl: ctl, doc: d),
            EditorView.code => CodeEditor(
                key: ObjectKey(d),
                controller: d.code,
                focusNode: d.codeFocus,
                insight: (before, explicit) => complete(before, d.root, explicit: explicit),
                onDefinition: ctl.codeInsightOn ? (off) => ctl.goToDefinition(d.code, off) : null,
                onRename: ctl.codeInsightOn ? (off) => showSymbolRename(context, ctl, d.code, off) : null,
                onQuickFix: ctl.codeInsightOn ? (off) => showQuickFixes(context, ctl, d.code, off) : null,
                onHover: ctl.codeInsightOn ? (off) => ctl.hoverAt(d.code, off) : null,
                serverComplete: ctl.codeInsightOn ? (off) => ctl.serverCompletions(d.code, off) : null,
                onAcceptServer: ctl.codeInsightOn ? (m) => ctl.addImportsFor(d.code, m) : null,
                signatureAt: ctl.codeInsightOn ? (off) => ctl.signatureAt(d.code, off) : null,
                onReferences: ctl.codeInsightOn ? (off) => ctl.findReferences(d.code, off) : null,
                breakpoints: ctl.breakpointsOf(d.code),
                stoppedLine: ctl.stoppedLineOf(d.code),
                onToggleBreakpoint: ctl.debugger == null ? null : (l) => ctl.toggleBreakpointIn(d.code, l),
              ),
            EditorView.generated => CodeEditor(
                key: ObjectKey(('gen', d)),
                controller: _generated(d),
                readOnly: true,
              ),
          },
        ),
        // Separadores Design / Código (como no Delphi)
        Container(
          height: IdeDims.header,
          decoration: BoxDecoration(color: c.header, border: Border(top: BorderSide(color: c.border))),
          child: Row(children: [
            _viewTab(tr('Design'), EditorView.design, Icons.design_services_outlined, tr('Desenho do formulário (F12 alterna)')),
            _viewTab(tr('Código'), EditorView.code, Icons.code, tr('O teu código Dart (F12 alterna)')),
            _viewTab(tr('Gerado'), EditorView.generated, Icons.lock_outline, tr('Código gerado a partir do formulário (só leitura)')),
            const SizedBox(width: IdeDims.gap12),
            Expanded(
              child: Text(
                switch (ctl.view) {
                  EditorView.design =>
                    tr('Setas movem · Shift+setas redimensionam · Ctrl: 1 px · Alt ao arrastar: sem grelha'),
                  EditorView.code => tr('Ctrl+Espaço: sugestões · escreve "componente." para ver os membros'),
                  EditorView.generated => '',
                },
                maxLines: 1,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted),
              ),
            ),
            const SizedBox(width: IdeDims.gap8),
          ]),
        ),
      ]),
    );
  }

  Widget _viewTab(String label, EditorView v, IconData icon, String tooltip) => IdeTab(
        label: label,
        icon: icon,
        tooltip: tooltip,
        selected: ctl.view == v && ctl.activeFile == null,
        accentBottom: true,
        // (com um ficheiro no editor, volta ao formulário)
        onTap: () {
          if (ctl.activeFile != null) ctl.activate(ctl.active!);
          ctl.setView(v);
        },
      );

  // ---- Barra de estado ----------------------------------------------------------

  /// Componente selecionado e a sua geometria (só no designer).
  String? _selectionInfo(FormDoc d) {
    if (ctl.view != EditorView.design) return null;
    if (d.multi) return trf('{0} selecionados', [d.selection.length]);
    final m = d.selected;
    if (m == null) return null;
    String n(String key) => m.numProp(key).round().toString();
    final hasPos = !m.isRoot && m.meta.prop('Left') != null && m.meta.prop('Top') != null;
    final hasSize = m.meta.prop('Width') != null && m.meta.prop('Height') != null;
    return [
      '${m.name}: ${m.type}',
      if (hasPos) 'X ${n('Left')}  Y ${n('Top')}',
      if (hasSize) '${n('Width')} × ${n('Height')}',
    ].join('   ');
  }

  Widget _statusBar() {
    final d = ctl.active;
    final proj = ctl.project;
    String caret = '';
    if (d != null && ctl.view == EditorView.code) {
      final sel = d.code.selection;
      if (sel.isValid) {
        final before = d.code.text.substring(0, sel.baseOffset.clamp(0, d.code.text.length));
        final line = '\n'.allMatches(before).length + 1;
        final col = sel.baseOffset - (before.lastIndexOf('\n') + 1) + 1;
        caret = trf('Lin {0}, Col {1}', [line, col]);
      }
    }
    final selInfo = d == null ? null : _selectionInfo(d);
    final divider = Container(
        width: 1, height: 14, color: c.border, margin: const EdgeInsets.symmetric(horizontal: 10));
    final segments = <Widget>[
      if (selInfo != null) Text(selInfo),
      if (caret.isNotEmpty) Text(caret),
      if (ctl.paletteTool != null)
        Text(trf('A colocar: {0}', [ctl.paletteTool]), style: TextStyle(color: c.accent, fontWeight: FontWeight.w600)),
      if (d != null && d.dirty) Text(tr('Modificado'), style: TextStyle(color: c.warning, fontWeight: FontWeight.w600)),
      if (proj != null) Text(proj.classic ? tr('Windows clássico') : 'Material'),
    ];
    return Container(
      height: IdeDims.statusBar,
      padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
      decoration: BoxDecoration(color: c.header, border: Border(top: BorderSide(color: c.border))),
      child: DefaultTextStyle(
        style: TextStyle(fontFamily: IdeDims.uiFont, fontSize: IdeDims.font, color: c.text),
        child: Row(children: [
          // Estado: a trabalhar (roda), app aberta (ponto verde) ou parado.
          SizedBox(
            width: 12,
            height: 12,
            child: ctl.busy
                ? const CircularProgressIndicator(strokeWidth: 2)
                : Center(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: ctl.running ? c.success : c.textFaint, shape: BoxShape.circle),
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          Text(ctl.running ? 'A executar' : ctl.status),
          divider,
          Expanded(
            child: proj == null
                ? Text(tr('Sem projeto aberto'), style: TextStyle(color: c.textMuted))
                : Tooltip(
                    message: proj.file,
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: proj.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        // (nas capturas de ecrã, sem a pasta do projeto)
                        if (!ctl.captureMode) TextSpan(text: '   ${proj.dir}', style: TextStyle(color: c.textMuted)),
                      ]),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
          ),
          for (final s in segments) ...[divider, s],
        ]),
      ),
    );
  }

  // ---- Ecrã de boas-vindas ------------------------------------------------------

  Widget _welcome() {
    final busy = ctl.busy;
    final recent = ctl.settings.recent.take(7).toList();

    final brand = Row(children: [
      const DartRadLogo(size: 44),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('DartRAD IDE'),
              style: TextStyle(fontSize: 22, height: 1.15, fontWeight: FontWeight.w700, color: c.text)),
          Text(tr('IDE visual para apps Flutter'),
              style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: c.accent)),
          const SizedBox(height: 2),
          Text(tr('Formulários ao estilo Delphi, código Dart, apps Flutter'),
              style: TextStyle(fontSize: IdeDims.font, color: c.textMuted)),
        ]),
      ),
    ]);

    Widget heading(String t) => Padding(
          padding: const EdgeInsets.only(left: IdeDims.gap8, bottom: 6),
          child: Text(t.toUpperCase(),
              style: TextStyle(
                  fontSize: IdeDims.fontSmall, fontWeight: FontWeight.w600, letterSpacing: 0.6, color: c.textMuted)),
        );

    final start = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      heading(tr('Começar')),
      _WelcomeAction(
        icon: Icons.note_add_outlined,
        title: tr('Novo projeto'),
        subtitle: tr('Começar com um formulário vazio'),
        shortcut: 'Ctrl+Shift+N',
        primary: true,
        onTap: busy ? null : newProject,
      ),
      _WelcomeAction(
        icon: Icons.view_quilt_outlined,
        title: tr('A partir de modelo'),
        subtitle: tr('Lista, login, loja ou painel, prontos a executar'),
        onTap: busy ? null : newProjectFromTemplate,
      ),
      _WelcomeAction(
        icon: Icons.folder_open_outlined,
        title: tr('Abrir projeto'),
        subtitle: tr('Escolher um ficheiro .radproj'),
        shortcut: 'Ctrl+O',
        onTap: busy ? null : openProject,
      ),
      _WelcomeAction(
        icon: Icons.drive_folder_upload_outlined,
        title: tr('Abrir projeto Flutter'),
        subtitle: tr('Um projeto feito fora do DartRAD'),
        onTap: busy ? null : openFlutterProject,
      ),
      _WelcomeAction(
        icon: Icons.lightbulb_outline,
        title: tr('Projeto de exemplo'),
        subtitle: tr('"Olá DartRAD", já com eventos escritos'),
        onTap: busy ? null : () => newProject(sample: true),
      ),
      _WelcomeAction(
        icon: Icons.widgets_outlined,
        title: tr('Galeria de componentes'),
        subtitle: tr('Todos os componentes num só formulário'),
        onTap: busy ? null : () => newProject(gallery: true),
      ),
    ]);

    final recents = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      heading(tr('Recentes')),
      if (recent.isEmpty)
        IdeHint(tr('Os projetos que abrires aparecem aqui.'),
            padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: IdeDims.gap4)),
      for (final r in recent)
        if (StudioSettings.recentExists(r))
          _WelcomeRecent(path: r, onTap: busy ? null : () => openProject(r))
        else
          _WelcomeRecent(
            path: r,
            missing: true,
            onTap: null,
            onRemove: () => setState(() => ctl.settings.removeRecent(r)),
          ),
    ]);

    final footer = busy
        ? Row(children: [
            const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Text(ctl.status, style: TextStyle(fontSize: IdeDims.font, fontWeight: FontWeight.w600, color: c.text)),
            // O ramo e quantos ficheiros do projeto estão por gravar no git; um clique abre o Commit.
            if (ctl.project != null && !ctl.projectTrusted)
              InkWell(
                key: const ValueKey('git-blocked'),
                onTap: () => showTrustGitDialog(context, ctl),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
                  child: Text(tr('projeto de fora: Git e Code Insight desligados'),
                      style: TextStyle(fontSize: IdeDims.font, color: c.textMuted)),
                ),
              ),
            if (ctl.git case final g? when g.hasRepo)
              InkWell(
                key: const ValueKey('git-status'),
                onTap: () => showCommitDialog(context, ctl),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
                  child: Text(
                    g.unknown
                        ? tr('estado do git por saber')
                        : trf('git: {0} · {1} por gravar', [g.branch ?? '—', g.inside.length]),
                    style: TextStyle(fontSize: IdeDims.font, color: c.textMuted),
                  ),
                ),
              ),
            const SizedBox(width: 10),
            if (ctl.messages.isNotEmpty)
              Expanded(
                child: Text(ctl.messages.last.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.fontSmall, color: c.textMuted)),
              ),
          ])
        : Row(children: [
            Expanded(
              child: Tooltip(
                message: tr('Muda-se em Ferramentas ▸ Opções'),
                child: Text('Flutter: ${ctl.shownPath(ctl.tool.flutterCmd)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted)),
              ),
            ),
            const SizedBox(width: IdeDims.gap16),
            Flexible(
              child: Text(trf('F1 ajuda  ·  F9 executar  ·  F12 formulário/código  ·  versão {0}', [kIdeVersion]),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted)),
            ),
          ]);

    return ColoredBox(
      color: c.workspace,
      child: CustomPaint(
        painter: _DotGridPainter(c.borderStrong.withValues(alpha: 0.45)),
        child: Center(
          child: LayoutBuilder(builder: (context, cons) {
          final wide = cons.maxWidth >= 860;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(IdeDims.gap24),
            child: Container(
              width: wide ? 780 : 420,
              decoration: BoxDecoration(
                color: c.raised,
                borderRadius: BorderRadius.circular(IdeDims.radiusLarge),
                border: Border.all(color: c.border),
                boxShadow: [BoxShadow(blurRadius: 24, color: c.shadow, offset: const Offset(0, 8))],
              ),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Padding(padding: const EdgeInsets.fromLTRB(24, 24, 24, 20), child: brand),
                Divider(height: 1, color: c.line),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: wide
                      ? IntrinsicHeight(
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            SizedBox(width: 330, child: start),
                            Container(
                                width: 1,
                                color: c.line,
                                margin: const EdgeInsets.symmetric(horizontal: IdeDims.gap12)),
                            Expanded(child: recents),
                          ]),
                        )
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          start,
                          const SizedBox(height: IdeDims.gap16),
                          recents,
                        ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    color: c.surfaceAlt,
                    border: Border(top: BorderSide(color: c.line)),
                    borderRadius:
                        BorderRadius.vertical(bottom: Radius.circular(IdeDims.radiusLarge - 1)),
                  ),
                  child: footer,
                ),
              ]),
            ),
          );
          }),
        ),
      ),
    );
  }
}

/// Linha de ação do ecrã de boas-vindas (ícone, título, descrição, atalho).
class _WelcomeAction extends StatelessWidget {
  const _WelcomeAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.shortcut,
    this.primary = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String? shortcut;
  final bool primary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final enabled = onTap != null;
    return IdeHover(
      enabled: enabled,
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      builder: (context, hovered) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        hoverColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 7),
          decoration: BoxDecoration(
            color: hovered ? c.hover : null,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: primary ? c.accent : c.surfaceAlt,
                border: Border.all(color: primary ? c.accent : c.border),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(icon,
                  size: IdeDims.iconTool, color: !enabled ? c.textFaint : (primary ? c.onAccent : c.icon)),
            ),
            const SizedBox(width: IdeDims.gap12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: TextStyle(
                        fontSize: IdeDims.fontLarge,
                        fontWeight: FontWeight.w600,
                        color: enabled ? c.text : c.textFaint)),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: IdeDims.font, color: enabled ? c.textMuted : c.textFaint)),
              ]),
            ),
            if (shortcut != null) _KeyCap(shortcut!),
          ]),
        ),
      ),
    );
  }
}

/// Atalho de teclado desenhado como uma tecla.
class _KeyCap extends StatelessWidget {
  const _KeyCap(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.surfaceAlt,
        border: Border.all(color: c.border),
        borderRadius: BorderRadius.circular(IdeDims.radius),
      ),
      child: Text(text, style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted)),
    );
  }
}

/// Projeto recente: nome em destaque e a pasta por baixo.
class _WelcomeRecent extends StatelessWidget {
  const _WelcomeRecent({required this.path, required this.onTap, this.missing = false, this.onRemove});
  final String path;
  final VoidCallback? onTap;

  /// O projeto já não está no disco (apagado ou movido): aparece esbatido, não se abre e
  /// tem um botão para o tirar da lista.
  final bool missing;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    if (missing) {
      return Padding(
        key: ValueKey('recent-missing-$path'),
        padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 5),
        child: Row(children: [
          Icon(Icons.description_outlined, size: IdeDims.iconTool, color: c.textFaint),
          const SizedBox(width: 10),
          Expanded(
            child: Tooltip(
              message: path,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.basenameWithoutExtension(path),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: c.textFaint)),
                Text(tr('Já não existe nesta pasta'),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textFaint)),
              ]),
            ),
          ),
          IconButton(
            tooltip: tr('Tirar da lista'),
            icon: Icon(Icons.close, size: IdeDims.icon),
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
          ),
        ]),
      );
    }
    return Tooltip(
      message: path,
      child: IdeHover(
        enabled: onTap != null,
        cursor: onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
        builder: (context, hovered) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          hoverColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8, vertical: 5),
            decoration: BoxDecoration(
              color: hovered ? c.hover : null,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(children: [
              Icon(Icons.description_outlined, size: IdeDims.iconTool, color: c.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.basenameWithoutExtension(path),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: IdeDims.fontLarge, fontWeight: FontWeight.w600, color: c.text)),
                  Text(_elideMiddle(p.dirname(path), 58),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: IdeDims.fontSmall, color: c.textMuted)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Encurta um caminho pelo meio: o princípio e o fim são o que interessa.
String _elideMiddle(String s, int max) {
  if (s.length <= max) return s;
  final head = (max * 0.35).floor();
  return '${s.substring(0, head)}…${s.substring(s.length - (max - head - 1))}';
}

/// Grelha de pontos, a mesma do designer de formulários.
class _DotGridPainter extends CustomPainter {
  const _DotGridPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[
      for (var x = 8.0; x < size.width; x += 16)
        for (var y = 8.0; y < size.height; y += 16) Offset(x, y),
    ];
    canvas.drawPoints(
      PointMode.points,
      pts,
      Paint()
        ..color = color
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_DotGridPainter oldDelegate) => oldDelegate.color != color;
}
