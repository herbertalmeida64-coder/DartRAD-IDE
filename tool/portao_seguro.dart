// O portão executa código de projetos de terceiros (pub get, dart analyze, flutter test; o ACHADO da
// Segurança de 08/12/2026). Duas defesas, escritas por nós:
// - os processos correm com um ambiente reduzido (sem as chaves, os tokens e os segredos que estejam
//   em variáveis) e sem shell; um .bat com um caminho que o cmd interpretaria é recusado;
// - a cópia de medição não carrega os plugins do analisador que o projeto declara: o `dart analyze`
//   corre-os (o sistema antigo, `analyzer: plugins:`; a prova em reports/prova-plugin-analisador).
//   Cada analysis_options da cópia é lido como YAML a sério, sem `plugins` e sem `include:` de fora
//   dos lints oficiais, e reescrito; o que não se lê, apaga-se (falha fechada).
// O que isto não fecha: o `flutter test` corre código do projeto com o utilizador e os ficheiros
// dele; só um sandbox (outra conta, sem rede) fecha esse risco.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'exemplos_oficiais.dart' show insideOfficialExample;

/// As variáveis que passam para os processos do portão: o que o Flutter, o Dart, o pub e o Windows
/// precisam para correr (o PATH, a pasta do sistema, as temporárias, o perfil, as caches do pub e
/// do Flutter). PATHEXT, COMSPEC, SYSTEMDRIVE e WINDIR: sem elas o Windows não corre os .bat do
/// Flutter. Nada mais: o processo corre código do projeto medido.
///
/// PROGRAMFILES, PROGRAMFILES(X86) e PROGRAMDATA: as pastas de programas do Windows. O flutter test
/// dos projetos com código nativo corre os build hooks, que procuram o toolchain (o Visual Studio
/// pelo vswhere, em %ProgramFiles(x86)%\Microsoft Visual Studio\Installer, e os SDKs em
/// %ProgramFiles% e %ProgramData%); sem elas, "%PROGRAMFILES(X86)% environment variable not found" e
/// o teste nem corria (6 projetos a 0 no completo de 58b823e). São caminhos do sistema, sem segredos.
const portaoEnvKeys = {
  'PATH', 'PATHEXT', 'SYSTEMROOT', 'SYSTEMDRIVE', 'WINDIR', 'COMSPEC', 'TEMP', 'TMP', 'TMPDIR',
  'USERPROFILE', 'HOME', 'LOCALAPPDATA', 'APPDATA', 'PUB_CACHE', 'PUB_HOSTED_URL', 'FLUTTER_ROOT',
  'FLUTTER_STORAGE_BASE_URL', 'FLUTTER_GIT_URL', 'PROGRAMFILES', 'PROGRAMFILES(X86)', 'PROGRAMDATA',
};

/// As variáveis que são endereços: com credenciais embutidas (`https://utilizador:token@…`) não
/// passam.
const _urlKeys = {'PUB_HOSTED_URL', 'FLUTTER_STORAGE_BASE_URL', 'FLUTTER_GIT_URL'};

/// O ambiente dos processos do portão a partir do do portão ([parent]): só as variáveis de
/// [portaoEnvKeys] (sem diferença de maiúsculas, como no Windows, e com o nome em maiúsculas), o
/// PATH só com as entradas absolutas, os endereços sem credenciais, e
/// `NoDefaultCurrentDirectoryInExePath=1`: o cmd dos .bat não vai buscar executáveis à pasta da
/// cópia (um `git.exe` posto lá pelo projeto).
Map<String, String> portaoEnvironment(Map<String, String> parent) {
  final out = <String, String>{};
  for (final e in parent.entries) {
    final key = e.key.toUpperCase();
    if (!portaoEnvKeys.contains(key)) continue;
    if (_urlKeys.contains(key) && (Uri.tryParse(e.value)?.userInfo ?? '').isNotEmpty) continue;
    out[key] = key == 'PATH' ? _absolutePath(e.value) : e.value;
  }
  out['NoDefaultCurrentDirectoryInExePath'] = '1';
  return out;
}

/// O PATH só com as entradas absolutas (uma vazia ou relativa, `.`, seria a pasta do processo).
String _absolutePath(String path) {
  final sep = Platform.isWindows ? ';' : ':';
  return path.split(sep).where((x) => x.trim().isNotEmpty && p.isAbsolute(x.trim())).join(sep);
}

/// [s] pode ir para a linha de comandos de um .bat: no Windows o .bat passa pelo cmd, que interpreta
/// & | < > ^ % ! e as aspas mesmo dentro de um argumento, e os blocos e separadores dos .bat do
/// Flutter. Com eles, ou com caracteres de controlo, recusa-se.
bool safeForBatchLine(String s) => !RegExp('[&|<>^%!"(),;=\\x00-\\x1F]').hasMatch(s);

/// Um argumento para um .bat: como [safeForBatchLine], mas com o `=` (`--format=machine`,
/// `--concurrency=4`), que o `%*` dos .bat do Flutter passa intacto ao programa. (Os argumentos do
/// portão são constantes; um que venha do projeto teria de voltar a recusar o `=`.)
bool safeForBatchArg(String s) => !RegExp('[&|<>^%!"(),;\\x00-\\x1F]').hasMatch(s);

/// Os `include:` que ficam: os conjuntos de lints oficiais, que não declaram plugins. Qualquer outro
/// sai (um ficheiro do projeto, ou de outro pacote, pode trazer plugins).
const _trustedIncludes = ['package:flutter_lints/', 'package:lints/'];

/// Se [name] é um ficheiro de opções do analisador (o nome sem diferença de maiúsculas, como o
/// Windows o encontra).
bool isAnalysisOptions(String name) {
  final n = p.basename(name).toLowerCase();
  return n == 'analysis_options.yaml' || n == 'analysis_options.yml';
}

/// [text] (um analysis_options) sem plugins do analisador: lido como YAML (fluxo, aspas, âncoras,
/// indentação, quebras de linha \r), sem nenhuma chave `plugins` a qualquer profundidade e sem os
/// `include:` de fora de [_trustedIncludes]; o resultado vem em JSON (que é YAML). null quando não
/// se lê, não é um mapa, ou ainda fala de plugins: aí o ficheiro apaga-se (falha fechada).
/// [removed]: o que saiu, para a nota.
String? sanitizeAnalysisOptions(String text, {List<String>? removed}) {
  Object? doc;
  try {
    doc = loadYaml(text);
  } on Exception {
    return null;
  }
  if (doc == null) return '{}';
  if (doc is! Map) return null;
  final out = <String, Object?>{};
  for (final e in doc.entries) {
    final key = '${e.key}';
    if (key == 'include') {
      final kept = [
        for (final i in (e.value is List ? e.value as List : [e.value]))
          if (i is String && _trustedIncludes.any(i.startsWith)) i else ?_dropped(removed, 'o include $i'),
      ].whereType<String>().toList();
      if (kept.isNotEmpty) out['include'] = kept.length == 1 ? kept.single : kept;
      continue;
    }
    if (key == 'plugins') {
      removed?.add('os plugins');
      continue;
    }
    out[key] = _withoutPlugins(e.value, removed);
  }
  final json = const JsonEncoder.withIndent('  ').convert(out);
  return json.contains('plugins') ? null : json;
}

Object? _dropped(List<String>? removed, String what) {
  removed?.add(what);
  return null;
}

/// [node] como valores simples (mapas, listas, texto, números), sem nenhuma chave `plugins`.
Object? _withoutPlugins(Object? node, List<String>? removed) {
  if (node is Map) {
    final out = <String, Object?>{};
    for (final e in node.entries) {
      if ('${e.key}' == 'plugins') {
        removed?.add('os plugins');
        continue;
      }
      out['${e.key}'] = _withoutPlugins(e.value, removed);
    }
    return out;
  }
  if (node is List) return [for (final x in node) _withoutPlugins(x, removed)];
  return node;
}

/// Limpa os analysis_options da cópia em [dir] ([sanitizeAnalysisOptions]): reescreve os que tinham
/// plugins ou includes de fora, apaga os que não se leem, e põe um `{}` na raiz quando a cópia não
/// traz nenhum (o resultado não depende do que estiver na pasta de cima). Devolve as notas para o
/// relatório do projeto (as regras de lint podem mudar: os números são os da cópia limpa).
List<String> neutralizeAnalyzerPlugins(String dir) {
  final notes = <String>[];
  final root = Directory(dir);
  if (!root.existsSync()) return notes;
  var rootHasOptions = false;
  // (as ligações simbólicas chamadas analysis_options apagam-se: o que elas apontam pode estar
  // fora da cópia, e o {} da raiz não se escreve através de uma)
  for (final l in root.listSync(recursive: true, followLinks: false).whereType<Link>()) {
    if (!isAnalysisOptions(l.path)) continue;
    final rel = p.relative(l.path, from: dir).replaceAll(r'\', '/');
    l.deleteSync();
    notes.add('analysis_options ($rel): apagada a ligação simbólica (apontava para fora do ficheiro)');
  }
  for (final f in root.listSync(recursive: true, followLinks: false).whereType<File>()) {
    if (!isAnalysisOptions(f.path)) continue;
    final rel = p.relative(f.path, from: dir).replaceAll(r'\', '/');
    if (rel.split('/').contains('.dart_tool')) continue;
    if (!rel.contains('/')) rootHasOptions = true;
    final text = f.readAsStringSync(encoding: const Utf8Codec(allowMalformed: true));
    final removed = <String>[];
    final clean = sanitizeAnalysisOptions(text, removed: removed);
    if (clean == null) {
      f.deleteSync();
      if (!rel.contains('/')) rootHasOptions = false;
      notes.add('analysis_options ($rel): apagado (não se lê como YAML, ou ainda declarava plugins do analisador)');
    } else if (removed.isNotEmpty) {
      f.writeAsStringSync(clean);
      notes.add('analysis_options ($rel): tirados ${removed.toSet().join(', ')} (código que o dart analyze corria)');
    }
  }
  if (!rootHasOptions) {
    final canonical = p.join(dir, 'analysis_options.yaml');
    if (FileSystemEntity.isLinkSync(canonical)) Link(canonical).deleteSync();
    File(canonical).writeAsStringSync('{}');
  }
  return notes;
}

// ---- A execução: o flutter test e o build_runner correm código do projeto nesta máquina ----

/// A lista de confiança da execução, no portão (decisão do Líder de 08/12): as apps do
/// utilizador, os casos do portão e os exemplos oficiais do Flutter. Fora dela (os corpora de
/// terceiros), o portão só converte e analisa: "medidos sem execução". Até haver um sandbox.
String executionTrustFile() =>
    p.join(p.dirname(p.dirname(Platform.script.toFilePath())), 'tool', 'banco', 'confianca_execucao.txt');

/// As pastas de confiança de [file]: uma por linha, `#` para comentários; as relativas contam a
/// partir da pasta do ficheiro (como no projetos.txt). Sem o ficheiro, nenhuma: nada corre.
List<String> readExecutionTrust(String file) {
  final f = File(file);
  if (!f.existsSync()) return const [];
  return [
    for (final line in f.readAsLinesSync())
      if (line.trim().isNotEmpty && !line.trim().startsWith('#'))
        p.normalize(p.absolute(p.isAbsolute(line.trim()) ? line.trim() : p.join(p.dirname(file), line.trim()))),
  ];
}

/// A lista de LEITURA dos `path:` (decisão do Líder, 15/12/2026): pastas de fora do projeto, da origem e do corpus cujo
/// lib/ o portão pode LER (só os nomes: enums, localizações, classes de dados). Não dá confiança de execução e não
/// se mistura com a confianca_execucao.txt. Quem acrescentar uma linha pede-a ao Líder por PERGUNTA.
String readablePathsFile() =>
    p.join(p.dirname(p.dirname(Platform.script.toFilePath())), 'tool', 'banco', 'leitura_path.txt');

/// As pastas de [file]: `caminho | motivo | projeto`, uma por linha, `#` para comentários. O `%USERPROFILE%` do caminho
/// expande-se na leitura (com [env], por omissão o ambiente: o nome do utilizador não vai escrito no repositório); sem
/// valor, a linha não vale. Só valem as linhas com os três campos, o caminho absoluto e sem `..` (depois de expandido):
/// as outras não autorizam nada. Sem o ficheiro, nenhuma.
List<String> readReadablePaths(String file, {Map<String, String>? env}) {
  final f = File(file);
  if (!f.existsSync()) return const [];
  final out = <String>[];
  for (final line in f.readAsLinesSync()) {
    final l = line.trim();
    if (l.isEmpty || l.startsWith('#')) continue;
    final parts = l.split('|').map((s) => s.trim()).toList();
    if (parts.length != 3 || parts.any((s) => s.isEmpty)) continue;
    var path = parts[0];
    if (RegExp('%USERPROFILE%', caseSensitive: false).hasMatch(path)) {
      final home = (env ?? Platform.environment)['USERPROFILE'];
      if (home == null || home.isEmpty) continue;
      path = path.replaceAll(RegExp('%USERPROFILE%', caseSensitive: false), home);
    }
    if (!p.isAbsolute(path) || p.split(path).contains('..')) continue;
    out.add(p.normalize(path));
  }
  return out;
}

/// Se a pasta [dep] de uma dependência `path:` do pubspec da cópia [dest] se pode ler (m5-ide-1-2-20): está dentro da
/// cópia, da origem [src], da pasta do corpus de [src] (a que vem depois de `biblioteca/corpora`; fora dos corpora, a
/// pasta-mãe de [src], onde ficam os pacotes irmãos) ou de uma pasta de [trusted]; ou é EXATAMENTE uma entrada de
/// [readable] (a lista de leitura: sem pastas-mãe nem filhas, maiúsculas contam como o mesmo caminho). O caminho vem do
/// pubspec do projeto medido, absoluto ou com «..»: sem esta regra podia apontar para uma pasta qualquer do disco. Sem
/// [src], só a cópia (e a lista de leitura).
bool pathDependencyReadable(
  String dep, {
  required String dest,
  String? src,
  List<String> trusted = const [],
  List<String> readable = const [],
}) {
  final d = p.normalize(p.absolute(dep));
  bool within(String root) {
    final r = p.normalize(p.absolute(root));
    return p.equals(r, d) || p.isWithin(r, d);
  }

  if (within(dest)) return true;
  if (readable.any((r) => p.normalize(p.absolute(r)).toLowerCase() == d.toLowerCase())) return true;
  if (src == null) return false;
  return within(src) || within(_corpusRoot(src)) || trusted.any(within);
}

String _corpusRoot(String src) {
  final s = p.normalize(p.absolute(src));
  final parts = p.split(s);
  for (var i = 0; i + 2 < parts.length; i++) {
    if (parts[i].toLowerCase() == 'biblioteca' && parts[i + 1].toLowerCase() == 'corpora') {
      return p.joinAll(parts.sublist(0, i + 3));
    }
  }
  return p.dirname(s);
}

/// Se o projeto de origem [src] pode executar código no portão (o flutter test, o build_runner):
/// está numa pasta de [trusted] (ela ou dentro dela) e não está nos corpora de terceiros
/// (biblioteca/corpora), nem que estes estejam na lista.
bool trustedForExecution(String src, List<String> trusted) {
  final s = p.normalize(p.absolute(src));
  final parts = p.split(s).map((x) => x.toLowerCase()).toList();
  for (var i = 0; i + 1 < parts.length; i++) {
    if (parts[i] == 'biblioteca' && parts[i + 1] == 'corpora') return false;
  }
  // (os 7 exemplos oficiais só correm pela segunda porta, com --execucao-oficial: nunca pela lista)
  if (insideOfficialExample(s)) return false;
  return trusted.any((t) => p.equals(s, t) || p.isWithin(t, s));
}

// ---- A árvore de processos fora do Windows (sem taskkill /T nem Job Object) ----

/// Os descendentes de [root] na tabela [ps] (uma linha `pid ppid` por processo, como a do
/// `ps -A -o pid= -o ppid=`), os mais fundos primeiro. As linhas que não se leem ignoram-se, e um
/// processo nunca entra duas vezes (um ciclo na tabela não prende).
List<int> descendantPids(int root, String ps) {
  final children = <int, List<int>>{};
  for (final line in const LineSplitter().convert(ps)) {
    final f = line.trim().split(RegExp(r'\s+'));
    if (f.length != 2) continue;
    final pid = int.tryParse(f[0]), ppid = int.tryParse(f[1]);
    if (pid == null || ppid == null || pid == ppid) continue;
    children.putIfAbsent(ppid, () => []).add(pid);
  }
  final seen = <int>{root};
  final out = <int>[];
  void visit(int pid) {
    for (final c in children[pid] ?? const <int>[]) {
      if (!seen.add(c)) continue;
      visit(c);
      out.add(c); // (depois dos filhos dele)
    }
  }

  visit(root);
  return out;
}

/// Quantas leituras do ps, no máximo, até não aparecer nenhum descendente novo.
const _treeRounds = 10;

/// A tabela `pid ppid` do sistema, pelo ps sem shell ('' se não correr).
String _psTable() {
  try {
    final r = Process.runSync('ps', ['-A', '-o', 'pid=', '-o', 'ppid=']);
    return r.exitCode == 0 ? '${r.stdout}' : '';
  } on ProcessException {
    return '';
  }
}

/// Fora do Windows: mata os descendentes de [pid] com o SIGKILL. Primeiro congela a raiz e cada
/// descendente que aparece (SIGSTOP), para nenhum criar filhos novos, e volta a ler a tabela até
/// não aparecer nenhum novo (no máximo [_treeRounds] leituras); só então mata, os mais fundos
/// primeiro. O próprio [pid] fica congelado: mata-o quem chama. Nunca toca no pid 1 nem abaixo.
/// [readPs] e [signal] são para os testes (por omissão o ps e o Process.killPid).
void killPosixTree(
  int pid, {
  String Function() readPs = _psTable,
  void Function(int pid, ProcessSignal signal)? signal,
}) {
  final send = signal ?? (int p, ProcessSignal s) => Process.killPid(p, s);
  if (pid <= 1) return;
  send(pid, ProcessSignal.sigstop);
  final all = <int>{};
  for (var round = 0; round < _treeRounds; round++) {
    var fresh = false;
    for (final d in descendantPids(pid, readPs())) {
      if (d > 1 && all.add(d)) {
        send(d, ProcessSignal.sigstop);
        fresh = true;
      }
    }
    if (!fresh) break;
  }
  for (final d in all) {
    send(d, ProcessSignal.sigkill);
  }
}
