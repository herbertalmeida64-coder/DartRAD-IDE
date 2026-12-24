// Prova, numa app Windows a correr, o menu no clique de um botão (DropDownMenu, Icon nos
// itens, click da automação num item de um menu aberto) e o formulário em modo de diálogo
// (DialogAutoHeight, com conteúdo curto e comprido).
//
//   dart run tool/provar_menu_dialogo.dart <pasta de saída>
//
// Cria um projeto DartRAD pequeno na pasta de saída, compila-o para Windows (debug) e
// condu-lo com --dartrad-drive. As capturas e os .log ficam em <pasta de saída>/guioes.
// Não usa a rede: `flutter create --offline` e `flutter pub get --offline`.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

import 'verificar_produto.dart' show driveExe;

Map<String, Object?> _label(String name, int top, String caption) => {
  'type': 'TLabel',
  'name': name,
  'props': {'Left': 16, 'Top': top, 'Width': 300, 'Caption': caption},
};

Map<String, Object?> _button(String name, int left, int top, String caption, {String? menu}) => {
  'type': 'TButton',
  'name': name,
  'props': {'Left': left, 'Top': top, 'Width': 110, 'Height': 36, 'Caption': caption, 'DropDownMenu': ?menu},
  'events': {'OnClick': '${name[0].toLowerCase()}${name.substring(1)}Click'},
};

CompModel _form1() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'Form1',
  'props': {'Caption': 'Prova do menu e do diálogo', 'Width': 520, 'Height': 400},
  'children': [
    {
      'type': 'TPopupMenu',
      'name': 'PopupMenu1',
      'props': {'Left': 440, 'Top': 16},
      'children': [
        {
          'type': 'TMenuItem',
          'name': 'miEditar',
          'props': {'Caption': 'Editar', 'Icon': 'edit'},
          'events': {'OnClick': 'miEditarClick'},
        },
        {
          'type': 'TMenuItem',
          'name': 'miApagar',
          'props': {'Caption': 'Apagar', 'Icon': 'delete'},
          'events': {'OnClick': 'miApagarClick'},
        },
        {
          'type': 'TMenuItem',
          'name': 'miSemIcone',
          'props': {'Caption': 'Sem ícone'},
        },
      ],
    },
    {
      'type': 'TButton',
      'name': 'Button1',
      'props': {'Left': 16, 'Top': 16, 'Width': 110, 'Height': 36, 'Caption': 'Mais', 'DropDownMenu': 'PopupMenu1'},
    },
    {
      'type': 'TIconButton',
      'name': 'IconButton1',
      'props': {'Left': 300, 'Top': 10, 'Width': 48, 'Height': 48, 'Icon': 'more_vert', 'Hint': 'Opções', 'DropDownMenu': 'PopupMenu1'},
    },
    _label('Label1', 70, 'nada'),
    _button('BtnCurto', 16, 110, 'Curto'),
    _button('BtnComprido', 140, 110, 'Comprido'),
    _label('LblCurto', 160, '-'),
    _label('LblCurtoOk', 185, '-'),
    _label('LblComprido', 215, '-'),
    _label('LblCompridoOk', 240, '-'),
  ],
});

/// Um diálogo como um AlertDialog: corpo que flui ao meio, botões em baixo à direita.
CompModel _dialog(String name, String caption, String close, {int lines = 0}) => CompModel.fromJson({
  'type': 'TForm',
  'name': name,
  'props': {'Caption': caption, 'Width': 320, 'Height': 500, 'DialogAutoHeight': true},
  'events': {'OnCreate': 'formCreate'},
  'children': [
    {
      'type': 'TFlowPanel',
      'name': 'Body$name',
      'props': {'Align': 'alClient', 'Padding': 24, 'Gap': 8},
      'children': [
        for (var i = 0; i < lines; i++)
          {
            'type': 'TLabel',
            'name': 'Linha$name$i',
            'props': {'Width': 200, 'Caption': 'Linha $i'},
          },
      ],
    },
    {
      'type': 'TFlowPanel',
      'name': 'Actions$name',
      'props': {
        'Align': 'alBottom',
        'Top': 440,
        'Height': 60,
        'Direction': 'fdRow',
        'Justify': 'fjEnd',
        'Padding': 8,
        'Gap': 8,
      },
      'children': [
        {
          'type': 'TButton',
          'name': close,
          'props': {'Width': 90, 'Height': 36, 'Caption': 'Fechar'},
          'events': {'OnClick': '${close[0].toLowerCase()}${close.substring(1)}Click'},
        },
      ],
    },
  ],
});

String _form1Code() => initialUserUnit('Form1')
    .replaceFirst("import '${unitName('Form1')}.g.dart';", '''import '${unitName('Form1')}.g.dart';
import '${unitName('FormCurto')}.dart';
import '${unitName('FormComprido')}.dart';''')
    .replaceFirst('{\n}', r'''{
  void miEditarClick(TComponent sender) {
    label1.caption = 'Editar';
  }

  void miApagarClick(TComponent sender) {
    label1.caption = 'Apagar';
  }

  Future<void> btnCurtoClick(TComponent sender) async {
    final h = await TFormCurto().showModal();
    lblCurto.caption = 'curto: $h';
    lblCurtoOk.caption = h is int && h > 100 && h < 300 ? 'sim' : 'nao';
  }

  Future<void> btnCompridoClick(TComponent sender) async {
    final win = MediaQuery.sizeOf(context).height.round();
    final h = await TFormComprido().showModal();
    lblComprido.caption = 'comprido: $h de $win';
    lblCompridoOk.caption = h is int && h > 300 && h <= win ? 'sim' : 'nao';
  }
}''');

/// O botão de fechar devolve a altura que o diálogo tem no ecrã.
String _dialogCode(String name, String close, {int extra = 0}) => initialUserUnit(name).replaceFirst(
  '{\n}',
  '''{
  void formCreate(TComponent sender) {
    for (var i = 0; i < $extra; i++) {
      ${fieldName('Body$name')}.add(
        TLabel()
          ..caption = 'Linha \${i + 2}'
          ..setBounds(0, 0, 200, 20),
      );
    }
  }

  void ${close[0].toLowerCase()}${close.substring(1)}Click(TComponent sender) {
    final box = context.findRenderObject() as RenderBox;
    close(box.size.height.round());
  }
}''',
);

Future<void> main(List<String> args) async {
  if (args.isEmpty) {
    stderr.writeln('Uso: dart run tool/provar_menu_dialogo.dart <pasta de saída>');
    exit(64);
  }
  final out = Directory(args.first)..createSync(recursive: true);
  final dartrad = Directory.current.path;
  final runtimeFile = File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart'));
  final tool = FlutterTool(FlutterTool.detect(null));
  final io = ProjectIO(tool, runtimeFile.readAsStringSync(), unitSources: ProjectIO.unitSourcesFrom(dartrad));
  final dir = p.join(out.path, 'ProvaMenu');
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
        packageNameFor('ProvaMenu'),
        '--org',
        'com.dartrad',
        '.',
      ]) !=
      0) {
    exit(1);
  }
  final t = File(p.join(dir, 'test', 'widget_test.dart'));
  if (t.existsSync()) t.deleteSync();
  final proj = RadProject(
    dir: dir,
    name: 'ProvaMenu',
    forms: ['Form1', 'FormCurto', 'FormComprido'],
    mainForm: 'Form1',
  );
  await io.saveProject(proj, [
    (root: _form1(), code: _form1Code()),
    (root: _dialog('FormCurto', 'Apagar o estudo?', 'BtnFecharCurto', lines: 2), code: _dialogCode('FormCurto', 'BtnFecharCurto')),
    (
      root: _dialog('FormComprido', 'Termos', 'BtnFecharComprido', lines: 2),
      code: _dialogCode('FormComprido', 'BtnFecharComprido', extra: 58),
    ),
  ]);
  if (await flutter(['pub', 'get', '--offline']) != 0) exit(1);
  if (await flutter(['analyze', '--no-pub']) != 0) exit(1);
  if (await flutter(['build', 'windows', '--debug', '--no-pub']) != 0) exit(1);

  final exeDir = p.join(dir, 'build', 'windows', 'x64', 'runner', 'Debug');
  final scripts = Directory(p.join(out.path, 'guioes'))..createSync();
  Future<int> drive(String name, Object script) async {
    final file = File(p.join(scripts.path, '$name.json'))..writeAsStringSync(jsonEncode(script));
    final code = await driveExe(exeDir, file.path);
    final log = File(p.join(scripts.path, '$name.log'));
    stdout.writeln('$name.json → código $code');
    if (log.existsSync()) stdout.writeln(log.readAsStringSync());
    return code;
  }

  final ok = await drive('prova', [
    {'waitFor': 'Button1'},
    {'screenshot': '0_inicio.png'},
    // O botão com DropDownMenu: o menu abre por baixo dele; o item toca-se pelo nome.
    {'click': 'Button1'},
    {'waitFor': 'miEditar'},
    {'screenshot': '1_menu_botao.png'},
    {'click': 'miEditar'},
    {
      'expect': {'Label1.caption': 'Editar'},
    },
    {'click': 'IconButton1'},
    {'waitFor': 'miApagar'},
    {'screenshot': '2_menu_icone.png'},
    {'click': 'miApagar'},
    {
      'expect': {'Label1.caption': 'Apagar'},
    },
    // O diálogo curto: a altura é a do conteúdo (a app mede-a ao fechar).
    {'click': 'BtnCurto'},
    {'waitFor': 'BtnFecharCurto'},
    {'screenshot': '3_dialogo_curto.png'},
    {'click': 'BtnFecharCurto'},
    {
      'expect': {'LblCurtoOk.caption': 'sim'},
    },
    // O comprido: para na altura da janela e o botão continua à vista (o toque chega-lhe).
    {'click': 'BtnComprido'},
    {'waitFor': 'BtnFecharComprido'},
    {'screenshot': '4_dialogo_comprido.png'},
    {'click': 'BtnFecharComprido'},
    {
      'expect': {'LblCompridoOk.caption': 'sim'},
    },
    {'screenshot': '5_fim.png'},
    {'close': true},
  ]);
  // Com o menu fechado, o item não está no ecrã: o passo falha.
  final closed = await drive('menu_fechado', [
    {'waitFor': 'Button1'},
    {'click': 'miEditar', 'timeout': 500},
  ]);
  stdout.writeln(ok == 0 && closed == 1 ? 'PROVA: passou.' : 'PROVA: FALHOU (prova $ok, menu fechado $closed).');
  exit(ok == 0 && closed == 1 ? 0 : 1);
}
