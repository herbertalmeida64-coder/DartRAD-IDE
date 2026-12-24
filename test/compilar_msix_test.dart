// O MSIX do DartRAD IDE para a Microsoft Store (m6-plataformas-1-3-2, Parte 1): installer\compilar_msix.ps1
// e o modelo installer\msix\AppxManifest.modelo.xml. Prova-se com uma pasta Release falsa: o pacote
// fica numa pasta temporária, sem assinatura, e nada é submetido.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _guiao = p.absolute('installer', 'compilar_msix.ps1');
final _modelo = File(p.join('installer', 'msix', 'AppxManifest.modelo.xml'));

bool get _temMakeAppx {
  final base = Directory(p.join(Platform.environment['ProgramFiles(x86)'] ?? r'C:\Program Files (x86)', 'Windows Kits', '10', 'bin'));
  return base.existsSync() &&
      base.listSync().whereType<Directory>().any((d) => File(p.join(d.path, 'x64', 'makeappx.exe')).existsSync());
}

Future<(int, String)> _correr(Directory dir, List<String> extra) async {
  final temp = Directory(p.join(dir.path, 'temp'))..createSync(recursive: true);
  final r = await Process.run('powershell.exe', ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', _guiao, ...extra],
      environment: {'TEMP': temp.path, 'TMP': temp.path}).timeout(const Duration(minutes: 5));
  return (r.exitCode, '${r.stdout}${r.stderr}');
}

/// A marca da build da Store (compilar_setup.ps1 -Loja), ao lado da pasta Release, com o SHA-256 do exe.
void _marcarLoja(Directory dir, Directory release, {String? sha}) {
  final r = Process.runSync('powershell.exe', [
    '-NoProfile', '-Command', "(Get-FileHash -LiteralPath '${p.join(release.path, 'dartrad_studio.exe')}' -Algorithm SHA256).Hash.ToLower()",
  ]);
  File(p.join(dir.path, 'dartrad_loja.json'))
      .writeAsStringSync('{ "loja": true, "sha256_exe": "${sha ?? '${r.stdout}'.trim()}" }');
}

void main() {
  late Directory dir;
  late Directory release;
  late Directory saida;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('msix_teste_');
    release = Directory(p.join(dir.path, 'Release'))..createSync();
    saida = Directory(p.join(dir.path, 'Output'))..createSync();
    File(p.join(release.path, 'dartrad_studio.exe')).writeAsBytesSync([0x4D, 0x5A, 0, 0, 1, 2, 3]);
    Directory(p.join(release.path, 'data')).createSync();
    File(p.join(release.path, 'data', 'app.so')).writeAsStringSync('nada de especial');
    for (final s in ['jarvis_indexar.py', 'jarvis_biblioteca.py']) {
      File(p.join(release.path, 'data', 'flutter_assets', 'tool', s))
        ..createSync(recursive: true)
        ..writeAsStringSync('# só para o LaLa');
    }
    _marcarLoja(dir, release);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('o modelo leva só o IDE, em runFullTrust, com os marcadores da identidade e da versão', () {
    final t = _modelo.readAsStringSync();
    for (final m in ['{{NOME}}', '{{EDITOR}}', '{{EDITOR_VISIVEL}}', '{{VERSAO}}']) {
      expect(t, contains(m));
    }
    expect(t, contains('Executable="dartrad_studio.exe"'));
    expect(t, contains('EntryPoint="Windows.FullTrustApplication"'));
    expect(t, contains('<rescap:Capability Name="runFullTrust" />'));
    expect(t, contains('<DisplayName>DartRAD IDE</DisplayName>'));
    expect(t, isNot(contains('LaLa')), reason: 'o LaLa continua no setup Inno');
    expect(t, isNot(contains('Jarvis')));
    expect(t, isNot(contains(r'C:\')));
  });

  test('o guião não assina nem submete: nada de signtool, certificados nem Partner Center', () {
    final t = File(_guiao).readAsStringSync();
    expect(t, contains('processo_limitado.ps1'));
    for (final proibido in ['signtool', 'SignTool', '.pfx', 'Cert:', 'Set-AuthenticodeSignature', 'StoreBroker', 'msstore']) {
      expect(t, isNot(contains(proibido)), reason: proibido);
    }
    expect(t, contains('NAO SERVE PARA A STORE'));
  });

  test('empacota a pasta Release num .msix sem assinatura, com a versão x.y.z.0 do pubspec', () async {
    final (codigo, texto) = await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path]);
    expect(codigo, 0, reason: texto);
    final v = RegExp(r'^version:\s*(\d+\.\d+\.\d+)\+', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync())![1];
    final msix = File(p.join(saida.path, 'DartRAD_IDE_$v.0_teste.msix'));
    expect(msix.existsSync(), isTrue, reason: texto);
    expect(texto, contains('sem assinatura'));
    expect(texto, contains('NAO SERVE PARA A STORE'));
    expect(texto, contains('PID'), reason: 'cada processo corre pelo Invoke-Limitado');
    expect(texto, contains(r'sem data\flutter_assets\tool\jarvis_indexar.py'), reason: 'o LaLa não vai na Store');
    expect(texto, contains(r'sem data\flutter_assets\tool\jarvis_biblioteca.py'), reason: 'o LaLa não vai na Store');
    expect(Directory(p.join(dir.path, 'temp')).listSync(), isEmpty, reason: 'a pasta da corrida sai no fim');
  }, skip: _temMakeAppx ? false : 'sem o makeappx.exe do Windows SDK');

  test('com a identidade do Partner Center não avisa e o nome não leva _teste', () async {
    final (codigo, texto) = await _correr(dir, [
      '-Pasta', release.path, '-Saida', saida.path,
      '-Nome', 'VBCSoftSuite.DartRADIDE', '-Editor', 'CN=00000000-0000-0000-0000-000000000000', '-EditorVisivel', 'VBC SoftSuite',
    ]);
    expect(codigo, 0, reason: texto);
    expect(texto, isNot(contains('NAO SERVE PARA A STORE')));
    expect(saida.listSync().map((e) => p.basename(e.path)).single, matches(RegExp(r'^DartRAD_IDE_\d+\.\d+\.\d+\.0\.msix$')));
  }, skip: _temMakeAppx ? false : 'sem o makeappx.exe do Windows SDK');

  test('sem a marca da build da Store, ou com a de outro exe, não empacota', () async {
    File(p.join(dir.path, 'dartrad_loja.json')).deleteSync();
    var (codigo, texto) = await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path]);
    expect(codigo, 1, reason: texto);
    expect(texto, contains('nao e de uma build da Store'));
    _marcarLoja(dir, release, sha: '0' * 64);
    (codigo, texto) = await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path]);
    expect(codigo, 1, reason: texto);
    expect(texto, contains('nao e deste dartrad_studio.exe'));
    expect(saida.listSync(), isEmpty);
  });

  test('um caminho de desenvolvimento num binário da pasta Release para o pacote', () async {
    File(p.join(release.path, 'x.dll')).writeAsStringSync(r'C:\Projetos\algo');
    final (codigo, texto) = await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path]);
    expect(codigo, 1, reason: texto);
    expect(saida.listSync(), isEmpty);
  });

  test('ficheiros de depuração, um nome inválido ou um editor sem CN= são recusados', () async {
    File(p.join(release.path, 'x.pdb')).writeAsStringSync('dep');
    expect((await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path])).$1, 1);
    File(p.join(release.path, 'x.pdb')).deleteSync();
    expect((await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path, '-Nome', 'a b'])).$1, isNot(0));
    expect((await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path, '-Editor', 'VBC'])).$1, isNot(0));
    expect((await _correr(dir, ['-Pasta', release.path, '-Saida', saida.path, '-EditorVisivel', 'a<b'])).$1, isNot(0));
    expect(saida.listSync(), isEmpty);
  });
}
