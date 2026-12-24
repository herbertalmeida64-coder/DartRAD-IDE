// Dados de desenho de um projeto (1-1-20), como o d: do XAML e os tools: do Android: um ficheiro
// Dart, dartrad_design/dados.dart, ao lado do lib/ (nunca dentro), com o que a app monta à volta dos
// ecrãs (Providers, InheritedWidgets) e valores de amostra para os parâmetros dos formulários. Só o
// DartRAD IDE o usa, por ação explícita: para pré-visualizar um formulário e para o portão medir
// os ecrãs que não abrem sozinhos. A app nunca o importa (designDataLeaks prova-o).
//
// Aqui o ficheiro só se LÊ (com o analisador, sem o executar): o que tem, o que falta, e o main de
// pré-visualização que o IDE corre quando o utilizador pede. O dados.dart é código do utilizador:
// quem o executa (a pré-visualização, o portão) tem de o fazer só por ação explícita.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:cryptography/dart.dart' show DartSha256;
import 'package:path/path.dart' as p;

import 'meta.dart' show dartQuote;
import 'model.dart';

/// A pasta dos dados de desenho, na raiz do projeto (ao lado do lib/).
const designDataDir = 'dartrad_design';

/// O ficheiro dos dados de desenho, relativo à raiz do projeto.
const designDataFile = '$designDataDir/dados.dart';

/// O maior dados.dart que se lê (um maior é recusado, para não bloquear o IDE).
const designDataMaxBytes = 1024 * 1024;

/// O maior ficheiro do lib/ que o designDataLeaks verifica (um maior conta como suspeito).
const designLeakMaxBytes = 2 * 1024 * 1024;

/// Um parâmetro de um formulário: um campo `late` sem valor, que quem abre o formulário preenche.
typedef FormParam = ({String name, String type});

final _identifier = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');
final _packageName = RegExp(r'^[a-z_][a-z0-9_]*$');

/// O que se leu do ficheiro dos dados de desenho.
class DesignData {
  const DesignData({
    required this.exists,
    this.hasEnvolver = false,
    this.hasAssentar = false,
    this.sampleKeys = const [],
    this.problems = const [],
  });

  /// O ficheiro existe.
  final bool exists;

  /// Tem `Widget envolver(Widget app)`: os serviços à volta da app.
  final bool hasEnvolver;

  /// Tem `assentar` (opcional): deixar o ecrã acabar de carregar no portão.
  final bool hasAssentar;

  /// As chaves das amostras, pela ordem: 'Tipo' ou 'Formulário.parâmetro'.
  final List<String> sampleKeys;

  /// O que impede o ficheiro de servir (não compila, falta o envolver ou as amostras, uma chave que
  /// não é um texto simples), numa frase cada. O IDE mostra-os como aviso; nada rebenta por isso.
  final List<String> problems;

  /// A chave da amostra do parâmetro [prm] de [form]: a do parâmetro ganha à do tipo (sem `?`).
  String? sampleFor(String form, FormParam prm) {
    final own = '$form.${prm.name}';
    if (sampleKeys.contains(own)) return own;
    final type = prm.type.endsWith('?') ? prm.type.substring(0, prm.type.length - 1) : prm.type;
    return sampleKeys.contains(type) ? type : null;
  }
}

/// [path] fica dentro de [root] (os dois canónicos) e nenhum troço entre eles é um link.
bool _insideNoLinks(String root, String path) {
  final r = p.canonicalize(root);
  final c = p.canonicalize(path);
  if (!p.isWithin(r, c)) return false;
  for (var d = c; p.isWithin(r, d); d = p.dirname(d)) {
    if (FileSystemEntity.isLinkSync(d)) return false;
  }
  return true;
}

/// Um texto para mostrar: sem caracteres de controlo e com um comprimento limitado.
String _shown(String s) {
  final t = s.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ');
  return t.length > 80 ? '${t.substring(0, 80)}…' : t;
}

/// Lê o [designDataFile] do projeto em [projectDir], sem o executar. Sem o ficheiro: `exists` false e
/// nenhum problema (o IDE fica como hoje). Um link, um ficheiro fora do projeto ou um ficheiro maior
/// do que [designDataMaxBytes] não se lê (fica um problema a dizê-lo).
DesignData readDesignData(String projectDir) {
  final path = p.join(projectDir, designDataFile);
  final type = FileSystemEntity.typeSync(path, followLinks: false);
  if (type == FileSystemEntityType.notFound) return const DesignData(exists: false);
  if (type != FileSystemEntityType.file || !_insideNoLinks(projectDir, path)) {
    return const DesignData(
      exists: true,
      problems: ['O $designDataFile não é um ficheiro do projeto (é um link, ou fica fora dele): não se lê.'],
    );
  }
  final String text;
  try {
    final f = File(path);
    if (f.lengthSync() > designDataMaxBytes) {
      return const DesignData(exists: true, problems: ['O $designDataFile é grande demais (mais de 1 MB): não se lê.']);
    }
    text = f.readAsStringSync();
  } on FileSystemException catch (e) {
    return DesignData(exists: true, problems: ['O $designDataFile não se pôde ler: ${_shown(e.message)}.']);
  }
  final parsed = parseString(content: text, throwIfDiagnostics: false);
  final problems = <String>[
    for (final e in parsed.errors.take(3))
      'O $designDataFile não compila (linha ${parsed.lineInfo.getLocation(e.offset).lineNumber}): ${_shown(e.message)}',
  ];
  var envolver = false, assentar = false;
  List<String>? keys;
  for (final d in parsed.unit.declarations) {
    if (d is FunctionDeclaration) {
      if (d.name.lexeme == 'envolver') envolver = true;
      if (d.name.lexeme == 'assentar') assentar = true;
    } else if (d is TopLevelVariableDeclaration) {
      for (final v in d.variables.variables) {
        if (v.name.lexeme != 'amostras') continue;
        final init = v.initializer;
        keys = [];
        if (init is! SetOrMapLiteral) continue;
        for (final e in init.elements) {
          if (e is MapLiteralEntry && e.key is SimpleStringLiteral) {
            keys.add((e.key as SimpleStringLiteral).value);
          } else {
            problems.add(
              'Uma chave das amostras não é um texto simples (${_shown(e.toSource())}): o DartRAD não a vê.',
            );
          }
        }
      }
    }
  }
  if (!envolver) problems.add('Falta a função envolver(Widget app) no $designDataFile.');
  if (keys == null) problems.add('Falta o mapa amostras no $designDataFile.');
  return DesignData(
    exists: true,
    hasEnvolver: envolver,
    hasAssentar: assentar,
    sampleKeys: keys ?? const [],
    problems: problems,
  );
}

/// Avisos das amostras contra o projeto: uma chave 'Formulário.parâmetro' de um formulário que o
/// projeto não tem (as chaves por tipo não se verificam: o tipo só se conhece a compilar).
List<String> designDataWarnings(DesignData data, List<String> forms) => [
  for (final k in data.sampleKeys)
    if (k.contains('.') && !forms.contains(k.substring(0, k.indexOf('.'))))
      "A amostra '${_shown(k)}' é de um formulário que o projeto não tem (${_shown(k.substring(0, k.indexOf('.')))}).",
];

/// Os parâmetros de [form] na unidade do utilizador ([unitSource]): os campos `late` sem valor, não
/// estáticos, da classe dele, pela ordem.
List<FormParam> formParameters(String unitSource, String form) {
  final unit = parseString(content: unitSource, throwIfDiagnostics: false).unit;
  final cls = formClassName(form);
  return [
    for (final d in unit.declarations)
      if (d is ClassDeclaration && d.namePart.typeName.lexeme == cls)
        for (final m in d.body.members)
          if (m is FieldDeclaration && !m.isStatic && m.fields.lateKeyword != null && m.fields.type != null)
            for (final v in m.fields.variables)
              if (v.initializer == null) (name: v.name.lexeme, type: m.fields.type!.toSource()),
  ];
}

/// Onde fica o main de pré-visualização: em .dart_tool/dartrad/, que o git e a build ignoram (nunca
/// no lib/). É refeito a cada pré-visualização.
String designPreviewPath(String projectDir) => p.join(projectDir, '.dart_tool', 'dartrad', 'pre_visualizar.dart');

/// Os parâmetros de [form] que ficam sem valor na pré-visualização (sem amostra e não anuláveis),
/// como "nome (Tipo)", para o IDE avisar antes de correr.
List<String> designPreviewMissing({required String form, required List<FormParam> params, required DesignData data}) => [
  for (final prm in params)
    if (data.sampleFor(form, prm) == null && !prm.type.endsWith('?')) '${prm.name} (${_shown(prm.type)})',
];

/// O main de pré-visualização de [form] do pacote [package]: o formulário com as amostras nos
/// parâmetros e o envolver dos dados de desenho à volta da app. Um parâmetro anulável sem amostra fica
/// null; um não anulável sem amostra fica por preencher, com um comentário (o IDE avisa antes).
///
/// [package], [form] e os nomes dos parâmetros têm de ser identificadores (senão ArgumentError): vão
/// para o código gerado. As chaves das amostras vão escapadas; os tipos só aparecem num comentário de
/// uma linha.
String generateDesignPreview({
  required String package,
  required String form,
  required List<FormParam> params,
  required DesignData data,
}) {
  if (!_packageName.hasMatch(package)) throw ArgumentError.value(package, 'package', 'não é um nome de pacote');
  if (!_identifier.hasMatch(form)) throw ArgumentError.value(form, 'form', 'não é um nome de formulário');
  for (final prm in params) {
    if (!_identifier.hasMatch(prm.name)) throw ArgumentError.value(prm.name, 'params', 'não é um nome de campo');
  }
  final b = StringBuffer()
    ..writeln('// GERADO pelo DartRAD IDE: pré-visualização de $form com os dados de desenho.')
    ..writeln('// Não faz parte da app: vive em .dart_tool/ e é refeito a cada pré-visualização.')
    ..writeln('// ignore_for_file: unused_import')
    ..writeln()
    ..writeln("import 'package:flutter/material.dart';")
    ..writeln("import 'package:$package/rad/dartrad.dart';")
    ..writeln("import 'package:$package/forms/${unitName(form)}.dart';")
    ..writeln("import '../../$designDataFile' as dados;")
    ..writeln()
    ..writeln('/// A amostra [chave] dos dados de desenho, do tipo que o campo pede.')
    ..writeln('T _amostra<T>(String chave) => dados.amostras[chave]!() as T;')
    ..writeln()
    ..writeln('void main() {')
    ..writeln('  WidgetsFlutterBinding.ensureInitialized();')
    ..writeln('  final form = ${formClassName(form)}();');
  for (final prm in params) {
    final key = data.sampleFor(form, prm);
    if (key != null) {
      // A chave vem do ficheiro do utilizador: vai escapada, como qualquer texto no código gerado.
      b.writeln('  form.${prm.name} = _amostra(${dartQuote(key)});');
    } else if (prm.type.endsWith('?')) {
      b.writeln('  form.${prm.name} = null;');
    } else {
      b.writeln('  // sem amostra: ${prm.name} (${_shown(prm.type)})');
    }
  }
  b
    ..writeln('  runApp(dados.envolver(RadApp(title: ${dartQuote(form)}, form: form)));')
    ..writeln('}');
  return b.toString();
}

/// Escreve o main de pré-visualização ([code]) no [designPreviewPath] do projeto: só dentro do
/// projeto e sem links pelo caminho, por um ficheiro temporário que depois muda de nome. Devolve o
/// caminho, ou null se o destino não servir.
String? writeDesignPreview(String projectDir, String code) {
  final path = designPreviewPath(projectDir);
  final dir = Directory(p.dirname(path));
  // Cada troço que já exista não pode ser um link (o .dart_tool, o dartrad).
  for (var d = dir.path; p.isWithin(projectDir, d); d = p.dirname(d)) {
    if (FileSystemEntity.isLinkSync(d)) return null;
  }
  dir.createSync(recursive: true);
  if (!_insideNoLinks(projectDir, dir.path)) return null;
  // O .tmp pode vir no projeto como link: apaga-se o que lá estiver e cria-se de novo, exclusivo.
  final tmp = File('$path.tmp');
  if (FileSystemEntity.typeSync(tmp.path, followLinks: false) != FileSystemEntityType.notFound) {
    (FileSystemEntity.isLinkSync(tmp.path) ? Link(tmp.path) : tmp).deleteSync();
  }
  tmp.createSync(exclusive: true);
  tmp.writeAsStringSync(code, flush: true);
  tmp.renameSync(path);
  return path;
}

/// Os ficheiros do lib/ do projeto em [projectDir] que importam, exportam ou incluem (part) algo do
/// dartrad_design, como caminhos relativos à raiz. Tem de ser vazio: a app nunca vê os dados de
/// desenho. Lê as diretivas com o analisador e resolve cada URI (relativo ou package: do próprio
/// pacote [package], se dado) até ao ficheiro; um ficheiro que não se lê, grande demais, com erros
/// nas diretivas ou com um URI que não é um texto simples conta como suspeito (entra na lista). Os
/// links não se seguem.
List<String> designDataLeaks(String projectDir, {String? package}) {
  final lib = Directory(p.join(projectDir, 'lib'));
  if (!lib.existsSync()) return const [];
  final design = p.canonicalize(p.join(projectDir, designDataDir));
  final out = <String>[];
  for (final e in lib.listSync(recursive: true, followLinks: false)) {
    // Um link no lib/ não se segue, mas o compilador segue-o: conta como suspeito.
    if (e is Link || FileSystemEntity.isLinkSync(e.path)) {
      out.add(p.relative(e.path, from: projectDir));
      continue;
    }
    if (e is! File || !e.path.endsWith('.dart')) continue;
    final rel = p.relative(e.path, from: projectDir);
    try {
      if (e.lengthSync() > designLeakMaxBytes) {
        out.add(rel);
        continue;
      }
      if (_reachesDesign(e.path, e.readAsStringSync(), projectDir, design, package)) out.add(rel);
    } on FileSystemException {
      out.add(rel);
    }
  }
  return out..sort();
}

/// Se alguma diretiva de [source] (o ficheiro [file]) aponta para dentro de [design].
bool _reachesDesign(String file, String source, String projectDir, String design, String? package) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  for (final d in unit.directives) {
    final uris = <StringLiteral>[
      if (d is UriBasedDirective) d.uri,
      if (d is NamespaceDirective) for (final c in d.configurations) c.uri,
      if (d is PartOfDirective && d.uri != null) d.uri!,
    ];
    for (final u in uris) {
      final s = u.stringValue;
      if (s == null) return true; // um URI montado (interpolado): não se sabe onde vai dar
      if (s.contains('~')) return true; // um nome curto do Windows (DARTRA~1) escapa ao canonicalize
      final target = _resolve(file, s, projectDir, package);
      if (target != null && (p.equals(target, design) || p.isWithin(design, target))) return true;
    }
  }
  return false;
}

/// O ficheiro a que o URI [uri] de [file] leva, canónico; null para dart:, outros pacotes e
/// esquemas que não são ficheiros do projeto.
String? _resolve(String file, String uri, String projectDir, String? package) {
  final Uri u;
  try {
    u = Uri.parse(uri);
  } on FormatException {
    return null;
  }
  if (u.scheme == 'package') {
    // O texto cru (o Uri.parse pode tirar os '..' e perder o nome do pacote): o pacote até à
    // primeira '/', e o resto a partir do lib/ dele, canónico.
    final raw = uri.substring('package:'.length);
    final slash = raw.indexOf('/');
    if (package == null || slash <= 0 || raw.substring(0, slash) != package) return null;
    return p.canonicalize(p.join(projectDir, 'lib', p.fromUri(raw.substring(slash + 1))));
  }
  if (u.scheme.isNotEmpty && u.scheme != 'file') return null;
  final path = u.scheme == 'file' ? u.toFilePath() : p.join(p.dirname(file), p.fromUri(u));
  return p.canonicalize(path);
}

// ---- O processo da pré-visualização (fatia 2): sem shell e com ambiente limpo ----

/// As variáveis de ambiente que passam para o processo da pré-visualização: só as que o Flutter, o
/// Dart, o Android e o sistema precisam. As outras (chaves de API, tokens, segredos do IDE) ficam de
/// fora: o processo corre código do utilizador.
const _previewEnvKeys = {
  'PATH', 'PATHEXT', 'SYSTEMROOT', 'SYSTEMDRIVE', 'WINDIR', 'COMSPEC', 'TEMP', 'TMP', 'TMPDIR',
  'USERPROFILE', 'HOMEDRIVE', 'HOMEPATH', 'HOME', 'USERNAME', 'USER', 'APPDATA', 'LOCALAPPDATA',
  'PROGRAMDATA', 'PROGRAMFILES', 'PROGRAMFILES(X86)', 'PROGRAMW6432', 'COMMONPROGRAMFILES',
  'COMMONPROGRAMFILES(X86)', 'OS', 'PROCESSOR_ARCHITECTURE', 'NUMBER_OF_PROCESSORS', 'LANG', 'LC_ALL',
  'XDG_RUNTIME_DIR', 'XDG_CONFIG_HOME', 'XDG_CACHE_HOME', 'XDG_DATA_HOME', 'DISPLAY', 'WAYLAND_DISPLAY',
  'FLUTTER_ROOT', 'PUB_CACHE', 'PUB_HOSTED_URL', 'FLUTTER_STORAGE_BASE_URL', 'ANDROID_HOME',
  'ANDROID_SDK_ROOT', 'JAVA_HOME', 'GRADLE_USER_HOME', 'CHROME_EXECUTABLE', 'HTTP_PROXY', 'HTTPS_PROXY',
  'NO_PROXY', 'ALLUSERSPROFILE', 'PROCESSOR_ARCHITEW6432', 'PROCESSOR_IDENTIFIER', 'PROCESSOR_LEVEL',
  'ANDROID_AVD_HOME', 'ANDROID_USER_HOME', 'SSL_CERT_FILE',
};

/// O ambiente da pré-visualização a partir do do IDE ([parent]): só as variáveis de [_previewEnvKeys]
/// (sem diferença de maiúsculas, como no Windows), com o nome em maiúsculas: assim o PATH que o
/// FlutterTool acrescenta substitui o do pai, em vez de ficarem dois (Path e PATH).
Map<String, String> designPreviewEnvironment(Map<String, String> parent) => {
  for (final e in parent.entries)
    if (_previewEnvKeys.contains(e.key.toUpperCase())) e.key.toUpperCase(): e.value,
};

/// [path] pode ir para a linha de comandos do flutter.bat: no Windows o .bat passa pelo cmd, que
/// interpreta & | < > ^ % ! e as aspas mesmo dentro de um argumento, e os blocos ( ) e os
/// separadores , ; = dos .bat do Flutter. Um caminho com eles, ou com caracteres de controlo, é
/// recusado.
bool safeForBatch(String path) => !RegExp('[&|<>^%!"(),;=\\x00-\\x1F]').hasMatch(path);

// ---- Confiança por projeto: o dados.dart é código do utilizador e só corre com ela ----

/// Onde fica a confiança dos dados de desenho: no perfil do utilizador, fora de qualquer projeto
/// (no Windows %APPDATA%\DartRAD Studio; no macOS ~/Library/Application Support/DartRAD Studio; nos
/// outros $XDG_CONFIG_HOME ou ~/.config/DartRAD Studio).
String designTrustStorePath() {
  final env = Platform.environment;
  final home = env['HOME'] ?? env['USERPROFILE'] ?? Directory.systemTemp.path;
  final base = Platform.isWindows
      ? env['APPDATA'] ?? p.join(home, 'AppData', 'Roaming')
      : Platform.isMacOS
          ? p.join(home, 'Library', 'Application Support')
          : env['XDG_CONFIG_HOME'] ?? p.join(home, '.config');
  return p.join(base, 'DartRAD Studio', 'confianca_dados_desenho.json');
}

/// O SHA-256 do dados.dart do projeto, com as mesmas regras da leitura (um ficheiro do projeto, sem
/// links, até [designDataMaxBytes]); null se não houver ou não servir.
String? _designDataHash(String projectDir) => designTrustHash(projectDir);

/// O texto de um pubspec a partir dos [bytes]: UTF-8 tolerante (um byte inválido não rebenta; o pub
/// falharia ao lê-lo) e sem o BOM.
String _pubspecText(List<int> bytes) {
  final t = utf8.decode(bytes, allowMalformed: true);
  return t.startsWith('﻿') ? t.substring(1) : t;
}

/// Se o pubspec [text] tem a chave de topo [key] (com o valor [value], se dado). Sem um leitor de YAML
/// (o pacote yaml só é de desenvolvimento): a chave no início da linha (de topo), com ou sem aspas, e o
/// valor com ou sem aspas e com um comentário a seguir; ou, num pubspec escrito todo em estilo flow
/// (`{name: x, resolution: workspace}`), a chave a seguir a `{` ou a `,`.
bool _pubspecHas(String text, String key, {String? value}) {
  final k = '''['"]?${RegExp.escape(key)}['"]?\\s*:''';
  final v = value == null ? '' : '''\\s*['"]?${RegExp.escape(value)}['"]?''';
  if (RegExp('^$k$v${value == null ? '' : r'\s*(#.*)?$'}', multiLine: true).hasMatch(text)) return true;
  final flow = text.trimLeft();
  return flow.startsWith('{') && RegExp('[{,]\\s*$k$v${value == null ? '' : r'\s*[,}]'}').hasMatch(flow);
}

/// Se o pubspec [bytes] é de um pacote de um workspace (`resolution: workspace`, chave de topo).
bool _usesWorkspace(List<int> bytes) => _pubspecHas(_pubspecText(bytes), 'resolution', value: 'workspace');

/// A raiz do workspace de [projectDir]: a primeira pasta acima com um pubspec.yaml que declara
/// `workspace:` (chave de topo), como o pub (que depois exige que ela inclua o pacote; se não incluir,
/// o pub falha e não corre nada). null se não houver, ou se o pubspec.yaml de uma pasta do caminho for
/// uma ligação (sem confiança). O caminho sobe pelo nome (não resolve junções nem ligações de pastas).
String? _workspaceRoot(String projectDir) {
  var d = p.dirname(p.canonicalize(projectDir));
  while (true) {
    final f = p.join(d, 'pubspec.yaml');
    final t = FileSystemEntity.typeSync(f, followLinks: false);
    if (t == FileSystemEntityType.link) return null;
    if (t == FileSystemEntityType.file && _pubspecHas(_pubspecText(File(f).readAsBytesSync()), 'workspace')) {
      return d;
    }
    final up = p.dirname(d);
    if (up == d) return null;
    d = up;
  }
}

/// O maior total de bytes que a confiança cobre (o dartrad_design/ e o pubspec).
const _trustMaxBytes = 4 * 1024 * 1024;

/// O hash que a confiança cobre: o dados.dart e o que ele traz do projeto sem ser a app (todos os
/// ficheiros do dartrad_design/, que ele pode importar) e o pubspec.yaml, o pubspec.lock e o
/// pubspec_overrides.yaml (as dependências e os overrides que o flutter run instala). Mudar, criar ou
/// apagar qualquer um volta a pedir confiança. Num workspace do pub (`resolution: workspace`), os
/// mesmos três da raiz do workspace também entram (sem raiz, null). Não cobre o conteúdo dos pacotes
/// `path:` (fora do dartrad_design/): mudá-lo não tira a confiança. null se o dados.dart não servir,
/// se houver um link no dartrad_design/ ou nos pubspec, ou se passar de [_trustMaxBytes].
String? designTrustHash(String projectDir) {
  final main = p.join(projectDir, designDataFile);
  if (FileSystemEntity.typeSync(main, followLinks: false) != FileSystemEntityType.file) return null;
  if (!_insideNoLinks(projectDir, main)) return null;
  try {
    if (File(main).lengthSync() > designDataMaxBytes) return null;
    final files = <String>[main];
    for (final e in Directory(p.join(projectDir, designDataDir)).listSync(recursive: true, followLinks: false)) {
      if (e is Link) return null;
      if (e is File && !p.equals(e.path, main)) files.add(e.path);
    }
    // Junta os pubspec de [dir] (os que houver); false se algum for uma ligação. O
    // pubspec_overrides.yaml também: o pub lê-o ao lado do pubspec, e com ele um colaborador ou um
    // pull trocava as dependências (um path: para dentro do projeto) sem tocar nos dois confiados. A
    // ausência conta (criá-lo muda o hash); um projeto sem ele fica com o hash de antes.
    bool pubspecs(String dir) {
      for (final name in ['pubspec.yaml', 'pubspec.lock', 'pubspec_overrides.yaml']) {
        final f = p.join(dir, name);
        final t = FileSystemEntity.typeSync(f, followLinks: false);
        if (t == FileSystemEntityType.link) return false;
        if (t == FileSystemEntityType.file) files.add(f);
      }
      return true;
    }

    if (!pubspecs(projectDir)) return null;
    // Num workspace do pub (resolution: workspace), quem manda nas dependências, no lock e nos
    // overrides é a raiz, numa pasta acima: os pubspec dela também entram. Sem raiz, sem confiança.
    final pub = File(p.join(projectDir, 'pubspec.yaml'));
    if (pub.existsSync() && _usesWorkspace(pub.readAsBytesSync())) {
      final root = _workspaceRoot(projectDir);
      if (root == null || !pubspecs(root)) return null;
    }
    files.sort();
    final b = BytesBuilder(copy: false);
    for (final f in files) {
      final bytes = File(f).readAsBytesSync();
      if (b.length + bytes.length > _trustMaxBytes) return null;
      b
        ..add(utf8.encode(p.relative(f, from: projectDir).replaceAll(r'\', '/')))
        ..addByte(0)
        ..add(bytes)
        ..addByte(0);
    }
    return const DartSha256().hashSync(b.takeBytes()).bytes.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  } on FileSystemException {
    return null;
  }
}

/// Os pubspec que contam para uma confiança (o pubspec.yaml, o pubspec.lock e o pubspec_overrides.yaml
/// que existirem) do projeto e, num workspace do pub, da raiz dele; null se algum for uma ligação ou se
/// a raiz faltar. Os mesmos que o [designTrustHash] lê; a marca de execução reutiliza-os.
List<String>? pubspecTrustFiles(String projectDir) {
  final files = <String>[];
  bool add(String dir) {
    for (final name in ['pubspec.yaml', 'pubspec.lock', 'pubspec_overrides.yaml']) {
      final f = p.join(dir, name);
      final t = FileSystemEntity.typeSync(f, followLinks: false);
      if (t == FileSystemEntityType.link) return false;
      if (t == FileSystemEntityType.file) files.add(f);
    }
    return true;
  }

  if (!add(projectDir)) return null;
  final pub = File(p.join(projectDir, 'pubspec.yaml'));
  try {
    if (pub.existsSync() && _usesWorkspace(pub.readAsBytesSync())) {
      final root = _workspaceRoot(projectDir);
      if (root == null || !add(root)) return null;
    }
  } on FileSystemException {
    return null;
  }
  return files;
}

/// A confiança guardada em [store]: caminho canónico do projeto → hash do dados.dart. Um ficheiro
/// que não existe, não se lê ou está estragado conta como vazio.
Map<String, String> _readTrust(String store) {
  try {
    final f = File(store);
    if (!f.existsSync()) return {};
    final v = jsonDecode(f.readAsStringSync());
    if (v is! Map) return {};
    return {
      for (final e in v.entries)
        if (e.key is String && e.value is String) e.key as String: e.value as String,
    };
  } on FileSystemException {
    return {};
  } on FormatException {
    return {};
  }
}

/// A confiança só pode viver fora do projeto (senão o próprio projeto podia dar-se confiança).
bool _storeOutside(String projectDir, String store) {
  final r = p.canonicalize(projectDir);
  final s = p.canonicalize(store);
  return !p.equals(r, s) && !p.isWithin(r, s);
}

/// Se o utilizador já confiou no dados.dart deste projeto tal como está agora: a confiança é por
/// projeto (o caminho canónico) e pelo hash do ficheiro; um ficheiro mudado volta a pedir. Sem o
/// ficheiro, com um que não serve (link, fora do projeto, grande demais) ou com a confiança guardada
/// dentro do projeto: false. [store] é o ficheiro da confiança (por omissão o [designTrustStorePath]).
bool trustedDesignData(String projectDir, {String? store}) {
  final s = store ?? designTrustStorePath();
  if (!_storeOutside(projectDir, s)) return false;
  final h = _designDataHash(projectDir);
  return h != null && _readTrust(s)[p.canonicalize(projectDir)] == h;
}

/// Guarda que o utilizador confia no dados.dart deste projeto tal como está agora (o IDE chama-a
/// depois de ele ver o ficheiro e confirmar). Devolve false se não houver ficheiro que sirva ou se
/// [store] ficar dentro do projeto. A escrita passa por um ficheiro temporário que muda de nome.
/// Com [expectedHash] (o [designTrustHash] de quando se mostrou o ficheiro), só se guarda se ainda for
/// o mesmo: confia-se no que o utilizador viu, não no que lá estiver agora.
bool trustDesignData(String projectDir, {String? store, String? expectedHash}) {
  final s = store ?? designTrustStorePath();
  if (!_storeOutside(projectDir, s)) return false;
  final h = _designDataHash(projectDir);
  if (h == null || (expectedHash != null && h != expectedHash)) return false;
  final map = _readTrust(s)..[p.canonicalize(projectDir)] = h;
  final f = File(s);
  f.parent.createSync(recursive: true);
  final tmp = File('$s.tmp');
  tmp.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(map), flush: true);
  tmp.renameSync(s);
  return true;
}

/// Esquece a confiança no dados.dart do projeto em [projectDir] (Executar ▸ Esquecer a confiança):
/// a próxima pré-visualização volta a perguntar. Devolve se havia confiança dada. A escrita passa
/// por um ficheiro temporário que muda de nome.
bool forgetDesignDataTrust(String projectDir, {String? store}) {
  final s = store ?? designTrustStorePath();
  final map = _readTrust(s);
  if (map.remove(p.canonicalize(projectDir)) == null) return false;
  // O .tmp pode já lá estar (até como link): apaga-se e cria-se de novo, exclusivo. Se a escrita ou o
  // rename falhar (antivírus, ficheiro preso), o .tmp sai e o erro sobe a quem chamou.
  final tmp = File('$s.tmp');
  if (FileSystemEntity.typeSync(tmp.path, followLinks: false) != FileSystemEntityType.notFound) {
    (FileSystemEntity.isLinkSync(tmp.path) ? Link(tmp.path) : tmp).deleteSync();
  }
  tmp.createSync(exclusive: true);
  try {
    tmp.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(map), flush: true);
    tmp.renameSync(s);
  } on FileSystemException {
    if (tmp.existsSync()) tmp.deleteSync();
    rethrow;
  }
  return true;
}

/// O ficheiro dos dados de desenho de um projeto novo: o envolver que não põe nada à volta e as
/// amostras vazias, com o que se escreve lá. Só amostras neutras, nunca valores do projeto.
String designDataTemplate() => '''
// Dados de desenho do projeto (como o d: do XAML): só o DartRAD IDE os usa, por ação tua, para
// pré-visualizar um formulário e para medir os ecrãs que precisam do que a app monta à volta.
// A app nunca importa este ficheiro.
// Escreve só amostras neutras, nunca valores reais do projeto (endereços, chaves de acesso, dados
// de pessoas).
import 'package:flutter/widgets.dart';

/// Os serviços que a app põe à volta dos ecrãs (Providers, InheritedWidgets), com valores de amostra.
Widget envolver(Widget app) => app;

/// Amostras para os parâmetros dos formulários: por tipo ('Produto') ou por parâmetro de um
/// formulário ('FormDetalhe.produto', que ganha ao tipo).
final amostras = <String, Object? Function()>{
};
''';

/// Escreve o [designDataTemplate] no projeto em [projectDir] só se o ficheiro ainda não existir:
/// nunca escreve por cima das edições do utilizador (a criação é exclusiva) nem através de um link.
/// Devolve se escreveu.
bool writeDesignDataTemplate(String projectDir) {
  final path = p.join(projectDir, designDataFile);
  if (FileSystemEntity.typeSync(path, followLinks: false) != FileSystemEntityType.notFound) return false;
  final dir = Directory(p.join(projectDir, designDataDir));
  if (FileSystemEntity.isLinkSync(dir.path)) return false;
  dir.createSync(recursive: true);
  if (!_insideNoLinks(projectDir, dir.path)) return false;
  final f = File(path);
  try {
    f.createSync(exclusive: true);
  } on FileSystemException {
    return false; // apareceu entretanto: é do utilizador
  }
  f.writeAsStringSync(designDataTemplate());
  return true;
}
