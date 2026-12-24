// A redação do texto que o IDE mostra como «Motivo:» (m5-ide-1-3-72 e -71): é texto que a pessoa pode copiar para um
// pedido de ajuda, por isso nunca leva caminhos absolutos nem o nome de utilizador. A pasta do projeto vira
// «<projeto>»; a pasta do perfil e a de qualquer outro caminho absoluto reduzem-se ao nome do ficheiro (ou a
// «C:\Users\<utilizador>» quando é só a pasta); e o texto sai limpo de cores ANSI, controlos, C1 e bidi/invisíveis.
import 'dart:io';

final _ansi = RegExp(r'\x1B\[[0-9;?]*[ -/]*[@-~]');
final _invisible = RegExp('[\u200b-\u200f\u202a-\u202e\u2066-\u2069\ufeff]');
final _control = RegExp(r'[\x00-\x1f\x7f-\x9f]');

// Marca privada de «pasta do perfil» (nunca aparece no texto limpo: os controlos saem primeiro).
const _home = '\u0001';

final _filePrefix = RegExp(r'file:/{1,3}(?=[A-Za-z]:|/|\\\\)');
final _winUsers = RegExp(
  r'''(?:(?<![A-Za-z0-9])[A-Za-z]:[\\/]+|(?<=[A-Za-z0-9])[A-Za-z]:(?:\\+|/(?!/)))Users[\\/]+(?:[^\\/:'"<>)(\x01]+(?=[\\/])|[^\\/:'"<>)(\s\x01]+)''',
  caseSensitive: false,
);
final _unixUsers = RegExp(r'''(?<![\w.:<>/])/(?:home|Users)/[^/:'"<>)(\s\x01]+''');
// Um caminho absoluto: o começo (marca do perfil, unidade, UNC ou «/»), pastas que podem ter espaços («OneDrive - Acme\»,
// «Dados Acme Lda\», só quando acabam em «\»: um «/» depois de espaços não os fecha) e um último nome sem espaços. A unidade colada a uma palavra («ErrorC:\») só conta com «\» (o «p:/»
// de «http://» não é uma unidade).
final _absolute = RegExp(
  r'''(?:\x01[\\/]*|(?<![A-Za-z0-9])[A-Za-z]:[\\/]|(?<=[A-Za-z0-9])[A-Za-z]:\\|\\\\|(?<![\w.:<>/])/)(?:[^\s\\/'"()<>|*?:\x01]+[\\/]|[^\s\\/'"()<>|*?:\x01][^\\/'"()<>|*?:\x01]*\\)*[^\s'"()<>|*?:\x01]*''',
);

/// Um padrão que casa [path] com qualquer separador, sem diferenças de maiúsculas e com «%20» no lugar dos espaços.
RegExp _pathPattern(String path) {
  final parts = path.split(RegExp(r'[\\/]+')).where((s) => s.isNotEmpty).map(
    (s) => RegExp.escape(s).replaceAll(' ', '(?: |%20)'),
  );
  return RegExp(parts.join(r'[\\/]+'), caseSensitive: false);
}

/// O texto de [text] pronto para mostrar e copiar: sem a pasta do projeto ([projectDirs], em todas as formas), sem a
/// pasta do perfil ([homes], mais `C:\Users\<nome>` e `/home/<nome>`), com o que sobra de caminho absoluto reduzido
/// ao nome do ficheiro, e limpo de ANSI, controlos, C1 e bidi.
String redactForReport(String text, {Iterable<String> projectDirs = const [], Iterable<String> homes = const []}) {
  // Primeiro a limpeza (assim a marca privada nunca vem do texto).
  var t = text.replaceAll(_ansi, '').replaceAll(_invisible, '').replaceAll(_control, ' ');
  t = t.replaceAll(_filePrefix, '');
  final dirs = [for (final d in projectDirs) if (d.trim().isNotEmpty) d]..sort((a, b) => b.length.compareTo(a.length));
  for (final d in dirs) {
    t = t.replaceAll(_pathPattern(d), '<projeto>');
  }
  final profile = [for (final h in homes) if (h.trim().isNotEmpty) h]..sort((a, b) => b.length.compareTo(a.length));
  for (final h in profile) {
    t = t.replaceAll(_pathPattern(h), _home);
  }
  t = t.replaceAll(_winUsers, _home).replaceAll(_unixUsers, _home);
  t = t.replaceAllMapped(_absolute, (m) {
    final tok = m[0]!;
    final name = tok.split(RegExp(r'[\\/]')).last;
    return name.isEmpty || name == _home ? tok : name;
  });
  return t.replaceAll(_home, r'C:\Users\<utilizador>').trim();
}

/// As pastas do perfil do utilizador (para [redactForReport]): o perfil, o AppData e o HOME do ambiente.
List<String> reportHomes([Map<String, String>? env]) {
  final e = env ?? Platform.environment;
  return [for (final k in ['USERPROFILE', 'HOME', 'LOCALAPPDATA', 'APPDATA']) ?e[k]];
}
