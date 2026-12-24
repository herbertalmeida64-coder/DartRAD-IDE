// O Modo de programador do Windows e os plugins (+15, bloqueador E3 da 3.ª verificação). Compilar para
// o Windows um projeto com plugins (código nativo: file_picker, just_audio, record, o path_provider que
// o flutter_map traz) pede ligações simbólicas, e o Windows só as deixa criar com o Modo de programador
// ligado; sem ele o Flutter pára com "Building with plugins requires symlink support".
//
// Aqui só o núcleo, sem interface: se o projeto tem plugins, se o Modo de programador está desligado
// (só se LÊ o registo, pelo reg.exe do lançador seguro), o reconhecimento da mensagem do Flutter (para
// quando a deteção falha) e abrir as Definições do Windows na página dele. O IDE nunca liga o Modo de
// programador: é uma definição de segurança do Windows do utilizador (DECISÃO do Líder). O diálogo é da
// Interface, que liga estas três funções: [windowsDeveloperModeNeeded], [isSymlinkPluginError] e
// [openWindowsDeveloperSettings].
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'meta.dart';
import 'windows_tools.dart';

/// Corre um programa e devolve o resultado (o [runProcess] do lançador seguro, por omissão).
typedef RegRunner = Future<ProcessResult> Function(String exe, List<String> args);

/// Lança um programa sem esperar por ele (o [startProcess] do lançador seguro, por omissão).
typedef ProcessStarter = Future<void> Function(String exe, List<String> args);

/// A chave e o valor do Modo de programador no registo.
const _devModeKey = r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock';
const _devModeValue = 'AllowDevelopmentWithoutDevLicense';

/// Os pacotes das unidades do DartRAD que trazem plugins com implementação para Windows (os que o
/// Flutter liga): o file_picker, o record (pelo record_windows), o flutter_map (pelo
/// path_provider_windows), o url_launcher e o share_plus (o TLinks) e o just_audio_windows (o
/// TAudioPlayer no Windows); o http (TRESTClient) e o ffi (a janela) não são plugins.
const _pluginPackages = {'file_picker', 'record', 'flutter_map', 'url_launcher', 'share_plus', 'just_audio_windows'};

/// Se o Modo de programador do Windows está ligado: true ligado, false desligado (o valor a 0, ou a
/// chave ou o valor em falta), null se não se sabe (fora do Windows, ou o reg.exe não respondeu como se
/// espera). Só lê: `reg query` pelo reg.exe do System32 ([systemTool]), nunca pelo nome.
Future<bool?> developerModeEnabled({RegRunner? run, bool? windows}) async {
  if (!(windows ?? Platform.isWindows)) return null;
  final ProcessResult r;
  try {
    r = await (run ?? _runReg)(systemTool('reg'), ['query', _devModeKey, '/v', _devModeValue, '/reg:64']);
  } on ProcessException {
    return null;
  }
  // O reg sai com 1 quando a chave ou o valor não existem (a mensagem vem na língua do Windows). Também
  // sai com 1 noutros erros (um acesso negado, raro nesta chave, que todos podem ler): aí conta como
  // desligado, e o pior é o diálogo aparecer sem ser preciso.
  if (r.exitCode == 1) return false;
  if (r.exitCode != 0) return null;
  final m = RegExp('$_devModeValue\\s+REG_DWORD\\s+0x([0-9a-fA-F]+)').firstMatch('${r.stdout}');
  if (m == null) return null;
  return int.parse(m[1]!, radix: 16) != 0;
}

Future<ProcessResult> _runReg(String exe, List<String> args) => runProcess(exe, args);

/// Os plugins do projeto em [projectDir], por ordem alfabética. Depois de um `pub get`, os do
/// `.flutter-plugins-dependencies`, só os da lista de Windows (são esses que o Flutter liga, e é o mais
/// certo); sem ele (ou estragado), os pacotes das unidades dos [componentTypes] e as dependências do
/// pubspec.yaml (a secção dependencies) que trazem plugins de Windows (a gravação do projeto põe lá os
/// das unidades usadas). Um plugin do utilizador que não é do DartRAD só se vê depois de um pub get: antes
/// disso, a mensagem do Flutter ([isSymlinkPluginError]) cobre o caso. Sem a pasta windows/: nenhum.
List<String> projectPlugins(String projectDir, {Iterable<String> componentTypes = const []}) {
  // Como o Flutter (createPluginSymlinks): sem a pasta windows/ não há ligações a criar.
  if (!Directory(p.join(projectDir, 'windows')).existsSync()) return const [];
  final dados = _pluginsFromFlutter(projectDir);
  if (dados != null) return dados;
  final found = <String>{
    for (final u in unitsUsedBy(componentTypes))
      for (final pkg in radUnits[u]?.packages.keys ?? const <String>[])
        if (_pluginPackages.contains(pkg)) pkg,
  };
  final pubspec = File(p.join(projectDir, 'pubspec.yaml'));
  if (pubspec.existsSync()) {
    try {
      final deps = _dependenciesSection(utf8.decode(pubspec.readAsBytesSync(), allowMalformed: true));
      for (final pkg in _pluginPackages) {
        if (RegExp('^\\s+${RegExp.escape(pkg)}\\s*:', multiLine: true).hasMatch(deps)) found.add(pkg);
      }
    } on FileSystemException {
      // sem o pubspec, ficam os dos componentes
    }
  }
  return found.toList()..sort();
}

/// A secção `dependencies:` do pubspec [text] (as linhas indentadas a seguir a ela, até à chave de
/// topo seguinte); '' se não houver. Os dev_dependencies e os dependency_overrides não vão para a app.
String _dependenciesSection(String text) {
  final m = RegExp(r'^dependencies\s*:[^\n]*\n((?:(?:[ \t][^\n]*|[ \t]*\r?)\n?)*)', multiLine: true).firstMatch(text);
  return m?.group(1) ?? '';
}

/// Os plugins do `.flutter-plugins-dependencies` (o JSON que o pub get escreve), ou null se não houver
/// ou não se ler.
List<String>? _pluginsFromFlutter(String projectDir) {
  final f = File(p.join(projectDir, '.flutter-plugins-dependencies'));
  if (!f.existsSync()) return null;
  try {
    final j = jsonDecode(f.readAsStringSync());
    if (j is! Map || j['plugins'] is! Map) return null;
    final names = <String>{
      if ((j['plugins'] as Map)['windows'] case final List list)
        for (final e in list)
          if (e is Map && e['name'] is String) e['name'] as String,
    };
    return names.toList()..sort();
  } on FormatException {
    return null;
  } on FileSystemException {
    return null;
  }
}

/// O resultado da verificação: os [plugins] do projeto e o [developerMode] (null se não se sabe).
class DevModeCheck {
  const DevModeCheck({required this.plugins, required this.developerMode});
  final List<String> plugins;
  final bool? developerMode;

  /// Se é preciso pedir ao utilizador que ligue o Modo de programador: há plugins e ele está desligado.
  /// Sem saber (null), não se pede: fica a mensagem do Flutter, que [isSymlinkPluginError] reconhece.
  bool get needsDeveloperMode => plugins.isNotEmpty && developerMode == false;
}

/// Os plugins do projeto e o Modo de programador (ver [projectPlugins] e [developerModeEnabled]).
Future<DevModeCheck> checkDeveloperMode(
  String projectDir, {
  Iterable<String> componentTypes = const [],
  RegRunner? run,
  bool? windows,
}) async {
  final plugins = projectPlugins(projectDir, componentTypes: componentTypes);
  // Sem plugins não é preciso ler o registo.
  final mode = plugins.isEmpty ? null : await developerModeEnabled(run: run, windows: windows);
  return DevModeCheck(plugins: plugins, developerMode: mode);
}

/// A função que a Interface liga (o developerModeNeeded do StudioController): true se o projeto em
/// [projectDir] tem plugins e o Modo de programador do Windows está desligado.
Future<bool> windowsDeveloperModeNeeded(
  String projectDir, {
  Iterable<String> componentTypes = const [],
  RegRunner? run,
  bool? windows,
}) async =>
    (await checkDeveloperMode(projectDir, componentTypes: componentTypes, run: run, windows: windows))
        .needsDeveloperMode;

/// Se a saída do Flutter (uma linha, ou a saída inteira) é a recusa das ligações simbólicas ("Building
/// with plugins requires symlink support"): para quando a deteção falha.
bool isSymlinkPluginError(String output) =>
    RegExp('Building with plugins requires symlink support', caseSensitive: false).hasMatch(output);

/// Abre as Definições do Windows na página do Modo de programador (ms-settings:developers), pelo
/// explorer.exe do lançador seguro. Não liga nada: quem decide é o utilizador. Devolve se arrancou.
Future<bool> openWindowsDeveloperSettings({ProcessStarter? start}) async {
  try {
    await (start ?? _startDetached)(systemTool('explorer'), ['ms-settings:developers']);
    return true;
  } on ProcessException {
    return false;
  }
}

Future<void> _startDetached(String exe, List<String> args) async {
  await startProcess(exe, args, mode: ProcessStartMode.detached);
}
