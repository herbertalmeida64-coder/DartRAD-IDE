// m3-lancamento-25 (Segurança, 20/12): o proteger_pasta.ps1 procura ligações ANTES de mudar permissões, volta a procurar
// no fim, e só usa o atalho «já protegida» numa instalação nossa completa. Corre-se a sério, em pastas temporárias.
@TestOn('windows')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final _script = p.absolute('installer', 'proteger_pasta.ps1');

Future<(int, String)> _proteger(String pasta, {bool completa = false}) async {
  final saida = p.join(Directory(pasta).parent.path, 'saida.txt');
  final r = await Process.run('powershell.exe', [
    '-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', _script,
    '-Pasta', pasta, '-Saida', saida, if (completa) '-InstalacaoCompleta',
  ]);
  return (r.exitCode, File(saida).existsSync() ? File(saida).readAsStringSync() : '${r.stdout}${r.stderr}');
}

/// Dono e permissões (SDDL) da pasta e de cada coisa lá dentro, sem entrar em ligações.
Future<String> _acesso(String pasta) async {
  final r = await Process.run('powershell.exe', [
    '-NoProfile', '-NonInteractive', '-Command',
    "\$d='$pasta'; @(Get-Item -LiteralPath \$d -Force) + @(Get-ChildItem -LiteralPath \$d -Recurse -Force) | "
        "ForEach-Object { \$_.FullName + ' ' + (Get-Acl -LiteralPath \$_.FullName).Sddl }",
  ]);
  expect(r.exitCode, 0, reason: '${r.stderr}');
  return (r.stdout as String).trim();
}

void main() {
  late Directory tmp;
  late String pasta;
  late String alvo;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('proteger_pasta_');
    pasta = p.join(tmp.path, 'Suite');
    alvo = p.join(tmp.path, 'alvo');
    Directory(p.join(pasta, 'LaLa', 'gui')).createSync(recursive: true);
    File(p.join(pasta, 'LaLa', 'gui', 'rag.py')).writeAsStringSync('x');
    Directory(alvo).createSync();
    File(p.join(alvo, 'fora.txt')).writeAsStringSync('fora');
  });
  tearDown(() {
    // Primeiro a junção (só a ligação), para nunca se apagar pelo alvo dela.
    final j = Directory(p.join(pasta, 'LaLa', 'ligacao'));
    if (FileSystemEntity.typeSync(j.path, followLinks: false) == FileSystemEntityType.link) Link(j.path).deleteSync();
    tmp.deleteSync(recursive: true);
  });

  void juncao() {
    final r = Process.runSync('cmd.exe', ['/d', '/c', 'mklink', '/J', p.join(pasta, 'LaLa', 'ligacao'), alvo]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  }

  test('uma junção lá dentro: duas corridas, as duas recusam, sem mudar permissão nenhuma', () async {
    juncao();
    final antes = await _acesso(pasta);
    for (final corrida in [1, 2]) {
      final (codigo, texto) = await _proteger(pasta);
      expect(codigo, 1, reason: 'corrida $corrida: $texto');
      expect(texto, contains('ligacao'), reason: 'corrida $corrida');
      expect(await _acesso(pasta), antes, reason: 'corrida $corrida: dono e permissões iguais');
    }
    expect(File(p.join(alvo, 'fora.txt')).existsSync(), isTrue);
  });

  test('sem ligações protege, e a segunda corrida sem instalação completa volta a conferir tudo', () async {
    final (c1, t1) = await _proteger(pasta);
    expect(c1, 0, reason: t1);
    expect(t1, startsWith('protegida:'));
    final (c2, t2) = await _proteger(pasta);
    expect(c2, 0, reason: t2);
    expect(t2, startsWith('protegida:'), reason: 'sem a chave de desinstalação não há atalho');
  });

  test('uma corrida cortada a meio: a raiz já protegida não chega, e o que faltava fica protegido', () async {
    expect((await _proteger(pasta)).$1, 0);
    // Como se o corte fosse entre a raiz e o resto: um ficheiro ainda aberto a todos (S-1-1-0).
    final f = p.join(pasta, 'LaLa', 'gui', 'rag.py');
    expect(Process.runSync('icacls.exe', [f, '/grant', '*S-1-1-0:(M)']).exitCode, 0);
    expect(await _acesso(pasta), contains(';;;WD)'));
    final (codigo, texto) = await _proteger(pasta);
    expect(codigo, 0, reason: texto);
    expect(texto, startsWith('protegida:'));
    expect(await _acesso(pasta), isNot(contains(';;;WD)')));
  });

  test('por cima de uma instalação nossa completa usa o atalho, também com uma ligação que já lá estava', () async {
    expect((await _proteger(pasta)).$1, 0);
    juncao();
    final antes = await _acesso(pasta);
    final (codigo, texto) = await _proteger(pasta, completa: true);
    expect(codigo, 0, reason: texto);
    expect(texto, startsWith('já protegida'));
    expect(await _acesso(pasta), antes);
  });

  test('uma instalação completa com a pasta por proteger não usa o atalho', () async {
    final (codigo, texto) = await _proteger(pasta, completa: true);
    expect(codigo, 0, reason: texto);
    expect(texto, startsWith('protegida:'));
  });

  test('o setup só diz «completa» com a chave de desinstalação da mesma pasta; a procura repete-se no fim', () {
    String ler(String n) => File(p.join('installer', n)).readAsStringSync().replaceAll('\r\n', '\n');
    final iss = ler('proteger_pasta.iss');
    final i = iss.indexOf('function InstalacaoNossaCompleta: Boolean;');
    expect(i, greaterThan(0));
    final f = iss.substring(i, iss.indexOf('\nend;', i));
    expect(f, contains("'Inno Setup: App Path'"));
    expect(f, contains("ExpandConstant('{app}')"));
    expect(iss, contains("if InstalacaoNossaCompleta then Extra := ' -InstalacaoCompleta';"));
    final ps = ler('proteger_pasta.ps1');
    final procuras = RegExp(r'Find-Ligacao \$cheia').allMatches(ps).map((m) => m.start).toList();
    expect(procuras, hasLength(2));
    expect(procuras.first, lessThan(ps.indexOf(r'& $icacls $cheia /inheritance:r')));
    expect(procuras.last, greaterThan(ps.indexOf('/setowner')));
  });
}
