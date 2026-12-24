// m5-ide-1-3-12. deteção do ambiente.
import 'dart:io';

import 'package:dartrad_studio/core/environment_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

class _Machine implements EnvironmentFiles {
  @override
  final variables = {
    'PATH': r'C:\Git\cmd;C:\flutter\bin',
    'ProgramFiles': r'C:\PF',
    'JAVA_HOME': r'C:\java',
    'ANDROID_HOME': r'C:\sdk',
  };

  final files = <String, String>{
    r'C:\flutter\bin\flutter.bat': '',
    r'C:\flutter\bin\cache\flutter.version.json': '{"frameworkVersion":"3.47.8"}',
    r'C:\Git\cmd\git.exe': '',
    r'C:\Git\ReleaseNotes.html': '<h1>Git for Windows v2.50.1 Release Notes</h1>',
    r'C:\PF\Microsoft Visual Studio\2022\BuildTools\VC\Tools\MSVC\14.40\bin\Hostx64\x64\cl.exe': '',
    r'C:\PF\Microsoft Visual Studio\2022\BuildTools\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe':
        '',
    r'C:\sdk\cmdline-tools\latest\bin\sdkmanager.bat': '',
    r'C:\sdk\platform-tools\adb.exe': '',
    r'C:\sdk\build-tools\35.0.0\aapt2.exe': '',
    r'C:\sdk\platforms\android-35\android.jar': '',
    r'C:\java\bin\java.exe': '',
    r'C:\java\bin\javac.exe': '',
    r'C:\java\release': 'JAVA_VERSION="17.0.8"',
    r'C:\PF\Microsoft\Edge\Application\msedge.exe': '',
    r'C:\PF\Microsoft\Edge\Application\130.0.1.2\msedge.dll': '',
  };

  final registry = <String, List<String>>{};
  final folders = <String>{};
  @override
  String? appDirectory;
  @override
  Iterable<String> registryValues(String key, String name) => registry['$key|$name'] ?? const [];
  @override
  bool directoryExists(String path) => folders.contains(path) || files.keys.any((f) => p.windows.isWithin(path, f));

  @override
  bool exists(String path) => files.containsKey(path);
  @override
  String? read(String path) => files[path];
  @override
  Iterable<String> directories(String root) => {
    for (final file in [...files.keys, ...folders])
      if (p.windows.isWithin(root, file) && p.windows.dirname(file) != root)
        p.windows.join(root, p.windows.split(p.windows.relative(file, from: root)).first),
  };
}

class _Many extends _Machine {
  int visits = 0;

  @override
  Iterable<String> directories(String root) sync* {
    if (root == r'C:\sdk\platforms') {
      for (var n = 1; n <= 3000; n++) {
        visits++;
        yield '$root\\android-$n';
      }
    } else {
      yield* super.directories(root);
    }
  }
}

void main() {
  test('o adaptador Windows lê só o primeiro nível, até 64 KiB, e tolera uma chave ausente', () {
    const system = WindowsEnvironmentFiles();
    final root = Directory.systemTemp.createTempSync('dartrad_ambiente_');
    addTearDown(() => root.deleteSync(recursive: true));
    final sub = Directory(p.join(root.path, 'Versões'))..createSync();
    Directory(p.join(sub.path, 'filho')).createSync();
    final file = File(p.join(root.path, 'release'))..writeAsStringSync('x' * 70000);
    expect(system.directories(root.path), [sub.path]);
    expect(system.read(file.path)!.length, 65536);
    expect(system.read(sub.path), isNull);
    expect(system.registryValues(r'SOFTWARE\DartRAD\TesteAusente', 'Path'), isEmpty);
  }, skip: !Platform.isWindows);

  test('a pasta do setup e o caminho do IDE funcionam fora do PATH', () {
    final files = _Machine()..appDirectory = r'D:\IDE';
    files.variables.clear();
    files.files.removeWhere((path, _) => path.startsWith(r'C:\flutter'));
    files.files[r'D:\IDE\flutter_encontrado.txt'] = r'D:\sdk\bin\flutter.bat';
    files.files[r'D:\sdk\bin\flutter.bat'] = '';
    files.files[r'D:\sdk\version'] = '3.47.8';
    files.files[r'E:\ide\bin\flutter.bat'] = '';
    files.files[r'E:\ide\version'] = '3.48.0';
    final check = EnvironmentCheck(files);
    expect(check.detect(store: true)[DevTool.flutter]!.version, '3.47.8');
    expect(check.detect(store: false, flutterCmd: r'E:\ide\bin\flutter.bat')[DevTool.flutter]!.version, '3.48.0');
  });

  test('a ausência de cada ferramenta não afeta as restantes', () {
    for (final entry in {
      DevTool.flutter: 'flutter.bat',
      DevTool.git: 'git.exe',
      DevTool.browser: 'msedge.exe',
      DevTool.cpp: 'cl.exe',
      DevTool.jdk: 'javac.exe',
      DevTool.android: 'adb.exe',
    }.entries) {
      final files = _Machine();
      files.files.removeWhere((path, _) => path.endsWith(entry.value));
      final missing = AmbienteDetecao.verificar(files).where((item) => !item.present).map((item) => item.tool);
      expect(missing, [entry.key]);
    }
  });

  test('a deteção pura não tem acesso ao sistema nem executa programas', () {
    final logic = File('lib/core/ambiente.dart').readAsStringSync();
    expect(logic, isNot(contains('dart:io')));
    expect(logic, isNot(contains('dart:ffi')));
    expect(logic, isNot(contains('Process')));
    expect(File('installer/DartRAD.iss').readAsStringSync(), contains('#define FlutterVersion "$flutterMinimum"'));
  });

  test('limita a listagem mesmo com milhares de plataformas', () {
    final files = _Many();
    files.files[r'C:\sdk\platforms\android-201\android.jar'] = '';
    expect(EnvironmentCheck(files).detect(store: true)[DevTool.android]!.version, '35');
    expect(files.visits, 200);
  });

  test('sdk.dir do projeto, versões separadas e ausência de cada ferramenta', () {
    final files = _Machine();
    files.variables.remove('ANDROID_HOME');
    files.files[r'D:\projeto\android\local.properties'] = r'sdk.dir=C\:\\sdk';
    for (final part in ['cmdline-tools\\latest', 'platform-tools', 'build-tools\\35.0.0', 'platforms\\android-35']) {
      files.files['C:\\sdk\\$part\\source.properties'] = 'Pkg.Revision = 2.4.0';
    }
    final items = AmbienteDetecao.verificar(files, projectDir: r'D:\projeto');
    expect(items.length, 6);
    final sdk = items.singleWhere((t) => t.tool == DevTool.android);
    expect(sdk.estado, EstadoAmbiente.ok);
    expect(sdk.versions, {
      for (final k in ['cmdline-tools', 'platform-tools', 'build-tools', 'platforms']) k: '2.4.0',
    });
    files.files.clear();
    expect(AmbienteDetecao.verificar(files).every((t) => t.estado == EstadoAmbiente.falta), isTrue);
    files.folders.add(r'C:\PF\Microsoft Visual Studio\2022\BuildTools');
    final vs = EnvironmentCheck(files).detect(store: true)[DevTool.cpp]!;
    expect(vs.estado, EstadoAmbiente.incompleto);
  });

  test('versão do Flutter desconhecida não é inventada nem tratada como antiga', () {
    final files = _Machine();
    final check = EnvironmentCheck(files);
    for (final version in ['3.47.8-pre.2', '3.47.8', '3.9.9', '3.47.10', 'inválida']) {
      files.files[r'C:\flutter\bin\cache\flutter.version.json'] = '{"frameworkVersion":"$version"}';
      final flutter = check.detect(store: true)[DevTool.flutter]!;
      expect(flutter.estado == EstadoAmbiente.antigo, ['3.47.8-pre.2', '3.9.9'].contains(version));
      if (version == 'inválida') expect(flutter.version, isNull);
    }
  });

  test('VS fora das pastas habituais e SDK isolado do resto do sistema', () {
    final files = _Machine();
    files.variables
      ..clear()
      ..['ProgramData'] = r'D:\Data';
    files.files[r'D:\Data\Microsoft\VisualStudio\Packages\_Instances\A\state.json'] =
        r'{"installationPath":"C:\\PF\\Microsoft Visual Studio\\2022\\BuildTools","installationVersion":"17.11.0"}';
    final cpp = EnvironmentCheck(files).detect(store: false)[DevTool.cpp]!;
    expect(cpp.versions['Visual Studio'], '17.11.0');
    expect(cpp.version, '14.40');
  });

  test('as duas edições verificam o Flutter e não alteram as instalações', () {
    final files = _Machine();
    final check = EnvironmentCheck(files);
    final tools = check.detect(store: true);
    expect(tools.length, 6);
    expect(tools.values.every((t) => t.present), isTrue);
    expect(tools[DevTool.flutter]!.version, '3.47.8');
    expect(tools[DevTool.git]!.version, '2.50.1');
    expect(tools[DevTool.cpp]!.version, '14.40');
    expect(tools[DevTool.android]!.version, '35');
    expect(tools[DevTool.jdk]!.version, '17.0.8');
    expect(tools[DevTool.browser]!.version, '130.0.1.2');
    files.files.clear();
    expect(check.detect(store: true).values.every((t) => !t.present), isTrue);
    expect(check.detect(store: false)[DevTool.flutter]!.present, isFalse);
  });

  test('o SDK antigo dá aviso e não oculta outro que cumpra a versão mínima', () {
    final files = _Machine();
    final check = EnvironmentCheck(files);
    files.files[r'C:\flutter\bin\cache\flutter.version.json'] = '{"frameworkVersion":"3.47.7"}';
    final old = check.detect(store: true)[DevTool.flutter]!;
    expect(old.describe(), contains('antiga'));
    expect(old.describe(english: true), contains('3.47.8'));
    files.appDirectory = r'D:\DartRAD';
    files.files[r'D:\DartRAD\flutter\bin\flutter.bat'] = '';
    files.files[r'D:\DartRAD\flutter\version'] = '3.100.0';
    final found = check.detect(store: false, flutterCmd: r'C:\flutter\bin\flutter.bat')[DevTool.flutter]!;
    expect(found.version, '3.100.0');
    expect(found.location, r'D:\DartRAD\flutter\bin\flutter.bat');
    expect(found.describe(), contains('3.47.7'));
    expect(found.versions[r'C:\flutter\bin\flutter.bat'], '3.47.7');
    expect(files.files[r'C:\flutter\bin\cache\flutter.version.json'], contains('3.47.7'));
  });

  test('o registo fornece candidatos, nunca prova a presença por si só', () {
    final files = _Machine();
    files.variables.clear();
    files.registry.addAll({
      r'SOFTWARE\GitForWindows|InstallPath': [r'Z:\antigo', r'C:\Git'],
      r'SOFTWARE\Android SDK Tools|Path': [r'C:\sdk'],
      r'SOFTWARE\JavaSoft\JDK|CurrentVersion': ['17'],
      r'SOFTWARE\JavaSoft\JDK\17|JavaHome': [r'C:\java'],
      r'SOFTWARE\Microsoft\VisualStudio\SxS\VS7|17.0': [r'C:\PF\Microsoft Visual Studio\2022\BuildTools'],
      r'SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\msedge.exe|': [
        r'"C:\PF\Microsoft\Edge\Application\msedge.exe"',
      ],
    });
    final check = EnvironmentCheck(files);
    final tools = check.detect(store: true);
    for (final tool in DevTool.values.where((t) => t != DevTool.flutter)) {
      expect(tools[tool]!.present, isTrue, reason: tool.name);
    }
    files.files.clear();
    expect(check.detect(store: true).values.every((t) => !t.present), isTrue);
  });

  test('um caminho inválido do registo ou de sdk.dir não é normalizado para um SDK real', () {
    final files = _Machine();
    files.variables.clear();
    files.files[r'C:\app\android\local.properties'] = 'sdk.dir=C:/temp/../sdk';
    files.registry.addAll({
      r'SOFTWARE\GitForWindows|InstallPath': [r'C:\temp\..\Git'],
      r'SOFTWARE\Android SDK Tools|Path': [r'\\server\sdk', r'C:\temp\..\sdk'],
      r'SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\msedge.exe|': [r'D:\outro.exe'],
    });
    files.files[r'D:\outro.exe'] = '';
    final tools = EnvironmentCheck(files).detect(projectDir: r'C:\app');
    for (final tool in [DevTool.android, DevTool.git, DevTool.browser]) {
      expect(tools[tool]!.present, isFalse);
    }
  });

  test('VS sem C++ e SDK parcial explicam as partes que faltam', () {
    final files = _Machine();
    files.files.removeWhere((path, _) => path.endsWith('cl.exe'));
    final check = EnvironmentCheck(files);
    final cpp = check.detect(store: true)[DevTool.cpp]!;
    expect(cpp.location, endsWith('BuildTools'));
    expect(cpp.missing, contains('C++'));
    for (final part in ['platforms', 'cmdline-tools', 'build-tools']) {
      files.files.removeWhere((path, _) => path.startsWith('C:\\sdk\\$part\\'));
      expect(
        check.detect(store: true)[DevTool.android]!.missing.length,
        ['platforms', 'cmdline-tools', 'build-tools'].indexOf(part) + 1,
      );
    }
  });

  test('sem caminhos relativos, de rede, com .. ou executáveis trocados', () {
    final files = _Machine();
    files.variables
      ..clear()
      ..['PATH'] = r'bin;\\server\git;D:\tmp\..\falso'
      ..['CHROME_EXECUTABLE'] = r'D:\outro.exe'
      ..['JAVA_HOME'] = r'C:\outra\..\java';
    files.files
      ..removeWhere((path, _) => path.contains('flutter'))
      ..addAll({
        r'bin\git.exe': '',
        r'\\server\git\git.exe': '',
        r'D:\tmp\..\falso\git.exe': '',
        r'D:\falso\git.exe': '',
        r'D:\outro.exe': '',
        r'D:\flutter.cmd': '',
      });
    final tools = EnvironmentCheck(files).detect(store: true, flutterCmd: r'D:\flutter.cmd');
    expect(tools.values.where((t) => t.present), isEmpty);
  });

  test('o PATH também permite encontrar o Android e uma referência inválida a Chrome é ignorada', () {
    final files = _Machine();
    files.variables
      ..clear()
      ..['PATH'] = r'C:\sdk\platform-tools;C:\java\bin'
      ..['CHROME_EXECUTABLE'] = r'D:\chrome.exe';
    final tools = EnvironmentCheck(files).detect(store: true);
    expect(tools[DevTool.android]!.version, '35');
    expect(tools[DevTool.jdk]!.version, '17.0.8');
    expect(tools[DevTool.browser]!.present, isFalse);
  });

  for (final part in ['cmdline-tools', 'platform-tools', 'build-tools', 'platforms']) {
    test('Android SDK sem $part aponta a parte que falta', () {
      final files = _Machine();
      files.files.removeWhere((path, _) => path.startsWith('C:\\sdk\\$part\\'));
      final sdk = EnvironmentCheck(files).detect(store: false)[DevTool.android]!;
      expect(sdk.present, isFalse);
      expect(sdk.missing, [part]);
      expect(sdk.describe(), contains('Falta'));
      expect(sdk.describe(english: true), contains('Missing'));
    });
  }

  test('o JRE não basta, nem o C++ sem CMake. A versão é opcional', () {
    final files = _Machine();
    files.files.removeWhere(
      (path, _) => path.endsWith('javac.exe') || path.endsWith('cmake.exe') || path.endsWith('ReleaseNotes.html'),
    );
    final tools = EnvironmentCheck(files).detect(store: true);
    expect(tools[DevTool.jdk]!.present, isFalse);
    expect(tools[DevTool.cpp]!.present, isFalse);
    expect(tools[DevTool.git]!.version, isNull);
    expect(tools[DevTool.git]!.describe(english: true), contains('Present'));
  });

  test('Flutter indicado no IDE, Android alternativo e Chrome fora do PATH', () {
    final files = _Machine();
    files.variables
      ..remove('PATH')
      ..['ANDROID_HOME'] = r'C:\outro'
      ..['ANDROID_SDK_ROOT'] = r'C:\sdk'
      ..['CHROME_EXECUTABLE'] = r'D:\chrome.exe';
    files.files.removeWhere((path, _) => path.contains('Edge'));
    files.files[r'D:\chrome.exe'] = '';
    files.files[r'C:\flutter\bin\cache\flutter.version.json'] = '{';
    final tools = EnvironmentCheck(files).detect(store: true, flutterCmd: r'C:\flutter\bin\flutter.bat');
    expect(tools[DevTool.flutter]!.present, isTrue);
    expect(tools[DevTool.flutter]!.version, isNull);
    expect(tools[DevTool.android]!.present, isTrue);
    expect(tools[DevTool.browser]!.present, isTrue);
    expect(tools[DevTool.git]!.present, isFalse);
  });
}
