// Gravação atómica de todas as gravações do IDE (decisão do Líder, 08/12, depois da Segurança): uma
// falha a meio deixa o ficheiro de antes; não sobra temporário; o BOM e o \r\n mantêm-se; um ficheiro
// só de leitura dá um erro claro.
import 'dart:io';

import 'package:dartrad_studio/core/android_publish.dart';
import 'package:dartrad_studio/core/atomic_write.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/project_files.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('gravacao_atomica_'));
  tearDown(() {
    for (final f in dir.listSync().whereType<File>()) {
      Process.runSync('attrib', ['-R', f.path]);
    }
    dir.deleteSync(recursive: true);
  });

  List<String> temporarios() => [
    for (final e in dir.listSync())
      if (e.path.endsWith('.tmp')) p.basename(e.path),
  ];

  test('uma falha a meio deixa o ficheiro de antes e não sobra temporário', () {
    final f = File(p.join(dir.path, 'a.dart'))..writeAsStringSync('antes\n');
    expect(
      () => writeTextAtomic(f.path, 'depois\n', beforeRename: () => throw const FileSystemException('disco cheio')),
      throwsA(isA<FileSystemException>()),
    );
    expect(f.readAsStringSync(), 'antes\n');
    expect(temporarios(), isEmpty);
  });

  test('grava por cima e não sobra temporário; um ficheiro novo também se cria', () {
    final f = File(p.join(dir.path, 'a.dart'))..writeAsStringSync('antes\n');
    writeTextAtomic(f.path, 'depois\n');
    expect(f.readAsStringSync(), 'depois\n');
    final novo = File(p.join(dir.path, 'novo.dart'));
    novo.writeTextAtomicSync('novo\n');
    expect(novo.readAsStringSync(), 'novo\n');
    expect(temporarios(), isEmpty);
  });

  test('o BOM e o \\r\\n mantêm-se (pelo separador de ficheiros, como o IDE grava)', () {
    final f = File(p.join(dir.path, 'win.dart'))
      ..writeAsBytesSync([0xEF, 0xBB, 0xBF, ...'linha 1\r\nlinha 2\r\n'.codeUnits]);
    final doc = FileDoc.read(f.path);
    doc.code.text = '${doc.code.text}linha 3\n';
    doc.save(dir.path);
    final bytes = f.readAsBytesSync();
    expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF], reason: 'o BOM fica');
    final text = String.fromCharCodes(bytes.sublist(3));
    expect(text, 'linha 1\r\nlinha 2\r\nlinha 3\r\n', reason: 'o fim de linha do ficheiro fica');
    expect(temporarios(), isEmpty);
  });

  test('um ficheiro só de leitura dá um erro claro e fica como estava', () {
    final f = File(p.join(dir.path, 'ro.dart'))..writeAsStringSync('antes\n');
    final ro = Process.runSync('attrib', ['+R', f.path]);
    if (ro.exitCode != 0) return;
    expect(
      () => writeTextAtomic(f.path, 'depois\n'),
      throwsA(isA<FileSystemException>().having((e) => e.message, 'message', allOf(contains('ro.dart'), contains('só de leitura')))),
    );
    expect(f.readAsStringSync(), 'antes\n');
    expect(temporarios(), isEmpty);
  });

  test('2.ª ordem, ponto 1: o .gitignore da assinatura deixa fora os temporários do key.properties', () {
    expect(signingGitignoreEntries(dir.path, p.join(dir.path, '..', 'k.jks')), contains('/android/.*.tmp'));
  });

  test('2.ª ordem, ponto 1: ao abrir, apagam-se só os nossos temporários esquecidos (fora de build e .dart_tool)', () {
    final android = Directory(p.join(dir.path, 'android'))..createSync();
    final nosso = File(p.join(android.path, '.key.properties.1234_56789.tmp'))..writeAsStringSync('storePassword=x');
    final alheio = File(p.join(android.path, 'outro.tmp'))..writeAsStringSync('x');
    final build = Directory(p.join(dir.path, 'build'))..createSync();
    final noBuild = File(p.join(build.path, '.a.dart.1_2.tmp'))..writeAsStringSync('x');
    expect(removeAtomicTemps(dir.path), 1);
    expect(nosso.existsSync(), isFalse);
    expect(alheio.existsSync(), isTrue);
    expect(noBuild.existsSync(), isTrue);
  });

  test('2.ª ordem, ponto 2: com o ficheiro aberto sem partilha por outro programa, erro claro, original intacto, por gravar', () async {
    if (!Platform.isWindows) return;
    final f = File(p.join(dir.path, 'preso.dart'))..writeAsStringSync('antes\n');
    final doc = FileDoc.read(f.path); // o separador já estava aberto
    // Outro programa (como um antivírus) abre o ficheiro sem partilha durante 3 s.
    final ps = await Process.start('powershell', [
      '-NoProfile',
      '-Command',
      "\$s = [IO.File]::Open('${f.path}', 'Open', 'Read', 'None'); 'aberto'; Start-Sleep -Seconds 3; \$s.Close()",
    ]);
    final lines = ps.stdout.transform(const SystemEncoding().decoder).asBroadcastStream();
    await lines.firstWhere((l) => l.contains('aberto')).timeout(const Duration(seconds: 20));
    doc.code.text = 'depois\n';
    expect(
      () => doc.save(dir.path),
      throwsA(isA<FileSystemException>().having((e) => e.message, 'message', allOf(contains('preso.dart'), contains('outro programa')))),
    );
    expect(doc.dirty, isTrue, reason: 'o editor continua por gravar: nada se perde');
    expect(doc.code.text, 'depois\n');
    await ps.exitCode;
    expect(f.readAsStringSync(), 'antes\n');
    expect(temporarios(), isEmpty);
    doc.save(dir.path); // com o ficheiro livre, grava
    expect(f.readAsStringSync(), 'depois\n');
  });

  test('2.ª ordem, ponto 3: uma ligação simbólica grava-se no alvo e continua ligação', () {
    final alvo = File(p.join(dir.path, 'alvo.dart'))..writeAsStringSync('antes\n');
    final link = Link(p.join(dir.path, 'ligacao.dart'));
    try {
      link.createSync(alvo.path);
    } on FileSystemException {
      return; // o Windows sem o modo de programador não deixa criar ligações simbólicas
    }
    writeTextAtomic(link.path, 'depois\n');
    expect(FileSystemEntity.isLinkSync(link.path), isTrue, reason: 'a ligação fica');
    expect(alvo.readAsStringSync(), 'depois\n');
    expect(temporarios(), isEmpty);
  });

  test('3.ª ordem: um lib/rad que é junção para fora recusa a gravação do projeto e a pasta de fora fica', () async {
    if (!Platform.isWindows) return;
    final fora = Directory.systemTemp.createTempSync('gravacao_fora_');
    addTearDown(() => fora.deleteSync(recursive: true));
    final antes = File(p.join(fora.path, 'dartrad.dart'))..writeAsStringSync('// de fora\n');
    final proj = Directory(p.join(dir.path, 'App'))..createSync();
    Directory(p.join(proj.path, 'lib', 'forms')).createSync(recursive: true);
    final r = Process.runSync('cmd', ['/c', 'mklink', '/J', p.join(proj.path, 'lib', 'rad'), fora.path]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    addTearDown(() => Directory(p.join(proj.path, 'lib', 'rad')).deleteSync());
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final rp = RadProject(dir: proj.path, name: 'App', forms: ['Form1'], mainForm: 'Form1');
    await expectLater(
      io.saveProject(rp, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]),
      throwsA(isA<FileSystemException>().having((e) => e.message, 'message', contains('fora da pasta do projeto'))),
    );
    expect(antes.readAsStringSync(), '// de fora\n');
    expect(fora.listSync().map((e) => p.basename(e.path)), ['dartrad.dart'], reason: 'nada se escreveu lá fora');
  });

  test('3.ª ordem: uma ligação para dentro do projeto grava no alvo e mantém-se', () {
    if (!Platform.isWindows) return;
    final proj = Directory(p.join(dir.path, 'App'))..createSync();
    final real = Directory(p.join(proj.path, 'partilha'))..createSync();
    final alvo = File(p.join(real.path, 'a.dart'))..writeAsStringSync('antes\n');
    final j = p.join(proj.path, 'atalho');
    final r = Process.runSync('cmd', ['/c', 'mklink', '/J', j, real.path]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    addTearDown(() => Directory(j).deleteSync());
    File(p.join(j, 'a.dart')).writeProjectText(proj.path, 'depois\n');
    expect(alvo.readAsStringSync(), 'depois\n');
    expect(FileSystemEntity.typeSync(j, followLinks: false), FileSystemEntityType.link, reason: 'a junção mantém-se');
  });

  /// Uma pasta "de fora" vazia e um projeto Flutter cujo lib/rad é uma junção para ela.
  ({Directory fora, Directory proj}) hostil() {
    final fora = Directory.systemTemp.createTempSync('gravacao_fora_');
    addTearDown(() => fora.deleteSync(recursive: true));
    final proj = Directory(p.join(dir.path, 'App'))..createSync();
    File(p.join(proj.path, 'pubspec.yaml')).writeAsStringSync(
      'name: app\n\ndependencies:\n  flutter:\n    sdk: flutter\n\nflutter:\n  uses-material-design: true\n',
    );
    File(p.join(proj.path, 'lib', 'main.dart'))
      ..createSync(recursive: true)
      ..writeAsStringSync('void main() {}\n');
    final rad = p.join(proj.path, 'lib', 'rad');
    final r = Process.runSync('cmd', ['/c', 'mklink', '/J', rad, fora.path]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    addTearDown(() {
      if (Directory(rad).existsSync()) Directory(rad).deleteSync();
    });
    return (fora: fora, proj: proj);
  }

  final recusada = throwsA(isA<FileSystemException>().having((e) => e.message, 'message', contains('fora da pasta do projeto')));

  test('4.ª ordem: ADOTAR uma pasta Flutter com lib/rad como junção para fora é recusado e a pasta de fora fica vazia', () async {
    if (!Platform.isWindows) return;
    final h = hostil();
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    await expectLater(io.adoptProject(h.proj.path), recusada);
    expect(h.fora.listSync(), isEmpty, reason: 'nada se escreveu lá fora');
  });

  test('4.ª ordem: CRIAR um projeto cujo lib/rad sai do projeto é recusado e a pasta de fora fica vazia', () async {
    if (!Platform.isWindows) return;
    final fora = Directory.systemTemp.createTempSync('gravacao_fora_');
    addTearDown(() => fora.deleteSync(recursive: true));
    final io = ProjectIO(_JuncaoFlutter(fora.path), '// runtime');
    await expectLater(io.createProject(name: 'App', parentDir: dir.path, log: (_, _) {}), recusada);
    expect(fora.listSync(), isEmpty, reason: 'nada se escreveu lá fora');
    final rad = Directory(p.join(dir.path, 'App', 'lib', 'rad'));
    if (rad.existsSync()) rad.deleteSync();
  });

  test('4.ª ordem: ABRIR um projeto com lib/rad como junção para fora não escreve lá fora', () async {
    if (!Platform.isWindows) return;
    final h = hostil();
    File(p.join(h.proj.path, 'App.radproj')).writeAsStringSync('{"name": "App", "forms": [], "mainForm": ""}');
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    try {
      await io.openProject(p.join(h.proj.path, 'App.radproj'));
    } on Object {
      // um .radproj mínimo pode não abrir; o que conta é não escrever lá fora
    }
    expect(h.fora.listSync(), isEmpty);
  });
}

/// Um flutter falso cujo `create` deixa o lib/rad como junção para [fora] (um modelo hostil).
class _JuncaoFlutter extends FlutterTool {
  _JuncaoFlutter(this.fora) : super('flutter');
  final String fora;

  @override
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    final pkg = args[args.indexOf('--project-name') + 1];
    File(p.join(cwd, 'pubspec.yaml'))
      ..createSync(recursive: true)
      ..writeAsStringSync('name: $pkg\n\ndependencies:\n  flutter:\n    sdk: flutter\n\nflutter:\n  uses-material-design: true\n');
    final runner = File(p.join(cwd, 'windows', 'runner', 'main.cpp'))..parent.createSync(recursive: true);
    runner.writeAsStringSync('Win32Window::Size size(1280, 720);\nwindow.Create(L"$pkg", origin, size);\n');
    Directory(p.join(cwd, 'lib')).createSync(recursive: true);
    Process.runSync('cmd', ['/c', 'mklink', '/J', p.join(cwd, 'lib', 'rad'), fora]);
    return 0;
  }
}
