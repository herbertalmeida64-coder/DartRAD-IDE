// Chamadas à ferramenta `flutter` (criar, compilar, executar com hot reload).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'job_kill.dart';
import 'run_target.dart';
import 'windows_tools.dart';

typedef LineSink = void Function(String line, bool isError);

class FlutterTool {
  FlutterTool(this.flutterCmd);

  String flutterCmd;
  Process? _run;
  bool get isRunning => _run != null;

  /// Se a última pré-visualização ficou presa ao IDE (Job Object): false fora do Windows ou se o
  /// Windows recusou, e aí só o Parar e o tempo limite a fecham.
  bool previewBound = false;

  /// O job da pré-visualização a correr (Windows): o Parar mata a árvore toda por ele.
  JobSession? get previewJob => _job;
  JobSession? _job;

  /// O ambiente das chamadas ao flutter. Com o Git portátil que o setup instala ao lado do
  /// DartRAD (`<pasta>\git\cmd`), esse Git entra no PATH: o Flutter precisa dele.
  static Map<String, String> get _env {
    final env = {'FLUTTER_SUPPRESS_ANALYTICS': 'true', 'NO_COLOR': '1', 'CI': 'false'};
    if (Platform.isWindows) {
      // O flutter.bat corre com a pasta do projeto como atual e chama o git (e outros) só pelo
      // nome: com isto, nem o cmd nem o Windows procuram programas na pasta atual, e um git.bat
      // posto num projeto vindo de fora não corre (candidata 1.0.0+14).
      env['NoDefaultCurrentDirectoryInExePath'] = '1';
      // E o PATH só com pastas absolutas (as ferramentas do Flutter procuram nele por conta
      // própria, sem a variável de cima: ver sanitizedPath).
      final path = sanitizedPath(Platform.environment['PATH'] ?? '');
      final git = p.join(p.dirname(Platform.resolvedExecutable), 'git', 'cmd');
      env['PATH'] = Directory(git).existsSync() ? '$git;$path' : path;
    }
    return env;
  }

  Future<void> _pipe(Process proc, LineSink onLine) async {
    final a = proc.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((l) => onLine(repairWindowsVersionLine(l), false))
        .asFuture<void>();
    final b = proc.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen((l) => onLine(repairWindowsVersionLine(l), true))
        .asFuture<void>();
    await Future.wait([a, b]);
  }

  /// O único sítio que lança o Flutter (create, pub get, run, build, test, doctor, analyze,
  /// devices). Sem `runInShell`: com ele o Dart fazia `cmd /c "…\flutter.bat" … "um arg"`, e
  /// com mais de duas aspas o `cmd /c` tira a primeira e a última — o caminho da instalação por
  /// omissão (`C:\VBC SoftSuite\…`) ficava cortado no espaço ("'C:\VBC' não é reconhecido…",
  /// 2.ª verificação na máquina limpa). Lançado diretamente, o Windows corre o .bat pelo cmd
  /// com a linha de comandos inteira entre aspas, e os caminhos com espaço e acento passam.
  /// Num .bat, um argumento que o cmd interpretaria ([unsafeBatchArgument]) não se lança.
  Future<Process> _start(List<String> args, String? cwd) {
    final cmd = _launchable(flutterCmd);
    if (_isBatch(cmd)) {
      // O caminho do .bat também chega ao cmd (só vai entre aspas se tiver espaço).
      if (unsafeBatchArgument(cmd)) {
        throw ProcessException(cmd, args, 'caminho recusado: tem um carácter que o cmd interpretaria');
      }
      final bad = args.where(unsafeBatchArgument).firstOrNull;
      if (bad != null) {
        throw ProcessException(cmd, args,
            'argumento recusado: tem um carácter que o cmd interpretaria ("${bad.replaceAll('\n', r'\n')}")');
      }
    }
    return startProcess(cmd, args, workingDirectory: cwd, environment: _env);
  }

  /// No Windows, um caminho guardado sem extensão (`…\flutter\bin\flutter`, o script do Unix)
  /// corria pelo PATHEXT com o `runInShell`; sem shell, usa-se o `flutter.bat` ao lado.
  static String _launchable(String cmd) {
    if (!Platform.isWindows || p.extension(cmd).isNotEmpty) return cmd;
    final bat = '$cmd.bat';
    return File(bat).existsSync() ? bat : cmd;
  }

  static bool _isBatch(String cmd) {
    final ext = p.extension(cmd).toLowerCase();
    return Platform.isWindows && (ext == '.bat' || ext == '.cmd');
  }

  /// Corre `flutter <args>` e espera que termine. Se nem arranca (o flutter não existe, ou um
  /// argumento recusado), diz porquê em [onLine] como erro e devolve 1.
  Future<int> exec(List<String> args, String cwd, LineSink onLine) async {
    final Process proc;
    try {
      proc = await _start(args, cwd);
    } on ProcessException catch (e) {
      onLine('${e.executable}: ${e.message}', true);
      return 1;
    }
    final pipes = _pipe(proc, onLine);
    final code = await proc.exitCode;
    await pipes.timeout(const Duration(seconds: 5), onTimeout: () {});
    return code;
  }

  /// O tempo máximo de `flutter devices --machine`: passado isto o processo morre (com a árvore) e a lista é vazia.
  /// Fica abaixo do tempo da pergunta do IDE (webDevicesTimeout, 15 s) para morrer sempre o de dentro.
  Duration devicesTimeout = const Duration(seconds: 12);

  /// Os dispositivos onde a app pode correr (`flutter devices --machine`): telemóveis ligados,
  /// emuladores abertos, Windows e Chrome. Demora alguns segundos; uma falha ou o tempo esgotado ([devicesTimeout])
  /// dão a lista vazia.
  Future<List<RunDevice>> devices() async {
    try {
      final proc = await _start(['devices', '--machine'], null);
      final out = proc.stdout.transform(const Utf8Decoder(allowMalformed: true)).join();
      unawaited(proc.stderr.drain<void>());
      var timedOut = false;
      await proc.exitCode.timeout(devicesTimeout, onTimeout: () async {
        timedOut = true;
        // O flutter.bat lança o dart.exe como filho: matar só o cmd deixava-o órfão. Mata-se a árvore (como no run).
        if (Platform.isWindows) {
          try {
            await runProcess(systemTool('taskkill'), ['/T', '/F', '/PID', '${proc.pid}']);
          } on Object {
            proc.kill();
          }
        } else {
          proc.kill();
        }
        return -1;
      });
      if (timedOut) return const [];
      return parseFlutterDevices(await out);
    } on ProcessException {
      return const [];
    }
  }

  /// Arranca `flutter run` e deixa-o a correr (hot reload com r / R).
  Future<void> startRun(String cwd, String device, LineSink onLine,
      void Function(int code) onExit) async {
    if (_run != null) return;
    final Process proc;
    try {
      proc = await _start(['run', '-d', device], cwd);
    } on ProcessException catch (e) {
      onLine('${e.executable}: ${e.message}', true);
      onExit(1);
      return;
    }
    _run = proc;
    final pipes = _pipe(proc, onLine);
    unawaited(proc.exitCode.then((c) async {
      // As últimas linhas chegam antes do fim (como no exec), até 5 s.
      await pipes.timeout(const Duration(seconds: 5), onTimeout: () {});
      if (identical(_run, proc)) _run = null;
      onExit(c);
    }));
  }

  /// A pré-visualização com dados de desenho: `flutter run -d [device] -t [target]`, que corre
  /// código do utilizador. Por isso sem shell (os argumentos vão numa lista; quem chama garante
  /// que [cwd] e [target] não têm caracteres do cmd) e só com o ambiente [env] (sem herdar o do IDE).
  /// Para sozinha ao fim de [limit]; o Parar de sempre também a pára.
  Future<void> startPreview(
    String cwd,
    String device,
    String target,
    Map<String, String> env,
    LineSink onLine,
    void Function(int code) onExit, {
    Duration limit = const Duration(minutes: 30),
  }) async {
    if (_run != null) return;
    // Pelo lançador seguro (que põe o NoDefaultCurrentDirectoryInExePath: o cmd dos .bat do Flutter
    // não vai buscar executáveis, git ou where, à pasta do projeto), sem o ambiente do IDE.
    final proc = await startProcess(
      flutterCmd,
      ['run', '-d', device, '-t', target],
      workingDirectory: cwd,
      environment: {...env, ..._env},
      includeParentEnvironment: false,
    );
    _run = proc;
    // Morre com o IDE, mesmo num crash (Job Object com KILL_ON_JOB_CLOSE). Os filhos que o flutter.bat
    // criar depois disto também entram; os que lançar no primeiro instante, antes desta chamada (where,
    // git), podem ficar de fora. São curtos, e o código do utilizador arranca segundos depois, já no job.
    final job = startJobSession(proc.pid);
    _job = job;
    previewBound = job != null;
    final timer = Timer(limit, () {
      if (identical(_run, proc)) unawaited(stop());
    });
    unawaited(_pipe(proc, onLine));
    unawaited(proc.exitCode.then((c) {
      timer.cancel();
      // Acabou: o que a sessão ainda tiver a correr morre com o job.
      if (job != null) closeJobSession(job);
      if (identical(_job, job)) _job = null;
      if (identical(_run, proc)) _run = null;
      onExit(c);
    }));
  }

  void _send(String key) {
    final r = _run;
    if (r == null) return;
    try {
      r.stdin.write(key);
      unawaited(r.stdin.flush());
    } catch (_) {}
  }

  void hotReload() => _send('r');
  void hotRestart() => _send('R');

  Future<void> stop() async {
    final proc = _run;
    if (proc == null) return;
    _send('q');
    await proc.exitCode.timeout(const Duration(seconds: 6), onTimeout: () async {
      // Com um job (a pré-visualização), mata-se a árvore toda; sem ele, o taskkill pelo caminho
      // completo e pelo lançador seguro (candidata 1.0.0+14).
      final job = _job;
      if (job == null || !killJobTree(job)) {
        await runProcess(systemTool('taskkill'), ['/T', '/F', '/PID', '${proc.pid}']);
      }
      return -1;
    });
    if (identical(_run, proc)) _run = null;
  }

  /// O Flutter que o instalador põe ao lado do executável (pasta `flutter`).
  static String? bundled([String? exe]) {
    final dir = p.dirname(exe ?? Platform.resolvedExecutable);
    final c = p.join(dir, 'flutter', 'bin', Platform.isWindows ? 'flutter.bat' : 'flutter');
    return File(c).existsSync() ? c : null;
  }

  /// O Flutter que o setup encontrou no computador e escreveu em `flutter_encontrado.txt`, ao lado do
  /// executável: uma linha com o caminho do flutter.bat. Só vale um caminho que exista e acabe em
  /// flutter.bat (o ficheiro não manda correr outra coisa). Sai com a desinstalação e não toca nas
  /// definições do utilizador.
  static String? encontradoPeloSetup([String? exe]) {
    try {
      final f = File(p.join(p.dirname(exe ?? Platform.resolvedExecutable), 'flutter_encontrado.txt'));
      if (!f.existsSync() || f.lengthSync() > 4096) return null;
      final linha = f.readAsLinesSync().map((l) => l.trim()).firstWhere((l) => l.isNotEmpty, orElse: () => '');
      // Um caminho de rede (\\servidor\..., //servidor/...) não serve: o setup grava o do próprio computador.
      if (linha.isEmpty || !p.isAbsolute(linha) || linha.startsWith(r'\\') || linha.startsWith('//')) return null;
      if (p.basename(linha).toLowerCase() != 'flutter.bat') return null;
      return File(linha).existsSync() ? linha : null;
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Procura o flutter: definição guardada, o do instalador, o que o setup encontrou, PATH, ou a pasta habitual.
  static String detect(String? saved) {
    if (saved != null && saved.isNotEmpty && File(saved).existsSync()) {
      return saved;
    }
    final b = bundled();
    if (b != null) return b;
    final e = encontradoPeloSetup();
    if (e != null) return e;
    if (Platform.isWindows) {
      // O flutter.bat do PATH, sem a pasta atual (o `where` começava por ela).
      final noPath = findInPath('flutter.bat');
      if (noPath != null) return noPath;
      final home = Platform.environment['USERPROFILE'] ?? '';
      for (final c in [
        p.join(home, 'flutter', 'bin', 'flutter.bat'),
        r'C:\flutter\bin\flutter.bat',
        r'C:\src\flutter\bin\flutter.bat',
      ]) {
        if (File(c).existsSync()) return c;
      }
      return 'flutter.bat';
    }
    return 'flutter';
  }
}

/// Se [arg] tem um carácter que o cmd interpretaria ao passar os argumentos a um .bat: `&|<>^`
/// (comandos), `%` e `!` (variáveis, também com a expansão adiada), aspas (fecham a citação que o
/// Dart pôs) e mudanças de linha. Os argumentos do DartRAD nunca os têm; um que os tenha vem de
/// fora (um nome, um dispositivo) e não se lança.
bool unsafeBatchArgument(String arg) => arg.contains(RegExp('[&|<>^%!"\r\n]'));

/// O Flutter lê o `ver` do Windows (página OEM, cp850) com a página ANSI: no Windows em português,
/// o "ã" de "versão" chega como "Æ" (2.ª verificação na máquina limpa). Só no texto entre os
/// parêntesis retos de "Microsoft Windows […]" se voltam a pôr as letras certas; o resto da
/// linha, e qualquer outra linha, fica como veio.
String repairWindowsVersionLine(String line) {
  final m = RegExp(r'Microsoft Windows \[([^\]]*)\]').firstMatch(line);
  if (m == null) return line;
  final fixed = m[1]!.split('').map((c) => _cp850AsAnsi[c] ?? c).join();
  return line.replaceRange(m.start, m.end, 'Microsoft Windows [$fixed]');
}

/// As letras acentuadas do cp850 (as das línguas latinas) e o carácter que os mesmos bytes dão
/// lidos na página ANSI (cp1252).
const _cp850AsAnsi = {
  // ' ' é o espaço sem quebra (o byte 0xA0, que no cp850 é o "á"): fica escrito assim para
  // um editor não o trocar por um espaço normal.
  'Æ': 'ã', 'ä': 'õ', '‡': 'ç', ' ': 'á', '‚': 'é', '¡': 'í', '¢': 'ó', '£': 'ú',
  'ƒ': 'â', 'ˆ': 'ê', '“': 'ô', '…': 'à', '¤': 'ñ', '€': 'Ç', 'Ç': 'Ã', 'å': 'Õ', 'µ': 'Á',
};

/// O `dart.exe` que falta ao Flutter de [flutterCmd] (um antivírus pode apagá-lo por engano;
/// verificação de 08/12), ou null quando está lá ou quando [flutterCmd] não é um ficheiro que exista
/// (aí o problema é outro: o Flutter não foi encontrado). Sem texto: o aviso traduzido está no IDE
/// (`missingDartWarning`), porque este ficheiro também serve as ferramentas em Dart puro.
String? missingDartExe(String flutterCmd) {
  if (!Platform.isWindows || !File(flutterCmd).existsSync()) return null;
  final dart = p.join(p.dirname(flutterCmd), 'cache', 'dart-sdk', 'bin', 'dart.exe');
  return File(dart).existsSync() ? null : dart;
}
