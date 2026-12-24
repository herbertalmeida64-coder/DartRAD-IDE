// Modo de captura (--screenshot --dialog <nome>): abre um diálogo do IDE com dados de
// demonstração, para as capturas do lançamento. Só o modo de captura chama isto (a guarda está em
// main.dart, `captureDialogOf`). Os caminhos são neutros: nunca a pasta pessoal nem a do projeto.
import 'dart:async';
import 'dart:io' show Platform, stderr;

import 'package:flutter/material.dart';

import '../assistant/anthropic_client.dart' show CancelToken;

import '../assistant/assistant.dart' show Assistant;
import '../core/android_publish.dart';
import '../core/design_tokens.dart';
import '../core/model.dart' show CompModel;
import '../core/perfil_lala_captura.dart';
import '../ide/controller.dart';
import '../ide/ide_drive.dart' show ideDriveMenu;
import '../l10n/ide_l10n.dart';
import 'code_editor.dart';
import 'dialogs.dart';
import 'form_description_dialog.dart';
import 'menu_designer.dart';
import 'publish_android_dialog.dart';
import 'tokens_dialog.dart';

/// Os diálogos que o modo de captura sabe abrir.
const captureDialogsAll = [
  'fluxograma',
  'descricao',
  'modelos',
  'publicar-android',
  'tema-tokens',
  // As capturas do site (11/12).
  'atualizacoes',
  'editor-menus',
  'lala',
  'code-insight',
];

/// Os do [captureDialogsAll] que não abrem um diálogo: mostram uma parte do IDE (um painel, a lista do editor).
const capturePanels = ['lala', 'code-insight'];

/// Pasta neutra que os diálogos mostram nas capturas.
const _demoDir = r'C:\DartRAD\Projetos';

/// O que a captura ainda espera (a resposta do modelo no `descricao`); null se nada.
Future<void>? _pending;

/// Acaba quando a janela aberta pelo `--dialog` está pronta para a captura: no `descricao`, depois de o modelo
/// responder (o main espera por isto antes de tirar o PNG, com limite).
Future<void> captureReady() => _pending ?? Future<void>.value();

/// Abre o diálogo [name] (um de [captureDialogsAll]) e espera que feche. [assistant]: o do IDE (o painel do
/// LaLa e o gerador da descrição). [generate]: outro gerador (só nos testes).
///
/// Nenhuma resposta do LaLa é inventada aqui: o `descricao` pede-a ao modelo e o `lala` mostra a conversa que
/// o `--ask` teve com ele (o `--ask` acaba antes de o `--dialog` abrir).
Future<void> openCaptureDialog(
  BuildContext context,
  StudioController ctl,
  String name, {
  Assistant? assistant,
  GenerateOnce? generate,
  Map<String, String>? env,
}) async {
  // O LaLa só responde numa captura com um perfil de demonstração (a guarda da ponte e do IDE é a mesma).
  if (name == 'lala' || name == 'descricao') {
    final motivo = motivoPerfilLalaRecusado(env ?? Platform.environment);
    if (motivo != null) {
      stderr.writeln('--dialog $name recusado: $motivo');
      return;
    }
  }
  final proj = ctl.project;
  switch (name) {
    case 'fluxograma':
      final c = ctl.selected ?? ctl.active?.root;
      if (c == null) return;
      final event = c.flows.keys.firstOrNull ?? 'OnClick';
      await ctl.editFlow(c, event);
    case 'descricao':
      // A resposta vem do modelo (o mesmo gerador do IDE), nunca gravada.
      final model = generate ?? assistant?.generateOnce;
      if (model == null) return;
      final done = Completer<void>();
      _pending = done.future;
      Future<String> gen(String system, String user, {void Function(String fullText)? onText, CancelToken? cancel}) async {
        try {
          return await model(system, user, onText: onText, cancel: cancel);
        } finally {
          if (!done.isCompleted) done.complete();
        }
      }

      await showFormFromDescriptionDialog(
        context,
        defaultName: 'FormInscricao',
        existing: proj?.forms ?? const [],
        engine: assistant?.backend.label ?? tr('LaLa (no teu computador)'),
        generate: gen,
        selectedCatalog: assistant?.backend.selectsFormCatalog ?? false,
        localCatalog: assistant?.backend.formCatalogLocal ?? true,
        initialDescription: ideLanguage.value == 'en' ? _descriptionEn : _descriptionPt,
        generateNow: true,
      );
    case 'modelos':
      await showTemplateDialog(context, _demoDir);
    case 'publicar-android':
      await showPublishAndroidDialog(
        context,
        const AndroidPublishDefaults(
          version: AppVersion('1.0.0', 1),
          keystorePath: r'C:\DartRAD\Chaves\upload-keystore.jks',
          alias: 'upload',
          existing: false,
          newKeystorePath: r'C:\DartRAD\Chaves\upload-keystore.jks',
        ),
      );
    case 'tema-tokens':
      if (proj == null) return;
      await showDesignTokensDialog(
        context,
        path: r'C:\DartRAD\Tokens\tema.json',
        current: projectThemeOf(proj),
        read: (_) => _demoTokens,
      );
    case 'atualizacoes':
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(const ValueKey('options-check-updates')));
      await showToolOptions(
        context,
        flutterPath: ctl.shownPath(ctl.tool.flutterCmd),
        language: ctl.settings.language,
        autoUpdates: true,
        onCheckNow: () async {},
      );
    case 'editor-menus':
      // Um menu só da captura: não entra no formulário.
      await showMenuDesigner(context, ctl, _demoMenu());
    case 'lala':
      // Só abre o painel: a conversa é a que o --ask teve com o modelo, sem lhe mexer.
      if (assistant == null) return;
      await ideDriveMenu['assistente:mostrar']?.call();
    case 'code-insight':
      final d = ctl.active;
      if (d == null) return;
      ctl.setView(EditorView.code);
      await WidgetsBinding.instance.endOfFrame;
      final ed = _find<CodeEditorState>();
      if (ed == null) return;
      // O cursor dentro da classe do formulário: a lista mostra o que se pode escrever ali.
      final text = d.code.text;
      final cls = text.indexOf('extends');
      final at = cls < 0 ? 0 : text.indexOf('{', cls) + 1;
      d.code.selection = TextSelection.collapsed(offset: at);
      // Um frame antes de abrir a lista: o editor mostra primeiro a faixa da linha do cursor (abrir as duas
      // no mesmo frame refaz o campo de texto com o scroll ainda preso ao antigo).
      await WidgetsBinding.instance.endOfFrame;
      if (ed.mounted) ed.openSuggestions();
  }
}

/// O primeiro State do tipo [T] no ecrã (a captura não tem o BuildContext dele).
T? _find<T extends State>() {
  T? found;
  void visit(Element e) {
    if (found != null) return;
    if (e is StatefulElement && e.state is T) {
      found = e.state as T;
      return;
    }
    e.visitChildElements(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildElements(visit);
  return found;
}

/// Faz deslizar até ao widget com [key] (a secção das Atualizações, no fundo das Opções).
void _reveal(Key key) {
  BuildContext? found;
  void visit(Element e) {
    if (found != null) return;
    if (e.widget.key == key) {
      found = e;
      return;
    }
    e.visitChildElements(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildElements(visit);
  final c = found;
  if (c != null && c.mounted) Scrollable.ensureVisible(c, alignment: 1);
}

/// O menu de demonstração do editor de menus.
CompModel _demoMenu() {
  final en = ideLanguage.value == 'en';
  var n = 0;
  CompModel item(String caption, [List<CompModel>? sub, String? shortCut]) => CompModel(
    type: 'TMenuItem',
    name: 'MenuItem${++n}',
    props: {'Caption': caption, 'ShortCut': ?shortCut},
    children: sub,
  );
  return CompModel(
    type: 'TMainMenu',
    name: 'MainMenu1',
    children: [
      item(en ? 'File' : 'Ficheiro', [
        item(en ? 'New' : 'Novo', null, 'Ctrl+N'),
        item(en ? 'Open…' : 'Abrir…', null, 'Ctrl+O'),
        item(en ? 'Save' : 'Guardar', null, 'Ctrl+S'),
        item('-'),
        item(en ? 'Exit' : 'Sair'),
      ]),
      item(en ? 'Edit' : 'Editar', [
        item(en ? 'Copy' : 'Copiar', null, 'Ctrl+C'),
        item(en ? 'Paste' : 'Colar', null, 'Ctrl+V'),
      ]),
      item(en ? 'Help' : 'Ajuda', [item(en ? 'About…' : 'Sobre…')]),
    ],
  );
}

const _descriptionPt =
    'Formulário de contacto: título, campos de nome, email e mensagem, e um botão Enviar que confirma que o email '
    'tem @.';
const _descriptionEn =
    'Contact form: a title, name, email and message fields, and a Send button that checks the email has an @. '
    'All texts in English.';

const _demoTokens = '''
{
  "color": {
    "primary": {"\$type": "color", "\$value": "#2E5BBA"},
    "secondary": {"\$type": "color", "\$value": "#00897B"},
    "tertiary": {"\$type": "color", "\$value": "#F4A300"},
    "error": {"\$type": "color", "\$value": "#C62828"}
  },
  "font": {"body": {"\$type": "fontFamily", "\$value": "Roboto"}}
}''';
