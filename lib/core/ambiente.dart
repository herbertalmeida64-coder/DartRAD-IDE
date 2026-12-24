// Deteção local. A interface fornece apenas dados. O IDE decide como mostrá-los.
import 'dart:convert';

import 'package:path/path.dart' as p;

import 'android_paths.dart';

const flutterMinimum = '3.47.8';
const maxEnvironmentEntries = 200;

abstract interface class SistemaAmbiente {
  Map<String, String> get variables;
  String? get appDirectory;
  bool exists(String path);
  bool directoryExists(String path);
  String? read(String path);
  Iterable<String> directories(String root);
  Iterable<String> registryValues(String key, String name);
}

enum DevTool {
  flutter('Flutter SDK'),
  git('Git'),
  cpp('Visual Studio C++'),
  android('Android SDK'),
  jdk('JDK'),
  browser('Navegador', 'Browser');

  const DevTool(this.namePt, [this.nameEn]);
  final String namePt;
  final String? nameEn;
}

enum EstadoAmbiente { ok, incompleto, falta, antigo }

class ItemAmbiente {
  const ItemAmbiente(this.tool, {this.location, this.version, this.missing = const [], this.versions = const {}});

  final DevTool tool;
  final String? location;
  final String? version;
  final List<String> missing;

  /// Versões por pacote no Android e Visual Studio, por caminho no Flutter.
  final Map<String, String> versions;

  EstadoAmbiente get estado {
    if (location == null) return EstadoAmbiente.falta;
    if (missing.isNotEmpty) return EstadoAmbiente.incompleto;
    if (tool == DevTool.flutter && version != null && _oldFlutter(version!)) return EstadoAmbiente.antigo;
    return EstadoAmbiente.ok;
  }

  bool get present => location != null && missing.isEmpty;

  String describe({bool english = false}) {
    final name = english ? tool.nameEn ?? tool.namePt : tool.namePt;
    if (estado == EstadoAmbiente.antigo) {
      final warning = english ? 'Old version, minimum' : 'Versão antiga, mínimo';
      return '$name $version — $warning $flutterMinimum';
    }
    if (tool == DevTool.flutter && version != null) {
      final old = versions.values.where(_oldFlutter).toSet();
      if (old.isNotEmpty) {
        final warning = english ? 'Old version' : 'Versão antiga';
        return '$name $version — $warning (${old.join(', ')})';
      }
    }
    final state = switch (estado) {
      EstadoAmbiente.ok => english ? 'Present' : 'Presente',
      EstadoAmbiente.incompleto => english ? 'Incomplete. Missing' : 'Incompleto. Falta',
      _ => english ? 'Missing' : 'Falta',
    };
    final detail = present ? version ?? '' : missing.join(', ');
    return detail.isEmpty ? '$name — $state' : '$name — $state ($detail)';
  }
}

int _compare(String a, String b) {
  final x = a.split('.'), y = b.split('.');
  for (var i = 0; i < x.length && i < y.length; i++) {
    final d = BigInt.parse(x[i]).compareTo(BigInt.parse(y[i]));
    if (d != 0) return d;
  }
  return x.length.compareTo(y.length);
}

bool _oldFlutter(String version) {
  final base = version.split('+').first;
  final order = _compare(base.split('-').first, flutterMinimum);
  return order < 0 || (order == 0 && base.contains('-'));
}

class AmbienteDetecao {
  const AmbienteDetecao(this.files);
  final SistemaAmbiente files;

  /// [flutterCmd] recebe o resultado de FlutterTool.detect do controlador do IDE.
  static List<ItemAmbiente> verificar(SistemaAmbiente system, {String? flutterCmd, String? projectDir}) =>
      AmbienteDetecao(system).detect(flutterCmd: flutterCmd, projectDir: projectDir).values.toList();

  static final _win = p.windows;
  static final _join = p.windows.join;
  static final _numeric = RegExp(r'^\d+(\.\d+)*$');
  static const _apps = r'SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths';

  static String? _local(String? value) {
    if (value == null) return null;
    var path = value.trim();
    if (path.length >= 2 && path.startsWith('"') && path.endsWith('"')) path = path.substring(1, path.length - 1);
    if (!RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(path) ||
        RegExp(r'[:*?"<>|\x00-\x1f]').hasMatch(path.substring(2)) ||
        path.split(RegExp(r'[\\/]')).any((part) => part.trim() == '..')) {
      return null;
    }
    return _win.normalize(path);
  }

  String? _env(String key) => _local(files.variables[key]);

  Iterable<String> get _programs =>
      [_env('ProgramFiles'), _env('ProgramFiles(x86)'), _env('ProgramW6432')].whereType<String>().toSet();

  Iterable<String> _dirs(String root) => files.directories(root).take(maxEnvironmentEntries);

  Iterable<String> _path(String exe) sync* {
    for (final item in (files.variables['PATH'] ?? '').split(';')) {
      final dir = _local(item);
      if (dir != null) yield _join(dir, exe);
    }
  }

  Iterable<String> _registry(String key, String name) =>
      files.registryValues(key, name).map(_local).whereType<String>();

  Map<String, Object?> _json(String file) {
    try {
      final data = jsonDecode(files.read(file) ?? '');
      if (data is Map<String, Object?>) return data;
    } on FormatException {
      return const {};
    }
    return const {};
  }

  String? _match(String file, String pattern) => RegExp(pattern).firstMatch(files.read(file) ?? '')?.group(1);

  String? _latest(String root, {String prefix = '', String? marker}) {
    final versions = <String>[];
    for (final dir in _dirs(root)) {
      final name = _win.basename(dir);
      if (!name.startsWith(prefix) || !_numeric.hasMatch(name.substring(prefix.length))) continue;
      if (marker == null || files.exists(_join(dir, marker))) versions.add(name.substring(prefix.length));
    }
    versions.sort(_compare);
    return versions.lastOrNull;
  }

  /// [store] mantém a assinatura anterior. Ambas as edições verificam o Flutter.
  Map<DevTool, ItemAmbiente> detect({bool? store, String? flutterCmd, String? projectDir}) {
    final local = _env('LOCALAPPDATA');
    final chrome = _env('CHROME_EXECUTABLE');
    final tools = [
      _flutter(flutterCmd),
      _binary(DevTool.git, [
        ..._path('git.exe'),
        for (final dir in _registry(r'SOFTWARE\GitForWindows', 'InstallPath')) _join(dir, 'cmd', 'git.exe'),
        for (final dir in _programs) _join(dir, 'Git', 'cmd', 'git.exe'),
        if (local != null) _join(local, 'Programs', 'Git', 'cmd', 'git.exe'),
      ]),
      _cpp(),
      _android(projectDir),
      _jdk(),
      _binary(DevTool.browser, [
        ?chrome,
        for (final dir in [..._programs, ?local]) ...[
          _join(dir, 'Google', 'Chrome', 'Application', 'chrome.exe'),
          _join(dir, 'Microsoft', 'Edge', 'Application', 'msedge.exe'),
        ],
        for (final exe in ['chrome.exe', 'msedge.exe']) ...[..._registry('$_apps\\$exe', ''), ..._path(exe)],
      ]),
    ];
    return {for (final status in tools) status.tool: status};
  }

  ItemAmbiente _flutter(String? cmd) {
    final app = _local(files.appDirectory);
    final root = _env('FLUTTER_ROOT');
    final home = _env('USERPROFILE');
    final candidates = {
      ?_local(cmd),
      if (app != null) _join(app, 'flutter', 'bin', 'flutter.bat'),
      if (app != null) ?_local(files.read(_join(app, 'flutter_encontrado.txt'))),
      if (root != null) _join(root, 'bin', 'flutter.bat'),
      ..._path('flutter.bat'),
      if (home != null) _join(home, 'flutter', 'bin', 'flutter.bat'),
      r'C:\flutter\bin\flutter.bat',
      r'C:\src\flutter\bin\flutter.bat',
    };
    String? fallback;
    final versions = <String, String>{};
    for (final path in candidates) {
      if (_win.basename(path).toLowerCase() != 'flutter.bat' || !files.exists(path)) continue;
      final bin = _win.dirname(path);
      final raw = _json(_join(bin, 'cache', 'flutter.version.json'))['frameworkVersion'];
      final text = raw is String ? raw : files.read(_join(_win.dirname(bin), 'version'));
      final version = RegExp(r'^\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?(?:\+[a-zA-Z0-9.-]+)?$')
          .firstMatch(text?.trim() ?? '')
          ?.group(0);
      fallback ??= path;
      if (version == null) continue;
      versions[path] = version;
      if (!_oldFlutter(version)) {
        return ItemAmbiente(DevTool.flutter, location: path, version: version, versions: versions);
      }
    }
    final path = versions.keys.firstOrNull ?? fallback;
    return ItemAmbiente(DevTool.flutter, location: path, version: versions[path], versions: versions);
  }

  ItemAmbiente _binary(DevTool tool, List<String> candidates) {
    for (final path in candidates) {
      final exe = _win.basename(path).toLowerCase();
      if (tool == DevTool.browser && exe != 'chrome.exe' && exe != 'msedge.exe') continue;
      if (!files.exists(path)) continue;
      final dir = _win.dirname(path);
      final version = tool == DevTool.git
          ? _match(_join(_win.dirname(dir), 'ReleaseNotes.html'), r'Git for Windows v?(\d+(?:\.\d+)+)')
          : _latest(dir);
      return ItemAmbiente(tool, location: path, version: version);
    }
    return ItemAmbiente(tool);
  }

  ItemAmbiente _cpp() {
    final data = _env('ProgramData');
    final installed = <String, String?>{};
    if (data != null) {
      for (final instance in _dirs(_join(data, r'Microsoft\VisualStudio\Packages\_Instances'))) {
        final state = _json(_join(instance, 'state.json'));
        final path = state['installationPath'];
        final root = path is String ? _local(path) : null;
        final version = state['installationVersion'];
        if (root != null) installed[root] = version is String && _numeric.hasMatch(version) ? version : null;
      }
    }
    const editions = ['BuildTools', 'Community', 'Professional', 'Enterprise'];
    final roots = <String>{
      ...installed.keys,
      for (final vs in ['18.0', '17.0', '16.0', '15.0']) ..._registry(r'SOFTWARE\Microsoft\VisualStudio\SxS\VS7', vs),
      for (final dir in _programs)
        for (final year in _dirs(_join(dir, 'Microsoft Visual Studio')))
          for (final edition in editions) _join(year, edition),
    };
    var best = const ItemAmbiente(DevTool.cpp);
    for (final root in roots) {
      if (!files.directoryExists(root)) continue;
      final version = _latest(_join(root, 'VC', 'Tools', 'MSVC'), marker: r'bin\Hostx64\x64\cl.exe');
      final missing = [
        if (version == null) 'C++',
        if (!files.exists(_join(root, r'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe'))) 'CMake',
      ];
      if (best.location == null || missing.length < best.missing.length) {
        best = ItemAmbiente(
          DevTool.cpp,
          location: root,
          version: version,
          missing: missing,
          versions: {'Visual Studio': ?installed[root], 'MSVC': ?version},
        );
      }
      if (best.present) break;
    }
    return best;
  }

  Map<String, String> _paths(List<String> names) => {for (final k in names) k: ?_env(k)};

  String? _revision(String dir) =>
      _match(_join(dir, 'source.properties'), r'(?:^|\n)\s*Pkg\.Revision\s*=\s*(\d+(?:\.\d+)*)');

  ItemAmbiente _android(String? projectDir) {
    final env = _paths(['ANDROID_HOME', 'ANDROID_SDK_ROOT', 'APPDATA', 'LOCALAPPDATA', 'USERPROFILE', 'HOME']);
    final roots = {
      ...androidSdkPaths(env, _local(projectDir), files.read, paths: _win).map(_local).whereType<String>(),
      ..._registry(r'SOFTWARE\Android SDK Tools', 'Path'),
      for (final adb in _path('adb.exe'))
        if (_win.basename(_win.dirname(adb)).toLowerCase() == 'platform-tools' && files.exists(adb))
          _win.dirname(_win.dirname(adb)),
    };
    var best = const ItemAmbiente(DevTool.android);
    for (final root in roots) {
      if (!files.directoryExists(root)) continue;
      final cli = _join(root, 'cmdline-tools');
      final command = _dirs(cli).where((dir) => files.exists(_join(dir, 'bin', 'sdkmanager.bat'))).toList();
      final platform = _latest(_join(root, 'platforms'), prefix: 'android-', marker: 'android.jar');
      final build = _latest(_join(root, 'build-tools'), marker: 'aapt2.exe');
      final adb = files.exists(_join(root, 'platform-tools', 'adb.exe'));
      final missing = [
        if (command.isEmpty) 'cmdline-tools',
        if (!adb) 'platform-tools',
        if (build == null) 'build-tools',
        if (platform == null) 'platforms',
      ];
      if (best.location == null || missing.length < best.missing.length) {
        final versions = command.map(_revision).whereType<String>().toList()..sort(_compare);
        best = ItemAmbiente(
          DevTool.android,
          location: root,
          version: platform,
          missing: missing,
          versions: {
            'cmdline-tools': ?versions.lastOrNull,
            if (adb) 'platform-tools': ?_revision(_join(root, 'platform-tools')),
            if (build != null) 'build-tools': _revision(_join(root, 'build-tools', build)) ?? build,
            if (platform != null) 'platforms': _revision(_join(root, 'platforms', 'android-$platform')) ?? platform,
          },
        );
      }
      if (best.present) break;
    }
    return best;
  }

  ItemAmbiente _jdk() {
    final env = _paths(['JAVA_HOME', 'JDK_HOME', 'LOCALAPPDATA']);
    final roots = {
      ...javaHomes(env, windows: true),
      for (final key in [r'SOFTWARE\JavaSoft\JDK', r'SOFTWARE\JavaSoft\Java Development Kit'])
        for (final v in files.registryValues(key, 'CurrentVersion'))
          if (_numeric.hasMatch(v)) ..._registry('$key\\$v', 'JavaHome'),
      for (final dir in _programs) ...[
        _join(dir, 'Android', 'Android Studio', 'jbr'),
        ..._dirs(_join(dir, 'Eclipse Adoptium')),
        ..._dirs(_join(dir, 'Java')),
      ],
      for (final file in _path('javac.exe'))
        if (files.exists(file)) _win.dirname(_win.dirname(file)),
    };
    for (final root in roots) {
      if (files.exists(_join(root, 'bin', 'java.exe')) && files.exists(_join(root, 'bin', 'javac.exe'))) {
        final version = _match(_join(root, 'release'), r'JAVA_VERSION="([^"]+)"');
        return ItemAmbiente(DevTool.jdk, location: root, version: version);
      }
    }
    return const ItemAmbiente(DevTool.jdk);
  }
}
