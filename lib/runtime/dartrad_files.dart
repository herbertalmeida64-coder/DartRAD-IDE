// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: FICHEIROS (TOpenDialog, TSaveDialog, TSelectDirectoryDialog).
// Só entra nos projetos que usam o componente: ao gravar, o DartRAD copia este
// ficheiro para lib/rad/ e acrescenta o pacote file_picker ao pubspec.yaml.
// =============================================================================
import 'dart:convert';

import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter/foundation.dart';

import 'dartrad.dart';

/// Um ficheiro escolhido no TOpenDialog.
class TPickedFile {
  TPickedFile(this.name, this.path, this.size, this._read);

  /// Nome do ficheiro (com extensão), por ex. 'capa.jpg'.
  final String name;

  /// Caminho no disco (null na web).
  final String? path;

  /// Tamanho em bytes (null se o sistema não disser).
  final int? size;

  final Future<Uint8List> Function() _read;

  /// Extensão em minúsculas, sem o ponto ('jpg'); '' se não tiver.
  String get extension {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }

  /// Lê o conteúdo (para enviar ao servidor ou mostrar num TImage.bytes).
  Future<Uint8List> readBytes() => _read();
}

/// Caixa "Abrir ficheiro" do sistema (como o TOpenDialog do Delphi). Não visual.
///
///   if (await openDialog1.execute()) {
///     final f = openDialog1.files.first;
///     imgPreview.bytes = await f.readBytes();
///   }
class TOpenDialog extends TComponent {
  @override
  String get className => 'TOpenDialog';

  /// Extensões aceites, separadas por ';' (por ex. 'jpg;jpeg;png;pdf'). '' = todas.
  String get filter => getProp('filter', '');
  set filter(String v) => putProp('filter', v);

  /// Título da caixa ('' = o do sistema).
  String get title => getProp('title', '');
  set title(String v) => putProp('title', v);

  /// Deixa escolher vários ficheiros.
  bool get multiple => getProp('multiple', false);
  set multiple(bool v) => putProp('multiple', v);

  /// Os ficheiros escolhidos no último execute() (vazio se cancelou).
  List<TPickedFile> files = const [];

  /// O nome do primeiro ficheiro escolhido ('' se nenhum).
  String get fileName => files.isEmpty ? '' : files.first.name;

  /// Abre a caixa. Devolve true se o utilizador escolheu algum ficheiro.
  Future<bool> execute() async {
    final ext = [
      for (final e in filter.split(RegExp(r'[;,\s]+')))
        if (e.trim().isNotEmpty) e.trim().replaceFirst('.', '').toLowerCase(),
    ];
    final type = ext.isEmpty ? fp.FileType.any : fp.FileType.custom;
    final title = this.title.isEmpty ? null : this.title;
    // Sem elementos null-aware (`?x`, Dart 3.8): o runtime compila desde o Dart 3.6.
    final one = multiple
        ? null
        : await fp.FilePicker.pickFile(dialogTitle: title, type: type, allowedExtensions: ext.isEmpty ? null : ext);
    final picked = multiple
        ? await fp.FilePicker.pickFiles(dialogTitle: title, type: type, allowedExtensions: ext.isEmpty ? null : ext)
        // ignore: use_null_aware_elements (o `?one` só existe desde o Dart 3.8)
        : [if (one != null) one];
    files = [for (final f in picked) TPickedFile(f.name, f.path, f.lengthSync(), f.readAsBytes)];
    return files.isNotEmpty;
  }
}

// ---------------------------------------------------------------------------
// TSaveDialog e TSelectDirectoryDialog
// ---------------------------------------------------------------------------

/// Os caracteres de controlo, de direção e invisíveis, que enganam quem lê um nome de ficheiro; o ZWJ e o ZWNJ ficam.
final RegExp _nomeEscondido = RegExp(
  r'[\x00-\x1F\x7F\x85\xAD\u034F\u061C\u115F\u1160\u180E\u200B\u200E\u200F\u2024\u2027\u2028\u2029\u202A-\u202E\u2060-\u2064\u2066-\u206F\u2800\u3164\uFE0F\uFE52\uFEFF\uFF0E\uFFF9-\uFFFB]|[\u{E0000}-\u{E007F}]',
  unicode: true,
);

final RegExp _nomeReservado = RegExp(
  r'^(con|prn|aux|nul|conin\$|conout\$|com[0-9\u00B9\u00B2\u00B3]|lpt[0-9\u00B9\u00B2\u00B3])\s*(\..*)?$',
  caseSensitive: false,
);

/// Um nome de ficheiro seguro a partir de [name]: sem pastas (só o que vem depois da última `/` ou `\`), sem
/// `: * ? " < > |`, sem caracteres de controlo, de direção nem invisíveis, sem ser só pontos nem um nome reservado do
/// Windows (CON, NUL…), com no máximo 120 caracteres (a extensão sobrevive ao corte) e, se não tiver extensão, a
/// [defaultExt] (letras e algarismos, até 10). Vazio dá `ficheiro`.
String radSafeFileName(String name, {String defaultExt = ''}) {
  var s = name.replaceAll(_nomeEscondido, '');
  s = s.split(RegExp(r'[\\/]')).last;
  s = s.replaceAll(RegExp(r'[:*?"<>|]'), '_').replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  // Sem nada que se veja (só pontos, ou só ZWJ e ZWNJ, que ficam por causa dos emojis e da escrita persa): vazio.
  if (s.isEmpty || s.replaceAll(RegExp('[.\u200C\u200D ]'), '').isEmpty) s = 'ficheiro';
  s = s.replaceAll(RegExp(r'[. ]+$'), '');
  if (s.isEmpty) s = 'ficheiro';
  final ext = defaultExt.startsWith('.') ? defaultExt.substring(1) : defaultExt;
  if (!s.substring(1).contains('.') && RegExp(r'^[A-Za-z0-9]{1,10}$').hasMatch(ext)) s = '$s.$ext';
  if (s.length > 120) {
    final i = s.lastIndexOf('.');
    final tail = i > 0 && s.length - i <= 11 ? s.substring(i) : '';
    var cut = 120 - tail.length;
    // Não se parte um par substituto (um emoji) e o corte não acaba em ponto nem espaço (o Windows tira-os).
    if (cut > 0 && cut < s.length && s.codeUnitAt(cut - 1) >= 0xD800 && s.codeUnitAt(cut - 1) <= 0xDBFF) cut--;
    s = s.substring(0, cut).replaceAll(RegExp(r'[. ]+$'), '') + tail;
    if (s.isEmpty) s = 'ficheiro';
  }
  return _nomeReservado.hasMatch(s) ? '_$s' : s;
}

/// A pasta inicial só se passa à caixa se for um caminho local: uma pasta de rede (`\anfitriao\partilha`, `//…`, WebDAV
/// `\h@SSL\x`), um endereço (`https://…`, `file://…`) ou `shell:` fariam o Windows ligar-se ao anfitrião e autenticar-se
/// (NTLM) logo ao abrir a caixa. Devolve null nesses casos (e vazio), e a caixa abre onde o sistema quiser.
String? _pastaInicial(String dir) {
  final d = dir.trim();
  if (d.isEmpty || _nomeEscondido.hasMatch(d)) return null;
  // Lista branca: a letra de unidade seguida de um separador (`C:\x`, `D:/x`) ou a raiz unix (`/home/x`); nunca dois
  // separadores seguidos (o Win32 trata `/\` como `\`), nem um «:» fora da letra de unidade (`file:\h`, `shell:`).
  final windows = RegExp(r'^[A-Za-z]:[\\/]').hasMatch(d);
  final unix = RegExp(r'^/(?![\\/])').hasMatch(d);
  if (!windows && !unix) return null;
  final resto = windows ? d.substring(2) : d;
  if (resto.contains(':') || RegExp(r'^[A-Za-z]:[\\/][\\/]').hasMatch(d)) return null;
  return d;
}

/// A chamada que grava (o `FilePicker.saveFile`): os testes põem outra no lugar.
typedef RadSaveFn =
    Future<Uri?> Function({
      required String fileName,
      required Uint8List bytes,
      String? dialogTitle,
      String? initialDirectory,
    });

/// A chamada que escolhe uma pasta (o `FilePicker.getDirectoryPath`).
typedef RadPickDirFn = Future<String?> Function({String? dialogTitle, String? initialDirectory});

/// Caixa "Guardar ficheiro" do sistema (como o TSaveDialog do Delphi). Não visual.
///
/// Diferença da VCL: o `file_picker` grava ele próprio os bytes que lhe damos, por isso a caixa abre e grava
/// numa só chamada, e a app nunca escreve num caminho que o utilizador não escolheu:
///
///   if (await saveDialog1.execute(bytes)) showMessage('Guardado em ${saveDialog1.path}');
///   await saveDialog1.saveText(csv);
class TSaveDialog extends TComponent {
  @override
  String get className => 'TSaveDialog';

  /// O maior ficheiro que a caixa grava de uma vez, em bytes.
  static const maxBytes = 64 * 1024 * 1024;

  /// Título da caixa ('' = o do sistema).
  String get title => getProp('title', '');
  set title(String v) => putProp('title', v);

  /// O nome sugerido e, depois de gravar, o escolhido (sem pastas: o nome limpo).
  String get fileName => getProp('fileName', '');
  set fileName(String v) => putProp('fileName', v);

  /// A extensão que se acrescenta se o nome não tiver (por ex. 'pdf').
  String get defaultExt => getProp('defaultExt', '');
  set defaultExt(String v) => putProp('defaultExt', v);

  /// Extensões separadas por ';' (como no TOpenDialog). O `file_picker` não filtra a caixa de gravar: a primeira
  /// serve de extensão de omissão quando não há [defaultExt].
  String get filter => getProp('filter', '');
  set filter(String v) => putProp('filter', v);

  /// A pasta onde a caixa abre ('' = a do sistema).
  String get initialDir => getProp('initialDir', '');
  set initialDir(String v) => putProp('initialDir', v);

  /// O caminho em que se gravou (vazio se cancelou, ou na web e nos telemóveis que não o dizem).
  String path = '';

  /// A falha do último execute() (o texto da exceção): null se gravou ou se o utilizador cancelou.
  String? lastError;

  /// Abre a caixa e grava [bytes] onde o utilizador escolher. true se gravou.
  Future<bool> execute(Uint8List bytes) => executeWith(bytes, _gravar);

  /// Grava [text] em UTF-8.
  Future<bool> saveText(String text) => saveTextWith(text, _gravar);

  @visibleForTesting
  Future<bool> saveTextWith(String text, RadSaveFn save) {
    if (text.length > maxBytes) return Future.value(false); // sem codificar o que não vai caber
    return executeWith(utf8.encode(text), save);
  }

  @visibleForTesting
  Future<bool> executeWith(Uint8List bytes, RadSaveFn save) async {
    if (bytes.isEmpty || bytes.length > maxBytes) return false;
    path = '';
    lastError = null;
    // A extensão de omissão: a do DefaultExt ou a primeira do Filter (aceita «csv», «*.csv» e «Texto (*.txt)|*.txt»).
    // O estilo Delphi «Texto (*.txt)|*.txt|Outro (*.md)|*.md»: o padrão do primeiro par.
    final partes = filter.split('|');
    final porBarra = partes.length > 1 ? partes[1] : filter;
    final primeira = porBarra
        .split(RegExp(r'[;,\s|]+'))
        .map((e) => e.replaceFirst(RegExp(r'^\*?\.?'), ''))
        .firstWhere((e) => RegExp(r'^[A-Za-z0-9]{1,10}$').hasMatch(e), orElse: () => '');
    var nome = radSafeFileName(fileName, defaultExt: defaultExt.isNotEmpty ? defaultExt : primeira);
    // Na web o file_picker recusa um nome sem extensão: sem ela, grava-se como .bin (e não se perde em silêncio).
    if (kIsWeb && !nome.substring(1).contains('.')) nome = '$nome.bin';
    final Uri? uri;
    try {
      uri = await save(
        fileName: nome,
        bytes: bytes,
        dialogTitle: title.isEmpty ? null : title,
        initialDirectory: _pastaInicial(initialDir),
      );
    } on Exception catch (e) {
      lastError = '$e'; // uma falha (sem plugin, disco cheio…) distingue-se de um cancelamento
      return false;
    }
    if (uri == null) return kIsWeb; // na web guardar descarrega e não diz onde
    path = uri.isScheme('file') ? uri.toFilePath() : '';
    final escolhido = path.isEmpty ? nome : path.split(RegExp(r'[\\/]')).last;
    fileName = radSafeFileName(escolhido);
    return true;
  }

  static Future<Uri?> _gravar({
    required String fileName,
    required Uint8List bytes,
    String? dialogTitle,
    String? initialDirectory,
  }) => fp.FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    dialogTitle: dialogTitle,
    initialDirectory: initialDirectory,
  );
}

/// Caixa "Escolher pasta" do sistema (como o TSelectDirectoryDialog). Não visual. Na web não há escolha de pasta:
/// o execute devolve false.
///
///   if (await selectDirectoryDialog1.execute()) exportar(selectDirectoryDialog1.path);
class TSelectDirectoryDialog extends TComponent {
  @override
  String get className => 'TSelectDirectoryDialog';

  String get title => getProp('title', '');
  set title(String v) => putProp('title', v);

  String get initialDir => getProp('initialDir', '');
  set initialDir(String v) => putProp('initialDir', v);

  /// A pasta escolhida no último execute() (vazio se cancelou). No Android o caminho pode não ser legível pela
  /// app; os nomes juntados a ele devem passar por [radSafeFileName].
  String path = '';

  /// A falha do último execute(): null se escolheu ou se o utilizador cancelou.
  String? lastError;

  /// Abre a caixa. true se o utilizador escolheu uma pasta.
  Future<bool> execute() => executeWith(_escolher);

  @visibleForTesting
  Future<bool> executeWith(RadPickDirFn pick) async {
    path = '';
    lastError = null;
    if (kIsWeb) return false;
    try {
      final r = await pick(dialogTitle: title.isEmpty ? null : title, initialDirectory: _pastaInicial(initialDir));
      path = r ?? '';
    } on Exception catch (e) {
      lastError = '$e';
      path = '';
    }
    return path.isNotEmpty;
  }

  // O getDirectoryPath está marcado como obsoleto desde o file_picker 13.4 (o pickDirectory devolve um Uri), mas o
  // pubspec aceita desde o 13.3.3, onde só ele existe: troca-se quando o mínimo subir.
  // ignore: deprecated_member_use
  static Future<String?> _escolher({String? dialogTitle, String? initialDirectory}) =>
      // ignore: deprecated_member_use
      fp.FilePicker.getDirectoryPath(dialogTitle: dialogTitle, initialDirectory: initialDirectory);
}
