// O ícone das apps geradas (m6-plataformas-1-3-3): em vez do logótipo do Flutter, um ícone neutro
// escolhido nas Opções do projeto (uma de 6 formas com uma cor, a inicial do nome sobre uma cor, ou uma
// imagem minha). Desenha-se com o dart:ui (PNG, sem dependências; o ICO do Windows leva PNGs lá dentro) e
// escreve-se só quando o utilizador escolhe, só dentro da pasta do projeto (caminho canónico, sem links
// pelo caminho, por um .tmp que muda de nome). A primeira escrita guarda os ícones de origem (os do
// flutter create) em dartrad/icones_de_origem, e a opção "Flutter" repõe-nos. A escolha guarda-se em
// dartrad/app_icon.json.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:path/path.dart' as p;

/// De onde vem o ícone.
enum AppIconKind { flutter, neutral, initial, file }

/// Quantas formas neutras há (0 a 5): círculo, quadrado arredondado, losango, hexágono, anel e barras.
const appIconShapes = 6;

/// A cor de omissão (o azul do DartRAD).
const appIconDefaultColor = 0xFF0B5CAD;

/// O tamanho máximo do PNG do utilizador, e as dimensões aceites (quadrado, de 512 a 4096).
const appIconMaxFileBytes = 4 * 1024 * 1024;
const appIconMinSide = 512;
const appIconMaxSide = 4096;

/// Onde fica a escolha e a cópia dos ícones de origem, dentro do projeto.
const appIconChoiceFile = 'dartrad/app_icon.json';
const appIconBackupDir = 'dartrad/icones_de_origem';

/// O ícone escolhido.
class AppIconChoice {
  const AppIconChoice({
    required this.kind,
    this.shape = 0,
    this.color = appIconDefaultColor,
    this.text = '',
    this.file,
  });

  /// O de omissão dos projetos novos: o círculo azul.
  static const neutral = AppIconChoice(kind: AppIconKind.neutral);

  final AppIconKind kind;

  /// A forma neutra (0 a [appIconShapes] - 1), também por trás da inicial.
  final int shape;

  /// A cor, em ARGB.
  final int color;

  /// A inicial (com [AppIconKind.initial]): uma letra.
  final String text;

  /// O PNG do utilizador (com [AppIconKind.file]).
  final String? file;

  Map<String, Object?> toJson() => {
        'kind': kind.name,
        'shape': shape,
        'color': color,
        if (text.isNotEmpty) 'text': text,
        if (file != null) 'file': file,
      };

  /// Lê uma escolha guardada; o que não for válido dá o [neutral].
  static AppIconChoice fromJson(Object? j) {
    if (j is! Map) return neutral;
    final kind = AppIconKind.values.where((k) => k.name == j['kind']).firstOrNull;
    final shape = j['shape'] ?? 0;
    final color = j['color'] ?? appIconDefaultColor;
    final text = j['text'] ?? '';
    final file = j['file'];
    if (kind == null || shape is! int || shape < 0 || shape >= appIconShapes) return neutral;
    if (color is! int || color < 0 || color > 0xFFFFFFFF) return neutral;
    if (text is! String || text.length > 1 || (text.isNotEmpty && !RegExp('^[A-Z]\$').hasMatch(text))) return neutral;
    if (file != null && (file is! String || file.length > 1024 || !_localPath(file))) return neutral;
    if (kind == AppIconKind.file && file == null) return neutral;
    return AppIconChoice(kind: kind, shape: shape, color: color, text: text, file: file as String?);
  }

  @override
  bool operator ==(Object other) =>
      other is AppIconChoice &&
      other.kind == kind &&
      other.shape == shape &&
      other.color == color &&
      other.text == text &&
      other.file == file;

  @override
  int get hashCode => Object.hash(kind, shape, color, text, file);
}

/// Um problema com o ícone (o PNG do utilizador, um link no caminho): nada se escreveu.
class AppIconError implements Exception {
  AppIconError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Um ficheiro de ícone no projeto: o caminho (com /) e o lado da imagem; no ICO, os lados de todas.
class AppIconTarget {
  const AppIconTarget(this.path, this.sizes);
  final String path;
  final List<int> sizes;
  bool get isIco => path.endsWith('.ico');
}

/// Os ícones do Windows, do Android e da Web, como o flutter create os põe.
const appIconTargets = [
  AppIconTarget('windows/runner/resources/app_icon.ico', [16, 24, 32, 48, 64, 256]),
  AppIconTarget('android/app/src/main/res/mipmap-mdpi/ic_launcher.png', [48]),
  AppIconTarget('android/app/src/main/res/mipmap-hdpi/ic_launcher.png', [72]),
  AppIconTarget('android/app/src/main/res/mipmap-xhdpi/ic_launcher.png', [96]),
  AppIconTarget('android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png', [144]),
  AppIconTarget('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png', [192]),
  AppIconTarget('web/favicon.png', [32]),
  AppIconTarget('web/icons/Icon-192.png', [192]),
  AppIconTarget('web/icons/Icon-512.png', [512]),
  AppIconTarget('web/icons/Icon-maskable-192.png', [192]),
  AppIconTarget('web/icons/Icon-maskable-512.png', [512]),
];

/// A inicial do projeto [name]: a primeira letra de A a Z, em maiúscula ('' se não houver).
String appIconInitial(String name) {
  final m = RegExp('[A-Za-z]').firstMatch(name);
  return m == null ? '' : m[0]!.toUpperCase();
}

/// Um ICO com as imagens PNG [images] (o lado e os bytes de cada), como o Windows aceita desde o Vista.
Uint8List encodeIco(List<(int, Uint8List)> images) {
  final header = 6 + 16 * images.length;
  final total = header + images.fold<int>(0, (n, i) => n + i.$2.length);
  final out = ByteData(total);
  out
    ..setUint16(0, 0, Endian.little)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, images.length, Endian.little);
  var offset = header;
  for (var i = 0; i < images.length; i++) {
    final (side, png) = images[i];
    final e = 6 + 16 * i;
    out
      ..setUint8(e, side >= 256 ? 0 : side)
      ..setUint8(e + 1, side >= 256 ? 0 : side)
      ..setUint8(e + 2, 0)
      ..setUint8(e + 3, 0)
      ..setUint16(e + 4, 1, Endian.little)
      ..setUint16(e + 6, 32, Endian.little)
      ..setUint32(e + 8, png.length, Endian.little)
      ..setUint32(e + 12, offset, Endian.little);
    final bytes = out.buffer.asUint8List();
    bytes.setRange(offset, offset + png.length, png);
    offset += png.length;
  }
  return out.buffer.asUint8List();
}

/// O ícone [c] desenhado num PNG de [size] × [size]; com [AppIconKind.file], a imagem [image].
Future<Uint8List> renderAppIconPng(AppIconChoice c, int size, {ui.Image? image}) async {
  final rec = ui.PictureRecorder();
  paintAppIcon(ui.Canvas(rec), size.toDouble(), c, image: image);
  final img = await rec.endRecording().toImage(size, size);
  try {
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) throw AppIconError('Não foi possível desenhar o ícone.');
    return data.buffer.asUint8List();
  } finally {
    img.dispose();
  }
}

/// Desenha o ícone [c] num quadrado de lado [s] (o mesmo no PNG e na pré-visualização do IDE).
void paintAppIcon(ui.Canvas canvas, double s, AppIconChoice c, {ui.Image? image}) {
  assert(c.kind != AppIconKind.file || image != null, 'uma imagem minha sem a imagem');
  if (c.kind == AppIconKind.file && image != null) {
    final src = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    canvas.drawImageRect(image, src, Rect.fromLTWH(0, 0, s, s), Paint()..filterQuality = FilterQuality.high);
    return;
  }
  _paintShape(canvas, s, c.shape, Color(c.color));
  if (c.kind == AppIconKind.initial && c.text.isNotEmpty) _paintInitial(canvas, s, c.text);
}

/// As formas neutras, com uma margem de 8 % (o Android recorta os cantos).
void _paintShape(ui.Canvas canvas, double s, int shape, Color color) {
  final paint = Paint()
    ..color = color
    ..isAntiAlias = true;
  final m = s * 0.08;
  final r = Rect.fromLTWH(m, m, s - 2 * m, s - 2 * m);
  final c = r.center;
  switch (shape) {
    case 1:
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.22)), paint);
    case 2:
      canvas.drawPath(
          Path()
            ..moveTo(c.dx, r.top)
            ..lineTo(r.right, c.dy)
            ..lineTo(c.dx, r.bottom)
            ..lineTo(r.left, c.dy)
            ..close(),
          paint);
    case 3:
      final path = Path();
      for (var i = 0; i < 6; i++) {
        final a = math.pi / 6 + i * math.pi / 3;
        final pt = Offset(c.dx + r.width / 2 * math.cos(a), c.dy + r.height / 2 * math.sin(a));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(path..close(), paint);
    case 4:
      canvas.drawCircle(
          c,
          r.width * 0.36,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = r.width * 0.2);
    case 5:
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.22)), paint);
      final bar = Paint()..color = const Color(0xCCFFFFFF);
      final h = r.height * 0.12;
      for (var i = 0; i < 3; i++) {
        final y = r.top + r.height * (0.26 + i * 0.2);
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(r.left + r.width * 0.2, y, r.width * 0.6, h), Radius.circular(h / 2)),
            bar);
      }
    default:
      canvas.drawCircle(c, r.width / 2, paint);
  }
}

/// A inicial a branco, ao centro.
void _paintInitial(ui.Canvas canvas, double s, String text) {
  final tp = TextPainter(
    text: TextSpan(
        text: text, style: TextStyle(color: const Color(0xFFFFFFFF), fontSize: s * 0.5, fontWeight: FontWeight.w700)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(canvas, Offset((s - tp.width) / 2, (s - tp.height) / 2));
  tp.dispose();
}

/// Lê e valida o PNG do utilizador: o tipo, o tamanho do ficheiro e as dimensões (quadrado, de
/// [appIconMinSide] a [appIconMaxSide]).
Future<ui.Image> _userImage(String path) async {
  if (!_localPath(path)) throw AppIconError('A imagem tem de estar neste computador (não numa pasta de rede).');
  final f = File(path);
  final stat = f.statSync();
  if (stat.type != FileSystemEntityType.file) throw AppIconError('A imagem não existe: $path');
  if (stat.size > appIconMaxFileBytes) {
    throw AppIconError('A imagem tem mais de ${appIconMaxFileBytes ~/ (1024 * 1024)} MB.');
  }
  final bytes = f.readAsBytesSync();
  if (bytes.length > appIconMaxFileBytes) {
    throw AppIconError('A imagem tem mais de ${appIconMaxFileBytes ~/ (1024 * 1024)} MB.');
  }
  // A assinatura do PNG e, logo a seguir, o bloco IHDR (13 bytes) com a largura e a altura.
  const head = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13, 0x49, 0x48, 0x44, 0x52];
  if (bytes.length < 33 || !List.generate(head.length, (i) => bytes[i] == head[i]).every((b) => b)) {
    throw AppIconError('A imagem tem de ser um PNG.');
  }
  final ihdr = ByteData.sublistView(bytes);
  _checkSide(ihdr.getUint32(16), ihdr.getUint32(20));
  // As dimensões confirmam-se no descritor (sem descodificar) e a imagem descodifica-se já a 512 de
  // lado: um PNG pequeno que diga ser enorme não ocupa a memória toda.
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    _checkSide(descriptor.width, descriptor.height);
    codec = await descriptor.instantiateCodec(targetWidth: appIconMinSide, targetHeight: appIconMinSide);
    return (await codec.getNextFrame()).image;
  } on AppIconError {
    rethrow;
  } on Object {
    throw AppIconError('A imagem PNG não se lê.');
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

/// Recusa uma imagem que não seja quadrada, de [appIconMinSide] a [appIconMaxSide] de lado.
void _checkSide(int w, int h) {
  if (w != h || w < appIconMinSide || w > appIconMaxSide) {
    throw AppIconError('A imagem tem de ser quadrada, de $appIconMinSide a $appIconMaxSide píxeis de lado.');
  }
}

/// Se [path] é um caminho deste computador: nada de pastas de rede (\\servidor\…, //…), que o Windows
/// abriria com as credenciais do utilizador, nem caracteres de controlo.
bool _localPath(String path) =>
    path.isNotEmpty && !path.startsWith(r'\\') && !path.startsWith('//') && !RegExp(r'[\x00-\x1F]').hasMatch(path);

/// O caminho completo de [rel] (com /) em [root].
String _full(String root, String rel) => p.joinAll([root, ...rel.split('/')]);

/// Confere que [full] fica dentro de [root]: o caminho escrito, nenhuma pasta dele que seja um link, e o
/// caminho real (com os links e as junções do Windows resolvidos) da parte que já existe.
void _checkInside(String root, String full) {
  if (!p.isWithin(root, p.canonicalize(full))) throw AppIconError('Fora da pasta do projeto: $full');
  for (var d = p.dirname(full); p.isWithin(root, d); d = p.dirname(d)) {
    if (FileSystemEntity.isLinkSync(d)) throw AppIconError('Uma pasta do caminho é um link: $d');
  }
  if (FileSystemEntity.isLinkSync(full)) throw AppIconError('O ficheiro é um link: $full');
  // O resolveSymbolicLinksSync segue também as junções, que o isLinkSync pode não ver.
  var existing = full;
  while (FileSystemEntity.typeSync(existing) == FileSystemEntityType.notFound && p.isWithin(root, existing)) {
    existing = p.dirname(existing);
  }
  final real = p.canonicalize(FileSystemEntity.isDirectorySync(existing)
      ? Directory(existing).resolveSymbolicLinksSync()
      : File(existing).resolveSymbolicLinksSync());
  if (real != root && !p.isWithin(root, real)) throw AppIconError('O caminho sai da pasta do projeto: $full');
}

/// Prepara [bytes] para [full]: confere o caminho, cria as pastas e escreve um .tmp exclusivo ao lado.
/// Devolve o .tmp; o rename faz-se depois de todos estarem prontos ([_commit]).
String _stage(String root, String full, List<int> bytes) {
  _checkInside(root, full);
  Directory(p.dirname(full)).createSync(recursive: true);
  _checkInside(root, full);
  final tmp = File('$full.tmp');
  if (FileSystemEntity.typeSync(tmp.path, followLinks: false) != FileSystemEntityType.notFound) {
    (FileSystemEntity.isLinkSync(tmp.path) ? Link(tmp.path) : tmp).deleteSync();
  }
  tmp.createSync(exclusive: true);
  tmp.writeAsBytesSync(bytes, flush: true);
  return tmp.path;
}

/// Os renames dos .tmp de [staged] (o .tmp e o destino); se algo falhar antes, os .tmp saem.
void _commit(String root, List<(String, String)> staged) {
  for (final (tmp, full) in staged) {
    _checkInside(root, full);
    File(tmp).renameSync(full);
  }
}

/// Apaga os .tmp que ficaram por mudar de nome.
void _discard(List<(String, String)> staged) {
  for (final (tmp, _) in staged) {
    try {
      if (File(tmp).existsSync()) File(tmp).deleteSync();
    } on FileSystemException {
      continue;
    }
  }
}

/// Escreve [bytes] em [full] (um só ficheiro): .tmp e rename.
void _writeAtomic(String root, String full, List<int> bytes) {
  final staged = [(_stage(root, full, bytes), full)];
  try {
    _commit(root, staged);
  } finally {
    _discard(staged);
  }
}

/// A pasta do projeto, canónica (os links resolvidos).
String _root(String projectDir) => p.canonicalize(Directory(projectDir).resolveSymbolicLinksSync());

/// O maior ícone de origem que se copia ou repõe.
const _maxIconFileBytes = 8 * 1024 * 1024;

/// Se [bytes] parecem um PNG ou um ICO (para só se repor uma cópia de origem que o seja).
bool _looksLikeIcon(List<int> bytes) {
  const png = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  if (bytes.length >= 8 && List.generate(8, (i) => bytes[i] == png[i]).every((b) => b)) return true;
  return bytes.length >= 6 && bytes[0] == 0 && bytes[1] == 0 && bytes[2] == 1 && bytes[3] == 0;
}

/// Lê um ficheiro de ícone de [full] dentro de [root]: o caminho conferido, até [_maxIconFileBytes] e
/// com cara de PNG ou ICO; null se não servir.
List<int>? _readIcon(String root, String full) {
  _checkInside(root, full);
  final f = File(full);
  if (FileSystemEntity.typeSync(full, followLinks: false) != FileSystemEntityType.file) return null;
  if (f.lengthSync() > _maxIconFileBytes) return null;
  final bytes = f.readAsBytesSync();
  return _looksLikeIcon(bytes) ? bytes : null;
}

/// Guarda, uma vez, os ícones de origem (os do flutter create) e quais havia.
void _backupOnce(String root) {
  final manifest = _full(root, '$appIconBackupDir/manifest.json');
  _checkInside(root, manifest);
  if (File(manifest).existsSync()) return;
  final saved = <String, bool>{};
  for (final t in appIconTargets) {
    final bytes = _readIcon(root, _full(root, t.path));
    saved[t.path] = bytes != null;
    if (bytes != null) _writeAtomic(root, _full(root, '$appIconBackupDir/${t.path}'), bytes);
  }
  _writeAtomic(root, manifest, utf8.encode(jsonEncode(saved)));
}

/// O manifest da cópia de origem, validado: só caminhos do [appIconTargets], com true ou false.
Map<String, bool> _readManifest(String root) {
  final full = _full(root, '$appIconBackupDir/manifest.json');
  _checkInside(root, full);
  final f = File(full);
  if (!f.existsSync()) return const {};
  try {
    if (f.lengthSync() > 64 * 1024) throw const FormatException('grande demais');
    final j = jsonDecode(f.readAsStringSync());
    if (j is! Map) throw const FormatException('não é um mapa');
    final known = {for (final t in appIconTargets) t.path};
    return {
      for (final e in j.entries)
        if (known.contains(e.key) && e.value is bool) e.key as String: e.value as bool,
    };
  } on FormatException {
    throw AppIconError('A cópia dos ícones de origem está estragada.');
  }
}

/// Repõe os ícones de origem que têm cópia válida; devolve os ficheiros repostos (nenhum se nunca se
/// mudou nada). Nunca apaga: um manifest adulterado não tira ícones ao projeto.
List<String> _restore(String root) {
  final saved = _readManifest(root);
  if (saved.isEmpty) return const [];
  final staged = <(String, String)>[];
  try {
    for (final t in appIconTargets) {
      if (saved[t.path] != true) continue;
      final bytes = _readIcon(root, _full(root, '$appIconBackupDir/${t.path}'));
      if (bytes == null) continue;
      final full = _full(root, t.path);
      staged.add((_stage(root, full, bytes), full));
    }
    _commit(root, staged);
    return [for (final s in staged) s.$2];
  } finally {
    _discard(staged);
  }
}

/// Escreve o ícone [c] nos sítios do Windows, do Android e da Web do projeto em [projectDir] e devolve
/// os ficheiros escritos. Só por escolha do utilizador (nas Opções do projeto). Com
/// [AppIconKind.flutter], repõe os ícones de origem. Um problema (a imagem, um link) lança
/// [AppIconError] antes de se escrever o que quer que seja.
Future<List<String>> writeAppIcons(String projectDir, AppIconChoice c) async {
  final root = _root(projectDir);
  if (c.kind == AppIconKind.flutter) return _restore(root);
  final image = c.kind == AppIconKind.file ? await _userImage(c.file ?? '') : null;
  try {
    // Tudo conferido antes de escrever: um link a meio não deixa o projeto com metade dos ícones.
    for (final t in appIconTargets) {
      _checkInside(root, _full(root, t.path));
    }
    final pngs = <int, Uint8List>{};
    for (final side in {for (final t in appIconTargets) ...t.sizes}) {
      pngs[side] = await renderAppIconPng(c, side, image: image);
    }
    _backupOnce(root);
    // Primeiro todos os .tmp, depois os renames: uma falha a meio não deixa metade dos ícones.
    final staged = <(String, String)>[];
    try {
      for (final t in appIconTargets) {
        final full = _full(root, t.path);
        final bytes = t.isIco ? encodeIco([for (final s in t.sizes) (s, pngs[s]!)]) : pngs[t.sizes.single]!;
        staged.add((_stage(root, full, bytes), full));
      }
      _commit(root, staged);
    } finally {
      _discard(staged);
    }
    return [for (final s in staged) s.$2];
  } finally {
    image?.dispose();
  }
}

/// A escolha do projeto em [projectDir] (dartrad/app_icon.json); o neutro se faltar ou vier inválida.
AppIconChoice readAppIconChoice(String projectDir) {
  final f = File(_full(projectDir, appIconChoiceFile));
  try {
    if (!f.existsSync() || f.lengthSync() > 64 * 1024) return AppIconChoice.neutral;
    return AppIconChoice.fromJson(jsonDecode(f.readAsStringSync()));
  } on FormatException {
    return AppIconChoice.neutral;
  } on FileSystemException {
    return AppIconChoice.neutral;
  }
}

/// Guarda a escolha [c] em dartrad/app_icon.json, dentro do projeto.
void saveAppIconChoice(String projectDir, AppIconChoice c) {
  final root = _root(projectDir);
  _writeAtomic(root, _full(root, appIconChoiceFile), utf8.encode(const JsonEncoder.withIndent('  ').convert(c.toJson())));
}
