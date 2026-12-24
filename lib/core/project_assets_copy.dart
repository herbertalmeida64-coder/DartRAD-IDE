// Atrito 6 (1.2): «Adicionar ficheiro à app». O ficheiro vem de fora do projeto (escolha do utilizador) e o
// destino é só assets/<pasta>/<nome limpo>, com a pasta da lista branca. Nunca se sobrepõe nada (também sem
// distinguir maiúsculas), nunca se segue uma ligação, o teto de bytes conta o que foi LIDO e o destino
// reconfere-se antes de ficar (TOCTOU). Nada fica para trás se falhar.

import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'project_assets.dart';

/// A frase fixa de qualquer recusa da cópia: nunca repete caminhos nem nomes.
const kAssetCopyRefusedMessage = 'Não foi possível adicionar o ficheiro à app.';

class AssetCopyRefused implements Exception {
  const AssetCopyRefused();
  String get message => kAssetCopyRefusedMessage;
  @override
  String toString() => message;
}

const _folderExtensions = {
  'audio': {'mp3', 'wav', 'ogg', 'm4a'},
  'fonts': {'ttf', 'otf'},
  'data': {'json', 'txt', 'csv', 'md'},
  'docs': {'md', 'txt', 'csv', 'json'},
};
const _binaryExt = {'ttf', 'otf', 'mp3', 'wav', 'ogg', 'm4a'};
const _maxName = 64;
const _chunk = 64 * 1024;
final _unsafe = RegExp(r'[^A-Za-z0-9._-]');
final _badFirst = RegExp(r'^[^A-Za-z0-9_-]');
const _reserved = {
  'CON', 'PRN', 'AUX', 'NUL', 'COM1', 'COM2', 'COM3', 'COM4', 'COM5', 'COM6', 'COM7', 'COM8', 'COM9',
  'LPT1', 'LPT2', 'LPT3', 'LPT4', 'LPT5', 'LPT6', 'LPT7', 'LPT8', 'LPT9',
};

/// O nome com que [raw] fica em assets/[folder]/, ou null se não pode ficar: só o nome base (sem pastas),
/// o que não é da lista branca vira `_`, um ponto ou outro caracter à frente vira `_`, um nome reservado do
/// Windows ganha `_`, no máximo 64 caracteres e a extensão em minúsculas e permitida para a pasta.
String? cleanAssetName(String raw, String folder) {
  final allowed = _folderExtensions[folder];
  if (allowed == null) return null;
  final base = raw.split(RegExp(r'[\\/]')).last;
  final dot = base.lastIndexOf('.');
  if (dot <= 0 || dot == base.length - 1) return null;
  final ext = base.substring(dot + 1).toLowerCase();
  if (!allowed.contains(ext)) return null;
  var stem = base.substring(0, dot).replaceAll(_unsafe, '_').replaceFirst(_badFirst, '_');
  if (_reserved.contains(stem.split('.').first.toUpperCase())) stem = '_$stem';
  final room = _maxName - 1 - ext.length;
  if (stem.length > room) stem = stem.substring(0, room);
  final name = '$stem.$ext';
  try {
    validateAssetList(['assets/$folder/$name']);
  } on AssetListInvalid {
    return null;
  }
  return name;
}

/// Copia [source] para assets/[folder]/ de [projectDir] e devolve o caminho para a lista do projeto.
/// [usedBytes] é o que a lista já ocupa (para o teto do total); [maxBytes] baixa o teto por ficheiro (testes).
/// Qualquer problema é [AssetCopyRefused] e não deixa ficheiros (nem temporários) para trás.
String copyAssetIntoProject({
  required String projectDir,
  required String source,
  required String folder,
  int usedBytes = 0,
  int? maxBytes,
}) {
  try {
    return _copy(projectDir, source, folder, usedBytes, maxBytes);
  } on FileSystemException {
    throw const AssetCopyRefused();
  }
}

bool _isFile(String path) => FileSystemEntity.typeSync(path, followLinks: false) == FileSystemEntityType.file;

/// Lê [source] com teto pelos bytes lidos (nunca pelo tamanho que o disco diz).
Uint8List _readCapped(String source, int cap) {
  if (cap < 0 || !_isFile(source)) throw const AssetCopyRefused();
  final raf = File(source).openSync();
  try {
    final out = BytesBuilder(copy: false);
    while (true) {
      final part = raf.readSync(_chunk);
      if (part.isEmpty) break;
      if (out.length + part.length > cap) throw const AssetCopyRefused();
      out.add(part);
    }
    return out.takeBytes();
  } finally {
    raf.closeSync();
  }
}

/// A pasta assets/[folder] do projeto, criada se faltar, sempre uma pasta de verdade (nem ligação nem
/// junção) cujo caminho real é o esperado dentro da pasta REAL do projeto; devolve esse caminho real.
String _destinationDir(String projectDir, String folder) {
  final root = Directory(projectDir).resolveSymbolicLinksSync();
  var cur = projectDir;
  for (final part in ['assets', folder]) {
    cur = p.join(cur, part);
    var type = FileSystemEntity.typeSync(cur, followLinks: false);
    if (type == FileSystemEntityType.notFound) {
      Directory(cur).createSync();
      type = FileSystemEntity.typeSync(cur, followLinks: false);
    }
    if (type != FileSystemEntityType.directory) throw const AssetCopyRefused();
  }
  final real = Directory(cur).resolveSymbolicLinksSync();
  if (real.toLowerCase() != p.join(root, 'assets', folder).toLowerCase()) throw const AssetCopyRefused();
  return real; // o caminho REAL: é ele que se reconfere antes de o ficheiro ficar
}

final _staleTemp = RegExp(r'^\.dartrad-[0-9a-f]{1,8}\.tmp$');

/// Um crash a meio deixa um `.dartrad-<hex>.tmp`: apaga-se à entrada (só ficheiros regulares com esse nome).
void _removeStaleTemps(String dir) {
  for (final e in Directory(dir).listSync(followLinks: false)) {
    if (e is File && _staleTemp.hasMatch(p.basename(e.path))) e.deleteSync();
  }
}

String _copy(String projectDir, String source, String folder, int usedBytes, int? maxBytes) {
  final name = cleanAssetName(source, folder);
  if (name == null) throw const AssetCopyRefused();
  final ext = name.substring(name.lastIndexOf('.') + 1);
  final perFile = maxBytes ?? (_binaryExt.contains(ext) ? kMaxAssetBinaryBytes : kMaxAssetDataBytes);
  final cap = min(perFile, kMaxAssetTotalBytes - usedBytes);
  final bytes = _readCapped(source, cap);
  if (!_isFile(source)) throw const AssetCopyRefused(); // continua a ser um ficheiro regular depois de lido

  final dir = _destinationDir(projectDir, folder);
  _removeStaleTemps(dir);
  final taken = Directory(dir).listSync(followLinks: false).map((e) => p.basename(e.path).toLowerCase());
  if (taken.contains(name.toLowerCase())) throw const AssetCopyRefused();

  final dest = File(p.join(dir, name));
  final tmp = File(p.join(dir, '.dartrad-${Random.secure().nextInt(1 << 32).toRadixString(16)}.tmp'));
  var claimed = false;
  var placed = false;
  try {
    tmp.createSync(exclusive: true);
    tmp.writeAsBytesSync(bytes, flush: true);
    dest.createSync(exclusive: true); // reserva o nome sem poder sobrepor
    claimed = true;
    // O caminho REAL da pasta tem de ser o mesmo de há pouco (e a reserva do nome continua a ser um ficheiro regular).
    if (_destinationDir(projectDir, folder) != dir || !_isFile(dest.path)) throw const AssetCopyRefused();
    tmp.renameSync(dest.path);
    placed = true;
    if (!_isFile(dest.path)) throw const AssetCopyRefused();
    return 'assets/$folder/$name';
  } finally {
    if (tmp.existsSync()) tmp.deleteSync();
    if (claimed && !placed && dest.existsSync()) dest.deleteSync();
  }
}
