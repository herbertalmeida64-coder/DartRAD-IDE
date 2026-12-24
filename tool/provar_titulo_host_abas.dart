// Prova, numa app Windows a correr, o que só tinha sido visto em testes de widget: o título grande
// (TForm.LargeTitle, ltLarge e ltMedium, aberto, a meio e fechado), o TWidgetHost com dois filhos
// dentro de um TScrollBox, a faixa das abas do TPageControl (TabBarHeight, margens, TabBarMargin,
// TabBarMaxWidth) a 400 e a 1280 px, e a TImage com HideWhenEmpty. Depois muda para o tema claro e
// volta a ver o título grande (desta vez deslizado com a roda do rato), o host e as abas. O último
// formulário tem as variantes do TListTile (linha, caixa, interruptor, rádios em grupo).
//
//   dart run tool/provar_titulo_host_abas.dart <pasta de saída>
//
// Cria um projeto DartRAD pequeno na pasta de saída, compila-o para Windows (debug) e condu-lo
// com --dartrad-drive. As capturas e o .log ficam em <pasta de saída>/guioes.
// Não usa a rede: `flutter create --offline` e `flutter pub get --offline`.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

import 'verificar_produto.dart' show driveExe;

String _lower(String s) => '${s[0].toLowerCase()}${s.substring(1)}';

Map<String, Object?> _label(String name, String caption, {String align = 'alNone', int height = 20}) => {
  'type': 'TLabel',
  'name': name,
  'props': {'Width': 300, 'Height': height, 'Caption': caption, 'Align': align},
};

Map<String, Object?> _button(String name, String caption, {int left = 16, int top = 16, int width = 110}) => {
  'type': 'TButton',
  'name': name,
  'props': {'Left': left, 'Top': top, 'Width': width, 'Height': 36, 'Caption': caption},
  'events': {'OnClick': '${_lower(name)}Click'},
};

/// Uma barra de botões em baixo (fora do que desliza).
Map<String, Object?> _bar(String name, List<Map<String, Object?>> buttons) => {
  'type': 'TFlowPanel',
  'name': name,
  'props': {'Align': 'alBottom', 'Top': 9000, 'Height': 56, 'Direction': 'fdRow', 'Padding': 8, 'Gap': 8},
  'children': buttons,
};

const _forms = ['FormGrande', 'FormMedio', 'FormFilhos', 'FormAbas', 'FormImagem', 'FormLinhas'];

CompModel _form1() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'Form1',
  'props': {'Caption': 'Prova: título, host, abas e imagem', 'Width': 520, 'Height': 400},
  'children': [
    for (final (i, f) in _forms.indexed) _button('Btn$f', f.substring(4), top: 16 + i * 48, width: 140),
    _button('BtnClaro', 'Tema claro', top: 16 + _forms.length * 48, width: 140),
  ],
});

String _form1Code() => initialUserUnit('Form1')
    .replaceFirst(
      "import '${unitName('Form1')}.g.dart';",
      ["import '${unitName('Form1')}.g.dart';", for (final f in _forms) "import '${unitName(f)}.dart';"].join('\n'),
    )
    .replaceFirst('{\n}', '''{
${[for (final f in _forms) '  void btn${f}Click(TComponent sender) => ${formClassName(f)}().show();'].join('\n')}
  void btnClaroClick(TComponent sender) => Application.themeMode = TThemeMode.tmLight;
}''');

/// Formulário com título grande e um TScrollBox comprido; a barra de baixo desliza-o.
CompModel _titleForm(String name, String kind, String caption) => CompModel.fromJson({
  'type': 'TForm',
  'name': name,
  'props': {'Caption': caption, 'Width': 480, 'Height': 400, 'LargeTitle': kind},
  'children': [
    {
      'type': 'TScrollBox',
      'name': 'Box$name',
      'props': {'Align': 'alClient', 'Padding': 16, 'Gap': 8},
      'children': [for (var i = 0; i < 40; i++) _label('L$name$i', 'Linha $i do conteúdo que desliza')],
    },
    _bar('Bar$name', [
      _button('Meio$name', 'Meio'),
      _button('Fundo$name', 'Fundo'),
      _button('Topo$name', 'Topo'),
      _button('Voltar$name', 'Voltar'),
    ]),
  ],
});

/// Leva o que desliza na vertical para [y] (como se o utilizador arrastasse).
String _jumpCode = '''
  void _jump(double y) {
    void visit(Element e) {
      if (e is StatefulElement && e.state is ScrollableState) {
        final p = (e.state as ScrollableState).position;
        if (p.axis == Axis.vertical) p.jumpTo(y.clamp(0.0, p.maxScrollExtent));
      }
      e.visitChildren(visit);
    }

    (context as Element).visitChildren(visit);
  }
''';

String _titleCode(String name, double middle) => initialUserUnit(name).replaceFirst('{\n}', '''{
$_jumpCode
  void meio${name}Click(TComponent sender) => _jump($middle);
  void fundo${name}Click(TComponent sender) => _jump(400);
  void topo${name}Click(TComponent sender) => _jump(0);
  void voltar${name}Click(TComponent sender) => close();
}''');

CompModel _hostForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'FormFilhos',
  'props': {'Caption': 'TWidgetHost com dois filhos', 'Width': 480, 'Height': 400},
  'children': [
    {
      'type': 'TScrollBox',
      'name': 'BoxHost',
      'props': {'Align': 'alClient', 'Padding': 16, 'Gap': 8},
      'children': [
        _label('LblAntes', 'Antes do host'),
        {
          'type': 'TWidgetHost',
          'name': 'Host1',
          'props': {
            'Width': 320,
            'Height': 240,
            'AutoSize': true,
            'WidgetCode': 'Card(child: Padding(padding: const EdgeInsets.all(12), child: child))',
          },
          'children': [
            _label('LblFilho1', 'Filho 1: um TLabel dentro do Card'),
            _button('BtnFilho2', 'Filho 2', width: 140),
          ],
        },
        _label('LblDepois', 'Depois do host'),
      ],
    },
    _bar('BarHost', [_button('VoltarHost', 'Voltar')]),
  ],
});

String _hostCode() => initialUserUnit('FormFilhos').replaceFirst('{\n}', '''{
  void btnFilho2Click(TComponent sender) => lblFilho1.caption = 'Filho 1: o Filho 2 foi tocado';
  void voltarHostClick(TComponent sender) => close();
}''');

CompModel _tabsForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'FormAbas',
  'props': {'Caption': 'Faixa das abas', 'Width': 480, 'Height': 400},
  'children': [
    {
      'type': 'TPageControl',
      'name': 'Pages',
      'props': {
        'Align': 'alClient',
        'TabBarHeight': 40,
        'TabBarMarginTop': 12,
        'TabBarMarginBottom': 10,
        'TabBarMargin': 20,
        'TabBarMaxWidth': 552,
        'TabsFill': true,
      },
      'children': [
        {
          'type': 'TTabSheet',
          'name': 'TabHinos',
          'props': {'Caption': 'Hinos'},
          'children': [_label('LblHinos', 'Página dos hinos (começa aos 62 + 2 px)', align: 'alTop')],
        },
        {
          'type': 'TTabSheet',
          'name': 'TabCanticos',
          'props': {'Caption': 'Cânticos'},
          'children': [_label('LblCanticos', 'Página dos cânticos', align: 'alTop')],
        },
      ],
    },
    _bar('BarAbas', [_button('VoltarAbas', 'Voltar')]),
  ],
});

String _tabsCode() => initialUserUnit('FormAbas').replaceFirst('{\n}', '''{
  void voltarAbasClick(TComponent sender) => close();
}''');

Map<String, Object?> _image(String name, {String picture = '', bool hide = false}) => {
  'type': 'TImage',
  'name': name,
  'props': {'Width': 200, 'Height': 100, 'Picture': picture, 'HideWhenEmpty': hide, 'Color': 'clSilver'},
};

CompModel _imageForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'FormImagem',
  'props': {'Caption': 'TImage com HideWhenEmpty', 'Width': 480, 'Height': 400},
  'children': [
    {
      'type': 'TFlowPanel',
      'name': 'Coluna',
      'props': {'Align': 'alClient', 'Padding': 16, 'Gap': 8},
      'children': [
        _label('LblA', 'A: a seguir, TImage sem imagem com HideWhenEmpty (não ocupa espaço)'),
        _image('ImgEscondida', hide: true),
        _label('LblB', 'B: a seguir, TImage sem imagem e sem HideWhenEmpty (ocupa 100 px)'),
        _image('ImgNormal'),
        _label('LblC', 'C: a seguir, TImage com um recurso que falta e HideWhenEmpty'),
        _image('ImgFalha', picture: 'assets/nao_existe.png', hide: true),
        _label('LblD', 'D: fim'),
      ],
    },
    _bar('BarImagem', [_button('VoltarImagem', 'Voltar')]),
  ],
});

String _imageCode() => initialUserUnit('FormImagem').replaceFirst('{\n}', '''{
  void voltarImagemClick(TComponent sender) => close();
}''');

Map<String, Object?> _tile(String name, Map<String, Object?> props, {List<String> events = const []}) => {
  'type': 'TListTile',
  'name': name,
  'props': {'Width': 320, 'Height': 56, ...props},
  'events': {for (final e in events) e: '${_lower(name)}${e.substring(2)}'},
};

CompModel _tilesForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'FormLinhas',
  'props': {'Caption': 'TListTile', 'Width': 480, 'Height': 400},
  'children': [
    {
      'type': 'TScrollBox',
      'name': 'BoxLinhas',
      'props': {'Align': 'alClient', 'Padding': 0, 'Gap': 0},
      'children': [
        _tile('TileUma', {'Caption': 'Uma linha (56 px)', 'TrailingIcon': 'chevron_right'}, events: ['OnClick']),
        _tile('TileDuas', {
          'Caption': 'Notificações',
          'Subtitle': 'Duas linhas, com ícone (72 px)',
          'Icon': 'notifications',
          'TrailingText': '4',
        }),
        _tile(
          'TileCaixa',
          {
            'Caption': 'Lembrar-me',
            'Subtitle': 'Caixa no fim, ícone no início',
            'Icon': 'lock',
            'Control': 'tcCheckBox',
          },
          events: ['OnChange'],
        ),
        _tile('TileInterruptor', {'Caption': 'Modo escuro', 'Control': 'tcSwitch', 'Checked': true}),
        _tile('TileRadPt', {'Caption': 'Português', 'Control': 'tcRadio', 'GroupName': 'lingua', 'Checked': true}),
        _tile('TileRadEn', {'Caption': 'English', 'Control': 'tcRadio', 'GroupName': 'lingua'}),
        _tile('TileTres', {
          'Caption': 'Três linhas (88 px)',
          'Subtitle': 'Um subtítulo comprido que pode ocupar duas linhas quando a linha é de três, como no Flutter',
          'ThreeLine': true,
        }),
        _label('LblLinhas', '-'),
      ],
    },
    _bar('BarLinhas', [_button('VoltarLinhas', 'Voltar')]),
  ],
});

String _tilesCode() => initialUserUnit('FormLinhas').replaceFirst('{\n}', '''{
  void tileUmaClick(TComponent sender) => lblLinhas.caption = 'uma: tocada';
  void tileCaixaChange(TComponent sender) => lblLinhas.caption = 'caixa: \${tileCaixa.checked}';
  void voltarLinhasClick(TComponent sender) => close();
}''');

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('Uso: dart run tool/provar_titulo_host_abas.dart <pasta de saída>');
    exit(64);
  }
  final out = Directory(args.first)..createSync(recursive: true);
  final dartrad = Directory.current.path;
  final runtimeFile = File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart'));
  final tool = FlutterTool(FlutterTool.detect(null));
  final io = ProjectIO(tool, runtimeFile.readAsStringSync(), unitSources: ProjectIO.unitSourcesFrom(dartrad));
  final dir = p.join(out.path, 'ProvaTitulo');
  if (Directory(dir).existsSync()) Directory(dir).deleteSync(recursive: true);
  Directory(dir).createSync();

  Future<int> flutter(List<String> a) async {
    stdout.writeln('> flutter ${a.join(' ')}');
    final sb = StringBuffer();
    final code = await tool.exec(a, dir, (l, _) => sb.writeln(l));
    if (code != 0) stdout.writeln(sb);
    return code;
  }

  if (await flutter([
        'create',
        '--offline',
        '--platforms=windows',
        '--project-name',
        packageNameFor('ProvaTitulo'),
        '--org',
        'com.dartrad',
        '.',
      ]) !=
      0) {
    exit(1);
  }
  final t = File(p.join(dir, 'test', 'widget_test.dart'));
  if (t.existsSync()) t.deleteSync();
  final proj = RadProject(dir: dir, name: 'ProvaTitulo', forms: ['Form1', ..._forms], mainForm: 'Form1');
  await io.saveProject(proj, [
    (root: _form1(), code: _form1Code()),
    (root: _titleForm('FormGrande', 'ltLarge', 'Estudos bíblicos'), code: _titleCode('FormGrande', 44)),
    (root: _titleForm('FormMedio', 'ltMedium', 'Agenda'), code: _titleCode('FormMedio', 24)),
    (root: _hostForm(), code: _hostCode()),
    (root: _tabsForm(), code: _tabsCode()),
    (root: _imageForm(), code: _imageCode()),
    (root: _tilesForm(), code: _tilesCode()),
  ]);
  if (await flutter(['pub', 'get', '--offline']) != 0) exit(1);
  if (await flutter(['analyze', '--no-pub']) != 0) exit(1);
  if (await flutter(['build', 'windows', '--debug', '--no-pub']) != 0) exit(1);

  final exeDir = p.join(dir, 'build', 'windows', 'x64', 'runner', 'Debug');
  final scripts = Directory(p.join(out.path, 'guioes'))..createSync();
  final file = File(p.join(scripts.path, 'prova.json'))
    ..writeAsStringSync(
      jsonEncode({
        'timeout': 180000,
        'steps': [
          {
            'resize': [480, 720],
          },
          {'waitFor': 'BtnFormGrande'},
          // Título grande: aberto, a meio (44 de 88 px) e fechado.
          {'click': 'BtnFormGrande'},
          {'waitFor': 'MeioFormGrande'},
          {'screenshot': 'titulo_grande_1_aberto.png'},
          {'click': 'MeioFormGrande'},
          {'wait': 700},
          {'screenshot': 'titulo_grande_2_a_meio.png'},
          {'click': 'FundoFormGrande'},
          {'wait': 700},
          {'screenshot': 'titulo_grande_3_fechado.png'},
          {'click': 'TopoFormGrande'},
          {'wait': 700},
          {'screenshot': 'titulo_grande_4_de_volta_ao_topo.png'},
          {'click': 'VoltarFormGrande'},
          // Título médio: aberto e fechado.
          {'waitFor': 'BtnFormMedio'},
          {'click': 'BtnFormMedio'},
          {'waitFor': 'MeioFormMedio'},
          {'screenshot': 'titulo_medio_1_aberto.png'},
          {'click': 'FundoFormMedio'},
          {'wait': 700},
          {'screenshot': 'titulo_medio_2_fechado.png'},
          {'click': 'VoltarFormMedio'},
          // Host com dois filhos num TScrollBox; o botão filho responde.
          {'waitFor': 'BtnFormFilhos'},
          {'click': 'BtnFormFilhos'},
          {'waitFor': 'BtnFilho2'},
          {'screenshot': 'host_1_dois_filhos_no_card.png'},
          {'click': 'BtnFilho2'},
          {
            'expect': {'LblFilho1.caption': 'Filho 1: o Filho 2 foi tocado'},
          },
          {'screenshot': 'host_2_filho_tocado.png'},
          {'click': 'VoltarHost'},
          // Faixa das abas a 400 e a 1280 px.
          {'waitFor': 'BtnFormAbas'},
          {'click': 'BtnFormAbas'},
          {'waitFor': 'VoltarAbas'},
          {
            'resize': [400, 720],
          },
          {'screenshot': 'abas_1_a_400px.png'},
          {
            'resize': [1280, 720],
          },
          {'screenshot': 'abas_2_a_1280px.png'},
          {
            'resize': [480, 720],
          },
          {'click': 'VoltarAbas'},
          // TImage com HideWhenEmpty.
          {'waitFor': 'BtnFormImagem'},
          {'click': 'BtnFormImagem'},
          {'waitFor': 'VoltarImagem'},
          {'wait': 700},
          {'screenshot': 'imagem_hide_when_empty.png'},
          {'click': 'VoltarImagem'},
          // TListTile: as variantes; os toques mudam o estado e correm os eventos.
          {'waitFor': 'BtnFormLinhas'},
          {'click': 'BtnFormLinhas'},
          {'waitFor': 'VoltarLinhas'},
          {'screenshot': 'linhas_1_variantes.png'},
          {'click': 'TileUma'},
          {
            'expect': {'LblLinhas.caption': 'uma: tocada'},
          },
          {'click': 'TileCaixa'},
          {
            'expect': {'TileCaixa.checked': true, 'LblLinhas.caption': 'caixa: true'},
          },
          {'click': 'TileInterruptor'},
          {
            'expect': {'TileInterruptor.checked': false},
          },
          {'click': 'TileRadEn'},
          {
            'expect': {'TileRadEn.checked': true, 'TileRadPt.checked': false},
          },
          {'screenshot': 'linhas_2_depois_dos_toques.png'},
          {'click': 'VoltarLinhas'},
          // Tema claro; o título grande deslizado com a roda do rato (sobre a lista).
          {'waitFor': 'BtnClaro'},
          {'click': 'BtnClaro'},
          {'wait': 500},
          {'click': 'BtnFormGrande'},
          {'waitFor': 'MeioFormGrande'},
          {'screenshot': 'claro_titulo_grande_1_aberto.png'},
          {
            'scroll': {'LFormGrande5': 44},
          },
          {'wait': 700},
          {'screenshot': 'claro_titulo_grande_2_a_meio_roda.png'},
          {
            'scroll': {'LFormGrande8': 400},
          },
          {'wait': 700},
          {'screenshot': 'claro_titulo_grande_3_fechado_roda.png'},
          {
            'scroll': {'LFormGrande20': -2000},
          },
          {'wait': 700},
          {'screenshot': 'claro_titulo_grande_4_topo_roda.png'},
          {'click': 'VoltarFormGrande'},
          {'waitFor': 'BtnFormFilhos'},
          {'click': 'BtnFormFilhos'},
          {'waitFor': 'BtnFilho2'},
          {'screenshot': 'claro_host_dois_filhos.png'},
          {'click': 'VoltarHost'},
          {'waitFor': 'BtnFormAbas'},
          {'click': 'BtnFormAbas'},
          {'waitFor': 'VoltarAbas'},
          {'screenshot': 'claro_abas_480px.png'},
          {'click': 'VoltarAbas'},
          {'waitFor': 'BtnFormImagem'},
          {'click': 'BtnFormImagem'},
          {'waitFor': 'VoltarImagem'},
          {'wait': 700},
          {'screenshot': 'claro_imagem_hide_when_empty.png'},
          {'click': 'VoltarImagem'},
          {'waitFor': 'BtnFormLinhas'},
          {'click': 'BtnFormLinhas'},
          {'waitFor': 'VoltarLinhas'},
          {'screenshot': 'claro_linhas.png'},
          {'close': true},
        ],
      }),
    );
  final code = await driveExe(exeDir, file.path);
  final log = File(p.join(scripts.path, 'prova.log'));
  stdout.writeln('prova.json → código $code');
  if (log.existsSync()) stdout.writeln(log.readAsStringSync());
  stdout.writeln(code == 0 ? 'PROVA: passou.' : 'PROVA: FALHOU ($code).');
  exit(code == 0 ? 0 : 1);
}
