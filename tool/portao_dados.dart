// O portão e os dados de desenho (m4-importador-1-1-20, fatia do Importador). O dados.dart é código
// do utilizador: o portão só o corre numa cópia de medição, com as três exigências da revisão de
// segurança (história m4-importador-1-1-20):
//  1. confiança explícita, guardada fora do projeto, pelo hash (designTrustHash do Produto): o
//     rascunho que o próprio portão escreve na cópia fica confiado na confiança do portão (na pasta
//     de saída, fora da cópia); o dados.dart que veio do projeto só corre se o utilizador confiou
//     nele na origem e a cópia tem o mesmo hash;
//  2. o processo sem shell, na raiz canónica da cópia, com o ambiente limpo do Produto, num Job
//     Object, com tempo limite e a árvore morta no fim;
//  3. o designDataLeaks antes: com uma fuga no lib/, não se corre.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:dartrad_studio/core/job_kill.dart';
import 'package:dartrad_studio/core/windows_tools.dart' show systemTool;
import 'package:path/path.dart' as p;

import 'portao_seguro.dart' show killPosixTree;

/// O que o portão pode fazer com os dados de desenho de uma cópia.
enum DesignRunState {
  /// A cópia não tem dartrad_design/dados.dart: nada a correr.
  semDados,

  /// O lib/ da cópia importa o dartrad_design: não se corre.
  fuga,

  /// Há dados.dart, mas sem confiança (ou mudou depois dela): não se corre.
  porConfiar,

  /// Confiado: pode correr.
  confiado,
}

/// Se o dados.dart da cópia em [copyDir] pode correr. [store] é a confiança do portão (na pasta de
/// saída, fora da cópia); [userStore], a do utilizador (por omissão a do perfil), vale para o
/// dados.dart do projeto de origem em [sourceDir], com o mesmo hash na cópia.
({DesignRunState state, List<String> leaks}) designRunCheck({
  required String copyDir,
  required String sourceDir,
  required String store,
  String? userStore,
}) {
  final file = p.join(copyDir, designDataFile);
  if (FileSystemEntity.typeSync(file, followLinks: false) == FileSystemEntityType.notFound) {
    return (state: DesignRunState.semDados, leaks: const <String>[]);
  }
  final leaks = designDataLeaks(copyDir);
  if (leaks.isNotEmpty) return (state: DesignRunState.fuga, leaks: leaks);
  if (trustedDesignData(copyDir, store: store)) return (state: DesignRunState.confiado, leaks: const <String>[]);
  // A confiança do utilizador cobre o dados.dart, o dartrad_design/ e o pubspec e o lock da origem
  // (o designTrustHash). Na cópia, o pubspec e o lock são do banco (os caminhos absolutos e o
  // flutter_test escritos por ele a partir do pubspec da origem, e o lock do pub get da cópia, que
  // não se copia): compará-los dava sempre diferente. Compara-se o dartrad_design/ byte a byte; o
  // pubspec da origem continua coberto, porque a confiança na origem é pelo hash completo.
  final fromUser = trustedDesignData(sourceDir, store: userStore ?? designTrustStorePath());
  final same = fromUser && sameDesignData(sourceDir, copyDir);
  return (state: same ? DesignRunState.confiado : DesignRunState.porConfiar, leaks: const <String>[]);
}

/// O maior total de bytes do dartrad_design/ que se compara (o mesmo teto da confiança).
const _designCompareMaxBytes = 4 * 1024 * 1024;

/// Os ficheiros do dartrad_design/ de [dir] (caminho relativo com / → bytes), com as regras da
/// confiança: o dados.dart é um ficheiro do projeto até [designDataMaxBytes], sem links em lado
/// nenhum da pasta, e até [_designCompareMaxBytes] no total. null se não servir.
Map<String, List<int>>? _designFiles(String dir) {
  final root = p.canonicalize(dir);
  final folder = p.join(dir, designDataDir);
  final main = p.join(dir, designDataFile);
  if (FileSystemEntity.typeSync(folder, followLinks: false) != FileSystemEntityType.directory) return null;
  if (FileSystemEntity.typeSync(main, followLinks: false) != FileSystemEntityType.file) return null;
  if (!p.isWithin(root, p.canonicalize(main))) return null;
  try {
    if (File(main).lengthSync() > designDataMaxBytes) return null;
    final out = <String, List<int>>{};
    var total = 0;
    for (final e in Directory(folder).listSync(recursive: true, followLinks: false)) {
      if (e is Link) return null;
      if (e is! File) continue;
      final bytes = e.readAsBytesSync();
      total += bytes.length;
      if (total > _designCompareMaxBytes) return null;
      out[p.relative(e.path, from: dir).replaceAll(r'\', '/')] = bytes;
    }
    return out;
  } on FileSystemException {
    return null;
  }
}

/// Se o dartrad_design/ da cópia em [copyDir] é igual ao da origem em [sourceDir]: os mesmos
/// ficheiros, com os mesmos bytes (nem a mais, nem a menos). Com dúvida (um link, grande demais,
/// um ficheiro que não se lê): false.
bool sameDesignData(String sourceDir, String copyDir) {
  final a = _designFiles(sourceDir);
  final b = _designFiles(copyDir);
  if (a == null || b == null || a.length != b.length) return false;
  for (final MapEntry(key: name, value: bytes) in a.entries) {
    final other = b[name];
    if (other == null || other.length != bytes.length) return false;
    for (var i = 0; i < bytes.length; i++) {
      if (bytes[i] != other[i]) return false;
    }
  }
  return true;
}

/// A confiança do portão da cópia em [copyDir]: um ficheiro por cópia, ao lado das cópias
/// (`<saída>/confianca_portao/<projeto>.json`). Os projetos medem-se em paralelo, em isolates: um
/// ficheiro partilhado perdia entradas (ler, mudar e escrever o mapa inteiro) e chocava no .tmp.
String designGateStore(String copyDir) =>
    p.join(p.dirname(p.dirname(copyDir)), 'confianca_portao', '${p.basename(copyDir)}.json');

/// Os totais da corrida dos dados de desenho em [out]: cada unidade de [units] (unidade → formulário)
/// abre ([ok]) ou falha ([failed], com o motivo). Sem nenhum teste acabado (o caminho recusado, o
/// tempo limite, a compilação que falha: [exitCode]), a corrida não correu: `estado: naoCorreu`, com
/// o motivo, e nenhum formulário conta como falha (senão um problema do ambiente parecia N ecrãs
/// que não abrem com os dados).
void designOutcome(
  Map<String, Object?> out,
  Map<String, String> units, {
  required Set<String> ok,
  required Map<String, String> failed,
  required int exitCode,
}) {
  final abrem = <String>[], falham = <String, String>{};
  out['abrem'] = abrem;
  out['falham'] = falham;
  if (ok.isEmpty && failed.isEmpty) {
    out['estado'] = 'naoCorreu';
    out['motivo'] = 'nenhum teste acabou (código $exitCode)';
    return;
  }
  for (final MapEntry(key: unit, value: form) in units.entries) {
    if (ok.contains(unit) && !failed.containsKey(unit)) {
      abrem.add(form);
    } else {
      falham[form] = failed[unit] ?? 'sem resultado (código $exitCode)';
    }
  }
}

/// Escreve o rascunho [draft] no dartrad_design/dados.dart da cópia em [copyDir] e confia nele na
/// confiança do portão ([store]), pelo hash do que escreveu. Só se o ficheiro ainda não existir
/// (a criação é exclusiva: nunca por cima do dados.dart que veio do projeto) e sem links no caminho.
/// Devolve se escreveu.
bool writeDraftTrusted({required String copyDir, required String draft, required String store}) {
  final dir = p.join(copyDir, designDataDir);
  final file = p.join(copyDir, designDataFile);
  if (FileSystemEntity.typeSync(file, followLinks: false) != FileSystemEntityType.notFound) return false;
  if (FileSystemEntity.isLinkSync(dir)) return false;
  Directory(dir).createSync(recursive: true);
  final root = p.canonicalize(copyDir);
  if (!p.isWithin(root, p.canonicalize(dir)) || FileSystemEntity.isLinkSync(dir)) return false;
  final f = File(file);
  try {
    f.createSync(exclusive: true);
  } on FileSystemException {
    return false; // apareceu entretanto: não é nosso
  }
  try {
    f.writeAsStringSync(draft, flush: true);
    Directory(p.dirname(store)).createSync(recursive: true);
    final hash = designTrustHash(copyDir);
    return hash != null && trustDesignData(copyDir, store: store, expectedHash: hash);
  } on FileSystemException {
    // (um rascunho a meio não fica: sem ele, a cópia fica sem dados de desenho, como antes)
    if (f.existsSync()) f.deleteSync();
    return false;
  }
}

/// O ambiente do processo que corre os dados de desenho: o limpo do Produto (sem as variáveis e os
/// segredos de quem chama), e o cmd dos .bat do Flutter sem ir buscar executáveis à pasta da cópia.
Map<String, String> designRunEnvironment(Map<String, String> parent) => {
  ...designPreviewEnvironment(parent),
  'NoDefaultCurrentDirectoryInExePath': '1',
};

/// Corre `flutter [args]` na cópia em [copyDir] para os testes dos dados de desenho: sem shell
/// (o [flutterCmd] é o caminho do flutter.bat, e o caminho da cópia tem de passar no safeForBatch),
/// na raiz canónica da cópia, com o [designRunEnvironment], num Job Object, e morto (a árvore toda)
/// ao fim de [limit]. Devolve o código de saída e o que escreveu; um caminho recusado dá o código 2.
Future<ProcessResult> runDesignTool(String flutterCmd, String copyDir, List<String> args, Duration limit) async {
  final cwd = p.canonicalize(copyDir);
  if (!safeForBatch(cwd) || args.any((a) => !safeForBatch(a))) {
    return ProcessResult(0, 2, '', 'caminho recusado para o flutter.bat: $cwd');
  }
  final proc = await Process.start(
    flutterCmd,
    args,
    workingDirectory: cwd,
    environment: designRunEnvironment(Platform.environment),
    includeParentEnvironment: false,
  );
  final job = startJobSession(proc.pid);
  final out = StringBuffer(), err = StringBuffer();
  final outDone = proc.stdout.transform(const Utf8Decoder(allowMalformed: true)).forEach(out.write);
  final errDone = proc.stderr.transform(const Utf8Decoder(allowMalformed: true)).forEach(err.write);
  var killed = false;
  final timer = Timer(limit, () {
    killed = true;
    if (job == null || !killJobTree(job)) {
      // (primeiro a árvore e só depois o processo: com o pai morto, os filhos perdem a ligação)
      if (Platform.isWindows) {
        // (pelo caminho completo do System32: um taskkill.exe na pasta da cópia nunca corre)
        Process.runSync(systemTool('taskkill'), ['/F', '/T', '/PID', '${proc.pid}']);
      } else {
        killPosixTree(proc.pid);
      }
      proc.kill(ProcessSignal.sigkill);
    }
  });
  final code = await proc.exitCode;
  timer.cancel();
  if (job != null) closeJobSession(job);
  // (um neto já reparentado com o tubo aberto não deixa a leitura acabar: não se espera para sempre)
  await Future.wait([outDone, errDone]).timeout(const Duration(seconds: 10), onTimeout: () => const []);
  return ProcessResult(proc.pid, killed ? 124 : code, out.toString(), err.toString());
}
