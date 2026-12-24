// Gera as capturas de ecrã da revisão de design (Docs/design/capturas-2026-12-04).
//
// Não corre na suite normal: só com a variável DARTRAD_CAPTURAS, que é o sufixo
// dos ficheiros ("antes", "depois"…). DARTRAD_CAPTURAS_LANG=en tira-as em inglês.
//
//   $env:DARTRAD_CAPTURAS = 'depois'; flutter test test/capturas_design_test.dart
//
// Usa as fontes verdadeiras do Windows (Segoe UI, Consolas) e a dos ícones Material,
// para as imagens saírem como no IDE e não com os quadrados dos testes.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartrad_studio/assistant/anthropic_client.dart' show CancelToken;
import 'package:dartrad_studio/core/android_publish.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flow.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/dialogs.dart';
import 'package:dartrad_studio/ui/flow_editor.dart';
import 'package:dartrad_studio/ui/form_description_dialog.dart';
import 'package:dartrad_studio/ui/inspector.dart';
import 'package:dartrad_studio/ui/publish_android_dialog.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:dartrad_studio/ui/tokens_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

final _suffix = Platform.environment['DARTRAD_CAPTURAS'];
final _lang = Platform.environment['DARTRAD_CAPTURAS_LANG'] ?? 'pt';
const _outDir = 'Docs/design/capturas-2026-12-04';
final _boundary = GlobalKey();

Future<void> _loadFonts() async {
  const win = r'C:\Windows\Fonts';
  final flutterRoot = Platform.environment['FLUTTER_ROOT'] ?? r'C:\Users\exemplo\flutter';
  final families = {
    'Segoe UI': ['$win\\segoeui.ttf', '$win\\seguisb.ttf', '$win\\segoeuib.ttf'],
    'Consolas': ['$win\\consola.ttf', '$win\\consolab.ttf'],
    // A fonte do exemplo de tokens não está instalada: no IDE cai na do sistema.
    'Inter': ['$win\\segoeui.ttf', '$win\\seguisb.ttf', '$win\\segoeuib.ttf'],
    'MaterialIcons': ['$flutterRoot\\bin\\cache\\artifacts\\material_fonts\\materialicons-regular.otf'],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      final file = File(f);
      if (file.existsSync()) loader.addFont(file.readAsBytes().then((b) => ByteData.view(b.buffer)));
    }
    await loader.load();
  }
}

/// A aplicação de teste: o tema do IDE e uma moldura de onde se tira a imagem.
Widget _app({required bool dark, required Widget home}) {
  ideDarkMode.setMode(dark ? 'dark' : 'light');
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ideTheme(dark: dark),
    builder: (context, child) => RepaintBoundary(key: _boundary, child: child!),
    home: home,
  );
}

void _size(WidgetTester tester, Size s) {
  tester.view.physicalSize = s;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Grava a imagem do ecrã (ou só de [crop]) em Docs/design/….
Future<void> _shot(WidgetTester tester, String name, {required bool dark, Rect? crop}) async {
  final ro = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundary));
  final file = '$_outDir/$name-$_suffix${_lang == 'pt' ? '' : '-$_lang'}${dark ? '-escuro' : ''}.png';
  await tester.runAsync(() async {
    // ignore: invalid_use_of_protected_member
    final layer = ro.layer! as OffsetLayer;
    final img = await layer.toImage(crop ?? (Offset.zero & ro.size));
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File(file)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// Um fundo neutro com um diálogo aberto por [open].
Future<void> _dialog(
  WidgetTester tester, {
  required bool dark,
  required Size size,
  required void Function(BuildContext context) open,
}) async {
  _size(tester, size);
  late BuildContext ctx;
  await tester.pumpWidget(
    _app(
      dark: dark,
      home: Builder(
        builder: (c) {
          ctx = c;
          return ColoredBox(color: IdeColors.of(c).workspace, child: const SizedBox.expand());
        },
      ),
    ),
  );
  open(ctx);
  await tester.pumpAndSettle();
}

CompModel _flowForm() {
  final f = newFormModel('FormCliente');
  f.children.addAll([
    CompModel(type: 'TEdit', name: 'EditEmail'),
    CompModel(type: 'TLabel', name: 'LabelEstado'),
    CompModel(type: 'TCheckBox', name: 'CheckAceito'),
    CompModel(type: 'TButton', name: 'BtnGravar'),
    CompModel(type: 'TMemTable', name: 'TabClientes'),
    CompModel(type: 'TRESTRequest', name: 'PedidoGravar'),
  ]);
  for (final c in f.children) {
    c.parent = f;
  }
  return f;
}

EventFlow _flow() => EventFlow([
  FlowStep('validate', {'comp': 'EditEmail', 'rule': 'email', 'message': flowText('Email inválido')}),
  FlowStep(
    'if',
    {'left': 'checkAceito.checked', 'op': 'falso'},
    [
      FlowStep('message', {'text': flowText('Aceita os termos, {editEmail.text}')}),
      FlowStep('stop'),
    ],
  ),
  FlowStep(
    'confirm',
    {'title': flowText('Gravar'), 'text': flowText('Gravar o cliente?')},
    [
      FlowStep('set', {'comp': 'LabelEstado', 'prop': 'Caption', 'value': flowText('A gravar…')}),
      FlowStep('dataset', {'comp': 'TabClientes', 'op': 'post'}),
      FlowStep(
        'rest',
        {'comp': 'PedidoGravar'},
        [
          FlowStep('snackbar', {'text': flowText('Gravado')}),
        ],
        [
          FlowStep('message', {'text': flowExpr("'Erro: \${pedidoGravar.lastError}'")}),
        ],
      ),
    ],
  ),
]);

Future<void> _openFlow(WidgetTester tester, {required bool dark, required Size size, required EventFlow flow}) {
  final f = _flowForm();
  return _dialog(
    tester,
    dark: dark,
    size: size,
    open: (c) => showFlowEditor(
      c,
      form: f,
      comp: f.find('BtnGravar')!,
      event: 'OnClick',
      flow: flow,
      forms: const ['FormCliente', 'FormLista'],
      handler: 'btnGravarClick',
    ),
  );
}

const _formAnswer = r'''
```json
{
  "caption": "Inscrição",
  "componentes": [
    {"tipo": "TScrollBox", "nome": "ScrollCorpo", "propriedades": {"Align": "alClient"}, "filhos": [
      {"tipo": "TLabel", "nome": "LabelTitulo", "propriedades": {"Caption": "Inscrição no retiro", "Font.Size": 20, "Font.Bold": true}},
      {"tipo": "TEdit", "nome": "EditNome", "propriedades": {"TextHint": "Nome"}},
      {"tipo": "TEdit", "nome": "EditEmail", "propriedades": {"TextHint": "Email", "KeyboardType": "ktEmail"}},
      {"tipo": "TComboBox", "nome": "ComboPessoas", "propriedades": {"Items": ["1", "2", "3"], "Label": "Pessoas"}},
      {"tipo": "TSwitch", "nome": "SwitchTransporte", "propriedades": {"Caption": "Preciso de transporte"}},
      {"tipo": "TGrafico", "nome": "Grafico1"},
      {"tipo": "TButton", "nome": "BtnInscrever", "propriedades": {"Caption": "Inscrever", "Cor": "azul"}}
    ]}
  ],
  "eventos": [
    {"componente": "BtnInscrever", "evento": "OnClick", "codigo": "if (!editEmail.text.contains('@')) {\n  editEmail.errorText = 'Email inválido';\n  return;\n}\nshowSnackBar('Inscrito');"}
  ]
}
```''';

/// O formulário das capturas do IDE: dados (página Data) e os componentes novos.
CompModel _dataForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'FormLojas',
  'props': {'Caption': 'Lojas', 'Width': 640, 'Height': 470},
  'children': [
    {
      'type': 'TCarousel',
      'name': 'Carousel1',
      'props': {
        'Left': 16,
        'Top': 16,
        'Width': 296,
        'Height': 150,
        'Items': ['Promoções', 'Novidades', 'Lojas'],
      },
    },
    {
      'type': 'TChart',
      'name': 'Chart1',
      'props': {
        'Left': 328,
        'Top': 16,
        'Width': 296,
        'Height': 150,
        'Title': 'Vendas',
        'Values': ['Jan=12', 'Fev=18', 'Mar=9', 'Abr=22'],
      },
    },
    {
      'type': 'TMapView',
      'name': 'MapView1',
      'props': {'Left': 16, 'Top': 182, 'Width': 296, 'Height': 196, 'DataSource': 'FonteLojas'},
    },
    {
      'type': 'TDBListView',
      'name': 'ListaLojas',
      'props': {'Left': 328, 'Top': 182, 'Width': 296, 'Height': 132, 'DataSource': 'FonteLojas', 'TitleField': 'nome'},
    },
    {
      'type': 'TDBEdit',
      'name': 'EditNome',
      'props': {'Left': 328, 'Top': 326, 'Width': 152, 'Height': 28, 'DataSource': 'FonteLojas', 'DataField': 'nome'},
    },
    {
      'type': 'TSegmentedButton',
      'name': 'Vista',
      'props': {
        'Left': 328,
        'Top': 366,
        'Width': 200,
        'Height': 36,
        'Items': ['Mapa', 'Lista'],
        'Icons': ['map', 'list'],
      },
    },
    {
      'type': 'TButton',
      'name': 'BtnAtualizar',
      'props': {'Left': 576, 'Top': 326, 'Width': 48, 'Height': 30, 'Caption': '', 'Icon': 'refresh'},
    },
    {
      'type': 'TMemTable',
      'name': 'TabLojas',
      'props': {'Left': 16, 'Top': 392},
    },
    {
      'type': 'TDataSource',
      'name': 'FonteLojas',
      'props': {'Left': 56, 'Top': 392, 'DataSet': 'TabLojas'},
    },
    {
      'type': 'TRESTClient',
      'name': 'ClienteApi',
      'props': {'Left': 96, 'Top': 392},
    },
    {
      'type': 'TRESTRequest',
      'name': 'PedidoLojas',
      'props': {'Left': 136, 'Top': 392, 'Client': 'ClienteApi'},
    },
  ],
});

StudioController _ideCtl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  ctl.loadInMemory(RadProject(dir: '.', name: 'Lojas', forms: ['FormLojas'], mainForm: 'FormLojas'), [
    (root: _dataForm(), code: initialUserUnit('FormLojas')),
  ]);
  return ctl;
}

/// Uma captura: corre como no Windows (letra, barras de deslocamento) e com sombras a sério.
void _capture(String name, Future<void> Function(WidgetTester tester) body) => testWidgets(name, (tester) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  debugDisableShadows = false; // nos testes as sombras são traços pretos
  try {
    await body(tester);
  } finally {
    debugDisableShadows = true;
    debugDefaultTargetPlatformOverride = null;
  }
});

void main() {
  if (_suffix == null || _suffix!.isEmpty) {
    test('capturas de design (só com DARTRAD_CAPTURAS)', () {}, skip: 'define DARTRAD_CAPTURAS=antes|depois');
    return;
  }

  setUpAll(() async {
    await _loadFonts();
    ideLanguage.value = _lang;
  });
  tearDownAll(() {
    ideLanguage.value = 'pt';
    ideDarkMode.setMode('light');
  });

  for (final dark in [false, true]) {
    final mode = dark ? 'escuro' : 'claro';

    _capture('fluxograma ($mode)', (tester) async {
      await _openFlow(tester, dark: dark, size: const Size(1280, 800), flow: _flow());
      await tester.tap(find.text(tr('Condição (Se…)')).last);
      await tester.pumpAndSettle();
      await _shot(tester, 'fluxo', dark: dark);
    });

    _capture('fluxograma vazio ($mode)', (tester) async {
      await _openFlow(tester, dark: dark, size: const Size(1280, 800), flow: EventFlow());
      await _shot(tester, 'fluxo-vazio', dark: dark);
    });

    _capture('publicar para Android ($mode)', (tester) async {
      await _dialog(
        tester,
        dark: dark,
        size: const Size(720, 860),
        open: (c) => showPublishAndroidDialog(
          c,
          const AndroidPublishDefaults(
            version: AppVersion('1.4.0', 9),
            keystorePath: r'C:\Users\ana\keystores\lojas-upload-keystore.jks',
            alias: 'upload',
            existing: false,
            newKeystorePath: r'C:\Users\ana\keystores\lojas-upload-keystore.jks',
          ),
        ),
      );
      await tester.tap(find.text(tr('Publicar')));
      await tester.pumpAndSettle();
      await _shot(tester, 'publicar', dark: dark);
    });

    _capture('boas-vindas ($mode)', (tester) async {
      _size(tester, const Size(1280, 800));
      final settings = StudioSettings()
        ..recent.addAll([
          r'C:\Users\ana\Documents\DartRAD\Lojas\Lojas.radproj',
          r'C:\Users\ana\Documents\DartRAD\Inscricoes\Inscricoes.radproj',
          r'C:\Users\ana\Documents\DartRAD\Clientes\Aplicacao de gestao de clientes\GestaoClientes.radproj',
        ]);
      final ctl = StudioController(settings: settings, runtimeSource: '');
      await tester.pumpWidget(
        _app(
          dark: dark,
          home: StudioPage(ctl: ctl),
        ),
      );
      await tester.pumpAndSettle();
      await _shot(tester, 'boas-vindas', dark: dark);
    });

    _capture('IDE com a página Data ($mode)', (tester) async {
      _size(tester, const Size(1440, 900));
      final ctl = _ideCtl();
      await tester.pumpWidget(
        _app(
          dark: dark,
          home: StudioPage(ctl: ctl),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Data'));
      ctl.select(ctl.active!.root.find('MapView1'));
      await tester.pumpAndSettle();
      await _shot(tester, 'ide-dados', dark: dark);
    });
  }

  _capture('fluxograma numa janela pequena', (tester) async {
    await _openFlow(tester, dark: false, size: const Size(900, 600), flow: _flow());
    await tester.tap(find.text(tr('Validar campo')).last);
    await tester.pumpAndSettle();
    await _shot(tester, 'fluxo-pequeno', dark: false);
  });

  _capture('formulário a partir de descrição', (tester) async {
    Future<String> fake(String system, String user, {void Function(String)? onText, CancelToken? cancel}) async {
      onText?.call('{"caption": ');
      return _formAnswer;
    }

    await _dialog(
      tester,
      dark: false,
      size: const Size(820, 860),
      open: (c) => showFormFromDescriptionDialog(
        c,
        defaultName: 'FormInscricao',
        existing: const ['Form1'],
        engine: 'LaLa',
        generate: fake,
      ),
    );
    await _shot(tester, 'descricao-inicio', dark: false);
    await tester.enterText(
      find.byKey(const ValueKey('descricao')),
      'Ecrã de inscrição no retiro: nome, email, número de pessoas, um interruptor '
      '"preciso de transporte" e um botão Inscrever que valida o email.',
    );
    await tester.pump();
    await tester.tap(find.text(tr('Gerar')));
    await tester.pumpAndSettle();
    await _shot(tester, 'descricao', dark: false);
  });

  _capture('importar tema (design tokens)', (tester) async {
    await _dialog(
      tester,
      dark: false,
      size: const Size(900, 720),
      open: (c) => showDesignTokensDialog(
        c,
        path: 'test/fixtures/tokens/tokens-studio.json',
        current: (
          seedColor: '',
          secondaryColor: '',
          tertiaryColor: '',
          errorColor: '',
          fontFamily: '',
          themeMode: 'system',
        ),
        fonts: const ['Inter'],
      ),
    );
    await _shot(tester, 'tokens', dark: false);
  });

  _capture('novo projeto a partir de modelo', (tester) async {
    await _dialog(
      tester,
      dark: false,
      size: const Size(720, 820),
      open: (c) => showTemplateDialog(c, r'C:\Users\ana\Documents\DartRAD'),
    );
    await _shot(tester, 'modelo', dark: false);
  });

  _capture('inspetor: referência a componente, ícones e eventos', (tester) async {
    _size(tester, const Size(1440, 900));
    final ctl = _ideCtl();
    final btn = ctl.active!.root.find('BtnAtualizar')!;
    ctl.setFlow(
      btn,
      'OnClick',
      EventFlow([
        FlowStep('rest', {'comp': 'PedidoLojas'}),
      ]),
    );
    await tester.pumpWidget(_app(dark: false, home: StudioPage(ctl: ctl)));
    ctl.select(ctl.active!.root.find('MapView1'));
    await tester.pumpAndSettle();
    final r = tester.getRect(find.byType(ObjectInspector));
    await _shot(tester, 'inspetor-componente', dark: false, crop: r);

    ctl.select(ctl.active!.root.find('Vista'));
    await tester.pumpAndSettle();
    await _shot(tester, 'inspetor-icones', dark: false, crop: r);

    // O editor da propriedade Icons: a linha fica ativa com um clique e Enter abre-o.
    await tester.tap(find.text('Icons'));
    await tester.pump(const Duration(milliseconds: 400)); // o clique espera pelo possível duplo clique
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    const center = Offset(720, 450);
    await _shot(tester, 'icones-editor', dark: false, crop: Rect.fromCenter(center: center, width: 620, height: 520));
    await tester.tap(find.text(tr('Cancelar')));
    await tester.pumpAndSettle();

    // A lista de uma propriedade que aponta para outro componente (DataSource).
    ctl.select(ctl.active!.root.find('MapView1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('FonteLojas').last);
    await tester.pumpAndSettle();
    await _shot(
      tester,
      'inspetor-componente-lista',
      dark: false,
      crop: r.inflate(0).expandToInclude(r.shift(const Offset(60, 0))),
    );
    await tester.tapAt(const Offset(900, 500));
    await tester.pumpAndSettle();

    ctl.select(btn);
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('Eventos')));
    await tester.pumpAndSettle();
    await _shot(tester, 'inspetor-eventos', dark: false, crop: r);
  });
}
