// O APPDATA e o LOCALAPPDATA verdadeiros ficam de fora dos testes, do portão e dos guiões (regra do
// Líder, 09/12): uma corrida de testes sobre o 626688c reescreveu o settings.json do utilizador.
//
// - test/flutter_test_config.dart chama [appDataViolations] antes de cada ficheiro de teste e falha-o
//   se algum ficheiro que o IDE grava cair dentro das pastas verdadeiras;
// - o portão chama [relaunchIsolated] no arranque: relança-se com o APPDATA e o LOCALAPPDATA numa
//   pasta temporária (e o PUB_CACHE fixado no verdadeiro, que vive no LOCALAPPDATA), e tudo o que
//   ele lança herda esse ambiente.
import 'dart:io';

import 'package:path/path.dart' as p;

/// A variável que marca um processo já relançado com o APPDATA temporário.
const isolatedMarker = 'DARTRAD_APPDATA_ISOLADO';

/// As pastas verdadeiras do utilizador, pelo USERPROFILE (que não se troca): o Roaming e o Local.
List<String> _realRoots(Map<String, String> env) {
  final profile = env['USERPROFILE'];
  if (profile == null || profile.isEmpty) return const [];
  return [p.join(profile, 'AppData', 'Roaming'), p.join(profile, 'AppData', 'Local')];
}

bool _inside(String root, String path) {
  final r = p.normalize(root).toLowerCase(), f = p.normalize(path).toLowerCase();
  return p.windows.isWithin(r, f) || p.windows.equals(r, f);
}

/// O TEMP do Windows, dentro do LOCALAPPDATA verdadeiro: é onde ficam as pastas temporárias, e não conta.
String? _realTemp(Map<String, String> env) {
  final profile = env['USERPROFILE'];
  if (profile == null || profile.isEmpty) return null;
  return p.join(profile, 'AppData', 'Local', 'Temp');
}

/// Os [paths] que caem dentro do APPDATA ou do LOCALAPPDATA verdadeiros (fora do TEMP).
List<String> appDataViolations(Map<String, String> env, Iterable<String> paths) {
  final temp = _realTemp(env);
  return [
    for (final f in paths)
      if (_realRoots(env).any((r) => _inside(r, f)) && !(temp != null && _inside(temp, f))) f,
  ];
}

/// Se a variável [key] aponta para uma pasta fora do perfil do utilizador (por exemplo o OPENJARVIS_HOME
/// numa pasta temporária). Sem ela, o programa usa a pasta do perfil: não conta como fora.
bool isOutsideUserProfile(Map<String, String> env, String key) {
  final v = env[key];
  final profile = env['USERPROFILE'];
  if (v == null || v.isEmpty) return false;
  if (profile == null || profile.isEmpty) return true;
  final temp = _realTemp(env);
  return !_inside(profile, v) || (temp != null && _inside(temp, v));
}

/// O TEMP partilhado (o do perfil) como TEMP ou TMP desta corrida, ou null se a corrida tem o seu (m5-ide-1-2-9: o
/// portão perdeu pastas temporárias a meio no %TEMP% partilhado). Sem TEMP nem TMP também acusa (o Windows cai no
/// do perfil). Fora do Windows (sem USERPROFILE) não acusa.
String? tempViolation(Map<String, String> env) {
  final shared = _realTemp(env);
  if (shared == null) return null;
  for (final key in ['TMP', 'TEMP']) {
    final v = env[key];
    if (v == null || v.isEmpty) return '$key (vazio: o Windows usa $shared)';
    if (p.windows.equals(p.windows.normalize(shared).toLowerCase(), p.windows.normalize(v).toLowerCase())) return '$key=$v';
  }
  return null;
}

/// O que a guarda diz quando falha.
String appDataGuardMessage(List<String> violations) =>
    'Os testes não correm com o APPDATA, o LOCALAPPDATA nem o TEMP verdadeiros: o IDE gravaria em\n'
    '${violations.map((v) => '  $v').join('\n')}\n'
    'Lança-os com as pastas numa pasta temporária própria e o PUB_CACHE no verdadeiro, por exemplo:\n'
    r'  $env:PUB_CACHE="$env:LOCALAPPDATA\Pub\Cache"; $t="$env:TEMP\dartrad_iso_$PID"; '
    r'$env:APPDATA="$t\Roaming"; $env:LOCALAPPDATA="$t\Local"; $env:TEMP="$t\Temp"; $env:TMP="$t\Temp"; '
    r'mkdir "$t\Temp" -Force; flutter test test\x_test.dart';

/// O ambiente com o APPDATA, o LOCALAPPDATA e o TEMP/TMP em [folder], e o PUB_CACHE e a cache do analisador nos
/// verdadeiros; null se [env] já
/// é de um processo isolado.
Map<String, String>? isolatedEnvironment(Map<String, String> env, String folder) {
  if (env[isolatedMarker] == '1') return null;
  final realLocal = env['LOCALAPPDATA'] ?? p.join(env['USERPROFILE'] ?? '', 'AppData', 'Local');
  String keep(String key, String real) {
    final v = env[key];
    return v != null && v.isNotEmpty ? v : real;
  }

  return {
    ...env,
    'APPDATA': p.join(folder, 'Roaming'),
    'LOCALAPPDATA': p.join(folder, 'Local'),
    // O TEMP e o TMP também (m5-ide-1-2-9): as pastas temporárias desta corrida não se misturam com as das outras.
    'TEMP': p.join(folder, 'Temp'),
    'TMP': p.join(folder, 'Temp'),
    // A cache do pub e a do analisador vivem no LOCALAPPDATA verdadeiro: ficam lá (sem a do analisador, o
    // banco demora o dobro). O analisador (package:analyzer, physical_file_system.dart) lê a
    // ANALYZER_STATE_LOCATION_OVERRIDE e, sem ela, %LOCALAPPDATA%\.dartServer.
    'PUB_CACHE': keep('PUB_CACHE', p.join(realLocal, 'Pub', 'Cache')),
    'ANALYZER_STATE_LOCATION_OVERRIDE': keep('ANALYZER_STATE_LOCATION_OVERRIDE', p.join(realLocal, '.dartServer')),
    isolatedMarker: '1',
  };
}

/// Relança este script (com [args]) num ambiente isolado e devolve o código de saída dele; null se já
/// está isolado (segue normalmente). A pasta temporária apaga-se no fim.
Future<int?> relaunchIsolated(List<String> args) async {
  if (Platform.environment[isolatedMarker] == '1') return null;
  final folder = Directory.systemTemp.createTempSync('dartrad_appdata_');
  final env = isolatedEnvironment(Platform.environment, folder.path)!;
  Directory(env['APPDATA']!).createSync(recursive: true);
  Directory(env['LOCALAPPDATA']!).createSync(recursive: true);
  Directory(env['TEMP']!).createSync(recursive: true);
  try {
    final proc = await Process.start(
      Platform.resolvedExecutable,
      [...Platform.executableArguments, Platform.script.toFilePath(), ...args],
      environment: env,
      includeParentEnvironment: false,
      mode: ProcessStartMode.inheritStdio,
    );
    return await proc.exitCode;
  } finally {
    try {
      folder.deleteSync(recursive: true);
    } on FileSystemException {
      // um processo filho ainda a segurar um ficheiro: fica no TEMP
    }
  }
}
