// Os ficheiros do projeto que não são formulários (pubspec.yaml, classes em lib/app/, o manifesto
// do Android…): abrir num separador do editor, gravar, saber se mudaram fora do IDE, e as operações
// da árvore (novo ficheiro Dart, nova pasta, renomear, eliminar para a Reciclagem).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;

import '../core/flutter_tool.dart' show missingDartExe;
import '../core/windows_tools.dart';
import '../l10n/ide_l10n.dart';
import 'code_highlight.dart';
import '../core/atomic_write.dart';

/// As pastas que a árvore não mostra (o que o Flutter gera e as das ferramentas).
const hiddenProjectDirs = {'build', '.dart_tool', '.git', '.idea', '.vscode', '.gradle'};

/// As pastas das plataformas: aparecem, fechadas por omissão.
const platformDirs = {'android', 'ios', 'windows', 'linux', 'macos', 'web'};

/// As extensões que abrem no editor (texto).
const textExtensions = {
  '.dart',
  '.yaml',
  '.yml',
  '.json',
  '.xml',
  '.gradle',
  '.kts',
  '.md',
  '.txt',
  '.arb',
  '.html',
  '.css',
  '.js',
  '.properties',
  '.plist',
  '.cmake',
  '.cpp',
  '.h',
  '.cc',
  '.swift',
  '.kt',
  '.java',
  '.gitignore',
  '.rform',
  '.radproj',
  '.metadata',
  '.iml',
  '.csv',
  '.toml',
  '.ini',
  '.sh',
  '.bat',
  '.ps1',
};

/// Acima disto, o ficheiro abre só para leitura (o editor fica lento com muitas linhas).
const maxEditableBytes = 1024 * 1024;

/// Se [path] é um ficheiro de texto que o editor abre.
bool isTextFile(String path) {
  final name = p.basename(path).toLowerCase();
  if (name == 'pubspec.lock' || name == 'analysis_options.yaml' || name == '.gitignore') return true;
  return textExtensions.contains(p.extension(name));
}

/// Porque é que [rel] (relativo à pasta do projeto) abre só para leitura, ou null se se pode
/// editar: o que o IDE gera a partir dos formulários.
String? generatedReason(String rel) {
  final r = rel.replaceAll(r'\', '/');
  if (r.endsWith('.g.dart')) return 'gerado';
  if (r.startsWith('lib/rad/')) return 'runtime';
  return null;
}

/// Se [rel] é a unidade (ou o desenho) de um formulário: abre como formulário, não como ficheiro.
/// Devolve o nome da unidade (form1) ou null.
String? formUnitOf(String rel) {
  final r = rel.replaceAll(r'\', '/');
  if (r.endsWith('.g.dart')) return null;
  return RegExp(r'^lib/forms/([a-z0-9_]+)\.(dart|rform)$').firstMatch(r)?[1];
}

/// A nota de um ficheiro de fora do projeto (SDK, pacotes), aberto só para leitura pelo Code Insight.
const externalNote = 'fora';

/// Um ficheiro aberto num separador do editor.
class FileDoc {
  FileDoc._(this.path, String text, {required this.readOnly, this.note, required this.eol, this.diskTime})
    : code = p.extension(path).toLowerCase() == '.dart'
          ? DartCodeController(text: text)
          : TextEditingController(text: text),
      _saved = text;

  /// Caminho completo.
  final String path;

  /// O texto (com realce de Dart nos .dart).
  final TextEditingController code;
  final FocusNode focus = FocusNode(debugLabel: 'file');

  /// Só para leitura (gerado pelo IDE, grande de mais, ou não está em UTF-8) e porquê:
  /// 'gerado', 'runtime', 'grande' ou 'codificacao'.
  final bool readOnly;
  final String? note;

  /// O fim de linha do ficheiro ('\r\n' ou '\n'), mantido ao gravar.
  final String eol;

  /// A data no disco da última vez que se leu ou gravou.
  DateTime? diskTime;

  /// O ficheiro mudou no disco e há alterações por gravar aqui: o IDE pergunta qual fica.
  bool changedOnDisk = false;

  String _saved;

  String get name => p.basename(path);
  bool get dirty => code.text != _saved;

  /// Lê [path]. [generated]: o motivo para só leitura (ver [generatedReason]).
  static FileDoc read(String path, {String? generated}) {
    final f = File(path);
    final bytes = f.readAsBytesSync();
    String text;
    String? note = generated;
    var readOnly = generated != null;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      text = latin1.decode(bytes);
      readOnly = true;
      note = 'codificacao';
    }
    if (bytes.length > maxEditableBytes) {
      readOnly = true;
      note ??= 'grande';
    }
    final eol = text.contains('\r\n') ? '\r\n' : '\n';
    return FileDoc._(
      path,
      text.replaceAll('\r\n', '\n'),
      readOnly: readOnly,
      note: note,
      eol: eol,
      diskTime: f.lastModifiedSync(),
    );
  }

  /// Grava o texto (com o fim de linha que o ficheiro tinha), dentro do projeto em [projectRoot]
  /// (recusa se, pelo caminho real, ficar fora dele).
  void save(String projectRoot) {
    final f = File(path);
    final t = code.text;
    f.writeProjectText(projectRoot, eol == '\n' ? t : t.replaceAll('\n', eol));
    _saved = t;
    diskTime = f.lastModifiedSync();
    changedOnDisk = false;
  }

  /// O ficheiro mudou no disco desde a última leitura ou gravação.
  bool get modifiedOnDisk {
    final f = File(path);
    if (!f.existsSync() || diskTime == null) return false;
    return f.lastModifiedSync().isAfter(diskTime!);
  }

  /// Volta a ler do disco (descarta o que estiver por gravar).
  void reload() {
    final f = File(path);
    final t = utf8.decode(f.readAsBytesSync(), allowMalformed: true).replaceAll('\r\n', '\n');
    code.text = t;
    _saved = t;
    diskTime = f.lastModifiedSync();
    changedOnDisk = false;
  }

  void dispose() {
    code.dispose();
    focus.dispose();
  }
}

/// O conteúdo de um ficheiro Dart novo (uma classe com o nome do ficheiro).
String newDartFileContent(String fileName) {
  final base = p.basenameWithoutExtension(fileName);
  final cls = base.split('_').where((s) => s.isNotEmpty).map((s) => s[0].toUpperCase() + s.substring(1)).join();
  return '// ${p.basename(fileName)}\n\nclass ${cls.isEmpty ? 'Nova' : cls} {\n}\n';
}

/// O nome de ficheiro Dart para [name] ("Cliente" → cliente.dart; "ClienteApi" → cliente_api.dart).
String dartFileName(String name) {
  var n = name.trim();
  if (n.toLowerCase().endsWith('.dart')) n = n.substring(0, n.length - 5);
  n = n.replaceAllMapped(RegExp(r'(?<=[a-z0-9])([A-Z])'), (m) => '_${m[1]}').toLowerCase();
  n = n.replaceAll(RegExp(r'[^a-z0-9_]'), '_').replaceAll(RegExp(r'_+'), '_');
  return '$n.dart';
}

/// Manda [path] (ficheiro ou pasta) para a Reciclagem do Windows. Devolve null se correu bem, ou a
/// mensagem do erro. (Pelo PowerShell e o Microsoft.VisualBasic do .NET: sem dependências.)
///
/// O caminho vai pela variável de ambiente DARTRAD_ALVO e o script é constante: um nome de
/// ficheiro nunca entra no texto do PowerShell (que também aceita ‘ ’ como aspas simples).
Future<String?> moveToRecycleBin(String path) async {
  final isDir = FileSystemEntity.isDirectorySync(path);
  try {
    final r = await runProcess(
      systemTool('powershell'),
      ['-NoProfile', '-NonInteractive', '-Command', isDir ? _recycleDirScript : _recycleFileScript],
      environment: {'DARTRAD_ALVO': path},
    );
    if (r.exitCode != 0) return '${r.stderr}'.trim().isEmpty ? 'o PowerShell saiu com o código ${r.exitCode}' : '${r.stderr}'.trim();
    return FileSystemEntity.typeSync(path) == FileSystemEntityType.notFound ? null : 'não foi eliminado';
  } on ProcessException catch (e) {
    return e.message;
  }
}

const _recycleFileScript = r'Add-Type -AssemblyName Microsoft.VisualBasic; '
    r"[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile($env:DARTRAD_ALVO, 'OnlyErrorDialogs', 'SendToRecycleBin')";
const _recycleDirScript = r'Add-Type -AssemblyName Microsoft.VisualBasic; '
    r"[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($env:DARTRAD_ALVO, 'OnlyErrorDialogs', 'SendToRecycleBin')";

/// O aviso a mostrar ao abrir o IDE quando o Flutter de [flutterCmd] não tem o `dart.exe` (sem ele
/// nada compila); null se não falta.
String? missingDartWarning(String flutterCmd) {
  final dart = missingDartExe(flutterCmd);
  if (dart == null) return null;
  return trf(
    'Falta o {0}: sem ele não se compila nem se executa. Muitas vezes é o antivírus que o apaga por '
    'engano; vê "O antivírus bloqueou ou apagou o dart.exe" nas Perguntas frequentes (Ajuda).',
    [dart],
  );
}
