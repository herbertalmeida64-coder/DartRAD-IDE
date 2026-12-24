// Corre o guião base do próprio IDE (tool/guioes/ide_base.json) no portão completo:
//   dart run tool/guiao_ide.dart [--guiao tool/guioes/<x>.json] [--saida <pasta>]
// (por omissão o guião base; o dos defeitos de 08/12 é tool/guioes/ide_defeitos_0812.json)
// Compila e abre o IDE em depuração no Windows com `--dartrad-drive`, numa pasta temporária, e
// sai com o código do guião: 0 (passou), 1 (um passo falhou), 2 (guião inválido ou o IDE não
// chegou a correr). O .log e as capturas ficam na pasta de saída (por omissão, a temporária).
import 'dart:io';

import 'package:dartrad_studio/core/windows_tools.dart' show runProcessSync, startProcess, systemTool;
import 'package:path/path.dart' as p;

import 'appdata_isolado.dart';

/// A pasta de saída (`--saida`), sempre absoluta: o IDE abre o guião a partir da pasta do .exe, e um
/// caminho relativo não chegaria lá. Sem `--saida`, [tmp].
Directory guiaoOutDir(List<String> args, String tmp) {
  final i = args.indexOf('--saida');
  if (i < 0 || i + 1 >= args.length) return Directory(tmp);
  return Directory(p.normalize(p.absolute(args[i + 1])));
}

/// Os bytes dos ficheiros dentro de [dir] (sem seguir atalhos); 0 se a pasta não existe.
int _treeBytes(Directory dir) {
  if (!dir.existsSync()) return 0;
  var n = 0;
  for (final e in dir.listSync(recursive: true, followLinks: false)) {
    if (e is! File) continue;
    try {
      n += e.lengthSync();
    } on FileSystemException {
      // (um ficheiro que desapareceu entretanto não conta)
    }
  }
  return n;
}

/// Apaga [dir], com duas tentativas mais (no Windows o IDE acabado de fechar ainda pode ter ficheiros
/// presos). O que não sair fica, e fica dito.
void _deleteTree(Directory dir) {
  for (var attempt = 0; attempt < 3 && dir.existsSync(); attempt++) {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException catch (e) {
      if (attempt == 2) stderr.writeln('Não consegui apagar tudo de ${dir.path}: ${e.message}');
      sleep(const Duration(milliseconds: 500));
    }
  }
}

/// Apaga a pasta temporária [tmp] da corrida (os projetos que o guião cria e as definições do IDE, cerca
/// de 0,4 GB; ORDEM do Líder de 10/12: 34 ficaram para trás, 11 GB) e devolve os bytes apagados. Se a
/// saída [out] é a própria temporária ou está dentro dela (sem `--saida`), só saem as pastas de trabalho
/// (`projetos`, `definicoes`): o registo e as capturas ficam.
int cleanGuiaoTemp(Directory tmp, Directory out) {
  final before = _treeBytes(tmp);
  final keepsOutput = p.equals(tmp.path, out.path) || p.isWithin(tmp.path, out.path);
  if (keepsOutput) {
    for (final work in ['projetos', 'definicoes']) {
      _deleteTree(Directory(p.join(tmp.path, work)));
    }
  } else {
    _deleteTree(tmp);
  }
  return before - _treeBytes(tmp);
}

/// O ficheiro da saída onde fica o tamanho apagado (`<bytes> <pasta>`), que o portão lê.
File guiaoCleanupFile(Directory out) => File(p.join(out.path, 'limpeza-temp.txt'));

/// Corre [body] (a corrida, que devolve o código de saída) e, no fim, passe ou falhe, apaga a pasta
/// temporária [tmp] ([cleanGuiaoTemp]) e escreve o tamanho apagado em [guiaoCleanupFile].
Future<int> runWithGuiaoCleanup(Directory tmp, Directory out, Future<int> Function() body) async {
  try {
    return await body();
  } finally {
    final bytes = cleanGuiaoTemp(tmp, out);
    try {
      out.createSync(recursive: true);
      guiaoCleanupFile(out).writeAsStringSync('$bytes ${tmp.path}\n');
    } on FileSystemException catch (e) {
      stderr.writeln('Não consegui escrever o tamanho apagado em ${out.path}: ${e.message}');
    }
    stdout.writeln('Pasta temporária apagada: ${(bytes / 1048576).toStringAsFixed(1)} MB (${tmp.path})');
  }
}

/// O trinco de uma corrida numa pasta de saída (`.guiao.lock`, com o pid do dono).
class GuiaoLock {
  GuiaoLock._(this._file);
  final File _file;

  /// Larga o trinco (no fim da corrida).
  void release() {
    if (_file.existsSync()) _file.deleteSync();
  }
}

/// Uma corrida só por pasta de saída (08/12: duas corridas na mesma saída deixaram o IDE parado):
/// null se outra corrida, ainda viva, tem o trinco. O de uma corrida que já morreu é retomado.
///
/// O trinco guarda `pid hora-de-arranque` ([startOf]: a hora de arranque de um processo vivo, null se
/// morreu): um pid reutilizado por outro processo tem outra hora e não bloqueia. Cria-se em modo
/// exclusivo, para duas corridas a arrancar ao mesmo tempo não passarem as duas; um trinco ainda
/// vazio (o outro acabou de o criar) conta como vivo.
GuiaoLock? guiaoLock(Directory out, {required int pid, String? Function(int pid)? startOf}) {
  startOf ??= _startOf;
  final file = File(p.join(out.path, '.guiao.lock'));
  final me = '$pid ${startOf(pid) ?? ''}'.trim();
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      file.createSync(exclusive: true);
      file.writeAsStringSync(me, flush: true);
      return GuiaoLock._(file);
    } on FileSystemException {
      final String text;
      try {
        text = file.readAsStringSync().trim();
      } on FileSystemException {
        continue; // (o dono largou-o entretanto)
      }
      if (text.isEmpty) return null;
      final parts = text.split(' ');
      final owner = int.tryParse(parts.first);
      if (owner == pid) {
        file.writeAsStringSync(me, flush: true);
        return GuiaoLock._(file);
      }
      final ownerStart = parts.length > 1 ? parts[1] : null;
      final now = owner == null ? null : startOf(owner);
      // Vivo: o processo existe e (se o trinco tem a hora) arrancou à mesma hora.
      if (now != null && (ownerStart == null || ownerStart == now)) return null;
      try {
        file.deleteSync();
      } on FileSystemException {
        return null;
      }
    }
  }
  return null;
}

/// A hora de arranque do processo [pid] (ticks UTC), ou null se não está a correr.
String? _startOf(int pid) {
  if (!Platform.isWindows) {
    final stat = File('/proc/$pid/stat');
    if (!stat.existsSync()) return null;
    final fields = stat.readAsStringSync().split(') ').last.split(' ');
    return fields.length > 19 ? fields[19] : null;
  }
  final r = runProcessSync(systemTool('powershell'), [
    '-NoProfile',
    '-NonInteractive',
    '-Command',
    '(Get-Process -Id $pid -ErrorAction Stop).StartTime.ToUniversalTime().Ticks',
  ]);
  final out = '${r.stdout}'.trim();
  return r.exitCode == 0 && RegExp(r'^\d+$').hasMatch(out) ? out : null;
}

/// Os argumentos do taskkill que mata a árvore de [pid] (o flutter run e o IDE que ele abriu): o
/// `kill` do Dart só pára o processo de cima, e o IDE ficava aberto.
List<String> killTreeArgs(int pid) => ['/T', '/F', '/PID', '$pid'];

void _killTree(Process run) {
  if (!Platform.isWindows) {
    run.kill(ProcessSignal.sigkill);
    return;
  }
  runProcessSync(systemTool('taskkill'), killTreeArgs(run.pid));
}

/// O ambiente do IDE do guião: a pasta de definições própria. (A identidade do Git não vai por aqui:
/// o IDE tira as GIT_* do ambiente antes de chamar o git; o passo gitInit escreve-a no .git/config
/// do projeto temporário, ver guiaoGitIdentity.)
Map<String, String> guiaoEnvironment(String settingsDir) => {'DARTRAD_SETTINGS_DIR': settingsDir};

Future<void> main(List<String> args) async {
  // Nunca com o APPDATA nem o LOCALAPPDATA verdadeiros: relança-se com os dois numa pasta temporária (e o
  // PUB_CACHE no verdadeiro); tudo o que lança herda esse ambiente.
  final isolatedExit = await relaunchIsolated(args);
  if (isolatedExit != null) exit(isolatedExit);
  String? opt(String name) {
    final k = args.indexOf(name);
    return k >= 0 && k + 1 < args.length ? args[k + 1] : null;
  }

  final source = opt('--guiao') ?? 'tool/guioes/ide_base.json';
  final name = p.basenameWithoutExtension(source);
  final tmp = Directory.systemTemp.createTempSync('guiao_ide_');
  final out = guiaoOutDir(args, tmp.path)..createSync(recursive: true);
  // No fim, passe ou falhe, a pasta temporária sai e o tamanho fica na saída (ORDEM do Líder de 10/12).
  exit(await runWithGuiaoCleanup(tmp, out, () => _runGuiao(source, name, tmp, out)));
}

/// A corrida do guião [source] (de nome [name]) com a pasta temporária [tmp] e a saída [out]: devolve o
/// código de saída (0 passou, 1 um passo falhou, 2 guião inválido ou o IDE não correu).
Future<int> _runGuiao(String source, String name, Directory tmp, Directory out) async {
  final lock = guiaoLock(out, pid: pid);
  if (lock == null) {
    stderr.writeln('Já corre outro guião com a saída ${out.path}: espera que acabe ou corta-o primeiro.');
    return 2;
  }
  final projects = Directory(p.join(tmp.path, 'projetos'))..createSync();
  // As definições do IDE (projetos de confiança, recentes, assistente) ficam numa pasta do guião: as do
  // utilizador não mudam. O IDE só aceita esta variável no modo --dartrad-drive.
  final settingsDir = Directory(p.join(tmp.path, 'definicoes'))..createSync();
  final script = File(source).readAsStringSync().replaceAll('{{pasta}}', projects.path.replaceAll(r'\', '/'));
  final guiao = File(p.join(out.path, '$name.json'))..writeAsStringSync(script);
  // O Flutter ao lado do Dart que corre isto (…\flutter\bin\cache\dart-sdk\bin\dart.exe → …\flutter\bin\
  // flutter.bat); senão, o do PATH.
  final exeName = Platform.isWindows ? 'flutter.bat' : 'flutter';
  final beside = p.normalize(p.join(p.dirname(Platform.resolvedExecutable), '..', '..', '..', exeName));
  final flutter = File(beside).existsSync() ? beside : exeName;
  stdout.writeln('> flutter run -d windows --dartrad-drive ${guiao.path}');
  // Pelo lançador do IDE: sem shell (um caminho com espaços não se parte no cmd) e sem a pasta atual na
  // procura dos programas; a pasta de trabalho é a do repositório (o flutter run corre a app daqui).
  final run = await startProcess(
    flutter,
    ['run', '-d', 'windows', '--dart-entrypoint-args=--dartrad-drive=${guiao.path}'],
    workingDirectory: Directory.current.path,
    environment: guiaoEnvironment(settingsDir.path),
  );
  run.stdout.listen(stdout.add);
  run.stderr.listen(stderr.add);
  // Cortado (Ctrl+C) ou sem tempo: mata a árvore toda e larga o trinco.
  void cut() {
    _killTree(run);
    lock.release();
  }

  final sigint = ProcessSignal.sigint.watch().listen((_) {
    cut();
    // (o exit salta o finally do runWithGuiaoCleanup: a limpeza faz-se aqui)
    cleanGuiaoTemp(tmp, out);
    exit(2);
  });
  await run.exitCode.timeout(
    const Duration(minutes: 20),
    onTimeout: () {
      cut();
      return -1;
    },
  );
  await sigint.cancel();
  lock.release();
  final log = File(p.join(out.path, '$name.log'));
  final last = log.existsSync() ? log.readAsLinesSync().where((l) => l.trim().isNotEmpty).lastOrNull : null;
  stdout.writeln('Guião do IDE: ${last ?? 'sem registo (o IDE não chegou a correr o guião)'}');
  stdout.writeln('Registo e capturas: ${out.path}');
  return switch (last) {
    'FIM ok' => 0,
    'FIM falhou' => 1,
    _ => 2,
  };
}
