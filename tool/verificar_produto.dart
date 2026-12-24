// Prova de compilação dos componentes da frente "Produto 1.0": cria um projeto pelo mesmo
// caminho do IDE (ProjectIO.createProject, com `flutter create`), grava um formulário com
// esses componentes ligados entre si e com eventos, e corre `flutter pub get` e
// `flutter analyze` no projeto gerado.
//
//   dart run tool/verificar_produto.dart [--manter] [--web] [--janela] [--drive]
//
//   --drive   compila para Windows e corre a app três vezes com --dartrad-drive (um guião que
//             passa, um que falha e um inválido; abre uma janela uns segundos de cada vez);
//             depois compila em release e confirma que essa build não leva a automação
//   --manter  não apaga a pasta temporária (para abrir o projeto no DartRAD)
//   --web     compila também para a web (a unidade "window" não a pode estragar)
//   --janela  compila para Windows, corre a app (abre uma janela durante ~8 s) e confirma
//             que o título da janela segue a língua e o Caption (TWindowTitle)
//
// Termina com código 1 se o analisador disser alguma coisa (erro, aviso ou sugestão).
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

/// O formulário de prova: cada componente novo, com as propriedades e os eventos ligados.
CompModel provaForm() => CompModel.fromJson({
  'type': 'TForm',
  'name': 'Form1',
  'props': {'Caption': 'Prova Produto 1.0', 'CaptionKey': 'titulo', 'Width': 520, 'Height': 360},
  'events': {'OnCreate': 'formCreate'},
  'children': [
    {
      'type': 'TWindowTitle',
      'name': 'WindowTitle1',
      'props': {'Left': 360, 'Top': 16},
    },
    {
      'type': 'TTimer',
      'name': 'TimerProva',
      'props': {'Left': 320, 'Top': 16, 'Interval': 2000, 'Enabled': false},
      'events': {'OnTimer': 'timerProvaTimer'},
    },
    {
      'type': 'TPopupMenu',
      'name': 'PopupMenu1',
      'props': {'Left': 440, 'Top': 16},
      'events': {'OnPopup': 'popupMenu1Popup'},
      'children': [
        {
          'type': 'TMenuItem',
          'name': 'MnuCopiar',
          'props': {'Caption': '&Copiar', 'ShortCut': 'Ctrl+K'},
          'events': {'OnClick': 'mnuCopiarClick'},
        },
        {
          'type': 'TMenuItem',
          'name': 'N1',
          'props': {'Caption': '-'},
        },
        {
          'type': 'TMenuItem',
          'name': 'MnuMais',
          'props': {'Caption': 'Mais'},
          'children': [
            {
              'type': 'TMenuItem',
              'name': 'MnuDentro',
              'props': {'Caption': 'Dentro', 'Checked': true},
              'events': {'OnClick': 'mnuCopiarClick'},
            },
          ],
        },
      ],
    },
    {
      'type': 'TColorDialog',
      'name': 'ColorDialog1',
      'props': {'Left': 400, 'Top': 16, 'Color': '#336699', 'Title': 'Cor do painel', 'OkCaption': 'Escolher'},
    },
    {
      'type': 'TButton',
      'name': 'Button2',
      'props': {'Left': 192, 'Top': 16, 'Width': 160, 'Height': 32, 'Caption': 'Cor…'},
      'events': {'OnClick': 'button2Click'},
    },
    {
      'type': 'TButton',
      'name': 'Button1',
      'props': {'Left': 16, 'Top': 16, 'Width': 160, 'Height': 32, 'Caption': 'Menu', 'PopupMenu': 'PopupMenu1'},
      'events': {'OnClick': 'button1Click'},
    },
    {
      'type': 'TPageControl',
      'name': 'PageControl1',
      'props': {'Left': 272, 'Top': 64, 'Width': 232, 'Height': 120},
      'children': [
        {
          'type': 'TTabSheet',
          'name': 'TabSheet1',
          'props': {'Caption': 'Um'},
        },
        {
          'type': 'TTabSheet',
          'name': 'TabSheet2',
          'props': {'Caption': 'Dois'},
          'children': [
            {
              'type': 'TLabel',
              'name': 'LabelDois',
              'props': {'Left': 8, 'Top': 8, 'Width': 160, 'Caption': 'Página dois'},
            },
          ],
        },
      ],
    },
    {
      'type': 'TPanel',
      'name': 'Panel1',
      'props': {'Left': 16, 'Top': 64, 'Width': 240, 'Height': 120, 'PopupMenu': 'PopupMenu1'},
      'children': [
        {
          'type': 'TLabel',
          'name': 'Label1',
          'props': {'Left': 8, 'Top': 8, 'Width': 200, 'Caption': 'Clique direito', 'PopupMenu': 'PopupMenu1'},
        },
      ],
    },
  ],
});

String provaCode() => initialUserUnit('Form1').replaceFirst('{\n}', r'''{
  int passo = 0;

  void formCreate(TComponent sender) {
    label1.popupMenu = popupMenu1;
    // O Caption do formulário tem CaptionKey: o título da janela é a tradução.
    Application.translate = (k) => k == 'titulo'
        ? (Application.locale?.languageCode == 'en' ? 'Prova EN' : 'Prova PT')
        : null;
    // Compilada com --dart-define=PROVA=true, a app muda a língua duas vezes, depois o Caption, e fecha.
    timerProva.enabled = const bool.fromEnvironment('PROVA');
  }

  void timerProvaTimer(TComponent sender) {
    passo++;
    if (passo == 1) Application.locale = const Locale('en');
    if (passo == 2) Application.locale = const Locale('pt');
    if (passo == 3) caption = 'Prova B';
    if (passo == 4) Application.terminate();
  }

  void popupMenu1Popup(TComponent sender) {
    mnuCopiar.enabled = popupMenu1.popupComponent != label1;
  }

  void mnuCopiarClick(TComponent sender) {
    label1.caption = (sender as TMenuItem).caption;
  }

  void button1Click(TComponent sender) {
    popupMenu1.popup(button1.left, button1.top + button1.height);
  }

  Future<void> button2Click(TComponent sender) async {
    colorDialog1.color = panel1.color ?? clWhite;
    if (await colorDialog1.execute()) {
      panel1.color = colorDialog1.color;
    }
  }
}''');

/// Corre o .exe da pasta [dir] e devolve os títulos que a janela dele foi tendo, sem repetir
/// seguidos, até a app fechar (ou 40 s, e aí é terminada).
Future<List<String>> windowTitlesOf(String dir) async {
  final exe = Directory(dir).listSync().whereType<File>().firstWhere((f) => f.path.toLowerCase().endsWith('.exe'));
  final proc = await Process.start(exe.path, const [], workingDirectory: dir);
  var running = true;
  proc.exitCode.then((_) => running = false);
  final seen = <String>[];
  final limit = DateTime.now().add(const Duration(seconds: 40));
  while (running && DateTime.now().isBefore(limit)) {
    final r = await Process.run('powershell', [
      '-NoProfile',
      '-Command',
      '[Console]::OutputEncoding = [Text.Encoding]::UTF8; (Get-Process -Id ${proc.pid} -ErrorAction SilentlyContinue).MainWindowTitle',
    ], stdoutEncoding: const Utf8Codec());
    final t = '${r.stdout}'.trim();
    if (t.isNotEmpty && (seen.isEmpty || seen.last != t)) seen.add(t);
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
  if (running) proc.kill();
  return seen;
}

/// Corre o .exe da pasta [dir] com `--dartrad-drive [script]` e devolve o código de saída
/// (ou -1 se passados 90 s ainda não tiver saído, e aí é terminado).
Future<int> driveExe(String dir, String script) async {
  final exe = Directory(dir).listSync().whereType<File>().firstWhere((f) => f.path.toLowerCase().endsWith('.exe'));
  final proc = await Process.start(exe.path, ['--dartrad-drive', script], workingDirectory: dir);
  proc.stdout.drain<void>();
  proc.stderr.drain<void>();
  return proc.exitCode.timeout(
    const Duration(seconds: 90),
    onTimeout: () {
      proc.kill();
      return -1;
    },
  );
}

Future<void> main(List<String> args) async {
  final keep = args.contains('--manter');
  final dartrad = Directory.current.path;
  final runtimeFile = File(p.join(dartrad, 'lib', 'runtime', 'dartrad.dart'));
  if (!runtimeFile.existsSync()) {
    stderr.writeln('Corre a partir da pasta do DartRAD (falta lib/runtime/dartrad.dart).');
    exit(64);
  }
  final tool = FlutterTool(FlutterTool.detect(null));
  final io = ProjectIO(tool, runtimeFile.readAsStringSync(), unitSources: ProjectIO.unitSourcesFrom(dartrad));
  final temp = Directory.systemTemp.createTempSync('dartrad_produto_');
  stdout.writeln('Flutter: ${tool.flutterCmd}');
  stdout.writeln('Pasta temporária: ${temp.path}');

  var issues = <String>[];
  try {
    final (proj, _) = await io.createProject(
      name: 'ProvaProduto',
      parentDir: temp.path,
      log: (l, err) {
        if (err) stderr.writeln('  $l');
      },
    );
    await io.saveProject(proj, [(root: provaForm(), code: provaCode())]);
    stdout.writeln('Projeto gravado em ${proj.dir}');

    Future<({int code, String output})> flutter(List<String> a) async {
      final out = StringBuffer();
      final code = await tool.exec(a, proj.dir, (l, _) => out.writeln(l));
      return (code: code, output: out.toString());
    }

    final pub = await flutter(['pub', 'get']);
    if (pub.code != 0) {
      issues.add('flutter pub get falhou (código ${pub.code}):\n${pub.output}');
    } else {
      final an = await flutter(['analyze', '--no-pub']);
      issues = [
        for (final l in an.output.split('\n').map((l) => l.trim()))
          if (l.startsWith('error ') || l.startsWith('warning ') || l.startsWith('info ')) l,
      ];
      if (an.code != 0 && issues.isEmpty) issues.add('flutter analyze saiu com código ${an.code}:\n${an.output}');
    }

    // A unidade "window" tem dart:ffi num ficheiro à parte: a web tem de continuar a compilar.
    if (issues.isEmpty && args.contains('--web')) {
      stdout.writeln('flutter build web…');
      final web = await flutter(['build', 'web', '--no-pub']);
      if (web.code != 0) issues.add('flutter build web falhou (código ${web.code}):\n${web.output}');
      stdout.writeln(web.code == 0 ? 'flutter build web: compilou.' : 'flutter build web: falhou.');
    }

    // A app a correr no Windows: o título da janela tem de passar por estes três, por ordem.
    if (issues.isEmpty && args.contains('--janela')) {
      stdout.writeln('flutter build windows --debug…');
      final build = await flutter(['build', 'windows', '--debug', '--no-pub', '--dart-define=PROVA=true']);
      if (build.code != 0) {
        issues.add('flutter build windows falhou (código ${build.code}):\n${build.output}');
      } else {
        final seen = await windowTitlesOf(p.join(proj.dir, 'build', 'windows', 'x64', 'runner', 'Debug'));
        stdout.writeln('Títulos da janela, por ordem: ${seen.join(' → ')}');
        const want = ['Prova PT', 'Prova EN', 'Prova PT', 'Prova B'];
        var at = 0;
        for (final t in seen) {
          if (at < want.length && t == want[at]) at++;
        }
        if (at < want.length) {
          issues.add('O título da janela não passou por ${want.join(' → ')}: vi ${seen.join(' → ')}');
        }
      }
    }
    // A automação (--dartrad-drive) com a app verdadeira: guião que passa, guião que falha e
    // guião inválido, pelos códigos de saída e pelo ficheiro .log; e a build de release sem ela.
    if (issues.isEmpty && args.contains('--drive')) {
      stdout.writeln('flutter build windows --debug…');
      final build = await flutter(['build', 'windows', '--debug', '--no-pub']);
      if (build.code != 0) {
        issues.add('flutter build windows falhou (código ${build.code}):\n${build.output}');
      } else {
        final dir = p.join(proj.dir, 'build', 'windows', 'x64', 'runner', 'Debug');
        final scripts = Directory(p.join(temp.path, 'guioes'))..createSync();
        Future<(int, List<String>)> drive(String name, Object? script) async {
          final file = File(p.join(scripts.path, '$name.json'))
            ..writeAsStringSync(script is String ? script : jsonEncode(script));
          final code = await driveExe(dir, file.path);
          final log = File(p.join(scripts.path, '$name.log'));
          final lines = log.existsSync() ? const LineSplitter().convert(log.readAsStringSync()) : <String>[];
          stdout.writeln('$name.json → código $code\n${lines.map((l) => '    $l').join('\n')}');
          return (code, lines);
        }

        bool isPng(String rel) {
          final f = File(p.join(scripts.path, rel));
          return f.existsSync() && f.lengthSync() > 1000 && f.readAsBytesSync().take(4).join(',') == '137,80,78,71';
        }

        final (okCode, okLines) = await drive('passa', [
          {'waitFor': 'Button2'},
          {
            'expect': {'Form1.caption': 'Prova PT', 'Label1.caption': 'Clique direito'},
          },
          {'click': 'Button2'},
          {'screenshot': 'capturas/cor.png'},
          {'dialog': 'Escolher'},
          {
            'expect': {'Panel1.color': '#FFFFFFFF'},
          },
          {'screenshot': 'ecra.png'},
          // Um separador pelo nome da página, e a mesma janela estreita e larga.
          {'click': 'TabSheet2'},
          {'waitFor': 'LabelDois'},
          {
            'expect': {'PageControl1.activePageIndex': 1},
          },
          {
            'resize': [360, 640],
          },
          {'screenshot': 'estreito.png'},
          {
            'resize': [900, 500],
          },
          {'screenshot': 'largo.png'},
          {'close': true},
        ]);
        if (okCode != 0 || okLines.isEmpty || okLines.last != 'FIM ok') {
          issues.add('O guião que devia passar saiu com código $okCode: ${okLines.join(' | ')}');
        }
        if (!isPng('capturas/cor.png') || !isPng('ecra.png')) issues.add('Faltam as capturas do guião (PNG).');
        // O tamanho das capturas depois de cada resize: a largura da imagem a dividir pela altura.
        for (final (name, w, h) in const [('estreito.png', 360, 640), ('largo.png', 900, 500)]) {
          final f = File(p.join(scripts.path, name));
          if (!isPng(name)) {
            issues.add('Falta a captura $name.');
            continue;
          }
          final b = ByteData.sublistView(f.readAsBytesSync());
          final pw = b.getUint32(16), ph = b.getUint32(20);
          stdout.writeln('$name: $pw × $ph píxeis (pedido $w × $h lógicos)');
          if ((pw / ph - w / h).abs() > 0.02) issues.add('$name tem $pw × $ph, que não é a proporção de $w × $h.');
        }

        final (failCode, failLines) = await drive('falha', [
          {'click': 'Button2'},
          {'click': 'Button1'},
        ]);
        if (failCode != 1 || !failLines.any((l) => l.startsWith('FALHOU 2 click Button1'))) {
          issues.add('O guião que devia falhar no passo 2 saiu com código $failCode: ${failLines.join(' | ')}');
        }
        if (!isPng('falha.falha.png')) issues.add('Falta a captura da falha (falha.falha.png).');

        final (badCode, badLines) = await drive('invalido', [
          {'screenshot': r'C:\fora.png'},
        ]);
        if (badCode != 2 || badLines.length != 1 || !badLines.single.startsWith('INVALIDO')) {
          issues.add('O guião inválido saiu com código $badCode: ${badLines.join(' | ')}');
        }

        stdout.writeln('flutter build windows --release…');
        final rel = await flutter(['build', 'windows', '--release', '--no-pub']);
        final app = File(p.join(proj.dir, 'build', 'windows', 'x64', 'runner', 'Release', 'data', 'app.so'));
        if (rel.code != 0 || !app.existsSync()) {
          issues.add('flutter build windows --release falhou (código ${rel.code}):\n${rel.output}');
        } else {
          final has = latin1.decode(app.readAsBytesSync()).contains('--dartrad-drive');
          stdout.writeln('Build de release: ${has ? 'TEM' : 'não tem'} o texto "--dartrad-drive".');
          if (has) issues.add('A build de release ainda leva o código da automação.');
        }
      }
    }
  } catch (e) {
    issues.add('$e');
  }

  for (final i in issues) {
    stdout.writeln('  $i');
  }
  stdout.writeln(issues.isEmpty ? 'Resultado: sem problemas.' : 'Resultado: ${issues.length} problemas.');
  if (keep) {
    stdout.writeln('O projeto ficou em ${temp.path}');
  } else {
    try {
      temp.deleteSync(recursive: true);
    } catch (_) {
      stdout.writeln('(Não consegui apagar ${temp.path}: apaga-a à mão.)');
    }
  }
  exit(issues.isEmpty ? 0 : 1);
}
