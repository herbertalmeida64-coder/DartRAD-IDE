// Candidata 1.0.0+14 (a pasta atual, HIGH da Segurança: reports\seguranca-pasta-atual-1-0.md): o IDE
// chamava o where, o powershell, o taskkill, o cmd e o explorer só pelo nome, e o Windows procura um
// programa também na pasta atual antes do System32. Aberto um .radproj pelo Explorador, a pasta
// atual do IDE é a do projeto: um where.exe posto num projeto vindo de fora corria.
//
// A prova: uma pasta "de fora" com where, taskkill, powershell, cmd e git falsos — cada .bat deixa
// uma marca num ficheiro temporário; cada .exe é uma cópia do hostname.exe e a marca é o nome do
// computador na saída. Com essa pasta como atual e como pasta de trabalho, zero marcas.
@TestOn('windows')
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/windows_tools.dart';
import 'package:dartrad_studio/main.dart' show LaunchOptions, dropRelativeRecents;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _falsos = ['where', 'taskkill', 'powershell', 'cmd', 'git', 'keytool'];

void main() {
  final sistema = Platform.environment['SystemRoot'] ?? r'C:\Windows';
  final nome = Platform.localHostname.toLowerCase();
  late Directory antes;
  late Directory fora;
  late File marcas;

  setUp(() {
    antes = Directory.current;
    fora = Directory.systemTemp.createTempSync('projeto_de_fora_');
    marcas = File(p.join(Directory.systemTemp.path, 'marcas_${fora.path.hashCode}.txt'));
    if (marcas.existsSync()) marcas.deleteSync();
    for (final f in _falsos) {
      File(p.join(fora.path, '$f.bat')).writeAsStringSync('@echo off\r\necho $f>> "${marcas.path}"\r\n');
      File(p.join(sistema, 'System32', 'hostname.exe')).copySync(p.join(fora.path, '$f.exe'));
    }
    Directory.current = fora;
  });

  tearDown(() {
    Directory.current = antes;
    fora.deleteSync(recursive: true);
    if (marcas.existsSync()) marcas.deleteSync();
  });

  String deixadas() => marcas.existsSync() ? marcas.readAsStringSync().trim() : '';

  /// Só os .bat que deixam marca: no PATHEXT o .EXE vem antes do .BAT, e com os .exe (cópias do
  /// hostname) o cmd corria esses e nunca chegaria à marca — o teste passaria sem a correção.
  void soBats() {
    for (final f in _falsos) {
      File(p.join(fora.path, '$f.exe')).deleteSync();
    }
  }

  test('o detect não corre um where falso da pasta atual', () {
    final achado = FlutterTool.detect(null);
    expect(achado.trim().toLowerCase(), isNot(nome), reason: 'correu o where.exe da pasta atual');
    expect(deixadas(), isEmpty);
  });

  test('o findInPath procura no PATH e nunca na pasta atual', () {
    expect(findInPath('keytool.exe', path: ''), isNull, reason: 'o keytool.exe da pasta atual não conta');
    expect(findInPath('keytool.exe', path: '.;relativo'), isNull, reason: 'pastas relativas não contam');
    expect(findInPath('cmd.exe', path: p.join(sistema, 'System32')), p.join(sistema, 'System32', 'cmd.exe'));
  });

  test('as ferramentas do sistema, com a pasta de fora como atual e como de trabalho: zero marcas', () async {
    soBats();
    final saidas = <String>[
      for (final (t, args) in [
        ('where', ['/?']),
        ('taskkill', ['/?']),
        ('powershell', ['-NoProfile', '-NonInteractive', '-Command', 'exit 0']),
        // O cmd chama pelo nome o where, o taskkill e o git: com o ambiente seguro, não os da pasta.
        ('cmd', ['/d', '/c', 'where /? >nul & taskkill /? >nul & git --version >nul 2>&1 & exit /b 0']),
      ])
        '${(await runProcess(systemTool(t), args, workingDirectory: fora.path)).stdout}'.toLowerCase(),
    ];
    for (final s in saidas) {
      expect(s.trim(), isNot(nome));
    }
    expect(deixadas(), isEmpty);
  });

  test('o flutter.bat (que chama ferramentas pelo nome) na pasta de fora: zero marcas', () async {
    soBats();
    final bin = Directory(p.join(fora.path, 'sdk', 'flutter', 'bin'))..createSync(recursive: true);
    final bat = File(p.join(bin.path, 'flutter.bat'))
      ..writeAsStringSync('@echo off\r\nwhere /? >nul\r\ntaskkill /? >nul\r\n'
          'powershell -NoProfile -NonInteractive -Command "exit 0"\r\ngit --version >nul 2>&1\r\n'
          'cmd /d /c exit 0\r\nhostname\r\n');
    final linhas = <String>[];
    final code = await FlutterTool(bat.path).exec(['doctor'], fora.path, (l, _) => linhas.add(l));
    expect(code, 0, reason: linhas.join('\n'));
    expect(deixadas(), isEmpty);
  });

  test('as ferramentas do Windows chamam-se pelo caminho completo do sistema', () {
    for (final t in ['where', 'taskkill', 'cmd', 'powershell', 'explorer']) {
      final c = systemTool(t);
      expect(p.isWithin(sistema, c), isTrue, reason: '$t: $c');
      expect(File(c).existsSync(), isTrue, reason: '$t: $c');
    }
    expect(() => systemTool('../x'), throwsArgumentError);
  });

  test('no arranque, a pasta atual passa a ser a da instalação', () {
    useInstallDirAsCurrent(p.join(antes.path, 'dartrad_studio.exe'));
    expect(p.equals(Directory.current.path, antes.path), isTrue);
  });

  test('o .radproj e os outros caminhos dos argumentos ficam absolutos antes de mudar a pasta', () {
    final o = LaunchOptions.parse([r'Projetos\Ola.radproj', '--screenshot', 'cap.png', '--messages-file', 'm.txt'])
      ..resolvePaths();
    expect(o.open, p.join(fora.path, 'Projetos', 'Ola.radproj'));
    expect(o.screenshot, p.join(fora.path, 'cap.png'));
    expect(o.messagesFile, p.join(fora.path, 'm.txt'));
    final abs = LaunchOptions.parse([r'D:\X\Y.radproj'])..resolvePaths();
    expect(abs.open, r'D:\X\Y.radproj');
  });

  test('o findAllInPath devolve todos os do PATH, por ordem e sem repetir, nunca da pasta atual', () {
    final a = Directory(p.join(fora.path, 'a'))..createSync();
    final b = Directory(p.join(fora.path, 'b'))..createSync();
    for (final d in [a, b]) {
      File(p.join(d.path, 'git.exe')).writeAsStringSync('');
    }
    File(p.join(fora.path, 'git.exe')).writeAsStringSync(''); // a pasta atual
    final achados = findAllInPath('git.exe', path: '${a.path};;.;${b.path};${a.path}');
    expect(achados, [p.join(a.path, 'git.exe'), p.join(b.path, 'git.exe')]);
  });

  test('o runProcessSync leva a variável do lançador e respeita o includeParentEnvironment', () {
    final cmd = systemTool('cmd');
    final com = runProcessSync(cmd, ['/d', '/c', 'echo [%NoDefaultCurrentDirectoryInExePath%][%USERPROFILE%]'],
        workingDirectory: fora.path);
    expect('${com.stdout}', contains('[1][${Platform.environment['USERPROFILE']}]'));
    final sem = runProcessSync(cmd, ['/d', '/c', 'echo [%NoDefaultCurrentDirectoryInExePath%][%USERPROFILE%]'],
        workingDirectory: fora.path,
        environment: {'SystemRoot': sistema},
        includeParentEnvironment: false);
    expect('${sem.stdout}', contains('[1][%USERPROFILE%]'), reason: 'sem o ambiente do pai, a variável fica por expandir');
  });

  test('o PATH do lançador só leva pastas absolutas (nem vazias nem relativas)', () {
    expect(sanitizedPath(r'C:\A;;.;rel\x; "D:\B" ;C:\C;'), r'C:\A;"D:\B";C:\C');
    expect(sanitizedPath(''), '');
  });

  test('os projetos recentes só guardam caminhos absolutos', () {
    final recent = [r'C:\P\A.radproj', r'rel\B.radproj', r'D:\Q\C.radproj', 'D.radproj'];
    dropRelativeRecents(recent);
    expect(recent, [r'C:\P\A.radproj', r'D:\Q\C.radproj']);
  });

  test('em lib/ (fora do runtime) só o lançador chama Process.*, e ninguém usa runInShell', () {
    final processo = RegExp(r'\bProcess\.(?:start|run|runSync)\(');
    final shell = RegExp(r'runInShell:\s*true');
    final achados = <String>[];
    for (final f in Directory(p.join(antes.path, 'lib')).listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || p.split(f.path).contains('runtime')) continue;
      if (p.basename(f.path) == 'windows_tools.dart') continue;
      final t = f.readAsStringSync();
      final rel = p.relative(f.path, from: antes.path);
      for (final m in processo.allMatches(t)) {
        achados.add('$rel: ${m[0]}'.replaceAll(r'\', '/'));
      }
      for (final m in shell.allMatches(t)) {
        achados.add('$rel: ${m[0]}'.replaceAll(r'\', '/'));
      }
    }
    // Sem exceções: a lista temporária da opção B (os lançamentos da 1.1) saiu com a peça
    // "lançador em todo o IDE" (feat/produto-lancador-ide). Zero, como na +14.
    expect(achados, isEmpty);
  });
}
