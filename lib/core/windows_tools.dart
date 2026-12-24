// As ferramentas do Windows pelo caminho completo, e a pasta atual do IDE na da instalação.
//
// Um programa chamado só pelo nome ('where', 'powershell'…) procura-se também na pasta atual,
// antes do System32. Aberto um .radproj pelo Explorador, a pasta atual do IDE é a do projeto: um
// where.exe posto num projeto vindo de fora corria com os direitos do utilizador (candidata
// 1.0.0+14). Por isso o IDE muda a pasta atual no arranque e chama estas ferramentas por aqui.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Onde cada ferramenta está, a partir da pasta do Windows.
const _tools = {
  'where': ['System32', 'where.exe'],
  'taskkill': ['System32', 'taskkill.exe'],
  'cmd': ['System32', 'cmd.exe'],
  'powershell': ['System32', 'WindowsPowerShell', 'v1.0', 'powershell.exe'],
  'explorer': ['explorer.exe'],
  // Só para ler (reg query): o Modo de programador (+15). Nunca para escrever no registo.
  'reg': ['System32', 'reg.exe'],
  // Só para ler os processos vivos (a limpeza dos temporários das definições no arranque).
  'tasklist': ['System32', 'tasklist.exe'],
};

/// Os PIDs da saída do `tasklist /FO CSV /NH` (a 2.ª coluna de cada linha).
Set<int> parseTasklistPids(String output) {
  final out = <int>{};
  for (final line in const LineSplitter().convert(output)) {
    final m = RegExp(r'^"[^"]*","(\d+)"').firstMatch(line.trim());
    if (m != null) out.add(int.parse(m.group(1)!));
  }
  return out;
}

/// Os PIDs dos processos vivos deste PC, ou null se não se conseguir saber (fora do Windows, ou o tasklist
/// falhou). Quem limpa por eles nunca apaga nada com null.
Future<Set<int>?> livePids() async {
  if (!Platform.isWindows) return null;
  try {
    final r = await runProcess(systemTool('tasklist'), ['/FO', 'CSV', '/NH']);
    if (r.exitCode != 0) return null;
    final pids = parseTasklistPids('${r.stdout}');
    return pids.isEmpty ? null : pids;
  } on ProcessException {
    return null;
  }
}

/// A pasta do Windows (%SystemRoot%, ou %windir%, ou C:\Windows).
/// Só conta um caminho local (não de rede, `\\…`) que tenha o System32\cmd.exe.
String windowsDir() {
  final env = Platform.environment;
  for (final k in ['SystemRoot', 'windir']) {
    final v = env[k];
    if (v != null &&
        p.isAbsolute(v) &&
        !v.startsWith(r'\\') &&
        File(p.join(v, 'System32', 'cmd.exe')).existsSync()) {
      return v;
    }
  }
  return r'C:\Windows';
}

/// Procura [file] (com a extensão, `keytool.exe`, `flutter.bat`) nas pastas do PATH, por ordem, sem
/// a pasta atual: o `where` começava por ela, e o caminho que devolvia era executado a seguir (o
/// keytool com as palavras-passe da keystore no ambiente, ou o flutter.bat). Só pastas absolutas.
String? findInPath(String file, {String? path}) => findAllInPath(file, path: path).firstOrNull;

/// Todos os [file] das pastas do PATH, pela ordem do PATH e sem repetir; nunca a pasta atual nem
/// pastas relativas (é o `where`, sem a pasta atual: o git do IDE escolhe entre eles pela versão).
List<String> findAllInPath(String file, {String? path}) {
  final sep = Platform.isWindows ? ';' : ':';
  final out = <String>[];
  for (final dir in (path ?? Platform.environment['PATH'] ?? '').split(sep)) {
    final d = dir.trim().replaceAll('"', '');
    if (d.isEmpty || !p.isAbsolute(d)) continue;
    final f = File(p.join(d, file));
    if (f.existsSync() && !out.any((x) => p.equals(x, f.path))) out.add(f.path);
  }
  return out;
}

/// O PATH só com as pastas absolutas: uma entrada vazia (um `;` a mais) ou relativa (`.`) fazia as
/// ferramentas do Flutter (package:process) procurarem o git, o adb ou o java na pasta atual delas,
/// que é a do projeto — o NoDefaultCurrentDirectoryInExePath só vale para o cmd e o CreateProcess.
String sanitizedPath(String path) {
  final sep = Platform.isWindows ? ';' : ':';
  return path
      .split(sep)
      .map((d) => d.trim())
      .where((d) => d.isNotEmpty && p.isAbsolute(d.replaceAll('"', '')))
      .join(sep);
}

/// A pasta de trabalho quando quem lança não diz outra: a da instalação (nunca a atual, que um
/// diálogo de ficheiros pode ter mudado).
String _defaultWorkingDir() => p.dirname(Platform.resolvedExecutable);

/// O caminho completo de [name] (where, taskkill, cmd, powershell, explorer ou reg) no Windows; fora do
/// Windows, o próprio nome. Um nome que não está na lista é um erro de programação.
String systemTool(String name) {
  final parts = _tools[name];
  if (parts == null) throw ArgumentError.value(name, 'name', 'ferramenta do Windows desconhecida');
  if (!Platform.isWindows) return name;
  return p.joinAll([windowsDir(), ...parts]);
}

// -----------------------------------------------------------------------------
// O lançador dos processos do IDE: todos os Process.start / run / runSync de lib/ (fora do runtime)
// passam por aqui. No Windows o ambiente leva sempre NoDefaultCurrentDirectoryInExePath=1: nem o
// CreateProcess nem o cmd procuram o programa na pasta atual (a de um projeto vindo de fora).
// -----------------------------------------------------------------------------

/// [env] com a variável que tira a pasta atual da procura dos programas (no Windows).
Map<String, String> safeEnvironment([Map<String, String>? env]) => {
      ...?env,
      if (Platform.isWindows) 'NoDefaultCurrentDirectoryInExePath': '1',
    };

/// Process.start com o ambiente seguro.
Future<Process> startProcess(
  String executable,
  List<String> args, {
  String? workingDirectory,
  Map<String, String>? environment,
  ProcessStartMode mode = ProcessStartMode.normal,
  // false: o filho só vê [environment] (mais a variável do lançador), não o ambiente do IDE — a
  // pré-visualização com dados de desenho, que corre código do utilizador.
  bool includeParentEnvironment = true,
}) =>
    Process.start(executable, args,
        workingDirectory: workingDirectory ?? _defaultWorkingDir(),
        environment: safeEnvironment(environment),
        includeParentEnvironment: includeParentEnvironment,
        mode: mode);

/// Process.run com o ambiente seguro.
Future<ProcessResult> runProcess(
  String executable,
  List<String> args, {
  String? workingDirectory,
  Map<String, String>? environment,
  Encoding? stdoutEncoding = systemEncoding,
  Encoding? stderrEncoding = systemEncoding,
}) =>
    Process.run(executable, args,
        workingDirectory: workingDirectory ?? _defaultWorkingDir(),
        environment: safeEnvironment(environment),
        stdoutEncoding: stdoutEncoding,
        stderrEncoding: stderrEncoding);

/// Process.runSync com o ambiente seguro (o `git --version`, que se corre sem o ambiente do pai).
ProcessResult runProcessSync(
  String executable,
  List<String> args, {
  String? workingDirectory,
  Map<String, String>? environment,
  bool includeParentEnvironment = true,
}) =>
    Process.runSync(executable, args,
        workingDirectory: workingDirectory ?? _defaultWorkingDir(),
        environment: safeEnvironment(environment),
        includeParentEnvironment: includeParentEnvironment);

/// No arranque: a pasta atual passa a ser a da instalação ([exe], por omissão o executável do
/// IDE). Os caminhos relativos dos argumentos têm de estar já resolvidos antes disto.
void useInstallDirAsCurrent([String? exe]) {
  final dir = p.dirname(exe ?? Platform.resolvedExecutable);
  try {
    Directory.current = dir;
  } on FileSystemException {
    // Sem a pasta da instalação (não devia acontecer): a do Windows, que é do sistema.
    Directory.current = windowsDir();
  }
}
