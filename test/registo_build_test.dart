// m3-lancamento-14 (1.4): cada build que pode ser publicado guarda, ANTES de o ISCC comprimir, a lista
// completa da entrada (caminho relativo, bytes, SHA-256), o registo inteiro do compilar_setup e do ISCC, e
// o HEAD com o SHA e o tamanho do setup, em saidas-portao\builds\<versão>+<build>\ (fora da regra «3»).
// O installer\registo_build.ps1 corre-se a sério num powershell; a ligação aos guiões confere-se no texto.
@TestOn('windows')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String rel) {
  final bytes = File(rel).readAsBytesSync();
  final semBom = bytes.length >= 3 && bytes[0] == 0xEF && bytes[1] == 0xBB && bytes[2] == 0xBF
      ? bytes.sublist(3)
      : bytes;
  return utf8.decode(semBom).replaceAll('\r\n', '\n');
}

/// Corre [comando] num powershell que já carregou o installer\registo_build.ps1.
Future<ProcessResult> _ps(String comando) {
  final helper = p.absolute('installer', 'registo_build.ps1');
  return Process.run('powershell.exe', [
    '-NoProfile',
    '-NonInteractive',
    '-ExecutionPolicy',
    'Bypass',
    '-Command',
    "\$ErrorActionPreference='Stop'; . '$helper'; $comando",
  ]);
}

String _sha(File f) {
  // SHA-256 pelo próprio PowerShell, para comparar com o que o guião escreve.
  final r = Process.runSync('powershell.exe', [
    '-NoProfile',
    '-Command',
    "(Get-FileHash -LiteralPath '${f.path}' -Algorithm SHA256).Hash.ToLower()",
  ]);
  return (r.stdout as String).trim();
}

void main() {
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync('registo_build_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  group('installer\\registo_build.ps1', () {
    test('Save-ListaEntrada escreve caminho relativo, bytes e SHA-256 de cada ficheiro, por ordem', () async {
      final pasta = Directory(p.join(tmp.path, 'Release'))..createSync();
      File(p.join(pasta.path, 'b.dll')).writeAsStringSync('bb');
      Directory(p.join(pasta.path, 'data')).createSync();
      final a = File(p.join(pasta.path, 'data', 'a.txt'))..writeAsStringSync('a');
      final csv = p.join(tmp.path, 'lista-release.csv');

      final r = await _ps("Save-ListaEntrada -Pasta '${pasta.path}' -Csv '$csv'");
      expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');

      final linhas = File(csv).readAsLinesSync().where((l) => l.trim().isNotEmpty).toList();
      expect(linhas.first, '"Ficheiro","Bytes","Sha256"');
      expect(linhas.length, 3);
      expect(linhas[1], '"b.dll","2","${_sha(File(p.join(pasta.path, 'b.dll')))}"');
      expect(linhas[2], '"data\\a.txt","1","${_sha(a)}"');
    });

    test('Save-ListaEntrada falha com uma pasta vazia ou que não existe', () async {
      final vazia = Directory(p.join(tmp.path, 'vazia'))..createSync();
      final csv = p.join(tmp.path, 'x.csv');
      expect((await _ps("Save-ListaEntrada -Pasta '${vazia.path}' -Csv '$csv'")).exitCode, isNot(0));
      expect((await _ps("Save-ListaEntrada -Pasta '${p.join(tmp.path, 'nao')}' -Csv '$csv'")).exitCode, isNot(0));
    });

    test('Test-RegistoBuild passa só com a lista, os registos e o SHA do setup certos', () async {
      final reg = Directory(p.join(tmp.path, 'reg'))..createSync();
      final setup = File(p.join(tmp.path, 'DartRAD_IDE_9.9.9_setup.exe'))..writeAsStringSync('setup');
      void escrever(String nome, String texto) => File(p.join(reg.path, nome)).writeAsStringSync(texto);
      escrever('lista-release.csv', '"Ficheiro","Bytes","Sha256"\n"a","1","x"\n');
      escrever('lista-lala.csv', '"Ficheiro","Bytes","Sha256"\n"b","1","y"\n');
      escrever('compilar_setup.log', 'registo\n');
      escrever('iscc.log', 'Compressing: a\n');
      escrever('registo.txt', 'commit=abc\nsetup_bytes=5\nsetup_sha256=${_sha(setup)}\n');
      String chamar() => "Test-RegistoBuild -Pasta '${reg.path}' -Setup '${setup.path}'";

      final bom = await _ps(chamar());
      expect(bom.exitCode, 0, reason: '${bom.stdout}\n${bom.stderr}');

      // SHA do registo diferente do setup que saiu.
      escrever('registo.txt', 'commit=abc\nsetup_bytes=5\nsetup_sha256=${'0' * 64}\n');
      expect((await _ps(chamar())).exitCode, isNot(0), reason: 'SHA trocado');
      escrever('registo.txt', 'commit=abc\nsetup_bytes=5\nsetup_sha256=${_sha(setup)}\n');

      // Cada peça em falta faz falhar.
      for (final nome in ['lista-release.csv', 'lista-lala.csv', 'compilar_setup.log', 'iscc.log', 'registo.txt']) {
        final f = File(p.join(reg.path, nome));
        final antes = f.readAsStringSync();
        f.deleteSync();
        expect((await _ps(chamar())).exitCode, isNot(0), reason: 'sem $nome');
        f.writeAsStringSync('');
        expect((await _ps(chamar())).exitCode, isNot(0), reason: '$nome vazio');
        f.writeAsStringSync(antes);
      }
    });
  });

  // m3-lancamento-21: sem -Registos, o registo vai para a saidas-portao da pasta principal do projeto (a que
  // tem a cópia principal do repositório), também quando se compila numa worktree.
  group('Get-PastaRegistos', () {
    late Directory projeto;
    late String repo;
    late String worktree;

    void git(String pasta, List<String> args) {
      final r = Process.runSync('git', [
        '-c', 'user.name=teste', '-c', 'user.email=teste@localhost', '-c', 'commit.gpgsign=false',
        '-C', pasta, ...args,
      ]);
      expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
    }

    setUp(() {
      projeto = Directory(p.join(tmp.path, 'Projeto Um'))..createSync();
      repo = p.join(projeto.path, 'Repo');
      Directory(repo).createSync();
      git(repo, ['init', '-q']);
      git(repo, ['commit', '-q', '--allow-empty', '-m', 'inicio']);
      worktree = p.join(projeto.path, 'worktrees', 'frente');
      git(repo, ['worktree', 'add', '-q', '--detach', worktree]);
    });

    Future<ProcessResult> pedir(String raiz) => _ps("Get-PastaRegistos -Raiz '$raiz' -Nome '9.9.9+1\\x-setup'");

    test('na cópia principal e numa worktree dá a mesma pasta, a da saidas-portao principal', () async {
      Directory(p.join(projeto.path, 'saidas-portao')).createSync();
      for (final raiz in [repo, worktree]) {
        final r = await pedir(raiz);
        expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
        final saida = (r.stdout as String).trim();
        expect(saida, endsWith(r'\Projeto Um\saidas-portao\builds\9.9.9+1\x-setup'), reason: raiz);
        expect(saida, isNot(contains('worktrees')));
      }
      final restos = Directory(p.join(projeto.path, 'saidas-portao', 'builds')).listSync();
      expect(restos, isEmpty, reason: 'a prova de escrita não deixa nada');
    });

    test('sem a saidas-portao principal pára e diz porquê', () async {
      final r = await pedir(worktree);
      expect(r.exitCode, isNot(0));
      expect('${r.stdout}${r.stderr}', contains('-Registos'), reason: 'diz como dar a pasta à mão');
    });

    test('sem poder escrever lá pára', () async {
      Directory(p.join(projeto.path, 'saidas-portao')).createSync();
      // Um ficheiro com o nome da pasta: não se consegue criar nada lá dentro.
      File(p.join(projeto.path, 'saidas-portao', 'builds')).writeAsStringSync('x');
      expect((await pedir(worktree)).exitCode, isNot(0));
    });

    test('fora de um repositório git pára', () async {
      final fora = Directory(p.join(tmp.path, 'fora'))..createSync();
      expect((await pedir(fora.path)).exitCode, isNot(0));
    });
  });

  test('Invoke-Limitado -Registo guarda a saída inteira (stdout e stderr) e devolve o código', () async {
    final limitado = p.absolute('installer', 'processo_limitado.ps1');
    final reg = p.join(tmp.path, 'sub', 'saida.log');
    final cmd = p.join(Platform.environment['SystemRoot'] ?? r'C:\Windows', 'System32', 'cmd.exe');
    final r = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      "\$ErrorActionPreference='Stop'; . '$limitado'; "
          "\$c = Invoke-Limitado -Exe '$cmd' -Argumentos @('/d', '/c', 'echo linha-um & echo linha-erro 1>&2 & exit 3') "
          "-Minutos 0.5 -Registo '$reg' -SoRegisto; Write-Output \"CODIGO \$c\"",
    ]);
    expect(r.stdout as String, contains('CODIGO 3'), reason: '${r.stdout}\n${r.stderr}');
    final texto = File(reg).readAsStringSync();
    expect(texto, contains('linha-um'));
    expect(texto, contains('linha-erro'));
    expect(r.stdout as String, isNot(contains('linha-um')), reason: '-SoRegisto: só no ficheiro');
  });

  group('ligação aos guiões', () {
    final neutra = _ler(p.join('installer', 'compilar_pasta_neutra.ps1'));
    final setup = _ler(p.join('installer', 'compilar_setup.ps1'));
    final iscc = _ler(p.join('installer', 'iscc_pelo_temp.ps1'));
    final limitado = _ler(p.join('installer', 'processo_limitado.ps1'));
    final msix = _ler(p.join('installer', 'compilar_msix.ps1'));

    test('um build sem -Teste guarda os registos em saidas-portao\\builds\\<versão>+<build>', () {
      expect(neutra, contains(r"[string]$Registos = ''"));
      expect(neutra, contains(r'Get-PastaRegistos -Raiz $raiz -Nome'), reason: 'm3-lancamento-21: na pasta principal');
      expect(neutra, isNot(contains(r"Join-Path $raiz 'saidas-portao")), reason: 'a da worktree perde-se com ela');
      expect(neutra, contains(r'if (-not $Registos -and -not $Teste -and -not $SoProcurar) {'));
      expect(neutra, contains(r"$argsSetup += @('-Registos', $Registos)"));
      expect(neutra, contains(r"-Registo (Join-Path $Registos 'compilar_setup.log')"),
          reason: 'o registo INTEIRO do compilar_setup, sem cortes');
    });

    test('a lista da entrada fica feita ANTES do ISCC, e o ISCC escreve o registo inteiro', () {
      final lista = setup.indexOf(r"Save-ListaEntrada -Pasta $release -Csv (Join-Path $Registos 'lista-release.csv')");
      expect(lista, greaterThan(0));
      expect(setup, contains(r"Save-ListaEntrada -Pasta $lalaSrc -Csv (Join-Path $Registos 'lista-lala.csv')"));
      expect(lista, lessThan(setup.indexOf('Invoke-IsccPeloTemp -Iscc')), reason: 'antes de o ISCC comprimir');
      expect(setup, contains(r"-Registo (Join-Path $Registos 'iscc.log')"));
      expect(setup, contains(r"if (-not $Registos) { $argumentos += '/Qp' }"),
          reason: 'com registo o ISCC fala tudo (o /Qp não muda o setup: build de verificação de 18/12)');
      expect(iscc, contains(r"[string]$Registo = ''"));
      expect(limitado, contains(r"[string]$Registo = ''"));
      expect(limitado, contains(r'$psi.RedirectStandardOutput = $true'));
    });

    test('no fim, o registo tem o HEAD, o SHA e o tamanho do setup, e é conferido', () {
      expect(neutra, contains(r'"setup_sha256=$h"'));
      expect(neutra, contains(r'"commit=$commit"'));
      expect(neutra, contains(r'Test-RegistoBuild -Pasta $Registos -Setup $alvo'));
    });

    test('a loja guarda a lista da Release e o MSIX junta o seu SHA ao mesmo registo', () {
      expect(neutra, contains(r"Save-ListaEntrada -Pasta $release -Csv (Join-Path $Registos 'lista-loja.csv')"));
      expect(msix, contains(r"[string]$Registos = ''"));
      expect(msix, contains(r'"msix_sha256=$hash"'));
    });

    test('os registos ficam fora do C:\\build (a regra «3» só apaga pastas de build)', () {
      expect(neutra, contains('fora da regra'));
      expect(neutra, isNot(contains(r"Join-Path $Destino 'registos'")));
    });
  });
}
