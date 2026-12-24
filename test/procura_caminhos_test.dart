// A procura de caminhos de desenvolvimento e de chaves privadas nos binários de cada candidata
// (installer\compilar_pasta_neutra.ps1 -SoProcurar -Pasta, com a lista installer\procura_caminhos.json).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _guiao = p.absolute('installer', 'compilar_pasta_neutra.ps1');

ProcessResult _procurar(List<String> extra) => Process.runSync('powershell.exe', [
      '-NoProfile',
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      _guiao,
      ...extra,
    ]);

void main() {
  late Directory pasta;
  setUp(() => pasta = Directory.systemTemp.createTempSync('candidata_'));
  tearDown(() => pasta.deleteSync(recursive: true));

  void binario(String nome, List<int> bytes) =>
      File(p.join(pasta.path, nome)).writeAsBytesSync([0, 1, 2, ...bytes, 3, 4]);

  test('a lista de chaves tem os caminhos, a pasta do repositório e as chaves privadas', () {
    final j = jsonDecode(File(p.join('installer', 'procura_caminhos.json')).readAsStringSync()) as Map;
    final graves = (j['graves'] as List).cast<String>();
    expect(graves, containsAll([r'C:\Projetos', r'worktrees\', '{repo}', '-----BEGIN PRIVATE KEY']));
    expect((j['avisos'] as List).cast<String>(), containsAll(['{perfil}', r'\Users\{conta}\']));
  });

  test('uma candidata limpa passa', () {
    binario('app.so', ascii.encode('nada de especial aqui'));
    final r = _procurar(['-SoProcurar', '-Pasta', pasta.path]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });

  test('um caminho de desenvolvimento em UTF-16 numa DLL faz falhar', () {
    binario('x.dll', [for (final c in r'D:\a\Projetos\b'.codeUnits) ...[c, 0]]);
    final r = _procurar(['-SoProcurar', '-Pasta', pasta.path]);
    expect(r.exitCode, 1);
    expect('${r.stdout}', contains('x.dll'));
  });

  test('uma chave privada no app.so faz falhar', () {
    binario('app.so', ascii.encode('-----BEGIN PRIVATE KEY-----'));
    final r = _procurar(['-SoProcurar', '-Pasta', pasta.path]);
    expect(r.exitCode, 1);
    expect('${r.stdout}', contains('BEGIN PRIVATE KEY'));
  });

  test('o perfil da conta só avisa', () {
    final conta = Platform.environment['USERNAME'] ?? 'x';
    binario('y.exe', ascii.encode(r'C:\Users\' '$conta' r'\AppData'));
    final r = _procurar(['-SoProcurar', '-Pasta', pasta.path]);
    expect(r.exitCode, 0, reason: '${r.stdout}');
    expect('${r.stdout}', contains('AVISO'));
  });

  test('-Pasta só com -SoProcurar e nunca com -Limpar (a pasta fica)', () {
    expect(_procurar(['-Pasta', pasta.path]).exitCode, 1);
    expect(_procurar(['-SoProcurar', '-Limpar', '-Pasta', pasta.path]).exitCode, 1);
    expect(pasta.existsSync(), isTrue);
  });

  test('uma lista de chaves sem graves faz falhar', () {
    final chaves = File(p.join(pasta.path, 'chaves.json'))..writeAsStringSync('{"graves": [], "avisos": []}');
    final r = _procurar(['-SoProcurar', '-Pasta', pasta.path, '-Chaves', chaves.path]);
    expect(r.exitCode, 1);
  });
}
