// Escrita atómica de um ficheiro de texto: escreve-se um temporário na MESMA pasta e troca-se pelo
// original com um rename. Se falhar a meio, o original fica como estava e o temporário apaga-se.
// Todas as gravações do IDE passam por aqui (decisão do Líder, 08/12, depois da Segurança).
//  - Uma ligação simbólica grava-se no alvo (com o temporário ao lado do alvo), para a ligação ficar.
//  - Uma ligação física deixa de o ser (o rename troca o nome): o outro nome fica com o conteúdo antigo.
//  - No Windows, o rename falha se outro programa tiver o ficheiro aberto sem partilha (antivírus,
//    indexador): tenta-se 3 vezes, 50 ms entre elas; se não der, erro claro e o original intacto.
//  - Os temporários têm um nome nosso (ver [isAtomicTemp]); os esquecidos apagam-se ao abrir o projeto.
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;

import 'lsp_cliente.dart' show realPath;
import 'windows_tools.dart' show livePids;

final _rnd = Random();

const _bom = '﻿';

/// Quantas vezes se tenta o rename, e quanto se espera entre elas.
const atomicRenameTries = 3;
const atomicRenameWait = Duration(milliseconds: 50);

/// O nome dos nossos temporários: `.<nome>.<pid>_<número>.tmp`.
final _tempName = RegExp(r'^\..+\.(\d+)_\d+\.tmp$');

/// Se [path] é um temporário da escrita atómica (pelo nome).
bool isAtomicTemp(String path) => _tempName.hasMatch(p.basename(path));

/// Se [path] começa por um BOM UTF-8 (EF BB BF).
bool _hasBom(String path) {
  try {
    final f = File(path).openSync();
    try {
      final b = f.readSync(3);
      return b.length == 3 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF;
    } finally {
      f.closeSync();
    }
  } on FileSystemException {
    return false;
  }
}

/// Se [path] existe e é só de leitura (o rename por cima falharia).
bool _readOnly(String path) {
  final s = FileStat.statSync(path);
  return s.type == FileSystemEntityType.file && s.mode & 0x92 == 0;
}

/// Recusa uma gravação em [path] que não fique, pelo caminho real, dentro da pasta do projeto
/// [projectRoot]: um ficheiro fora dela, ou uma ligação ou junção (em qualquer pasta do caminho) cujo
/// destino real [target] fique fora (um lib/rad que seja junção para fora não escreve lá fora).
void _checkInsideProject(String projectRoot, String path, String target) {
  final r = p.canonicalize(projectRoot);
  final lexical = p.canonicalize(p.absolute(path));
  final realRoot = realPath(projectRoot);
  final realTarget = p.join(realPath(p.dirname(target)), p.basename(target));
  if (!p.isWithin(r, lexical) || !p.isWithin(realRoot, realTarget)) {
    throw FileSystemException(
      '${p.basename(path)} não foi gravado: o destino real fica fora da pasta do projeto (uma ligação ou junção)',
      path,
    );
  }
}

/// Escreve [text] em [path] atomicamente (ver o topo). O BOM UTF-8 que o ficheiro tinha fica (se o
/// texto não o trouxer); as mudanças de linha ficam como vêm no texto. Lança [FileSystemException] se
/// não conseguir, com uma mensagem clara: [path] fica como estava e não sobra temporário.
/// [followLinks]: uma ligação simbólica grava-se no alvo (as gravações do utilizador); sem isso (as
/// edições do servidor) troca-se a própria ligação. [projectRoot]: a pasta do projeto, para as
/// gravações de projeto (ver [AtomicFileWrite.writeProjectText]). [beforeRename] só para os testes.
void writeTextAtomic(
  String path,
  String text, {
  String? projectRoot,
  bool followLinks = true,
  void Function()? beforeRename,
}) {
  var target = path;
  if (followLinks && FileSystemEntity.isLinkSync(path)) {
    target = File(path).resolveSymbolicLinksSync();
  }
  if (projectRoot != null) _checkInsideProject(projectRoot, path, target);
  if (_readOnly(target)) {
    throw FileSystemException('${p.basename(target)} é só de leitura: não foi gravado', target);
  }
  final out = !text.startsWith(_bom) && _hasBom(target) ? '$_bom$text' : text;
  final tmp = File(p.join(p.dirname(target), '.${p.basename(target)}.${pid}_${_rnd.nextInt(1 << 32)}.tmp'));
  try {
    tmp.writeAsStringSync(out, flush: true);
    beforeRename?.call();
    for (var i = 1;; i++) {
      try {
        tmp.renameSync(target);
        return;
      } on FileSystemException catch (e) {
        if (i >= atomicRenameTries) {
          throw FileSystemException(
            '${p.basename(target)} está a ser usado por outro programa (antivírus, indexador, o Flutter): '
            'não foi gravado e ficou como estava; tenta outra vez',
            target,
            e.osError,
          );
        }
        sleep(atomicRenameWait);
      }
    }
  } on Object {
    try {
      if (tmp.existsSync()) tmp.deleteSync();
    } on FileSystemException {
      // apaga-se ao abrir o projeto (removeAtomicTemps); o original não foi tocado
    }
    rethrow;
  }
}

/// Apaga os temporários da escrita atómica que ficaram esquecidos dentro de [dir] (só os com o nosso
/// nome; não entra em build, .dart_tool, .git nem nas ligações). Devolve quantos apagou.
int removeAtomicTemps(String dir) {
  var n = 0;
  void walk(Directory d) {
    final List<FileSystemEntity> items;
    try {
      items = d.listSync(followLinks: false);
    } on FileSystemException {
      return;
    }
    for (final e in items) {
      final name = p.basename(e.path);
      if (e is Directory) {
        if (name == 'build' || name == '.dart_tool' || name == '.git' || name == 'node_modules') continue;
        walk(e);
      } else if (e is File && isAtomicTemp(name)) {
        try {
          e.deleteSync();
          n++;
        } on FileSystemException {
          // fica para a próxima
        }
      }
    }
  }

  walk(Directory(dir));
  return n;
}

/// Apaga os temporários da escrita atómica esquecidos em [dir] (só no primeiro nível: a pasta das definições,
/// %APPDATA%\DartRAD) que sejam de processos que já não existem. Nunca o deste processo nem o de outro vivo
/// (outra instância do IDE pode estar a meio de gravar). [alive] diz os PIDs vivos; sem resposta (null ou
/// um erro), não apaga nada. Nunca lança: o arranque não falha por isto. Devolve quantos apagou.
Future<int> removeStaleAtomicTemps(String dir, {Future<Set<int>?> Function() alive = livePids}) async {
  try {
    final d = Directory(dir);
    // Só na pasta das definições (sem APPDATA, o dartradDataDir cairia na pasta temporária do sistema, onde
    // há ficheiros de outros programas).
    if (p.basename(p.normalize(dir)).toLowerCase() != 'dartrad' || !d.existsSync()) return 0;
    final temps = <File, int>{};
    for (final e in d.listSync(followLinks: false)) {
      final m = e is File ? _tempName.firstMatch(p.basename(e.path)) : null;
      final owner = m == null ? null : int.tryParse(m.group(1)!);
      if (owner != null) temps[e as File] = owner; // um número que não cabe num int: não é nosso, fica
    }
    if (temps.isEmpty) return 0;
    final vivos = await alive();
    if (vivos == null) return 0;
    var n = 0;
    for (final MapEntry(key: f, value: owner) in temps.entries) {
      if (owner == pid || vivos.contains(owner)) continue;
      try {
        f.deleteSync();
        n++;
      } on FileSystemException {
        // fica para o próximo arranque
      }
    }
    return n;
  } on Object {
    // nada disto pode impedir o IDE de arrancar
    return 0;
  }
}

/// Gravar um [File] pela escrita atómica (o mesmo que [writeTextAtomic]).
extension AtomicFileWrite on File {
  /// Um ficheiro que NÃO é do projeto (as definições do IDE em %APPDATA%).
  void writeTextAtomicSync(String text) => writeTextAtomic(path, text);

  /// Um ficheiro do projeto em [projectRoot]: recusa se, pelo caminho real, ficar fora dele. Uma raiz
  /// vazia é um erro de programação (assert, e recusa).
  void writeProjectText(String projectRoot, String text) {
    assert(projectRoot.isNotEmpty, 'gravação de projeto sem a raiz do projeto');
    if (projectRoot.isEmpty) {
      throw FileSystemException('${p.basename(path)} não foi gravado: falta a pasta do projeto', path);
    }
    writeTextAtomic(path, text, projectRoot: projectRoot);
  }

  Future<void> writeProjectTextAsync(String projectRoot, String text) async => writeProjectText(projectRoot, text);
}
