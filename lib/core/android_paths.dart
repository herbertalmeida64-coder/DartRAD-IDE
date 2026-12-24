// Procura partilhada pelo assistente de ambiente e pela publicação Android.
import 'package:path/path.dart' as p;

/// Lê um ficheiro .properties simples (chave=valor, com os escapes de Java).
Map<String, String> parseProperties(String text) {
  final out = <String, String>{};
  for (final raw in text.split(RegExp(r'\r?\n'))) {
    final line = raw.trimLeft();
    if (line.isEmpty || line.startsWith('#') || line.startsWith('!')) continue;
    final m = RegExp(r'^((?:[^=:\s\\]|\\.)+)\s*[=:\s]\s*').firstMatch(line);
    if (m == null) {
      out[_propUnescape(line)] = '';
      continue;
    }
    out[_propUnescape(m[1]!)] = _propUnescape(line.substring(m.end));
  }
  return out;
}

String _propUnescape(String s) {
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (ch != '\\' || i + 1 >= s.length) {
      b.write(ch);
      continue;
    }
    final n = s[++i];
    switch (n) {
      case 'n':
        b.write('\n');
      case 'r':
        b.write('\r');
      case 't':
        b.write('\t');
      case 'f':
        b.write('\f');
      case 'u' when i + 4 < s.length:
        b.writeCharCode(int.tryParse(s.substring(i + 1, i + 5), radix: 16) ?? 0x3f);
        i += 4;
      default:
        b.write(n);
    }
  }
  return b.toString();
}

/// Pastas do Java usadas por findKeytool e pela deteção de java.exe e javac.exe.
Iterable<String> javaHomes(Map<String, String> env, {required bool windows}) sync* {
  for (final key in ['JAVA_HOME', 'JDK_HOME']) {
    final path = env[key]?.trim();
    if (path != null && path.isNotEmpty) yield path;
  }
  if (windows) {
    yield r'C:\Program Files\Android\Android Studio\jbr';
    yield r'C:\Program Files\Android\Android Studio\jre';
    final local = env['LOCALAPPDATA'];
    if (local != null && local.isNotEmpty) yield p.windows.join(local, 'Programs', 'Android Studio', 'jbr');
  }
}

/// Preserva a ordem da publicação. O assistente também pode procurar um SDK mais completo.
Iterable<String> androidSdkPaths(
  Map<String, String> env,
  String? projectDir,
  String? Function(String path) read, {
  required p.Context paths,
}) sync* {
  for (final key in ['ANDROID_HOME', 'ANDROID_SDK_ROOT']) {
    final dir = env[key]?.trim();
    if (dir != null && dir.isNotEmpty) yield dir;
  }
  if (projectDir != null) {
    final text = read(paths.join(projectDir, 'android', 'local.properties'));
    final dir = text == null ? null : parseProperties(text)['sdk.dir']?.trim();
    if (dir != null && dir.isNotEmpty) yield dir;
  }
  final home = env['USERPROFILE'] ?? env['HOME'] ?? '';
  for (final f in [
    if ((env['APPDATA'] ?? '').isNotEmpty) paths.join(env['APPDATA']!, '.flutter_settings'),
    if (home.isNotEmpty) paths.join(home, '.flutter_settings'),
    if (home.isNotEmpty) paths.join(home, '.config', 'flutter', 'settings'),
  ]) {
    String? d;
    try {
      final text = read(f);
      if (text == null) continue;
      final m = RegExp(r'"android-sdk"\s*:\s*"((?:[^"\\]|\\.)*)"').firstMatch(text);
      d = m?[1]?.replaceAll(r'\\', '\\');
    } catch (_) {
      continue;
    }
    if (d != null && d.trim().isNotEmpty) yield d.trim();
  }
  for (final d in [
    if ((env['LOCALAPPDATA'] ?? '').isNotEmpty) paths.join(env['LOCALAPPDATA']!, 'Android', 'Sdk'),
    if (home.isNotEmpty) paths.join(home, 'Library', 'Android', 'sdk'),
    if (home.isNotEmpty) paths.join(home, 'Android', 'Sdk'),
  ]) {
    yield d;
  }
}
