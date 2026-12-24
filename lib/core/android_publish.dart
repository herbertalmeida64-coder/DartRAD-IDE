// Publicar para Android: a chave de assinatura (keystore), o android/key.properties, o
// build.gradle com a configuração `release`, a versão do pubspec e o comando de compilação.
//
// Tudo o que aqui está é texto e listas de argumentos, para se poder testar sem keytool,
// sem Android SDK e sem rede. Quem corre os processos é o controlador do IDE.
//
// As palavras-passe só chegam aqui vindas do diálogo, no momento: nunca se escrevem em
// mensagens nem em registos (o keytool recebe-as pelo ambiente do processo, não pela linha
// de comando), e só ficam em disco no android/key.properties, como manda a documentação
// do Flutter ("Build and release an Android app"), com esse ficheiro fora do Git.
import 'dart:io';

import 'package:path/path.dart' as p;

import '../l10n/ide_l10n.dart';
import 'android_paths.dart';
import 'windows_tools.dart';

export 'android_paths.dart' show parseProperties;

/// Erro com uma mensagem para o utilizador (já na língua do IDE).
class AndroidPublishError implements Exception {
  AndroidPublishError(this.message);
  final String message;
  @override
  String toString() => message;
}

// -----------------------------------------------------------------------------
// Versão (pubspec.yaml: `version: 1.2.3+4`)
// -----------------------------------------------------------------------------

/// A versão de uma app: o nome (1.2.3) e o número de compilação (4, o versionCode do Android).
class AppVersion {
  const AppVersion(this.name, this.build);
  final String name;
  final int build;
  @override
  String toString() => '$name+$build';
}

final _versionLine = RegExp(r'^version:[ \t]*([^\s#]*)[^\r\n]*', multiLine: true);

/// A versão escrita no pubspec, ou 1.0.0+1 se não houver nenhuma (é o que o Flutter assume).
AppVersion readPubspecVersion(String pubspec) {
  final m = _versionLine.firstMatch(pubspec);
  final v = (m?[1] ?? '').replaceAll('"', '').replaceAll("'", '');
  if (v.isEmpty) return const AppVersion('1.0.0', 1);
  final plus = v.indexOf('+');
  if (plus < 0) return AppVersion(v, 1);
  return AppVersion(v.substring(0, plus), int.tryParse(v.substring(plus + 1)) ?? 1);
}

/// O pubspec com a versão [v]: substitui a linha `version:` ou acrescenta-a a seguir ao `name:`
/// (ou a `description:`). O resto do ficheiro fica igual.
String writePubspecVersion(String pubspec, AppVersion v) {
  final line = 'version: $v';
  final m = _versionLine.firstMatch(pubspec);
  if (m != null) return pubspec.replaceRange(m.start, m.end, line);
  final nl = pubspec.contains('\r\n') ? '\r\n' : '\n';
  for (final key in ['description', 'name']) {
    final k = RegExp('^$key:[^\\r\\n]*', multiLine: true).firstMatch(pubspec);
    if (k != null) return pubspec.replaceRange(k.end, k.end, '$nl$line');
  }
  return '$line$nl$pubspec';
}

/// null se o nome da versão serve (1, 1.2 ou 1.2.3, só números); senão, o porquê.
String? validateVersionName(String name) {
  if (!RegExp(r'^\d+(\.\d+){0,2}$').hasMatch(name.trim())) {
    return tr('A versão escreve-se com números separados por pontos, como 1.0.0.');
  }
  return null;
}

/// null se o número de compilação serve; senão, o porquê. O Google Play quer um inteiro
/// positivo (até 2100000000) e maior do que o da versão anterior.
String? validateBuildNumber(String text) {
  final n = int.tryParse(text.trim());
  if (n == null || n < 1 || n > 2100000000) {
    return tr('O número de compilação é um inteiro entre 1 e 2100000000.');
  }
  return null;
}

// -----------------------------------------------------------------------------
// Keystore (keytool)
// -----------------------------------------------------------------------------

/// Os dados para criar uma keystore nova.
class NewKeystore {
  const NewKeystore({
    required this.path,
    required this.alias,
    required this.password,
    required this.name,
    this.organisation = '',
    this.country = '',
    this.validityYears = 30,
  });
  final String path;
  final String alias;

  /// A mesma para a keystore e para a chave: as keystores PKCS12 (as do keytool atual)
  /// não aceitam palavras-passe diferentes.
  final String password;
  final String name;
  final String organisation;
  final String country;
  final int validityYears;

  int get validityDays => validityYears * 365;
}

/// Variáveis de ambiente por onde o keytool recebe as palavras-passe (-storepass:env).
/// Assim não aparecem na linha de comando, nem na lista de processos, nem nas mensagens.
const keytoolStorePassEnv = 'DARTRAD_KEYSTORE_PASS';
const keytoolKeyPassEnv = 'DARTRAD_KEY_PASS';

/// Escapa um valor de um nome X.500 (vírgulas, sinais de mais, aspas…).
String x500Escape(String v) {
  final b = StringBuffer();
  final t = v.trim();
  for (var i = 0; i < t.length; i++) {
    final ch = t[i];
    if (',+"\\<>;='.contains(ch) || (i == 0 && ch == '#')) b.write('\\');
    b.write(ch);
  }
  return b.toString();
}

/// O -dname do keytool: "CN=nome, O=organização, C=PT" (os vazios ficam de fora).
String keytoolDname(NewKeystore k) => [
  'CN=${x500Escape(k.name)}',
  if (k.organisation.trim().isNotEmpty) 'O=${x500Escape(k.organisation)}',
  if (k.country.trim().isNotEmpty) 'C=${x500Escape(k.country.toUpperCase())}',
].join(', ');

/// Os argumentos do keytool para criar a keystore (sem as palavras-passe: essas vão em
/// [keytoolPasswordEnv]).
List<String> keytoolGenKeyArgs(NewKeystore k) => [
  '-genkeypair',
  '-v',
  '-keystore',
  k.path,
  '-keyalg',
  'RSA',
  '-keysize',
  '2048',
  '-validity',
  '${k.validityDays}',
  '-alias',
  k.alias,
  '-dname',
  keytoolDname(k),
  '-storepass:env',
  keytoolStorePassEnv,
  '-keypass:env',
  keytoolKeyPassEnv,
];

/// Os argumentos do keytool para confirmar que a keystore abre com a palavra-passe e que
/// tem a chave [alias] (não muda nada).
List<String> keytoolCheckArgs(String path, String alias) => [
  '-list',
  '-keystore',
  path,
  '-alias',
  alias,
  '-storepass:env',
  keytoolStorePassEnv,
];

/// O ambiente do processo keytool, com as palavras-passe.
Map<String, String> keytoolPasswordEnv(String storePassword, String keyPassword) => {
  keytoolStorePassEnv: storePassword,
  keytoolKeyPassEnv: keyPassword,
};

/// A linha de comando para mostrar nas mensagens (as palavras-passe nunca lá estão).
String keytoolDisplay(String keytool, List<String> args) =>
    [keytool, ...args].map((a) => a.contains(' ') ? '"$a"' : a).join(' ');

/// Onde está o keytool: JAVA_HOME\bin, o JDK que vem com o Android Studio, ou o PATH.
/// [exists] e [which] substituem-se nos testes.
String? findKeytool({
  Map<String, String>? environment,
  bool Function(String path)? exists,
  String? Function()? which,
  bool? windows,
}) {
  final env = environment ?? Platform.environment;
  final isWin = windows ?? Platform.isWindows;
  final ex = exists ?? (String f) => File(f).existsSync();
  final exe = isWin ? 'keytool.exe' : 'keytool';
  final join = isWin ? p.windows.join : p.posix.join;
  final candidates = <String>[
    for (final root in javaHomes(env, windows: isWin)) join(root, 'bin', exe),
    if (!isWin) ...[
      '/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool',
      '/opt/android-studio/jbr/bin/keytool',
    ],
  ];
  for (final c in candidates) {
    if (ex(c)) return c;
  }
  return (which ?? () => _whichKeytool(isWin))();
}

/// O keytool do PATH, sem a pasta atual (o `where` começava por ela, e o caminho que devolvesse
/// era executado com as palavras-passe da keystore no ambiente).
String? _whichKeytool(bool isWin) => findInPath(isWin ? 'keytool.exe' : 'keytool');

/// Tira as palavras-passe de uma linha de saída (por precaução: nem o keytool nem o Gradle
/// as deviam escrever).
String redactSecrets(String line, Iterable<String> secrets) {
  var s = line;
  for (final secret in secrets) {
    if (secret.isNotEmpty) s = s.replaceAll(secret, '****');
  }
  return s;
}

// -----------------------------------------------------------------------------
// android/key.properties
// -----------------------------------------------------------------------------

/// Os dados de assinatura que vão para o key.properties.
class SigningProps {
  const SigningProps({
    required this.storeFile,
    required this.keyAlias,
    required this.storePassword,
    required this.keyPassword,
  });
  final String storeFile;
  final String keyAlias;
  final String storePassword;
  final String keyPassword;
}

/// Escapa um valor de um ficheiro .properties do Java (barras, espaços à cabeça,
/// fins de linha e caracteres fora do ASCII, que o Gradle lê em ISO-8859-1).
String propertiesEscape(String v) {
  final b = StringBuffer();
  for (var i = 0; i < v.length; i++) {
    final c = v.codeUnitAt(i);
    final ch = v[i];
    if (ch == '\\') {
      b.write(r'\\');
    } else if (ch == '\n') {
      b.write(r'\n');
    } else if (ch == '\r') {
      b.write(r'\r');
    } else if (ch == '\t') {
      b.write(r'\t');
    } else if (ch == '\f') {
      b.write(r'\f');
    } else if (ch == ' ' && i == 0) {
      b.write(r'\ ');
    } else if (c < 0x20 || c > 0x7e) {
      b.write('\\u${c.toRadixString(16).padLeft(4, '0')}');
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}

/// O conteúdo do android/key.properties, como na documentação do Flutter:
/// storePassword, keyPassword, keyAlias e storeFile. O caminho vai com barras normais
/// (o Gradle percebe-as no Windows e assim não há barras a escapar).
String keyPropertiesContent(SigningProps s) =>
    'storePassword=${propertiesEscape(s.storePassword)}\n'
    'keyPassword=${propertiesEscape(s.keyPassword)}\n'
    'keyAlias=${propertiesEscape(s.keyAlias)}\n'
    'storeFile=${propertiesEscape(s.storeFile.replaceAll('\\', '/'))}\n';

// -----------------------------------------------------------------------------
// .gitignore
// -----------------------------------------------------------------------------

/// O cabeçalho das linhas que o DartRAD acrescenta ao .gitignore.
const gitignoreHeader = '# DartRAD: assinatura Android (nunca partilhar estes ficheiros)';

/// O .gitignore com as [entries] que lhe faltem (uma por linha, no fim, debaixo de
/// [gitignoreHeader]). `/a/b` e `a/b` contam como a mesma entrada. Sem nada a acrescentar,
/// devolve o texto igual.
String ensureGitignoreEntries(String content, List<String> entries) {
  String norm(String s) => s.trim().replaceAll('\\', '/').replaceFirst(RegExp(r'^/'), '');
  final have = {for (final l in content.split(RegExp(r'\r?\n'))) norm(l)};
  final missing = [
    for (final e in entries)
      if (!have.contains(norm(e))) e.replaceAll('\\', '/'),
  ];
  if (missing.isEmpty) return content;
  final nl = content.contains('\r\n') ? '\r\n' : '\n';
  final b = StringBuffer(content);
  if (content.isNotEmpty && !content.endsWith('\n')) b.write(nl);
  if (content.trim().isNotEmpty) b.write(nl);
  if (!content.contains(gitignoreHeader)) b.write('$gitignoreHeader$nl');
  for (final m in missing) {
    b.write('$m$nl');
  }
  return b.toString();
}

/// As entradas do .gitignore da raiz do projeto: o key.properties e, se a keystore estiver
/// dentro da pasta do projeto, também ela.
List<String> signingGitignoreEntries(String projectDir, String keystorePath) {
  // Os temporários da gravação atómica do key.properties (com as palavras-passe) também ficam fora.
  final entries = ['/android/key.properties', '/android/.*.tmp'];
  final ks = p.normalize(p.absolute(keystorePath));
  final dir = p.normalize(p.absolute(projectDir));
  if (p.isWithin(dir, ks)) entries.add('/${p.relative(ks, from: dir).replaceAll('\\', '/')}');
  return entries;
}

// -----------------------------------------------------------------------------
// build.gradle(.kts): a configuração de assinatura `release`
// -----------------------------------------------------------------------------

enum GradlePatchStatus {
  /// O ficheiro foi alterado.
  patched,

  /// Já lia o key.properties (de outra vez, ou feito à mão como na documentação): fica igual.
  alreadyPatched,

  /// Já tem uma assinatura `release` própria, que não lê o key.properties: fica igual.
  customSigning,
}

class GradlePatch {
  const GradlePatch(this.status, this.text);
  final GradlePatchStatus status;
  final String text;
}

/// Marca que mostra que o ficheiro já lê o key.properties.
const _marker = 'keystorePropertiesFile';

/// Muda o android/app/build.gradle.kts ([kotlin] = true) ou o build.gradle (Groovy) para ler
/// o android/key.properties e assinar a compilação `release` com essa chave. Sem o
/// key.properties (noutro computador, por exemplo) continua a assinar com a chave de
/// depuração, como no modelo do Flutter, para o `flutter run --release` funcionar.
///
/// Correr duas vezes não duplica nada. Se a estrutura do ficheiro não for a esperada
/// (sem bloco `android { }`), lança [AndroidPublishError] e não toca em nada.
GradlePatch patchAppGradle(String src, {required bool kotlin}) {
  if (src.contains(_marker)) return GradlePatch(GradlePatchStatus.alreadyPatched, src);
  final code = _codeMask(src);
  final android = _findBlock(src, code, RegExp(r'android\s*\{'), 0, src.length);
  if (android == null) {
    throw AndroidPublishError(
      tr(
        'O build.gradle não tem a estrutura esperada (falta o bloco android { }). Não foi alterado: configura a assinatura à mão (Ajuda ▸ Executar e compilar).',
      ),
    );
  }
  final nl = src.contains('\r\n') ? '\r\n' : '\n';
  final unit = _indentUnit(src, android.open, android.close);
  final i1 = unit, i2 = unit * 2, i3 = unit * 3;

  final signingConfigs = _findBlock(src, code, RegExp(r'signingConfigs\s*\{'), android.open + 1, android.close);
  final releaseHead = kotlin
      ? RegExp(r'''(?:create|getByName|register|named)\s*\(\s*"release"\s*\)\s*\{|release\s*\{''')
      : RegExp(r'''release\s*\{|(?:create|getByName|register|named)\s*\(\s*['"]release['"]\s*\)\s*\{''');
  if (signingConfigs != null &&
      _findBlock(src, code, releaseHead, signingConfigs.open + 1, signingConfigs.close) != null) {
    return GradlePatch(GradlePatchStatus.customSigning, src);
  }

  // As alterações, aplicadas do fim para o princípio para as posições não mudarem.
  final edits = <({int at, int remove, String insert})>[];

  final useRelease = kotlin
      ? 'signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") '
            'else signingConfigs.getByName("debug")'
      : 'signingConfig = keystorePropertiesFile.exists() ? signingConfigs.release : signingConfigs.debug';

  final releaseConfig = kotlin
      ? [
          'create("release") {',
          '${unit}keyAlias = keystoreProperties["keyAlias"] as String?',
          '${unit}keyPassword = keystoreProperties["keyPassword"] as String?',
          '${unit}storeFile = (keystoreProperties["storeFile"] as String?)?.let { file(it) }',
          '${unit}storePassword = keystoreProperties["storePassword"] as String?',
          '}',
        ]
      : [
          'release {',
          "${unit}keyAlias = keystoreProperties['keyAlias']",
          "${unit}keyPassword = keystoreProperties['keyPassword']",
          "${unit}storeFile = keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null",
          "${unit}storePassword = keystoreProperties['storePassword']",
          '}',
        ];
  String indentLines(List<String> lines, String indent) => [for (final l in lines) '$indent$l'].join(nl);

  // 1. buildTypes { release { signingConfig = … } }
  final buildTypes = _findBlock(src, code, RegExp(r'buildTypes\s*\{'), android.open + 1, android.close);
  if (buildTypes == null) {
    edits.add((
      at: _lineStart(src, android.close),
      remove: 0,
      insert: '${i1}buildTypes {$nl${i2}release {$nl$i3$useRelease$nl$i2}$nl$i1}$nl',
    ));
  } else {
    final release = _findBlock(src, code, releaseHead, buildTypes.open + 1, buildTypes.close);
    if (release == null) {
      edits.add((at: buildTypes.open + 1, remove: 0, insert: '$nl${i2}release {$nl$i3$useRelease$nl$i2}'));
    } else {
      final assign = _findStatement(src, code, RegExp(r'signingConfig\b(?!s)'), release.open + 1, release.close);
      if (assign != null) {
        edits.add((at: assign.start, remove: assign.end - assign.start, insert: useRelease));
      } else {
        edits.add((at: release.open + 1, remove: 0, insert: '$nl$i3$useRelease'));
      }
    }
  }

  // 2. signingConfigs { release { … } } (antes do buildTypes, onde o Gradle o espera).
  if (signingConfigs != null) {
    edits.add((at: signingConfigs.open + 1, remove: 0, insert: '$nl${indentLines(releaseConfig, i2)}'));
  } else {
    final at = buildTypes != null ? _lineStart(src, buildTypes.start) : _lineStart(src, android.close);
    edits.add((at: at, remove: 0, insert: '${i1}signingConfigs {$nl${indentLines(releaseConfig, i2)}$nl$i1}$nl$nl'));
  }

  // 3. Ler o key.properties, antes do bloco android.
  final load = kotlin
      ? [
          '// DartRAD: assinatura da versão de publicação (android/key.properties, fora do Git).',
          'val keystoreProperties = Properties()',
          'val keystorePropertiesFile = rootProject.file("key.properties")',
          'if (keystorePropertiesFile.exists()) {',
          '${unit}keystoreProperties.load(FileInputStream(keystorePropertiesFile))',
          '}',
        ]
      : [
          '// DartRAD: assinatura da versão de publicação (android/key.properties, fora do Git).',
          'def keystoreProperties = new Properties()',
          "def keystorePropertiesFile = rootProject.file('key.properties')",
          'if (keystorePropertiesFile.exists()) {',
          '${unit}keystoreProperties.load(new FileInputStream(keystorePropertiesFile))',
          '}',
        ];
  edits.add((at: _lineStart(src, android.start), remove: 0, insert: '${load.join(nl)}$nl$nl'));

  // 4. No Kotlin, os imports no topo do ficheiro, como na documentação do Flutter (escrever
  // `java.util.Properties()` não serve: dentro do Gradle, `java` é a extensão do plugin Java).
  if (kotlin) {
    final imports = [
      for (final cls in ['java.io.FileInputStream', 'java.util.Properties'])
        if (!RegExp('^import\\s+${RegExp.escape(cls)}\\s*\$', multiLine: true).hasMatch(src)) 'import $cls',
    ];
    if (imports.isNotEmpty) edits.add((at: 0, remove: 0, insert: '${imports.join(nl)}$nl$nl'));
  }

  // Do fim para o princípio; na mesma posição, primeiro a que foi pedida primeiro (assim o
  // signingConfigs fica antes do buildTypes quando os dois entram no mesmo sítio).
  final order = [for (var i = 0; i < edits.length; i++) i]
    ..sort((a, b) => edits[a].at != edits[b].at ? edits[b].at.compareTo(edits[a].at) : a.compareTo(b));
  var out = src;
  for (final e in [for (final i in order) edits[i]]) {
    out = out.replaceRange(e.at, e.at + e.remove, e.insert);
  }
  return GradlePatch(GradlePatchStatus.patched, out);
}

/// Para cada posição do texto: true se é código (não está num comentário nem numa string).
List<bool> _codeMask(String s) {
  final m = List<bool>.filled(s.length, true);
  void off(int a, int b) {
    for (var j = a; j < b && j < s.length; j++) {
      m[j] = false;
    }
  }

  var i = 0;
  outer:
  while (i < s.length) {
    if (s.startsWith('//', i)) {
      final e = s.indexOf('\n', i);
      final end = e < 0 ? s.length : e;
      off(i, end);
      i = end;
      continue;
    }
    if (s.startsWith('/*', i)) {
      final e = s.indexOf('*/', i + 2);
      final end = e < 0 ? s.length : e + 2;
      off(i, end);
      i = end;
      continue;
    }
    for (final q in const ['"""', "'''", '"', "'"]) {
      if (!s.startsWith(q, i)) continue;
      var j = i + q.length;
      while (j < s.length) {
        if (q.length == 1 && s[j] == '\\') {
          j += 2;
          continue;
        }
        if (s.startsWith(q, j)) {
          j += q.length;
          break;
        }
        if (q.length == 1 && s[j] == '\n') break;
        j++;
      }
      off(i, j);
      i = j;
      continue outer;
    }
    i++;
  }
  return m;
}

bool _identChar(String ch) => RegExp(r'[A-Za-z0-9_$.]').hasMatch(ch);

/// O bloco `cabeça { … }` ao primeiro nível de [from, to): onde começa, a chaveta que abre
/// e a que fecha.
({int start, int open, int close})? _findBlock(String s, List<bool> code, RegExp head, int from, int to) {
  var depth = 0;
  for (var i = from; i < to; i++) {
    if (!code[i]) continue;
    final ch = s[i];
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
    } else if (depth == 0 && (i == 0 || !_identChar(s[i - 1]))) {
      final m = head.matchAsPrefix(s, i);
      if (m == null || m.end > to || !code[m.end - 1]) continue;
      final open = m.end - 1;
      final close = _matchingBrace(s, code, open);
      if (close == null || close >= to) return null;
      return (start: i, open: open, close: close);
    }
  }
  return null;
}

int? _matchingBrace(String s, List<bool> code, int open) {
  var depth = 0;
  for (var i = open; i < s.length; i++) {
    if (!code[i]) continue;
    if (s[i] == '{') depth++;
    if (s[i] == '}' && --depth == 0) return i;
  }
  return null;
}

/// A instrução (até ao fim da linha) que começa por [head], ao primeiro nível de [from, to).
({int start, int end})? _findStatement(String s, List<bool> code, RegExp head, int from, int to) {
  var depth = 0;
  for (var i = from; i < to; i++) {
    if (!code[i]) continue;
    final ch = s[i];
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
    } else if (depth == 0 && (i == 0 || !_identChar(s[i - 1])) && head.matchAsPrefix(s, i) != null) {
      var end = s.indexOf('\n', i);
      if (end < 0 || end > to) end = to;
      // Sem o comentário no fim da linha nem o \r (as strings fazem parte da instrução).
      var e = i;
      while (e < end && !(!code[e] && code[e - 1] && s[e] == '/')) {
        e++;
      }
      while (e > i && (s[e - 1] == ' ' || s[e - 1] == '\t' || s[e - 1] == '\r')) {
        e--;
      }
      return (start: i, end: e);
    }
  }
  return null;
}

int _lineStart(String s, int i) {
  if (i <= 0) return 0;
  final nl = s.lastIndexOf('\n', i - 1);
  return nl < 0 ? 0 : nl + 1;
}

/// A indentação usada dentro do bloco (a da primeira linha com texto), ou 4 espaços.
String _indentUnit(String s, int open, int close) {
  for (final line in s.substring(open + 1, close).split('\n')) {
    if (line.trim().isEmpty) continue;
    final ws = RegExp(r'^[ \t]*').firstMatch(line)![0]!;
    if (ws.isNotEmpty) return ws;
  }
  return '    ';
}

// -----------------------------------------------------------------------------
// O projeto
// -----------------------------------------------------------------------------

/// O ficheiro de compilação da app Android: build.gradle.kts, ou build.gradle (Groovy).
/// null se o projeto não tiver a pasta android.
({String path, bool kotlin})? findAppGradle(String projectDir) {
  final kts = p.join(projectDir, 'android', 'app', 'build.gradle.kts');
  if (File(kts).existsSync()) return (path: kts, kotlin: true);
  final groovy = p.join(projectDir, 'android', 'app', 'build.gradle');
  if (File(groovy).existsSync()) return (path: groovy, kotlin: false);
  return null;
}

/// A extensão da cópia do build.gradle original, feita antes da primeira alteração.
const gradleBackupSuffix = '.dartrad-original';

/// Escreve o [GradlePatch] no ficheiro, guardando antes uma cópia do original
/// (`build.gradle.kts.dartrad-original`; se já houver uma, fica a primeira).
void writeGradlePatch(String path, GradlePatch patch) {
  if (patch.status != GradlePatchStatus.patched) return;
  final backup = File('$path$gradleBackupSuffix');
  if (!backup.existsSync()) File(path).copySync(backup.path);
  File(path).writeAsStringSync(patch.text);
}

enum AndroidOutput { appBundle, apk }

/// O que o diálogo "Publicar para Android" devolve.
class AndroidPublishRequest {
  const AndroidPublishRequest({
    required this.keystorePath,
    required this.alias,
    required this.storePassword,
    required this.keyPassword,
    required this.version,
    this.create,
    this.output = AndroidOutput.appBundle,
  });

  /// Preenchido para criar uma keystore nova; null para usar uma que já existe.
  final NewKeystore? create;
  final String keystorePath;
  final String alias;
  final String storePassword;
  final String keyPassword;
  final AppVersion version;
  final AndroidOutput output;

  SigningProps get signing =>
      SigningProps(storeFile: keystorePath, keyAlias: alias, storePassword: storePassword, keyPassword: keyPassword);
}

/// O que o diálogo mostra ao abrir: a versão do pubspec e, se já houver um
/// android/key.properties, a keystore e o alias que lá estão (nunca as palavras-passe).
class AndroidPublishDefaults {
  const AndroidPublishDefaults({
    required this.version,
    required this.keystorePath,
    required this.alias,
    required this.existing,
    required this.newKeystorePath,
  });
  final AppVersion version;
  final String keystorePath;
  final String alias;

  /// true se o projeto já tem um key.properties (então propõe-se "Usar existente").
  final bool existing;

  /// Onde propor uma keystore nova: fora do projeto, na pasta pessoal (como na documentação
  /// do Flutter), para não ir parar ao Git por engano.
  final String newKeystorePath;
}

AndroidPublishDefaults readPublishDefaults(String projectDir, {String? home}) {
  final pubspec = File(p.join(projectDir, 'pubspec.yaml'));
  final text = pubspec.existsSync() ? pubspec.readAsStringSync() : '';
  final pkg = RegExp(r'^name:\s*([A-Za-z0-9_]+)', multiLine: true).firstMatch(text)?[1] ?? p.basename(projectDir);
  final h = home ?? Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? projectDir;
  final newPath = p.join(h, 'keystores', '$pkg-upload-keystore.jks');
  final keyProps = File(p.join(projectDir, 'android', 'key.properties'));
  final props = keyProps.existsSync() ? parseProperties(keyProps.readAsStringSync()) : const <String, String>{};
  final store = props['storeFile'] ?? '';
  // Um caminho relativo no key.properties é relativo a android/app (é lá que o Gradle o lê).
  final storePath = p.isAbsolute(store) ? store : p.join(projectDir, 'android', 'app', store);
  return AndroidPublishDefaults(
    version: readPubspecVersion(text),
    keystorePath: store.isEmpty ? newPath : p.normalize(storePath),
    alias: (props['keyAlias'] ?? '').isEmpty ? 'upload' : props['keyAlias']!,
    existing: store.isNotEmpty,
    newKeystorePath: newPath,
  );
}

/// true se a saída do `flutter build` diz que falta o Android SDK.
bool mentionsMissingAndroidSdk(String line) => RegExp(
  r'No Android SDK found|Unable to locate Android SDK|ANDROID_HOME.*(not|invalid)|SDK location not found',
  caseSensitive: false,
).hasMatch(line);

/// Os argumentos do `flutter build` para a saída escolhida.
List<String> flutterBuildArgs(AndroidOutput out) => [
  'build',
  out == AndroidOutput.appBundle ? 'appbundle' : 'apk',
  '--release',
];

/// O ficheiro que o `flutter build` produz.
String androidOutputFile(String projectDir, AndroidOutput out) => out == AndroidOutput.appBundle
    ? p.join(projectDir, 'build', 'app', 'outputs', 'bundle', 'release', 'app-release.aab')
    : p.join(projectDir, 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk');

/// Onde está o Android SDK: ANDROID_HOME / ANDROID_SDK_ROOT, o `sdk.dir` do
/// android/local.properties, o `flutter config --android-sdk`, ou a pasta habitual do
/// Android Studio. null se não houver nenhum.
String? findAndroidSdk(String projectDir, {Map<String, String>? environment}) {
  final env = environment ?? Platform.environment;
  String? read(String path) {
    final file = File(path);
    return file.existsSync() ? file.readAsStringSync() : null;
  }
  for (final dir in androidSdkPaths(env, projectDir, read, paths: p.context)) {
    if (Directory(dir).existsSync()) return dir;
  }
  return null;
}
