// +15 (bloqueador E3 da 3.ª verificação): compilar no Windows um projeto com plugins pede o Modo de
// programador (as ligações simbólicas do Flutter). O núcleo, sem interface: se o projeto tem plugins,
// se o Modo de programador está desligado (só se lê o registo, pelo reg.exe do lançador seguro), o
// reconhecimento da mensagem do Flutter, e abrir as Definições na página certa. O IDE não liga o Modo
// de programador: é uma definição de segurança do Windows do utilizador (DECISÃO do Líder).
// A API que a Interface liga: windowsDeveloperModeNeeded, isSymlinkPluginError e
// openWindowsDeveloperSettings.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/modo_programador.dart';
import 'package:dartrad_studio/core/windows_tools.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Um reg.exe de mentira: guarda as chamadas e responde com [r] (ou lança [erro]).
({RegRunner run, List<(String, List<String>)> chamadas}) _reg(ProcessResult? r, {Object? erro}) {
  final chamadas = <(String, List<String>)>[];
  Future<ProcessResult> run(String exe, List<String> args) async {
    chamadas.add((exe, args));
    if (erro != null) throw erro;
    return r!;
  }

  return (run: run, chamadas: chamadas);
}

ProcessResult _saida(int code, String out) => ProcessResult(1, code, out, '');

const _ligado = '\r\nHKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\AppModelUnlock\r\n'
    '    AllowDevelopmentWithoutDevLicense    REG_DWORD    0x1\r\n\r\n';

void main() {
  group('o Modo de programador (o registo, só lido)', () {
    test('0x1: ligado; 0x0: desligado', () async {
      expect(await developerModeEnabled(run: _reg(_saida(0, _ligado)).run, windows: true), isTrue);
      expect(await developerModeEnabled(run: _reg(_saida(0, _ligado.replaceFirst('0x1', '0x0'))).run, windows: true),
          isFalse);
    });

    test('a chave ou o valor em falta (o reg sai com 1): desligado', () async {
      expect(await developerModeEnabled(run: _reg(_saida(1, '')).run, windows: true), isFalse);
    });

    test('não se sabe (o reg não arranca, ou outra saída): null, e nada de rebentar', () async {
      expect(await developerModeEnabled(run: _reg(null, erro: const ProcessException('reg', [])).run, windows: true),
          isNull);
      expect(await developerModeEnabled(run: _reg(_saida(5, '')).run, windows: true), isNull);
      expect(await developerModeEnabled(run: _reg(_saida(0, 'nada que se perceba')).run, windows: true), isNull);
    });

    test('só lê: o reg.exe do System32 (pelo lançador seguro), com query, a chave e o valor; nunca add', () async {
      final f = _reg(_saida(0, _ligado));
      await developerModeEnabled(run: f.run, windows: true);
      final (exe, args) = f.chamadas.single;
      expect(exe, systemTool('reg'));
      if (Platform.isWindows) expect(p.basename(exe).toLowerCase(), 'reg.exe');
      expect(args.first, 'query');
      expect(args, contains(r'HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock'));
      expect(args, containsAllInOrder(['/v', 'AllowDevelopmentWithoutDevLicense']));
      expect(args.map((a) => a.toLowerCase()), isNot(anyOf(contains('add'), contains('delete'))));
    });

    test('fora do Windows não há Modo de programador a pedir: null, sem chamar nada', () async {
      final f = _reg(_saida(0, _ligado));
      expect(await developerModeEnabled(run: f.run, windows: false), isNull);
      expect(f.chamadas, isEmpty);
    });
  });

  group('os plugins do projeto', () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('plugins_');
      // As ligações simbólicas só se criam num projeto com a pasta windows/ (flutter_plugins.dart).
      Directory(p.join(dir.path, 'windows')).createSync();
    });
    tearDown(() => dir.deleteSync(recursive: true));
    void escreve(String rel, String t) => File(p.join(dir.path, rel))
      ..createSync(recursive: true)
      ..writeAsStringSync(t);

    test('depois de um pub get: os do .flutter-plugins-dependencies, só os de Windows (os que o Flutter liga)', () {
      escreve('.flutter-plugins-dependencies', jsonEncode({
        'plugins': {
          'windows': [
            {'name': 'file_picker'},
            {'name': 'path_provider_windows'},
          ],
          'android': [
            {'name': 'file_picker'},
            {'name': 'path_provider_android'},
          ],
        },
      }));
      expect(projectPlugins(dir.path), ['file_picker', 'path_provider_windows']);
    });

    test('só plugins de outras plataformas, ou nenhum: sem plugins (não se pede nada à toa)', () {
      escreve('.flutter-plugins-dependencies', jsonEncode({
        'plugins': {
          'android': [
            {'name': 'path_provider_android'},
          ],
        },
      }));
      expect(projectPlugins(dir.path, componentTypes: ['TOpenDialog']), isEmpty,
          reason: 'o ficheiro do Flutter manda: sem plugins de Windows, sem ligações');
      escreve('.flutter-plugins-dependencies', jsonEncode({'plugins': <String, Object?>{}}));
      expect(projectPlugins(dir.path), isEmpty);
    });

    test('sem a pasta windows/ não há ligações a criar: sem plugins', () {
      Directory(p.join(dir.path, 'windows')).deleteSync();
      escreve('.flutter-plugins-dependencies', jsonEncode({
        'plugins': {
          'windows': [
            {'name': 'file_picker'},
          ],
        },
      }));
      expect(projectPlugins(dir.path, componentTypes: ['TOpenDialog']), isEmpty);
    });

    test('sem ele: pelos componentes com plugins de Windows (TOpenDialog, TAudioRecorder, TMapView)', () {
      expect(projectPlugins(dir.path, componentTypes: ['TOpenDialog']), ['file_picker']);
      expect(projectPlugins(dir.path, componentTypes: ['TAudioRecorder']), ['record']);
      expect(projectPlugins(dir.path, componentTypes: ['TMapView']), ['flutter_map'],
          reason: 'o flutter_map traz o path_provider, com o path_provider_windows');
      expect(projectPlugins(dir.path, componentTypes: ['TAudioPlayer']), ['just_audio_windows'],
          reason: 'no Windows o TAudioPlayer toca pelo just_audio_windows (o leitor do próprio Windows)');
      expect(projectPlugins(dir.path, componentTypes: ['TButton', 'TRESTClient']), isEmpty,
          reason: 'o http e o ffi não são plugins');
    });

    test('sem ele: também pelas dependências do pubspec (só as da secção dependencies)', () {
      escreve('pubspec.yaml', 'name: x\ndependencies:\n  flutter:\n    sdk: flutter\n  record: ^7.2.0\n  http: ^1.6.0\n'
          'dev_dependencies:\n  file_picker: ^13.3.3\n');
      expect(projectPlugins(dir.path), ['record'], reason: 'o file_picker dos dev_dependencies não vai para a app');
    });

    test('um .flutter-plugins-dependencies estragado conta como em falta', () {
      escreve('.flutter-plugins-dependencies', '{nada');
      expect(projectPlugins(dir.path, componentTypes: ['TOpenDialog']), ['file_picker']);
    });

    test('a verificação junta as duas: pede o Modo de programador só com plugins e com ele desligado', () async {
      final desligado = _reg(_saida(1, '')).run;
      final c = await checkDeveloperMode(dir.path, componentTypes: ['TOpenDialog'], run: desligado, windows: true);
      expect(c.plugins, ['file_picker']);
      expect(c.developerMode, isFalse);
      expect(c.needsDeveloperMode, isTrue);
      expect((await checkDeveloperMode(dir.path, run: desligado, windows: true)).needsDeveloperMode, isFalse,
          reason: 'sem plugins não é preciso');
      final ligado = _reg(_saida(0, _ligado)).run;
      expect((await checkDeveloperMode(dir.path, componentTypes: ['TOpenDialog'], run: ligado, windows: true))
          .needsDeveloperMode, isFalse);
      final naoSei = _reg(_saida(5, '')).run;
      expect((await checkDeveloperMode(dir.path, componentTypes: ['TOpenDialog'], run: naoSei, windows: true))
          .needsDeveloperMode, isFalse, reason: 'sem saber, não se pergunta: fica a mensagem do Flutter');
    });

    test('a função que a Interface liga: windowsDeveloperModeNeeded(dir), pelo pubspec do projeto', () async {
      escreve('pubspec.yaml', 'name: x\ndependencies:\n  file_picker: ^13.3.3\n');
      expect(await windowsDeveloperModeNeeded(dir.path, run: _reg(_saida(1, '')).run, windows: true), isTrue);
      expect(await windowsDeveloperModeNeeded(dir.path, run: _reg(_saida(0, _ligado)).run, windows: true), isFalse);
    });
  });

  group('a mensagem do Flutter (se a deteção falhar)', () {
    test('reconhece a mensagem das ligações simbólicas, numa linha ou na saída inteira', () {
      const out = 'Resolving dependencies...\n'
          'Building with plugins requires symlink support.\n\n'
          'Please enable Developer Mode in your system settings. Run\n'
          '  start ms-settings:developers\n'
          'to open settings.\n';
      expect(isSymlinkPluginError(out), isTrue);
      expect(isSymlinkPluginError(out.replaceAll('\n', '\r\n')), isTrue);
      expect(isSymlinkPluginError('Building with plugins requires symlink support.'), isTrue);
    });

    test('não confunde com outras saídas', () {
      expect(isSymlinkPluginError('Building Windows application...\n√ Built build\\windows\\x64\\runner\\Debug'),
          isFalse);
      expect(isSymlinkPluginError(''), isFalse);
    });
  });

  group('abrir as Definições', () {
    test('ms-settings:developers pelo explorer do lançador seguro (não liga nada)', () async {
      final chamadas = <(String, List<String>)>[];
      final ok = await openWindowsDeveloperSettings(start: (exe, args) async {
        chamadas.add((exe, args));
      });
      expect(ok, isTrue);
      final (exe, args) = chamadas.single;
      expect(exe, systemTool('explorer'));
      expect(args, ['ms-settings:developers']);
    });

    test('se não arrancar: false, sem rebentar', () async {
      final ok =
          await openWindowsDeveloperSettings(start: (exe, args) async => throw const ProcessException('explorer', []));
      expect(ok, isFalse);
    });
  });
}
