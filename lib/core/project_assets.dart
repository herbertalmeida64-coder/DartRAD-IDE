// Atrito 6 (1.2): ficheiros da app que não são imagens (áudio, JSON, documentos, fontes).
// A lista `assets` do .radproj é entrada NÃO CONFIÁVEL: aqui valida-se só a SINTAXE (lista branca)
// e faz-se a secção marcada do pubspec. A existência, o tipo e o realpath validam-se ao gravar.

import 'dart:io';

import 'package:path/path.dart' as p;

/// A frase fixa de qualquer recusa: nunca repete o caminho recebido.
const kAssetListInvalidMessage = 'A lista de ficheiros da app não é válida.';

class AssetListInvalid implements Exception {
  const AssetListInvalid();
  String get message => kAssetListInvalidMessage;
  @override
  String toString() => message;
}

const kAssetFolders = {'audio', 'data', 'fonts', 'docs'};
const kAssetExtensions = {
  'png', 'jpg', 'jpeg', 'webp', 'gif', 'svg', 'json', 'txt', 'md', 'csv', 'ttf', 'otf', 'mp3', 'wav', 'ogg', 'm4a',
};
const kMaxAssets = 200;
const _maxPathLength = 100;
const _maxLevels = 4;
const _reservedWindows = {
  'CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
  'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9',
};
final _component = RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9._-]{0,63}$');

bool _validPath(Object? raw) {
  if (raw is! String || raw.isEmpty || raw.length > _maxPathLength) return false;
  final parts = raw.split('/');
  if (parts.length < 3 || parts.length > _maxLevels) return false;
  if (parts[0] != 'assets' || !kAssetFolders.contains(parts[1])) return false;
  for (final c in parts) {
    if (!_component.hasMatch(c) || c.endsWith('.')) return false;
    if (_reservedWindows.contains(c.split('.').first.toUpperCase())) return false;
  }
  final last = parts.last;
  final dot = last.lastIndexOf('.');
  return dot > 0 && kAssetExtensions.contains(last.substring(dot + 1));
}

/// A lista [raw] (lida do .radproj) validada: devolve os caminhos ou lança [AssetListInvalid] ao
/// primeiro inválido (recusa-se a lista inteira, não só o item). `null` e lista vazia dão vazio.
List<String> validateAssetList(Object? raw) {
  if (raw == null) return const [];
  if (raw is! List || raw.length > kMaxAssets) throw const AssetListInvalid();
  final seen = <String>{};
  final out = <String>[];
  for (final item in raw) {
    if (!_validPath(item)) throw const AssetListInvalid();
    final path = item as String;
    if (!seen.add(path.toLowerCase())) throw const AssetListInvalid();
    out.add(path);
  }
  return List.unmodifiable(out);
}

/// A chamada gerada no arranque com a lista fechada, ou null sem ficheiros. Os caminhos passam
/// pela lista branca, por isso as aspas simples nunca precisam de escape.
String? assetsDeclareSource(List<String> paths) {
  final valid = validateAssetList(paths);
  if (valid.isEmpty) return null;
  return "TAssets.declare(const [${valid.map((e) => "'$e'").join(', ')}]);";
}

const _begin = '# --- DartRAD: ficheiros (gerado a partir do .radproj; não editar) ---';
const _end = '# --- fim dos ficheiros ---';

/// O pubspec [text] com a secção marcada dos ficheiros de [paths], refeita a cada chamada. Nunca
/// cria uma segunda chave `assets:`: com uma lista à mão em bloco, a secção entra DENTRO dela (o
/// texto à mão fica intacto); com a lista em `[ ]`, noutra forma ou com `flutter:` numa linha,
/// recusa com [AssetListInvalid]. Um item já declarado à mão não se repete. Os fins de linha
/// ficam os do ficheiro.
String pubspecWithProjectAssets(String text, List<String> paths) {
  final valid = validateAssetList(paths);
  final crlf = text.contains('\r\n');
  final lines = text.replaceAll('\r\n', '\n').split('\n');
  String done() {
    final t = lines.join('\n');
    return crlf ? t.replaceAll('\n', '\r\n') : t;
  }

  int indentOf(String l) => l.length - l.trimLeft().length;
  // retira a secção marcada anterior
  final b = lines.indexWhere((l) => l.trim() == _begin);
  if (b >= 0) {
    final e = lines.indexWhere((l) => l.trim() == _end, b);
    if (e < 0) throw const AssetListInvalid();
    // (a secção criada por nós começa com a marca, antes do `flutter:` ou do `assets:` que criámos,
    // por isso sai tudo junto; o branco que a separava do resto também)
    var from = b;
    if (indentOf(lines[b]) == 0 && b > 0 && lines[b - 1].trim().isEmpty) from = b - 1;
    // Outro código pode ter escrito DENTRO da secção, a seguir ao `assets:` que criámos (o pubspecWithImages
    // põe aí `- assets/images/`): o que não é nosso não se perde. Sobrando alguma linha assim, ficam também as
    // chaves `flutter:`/`assets:` que a seguram, no sítio da secção, e os nossos itens e marcas saem.
    final keys = RegExp(r'^\s*(flutter|assets):\s*$');
    final ours = RegExp(r'^\s*- "assets/(audio|data|fonts|docs)/[^"\n]*"\s*$');
    bool isOurs(String l) => l.trim().isEmpty || l.trim() == _begin || l.trim() == _end || ours.hasMatch(l);
    final region = lines.sublist(b, e + 1);
    final foreign = region.where((l) => !isOurs(l) && !keys.hasMatch(l));
    final kept = foreign.isEmpty ? const <String>[] : [for (final l in region) if (keys.hasMatch(l) || !isOurs(l)) l];
    lines.replaceRange(from, e + 1, [if (kept.isNotEmpty && from < b) '', ...kept]);
  }
  if (valid.isEmpty) return done();

  int indent(String l) => l.length - l.trimLeft().length;
  bool meaningful(String l) => l.trim().isNotEmpty && !l.trimLeft().startsWith('#');
  String quote(String s) => '"$s"';

  if (lines.any((l) => RegExp(r'^flutter:\s*[^\s#]').hasMatch(l))) throw const AssetListInvalid();
  final f = lines.indexWhere((l) => RegExp(r'^flutter:\s*(#.*)?$').hasMatch(l));
  if (f < 0) {
    while (lines.isNotEmpty && lines.last.trim().isEmpty) {
      lines.removeLast();
    }
    lines.addAll(['', _begin, 'flutter:', '  assets:', ...valid.map((e) => '    - ${quote(e)}'), _end, '']);
    return done();
  }
  var end = lines.length;
  for (var i = f + 1; i < lines.length; i++) {
    if (meaningful(lines[i]) && indent(lines[i]) == 0) {
      end = i;
      break;
    }
  }
  int? child;
  for (var i = f + 1; i < end; i++) {
    if (meaningful(lines[i])) {
      child = indent(lines[i]);
      break;
    }
  }
  final ind = ' ' * (child ?? 2);
  for (var i = f + 1; i < end; i++) {
    final m = RegExp(r'^(\s+)assets:\s*(.*)$').firstMatch(lines[i]);
    if (m == null || m[1]!.length != (child ?? -1)) continue;
    final rest = m[2]!.trim();
    if (rest.isNotEmpty && !rest.startsWith('#')) throw const AssetListInvalid();
    // a lista à mão: os itens, a indentação e o último
    var itemIndent = '${m[1]}  ';
    var last = i;
    final hand = <String>{};
    for (var j = i + 1; j < end; j++) {
      if (!meaningful(lines[j])) continue;
      final t = lines[j].trimLeft();
      if (!t.startsWith('-') || indent(lines[j]) < m[1]!.length) break;
      itemIndent = ' ' * indent(lines[j]);
      last = j;
      hand.add(t.substring(1).split('#').first.trim().replaceAll(RegExp('''^["']|["']\$'''), ''));
    }
    final fresh = valid.where((e) => !hand.contains(e)).toList();
    if (fresh.isEmpty) return done();
    lines.insertAll(last + 1, ['$itemIndent$_begin', ...fresh.map((e) => '$itemIndent- ${quote(e)}'), '$itemIndent$_end']);
    return done();
  }
  lines.insertAll(f + 1, ['$ind$_begin', '${ind}assets:', ...valid.map((e) => '$ind  - ${quote(e)}'), '$ind$_end']);
  return done();
}

// ---- no disco ----

const kMaxAssetDataBytes = 5 * 1024 * 1024;
const kMaxAssetBinaryBytes = 25 * 1024 * 1024;
const kMaxAssetTotalBytes = 100 * 1024 * 1024;

/// O aviso fixo de um ficheiro que o projeto declara e já não está na pasta (apagado à mão).
const kAssetDroppedNotice = 'Um ficheiro da app já não está na pasta do projeto e saiu da lista.';

const _binaryExtensions = {'ttf', 'otf', 'mp3', 'wav', 'ogg', 'm4a'};

/// Os itens de [paths] (já validados na sintaxe) que ainda existem na pasta [projectDir], pela mesma ordem, e
/// quantos saíram. Só olha se existem (ao ABRIR o projeto; o resto valida-se ao gravar: [checkAssetFiles]).
({List<String> kept, int dropped}) assetsStillThere(String projectDir, List<String> paths) {
  final kept = [
    for (final path in paths)
      if (FileSystemEntity.typeSync(p.joinAll([projectDir, ...path.split('/')]), followLinks: false) !=
          FileSystemEntityType.notFound)
        path,
  ];
  return (kept: kept, dropped: paths.length - kept.length);
}

/// O que está no disco para cada item de [paths] em [projectDir], ao GRAVAR: ficheiro regular lido SEM seguir
/// ligações (também nas pastas do caminho; uma junção do Windows conta como ligação), com o caminho real igual
/// ao esperado dentro da pasta REAL do projeto, e dentro dos limites (dados, áudio/fontes, total). Um ficheiro
/// que não existe vem em `missing` (não é uma recusa por si); tudo o resto dá `problem` com a frase fixa.
({String? problem, List<String> missing}) checkAssetFiles(
  String projectDir,
  List<String> paths, {
  int maxData = kMaxAssetDataBytes,
  int maxBinary = kMaxAssetBinaryBytes,
  int maxTotal = kMaxAssetTotalBytes,
}) {
  const bad = (problem: kAssetListInvalidMessage, missing: <String>[]);
  try {
    validateAssetList(paths);
    final root = Directory(projectDir).resolveSymbolicLinksSync();
    final missing = <String>[];
    var total = 0;
    for (final path in paths) {
      final parts = path.split('/');
      var cur = projectDir;
      var gone = false;
      for (var i = 0; i < parts.length && !gone; i++) {
        cur = p.join(cur, parts[i]);
        final type = FileSystemEntity.typeSync(cur, followLinks: false);
        final last = i == parts.length - 1;
        if (type == FileSystemEntityType.notFound) {
          gone = true;
        } else if (last ? type != FileSystemEntityType.file : type != FileSystemEntityType.directory) {
          return bad;
        }
      }
      if (gone) {
        missing.add(path);
        continue;
      }
      final real = File(cur).resolveSymbolicLinksSync().toLowerCase();
      if (real != p.joinAll([root, ...parts]).toLowerCase()) return bad;
      final size = File(cur).lengthSync();
      final ext = parts.last.substring(parts.last.lastIndexOf('.') + 1);
      if (size > (_binaryExtensions.contains(ext) ? maxBinary : maxData)) return bad;
      total += size;
      if (total > maxTotal) return bad;
    }
    return (problem: null, missing: missing);
  } on AssetListInvalid {
    return bad;
  } on FileSystemException {
    return bad;
  }
}
