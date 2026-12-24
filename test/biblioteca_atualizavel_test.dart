// lala-1-1-3: a biblioteca do DartRAD (acervos e índices) atualiza-se com o setup sem tocar nas do
// utilizador. Corre o installer\atualizar_biblioteca.ps1 e o registar_biblioteca.ps1 em pastas
// temporárias e confere o que o DartRAD.iss vai ler.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/biblioteca_info.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String caminho) => File(caminho).readAsStringSync().replaceAll('\r\n', '\n');

void _escrever(String caminho, String texto) {
  File(caminho)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(texto);
}

String _json(String nome, String versao, {String origem = 'dartrad-setup'}) => jsonEncode({
      'nome': nome,
      'origem': origem,
      'versao': versao,
      'feita_em': versao.replaceAll('.', '-'),
      'indice': nome == 'DartRAD Studio' ? 'dartrad-studio.sqlite' : 'flutter-e-dart.sqlite',
      'fontes': [
        {'repo': 'flutter/website', 'commit': 'abc1234', 'data': '2026-12-02'}
      ],
    });

/// O pacote de bibliotecas que o setup traz (como o preparar_biblioteca.ps1 o deixa).
void _pacote(String raiz, String versao) {
  _escrever(p.join(raiz, 'acervo', 'dartrad', 'BIBLIOTECA.json'), _json('DartRAD Studio', versao));
  _escrever(p.join(raiz, 'acervo', 'dartrad', 'ajuda', 'novo.md'), 'novo $versao');
  _escrever(p.join(raiz, 'acervo', 'flutter-dart', 'BIBLIOTECA.json'), _json('Flutter e Dart', versao));
  _escrever(p.join(raiz, 'acervo', 'flutter-dart', 'docs.md'), 'docs $versao');
  _escrever(p.join(raiz, 'rag', 'dartrad-studio.sqlite'), 'indice dartrad $versao');
  _escrever(p.join(raiz, 'rag', 'flutter-e-dart.sqlite'), 'indice flutter $versao');
}

ProcessResult _ps(String script, List<String> args, {Map<String, String>? env}) => Process.runSync(
    'powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', p.join('installer', script), ...args],
    environment: env);

void main() {
  late Directory tmp;
  late String pacote, acervo, rag;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dartrad_bib_');
    pacote = p.join(tmp.path, 'pacote');
    acervo = p.join(tmp.path, 'LaLa', 'acervo');
    rag = p.join(tmp.path, 'perfil', 'rag');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  ProcessResult atualizar() {
    final r = _ps('atualizar_biblioteca.ps1', ['-Pacote', pacote, '-Acervo', acervo, '-Rag', rag]);
    expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
    return r;
  }

  String conteudo(String c) => File(c).readAsStringSync();

  group('atualizar_biblioteca.ps1', () {
    test('instalação nova: copia acervos e índices, sem .anterior', () {
      _pacote(pacote, '2026.12.09');
      atualizar();
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite')), 'indice flutter 2026.12.09');
      expect(File(p.join(acervo, 'dartrad', 'BIBLIOTECA.json')).existsSync(), isTrue);
      expect(File(p.join(rag, 'flutter-e-dart.sqlite.anterior')).existsSync(), isFalse);
    });

    test('setup mais novo: substitui, guarda o índice antigo em .anterior e tira as sobras', () {
      _pacote(pacote, '2026.10.01');
      atualizar();
      _escrever(p.join(acervo, 'flutter-dart', 'sobra.md'), 'velho');
      _pacote(pacote, '2026.12.09');
      File(p.join(pacote, 'acervo', 'flutter-dart', 'docs.md')).writeAsStringSync('docs novos');
      atualizar();
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite')), 'indice flutter 2026.12.09');
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite.anterior')), 'indice flutter 2026.10.01');
      expect(File(p.join(acervo, 'flutter-dart', 'sobra.md')).existsSync(), isFalse);
      expect(conteudo(p.join(acervo, 'flutter-dart', 'docs.md')), 'docs novos');
    });

    test('mesma versão: o índice refeito pelo utilizador fica', () {
      _pacote(pacote, '2026.12.09');
      atualizar();
      File(p.join(rag, 'dartrad-studio.sqlite')).writeAsStringSync('refeito pelo utilizador');
      atualizar();
      expect(conteudo(p.join(rag, 'dartrad-studio.sqlite')), 'refeito pelo utilizador');
      expect(File(p.join(rag, 'dartrad-studio.sqlite.anterior')).existsSync(), isFalse);
    });

    test('setup mais velho do que o instalado: nada muda', () {
      _pacote(pacote, '2026.12.09');
      atualizar();
      _pacote(pacote, '2026.01.01');
      atualizar();
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite')), 'indice flutter 2026.12.09');
    });

    test('bibliotecas do utilizador não são tocadas', () {
      _escrever(p.join(acervo, 'minha', 'notas.md'), 'minhas');
      _escrever(p.join(rag, 'minha.sqlite'), 'meu indice');
      // Uma pasta com o nome nosso mas de outra origem também fica.
      _escrever(p.join(acervo, 'dartrad', 'BIBLIOTECA.json'), _json('DartRAD Studio', '2020.01.01', origem: 'utilizador'));
      _escrever(p.join(acervo, 'dartrad', 'meu.md'), 'meu');
      _escrever(p.join(rag, 'dartrad-studio.sqlite'), 'indice do utilizador');
      _pacote(pacote, '2026.12.09');
      final r = atualizar();
      expect(conteudo(p.join(acervo, 'minha', 'notas.md')), 'minhas');
      expect(conteudo(p.join(rag, 'minha.sqlite')), 'meu indice');
      expect(conteudo(p.join(acervo, 'dartrad', 'meu.md')), 'meu');
      expect(conteudo(p.join(rag, 'dartrad-studio.sqlite')), 'indice do utilizador');
      expect('${r.stdout}', contains('NAO_E_DO_SETUP'));
      // A outra (flutter-dart) entra normalmente.
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite')), 'indice flutter 2026.12.09');
    });

    test('vindo da 1.0 (sem BIBLIOTECA.json): a pasta é renomeada para .anterior-<data>, não apagada', () {
      _escrever(p.join(acervo, 'flutter-dart', 'sobra.md'), 'da 1.0');
      _escrever(p.join(rag, 'flutter-e-dart.sqlite'), 'indice 1.0');
      _pacote(pacote, '2026.12.09');
      atualizar();
      expect(File(p.join(acervo, 'flutter-dart', 'sobra.md')).existsSync(), isFalse);
      final guardadas = Directory(acervo)
          .listSync()
          .whereType<Directory>()
          .where((d) => p.basename(d.path).startsWith('flutter-dart.anterior-'))
          .toList();
      expect(guardadas, hasLength(1));
      expect(conteudo(p.join(guardadas.single.path, 'sobra.md')), 'da 1.0');
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite.anterior')), 'indice 1.0');
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite')), 'indice flutter 2026.12.09');
    });

    test('segurança MEDIUM 2: só os nomes da 1.0 (lista fechada) são tratados como do setup sem marca', () {
      // O pacote traz uma pasta com outro nome; a do utilizador com esse nome e sem marca fica.
      _pacote(pacote, '2026.12.09');
      _escrever(p.join(pacote, 'acervo', 'outra', 'BIBLIOTECA.json'), _json('Outra', '2026.12.09'));
      _escrever(p.join(acervo, 'outra', 'minha.md'), 'minha');
      final r = atualizar();
      expect(conteudo(p.join(acervo, 'outra', 'minha.md')), 'minha');
      expect('${r.stdout}', contains('NAO_E_DO_SETUP outra'));
    });

    test('segurança MEDIUM 1: uma junção dentro do acervo faz recusar, e o alvo fica intacto', () {
      _pacote(pacote, '2026.10.01');
      atualizar();
      final alvo = p.join(tmp.path, 'alvo');
      _escrever(p.join(alvo, 'precioso.txt'), 'nao apagar');
      final j = Process.runSync('cmd', ['/c', 'mklink', '/J', p.join(acervo, 'flutter-dart', 'ligacao'), alvo]);
      expect(j.exitCode, 0, reason: '${j.stdout}${j.stderr}');
      _pacote(pacote, '2026.12.09');
      final r = atualizar();
      expect(conteudo(p.join(alvo, 'precioso.txt')), 'nao apagar');
      expect('${r.stdout}', contains('LIGACAO_RECUSADA flutter-dart'));
      // A pasta com a junção ficou como estava (nem substituída nem índice trocado).
      expect(conteudo(p.join(rag, 'flutter-e-dart.sqlite')), 'indice flutter 2026.10.01');
      // A outra biblioteca atualiza normalmente.
      expect(conteudo(p.join(rag, 'dartrad-studio.sqlite')), 'indice dartrad 2026.12.09');
      // Tira a junção antes do tearDown (rd tira a ligação sem entrar).
      Process.runSync('cmd', ['/c', 'rd', p.join(acervo, 'flutter-dart', 'ligacao')]);
    });

    test('segurança MEDIUM 1: o próprio acervo\\<nome> ser uma junção também faz recusar', () {
      final alvo = p.join(tmp.path, 'alvo2');
      _escrever(p.join(alvo, 'precioso.txt'), 'nao apagar');
      Directory(acervo).createSync(recursive: true);
      final j = Process.runSync('cmd', ['/c', 'mklink', '/J', p.join(acervo, 'dartrad'), alvo]);
      expect(j.exitCode, 0, reason: '${j.stdout}${j.stderr}');
      _pacote(pacote, '2026.12.09');
      final r = atualizar();
      expect(conteudo(p.join(alvo, 'precioso.txt')), 'nao apagar');
      expect('${r.stdout}', contains('LIGACAO_RECUSADA dartrad'));
      Process.runSync('cmd', ['/c', 'rd', p.join(acervo, 'dartrad')]);
    });
  });

  group('registar_biblioteca.ps1 (lala-ide-1-3-3: o perfil próprio do IDE)', () {
    late String perfil, casa;
    setUp(() {
      perfil = p.join(tmp.path, 'local', 'DartRAD', 'lala');
      casa = p.join(tmp.path, 'casa');
    });
    Map<String, String> env() => Map<String, String>.from(Platform.environment)
      ..remove('OPENJARVIS_HOME')
      ..['USERPROFILE'] = casa;
    Map projetos() => jsonDecode(File(p.join(perfil, 'projetos.json')).readAsStringSync()) as Map;

    test('o projetos.json do IDE fica só com as duas bibliotecas e as raízes só com o acervo; outras saem', () {
      _escrever(
          p.join(perfil, 'projetos.json'),
          jsonEncode({
            'projetos': [
              {'nome': 'Flutter e Dart', 'caminho': r'D:\velho\flutter-dart'},
              {'nome': 'Minha', 'caminho': r'D:\minha'},
            ],
            'raizes': [r'C:\'],
            'ativo': 'Minha',
          }));
      final r = _ps('registar_biblioteca.ps1', ['-Acervo', acervo, '-Perfil', perfil], env: env());
      expect(r.exitCode, 0, reason: '${r.stdout}\n${r.stderr}');
      final j = projetos();
      expect({for (final e in j['projetos'] as List) e['nome']: e['caminho']}, {
        'DartRAD Studio': p.join(acervo, 'dartrad'),
        'Flutter e Dart': p.join(acervo, 'flutter-dart'),
      });
      expect(j['raizes'], [acervo]);
      final antes = File(p.join(perfil, 'projetos.json')).readAsStringSync();
      expect(_ps('registar_biblioteca.ps1', ['-Acervo', acervo, '-Perfil', perfil], env: env()).exitCode, 0);
      expect(File(p.join(perfil, 'projetos.json')).readAsStringSync(), antes, reason: 'outra vez: sem mudanças');
    });

    test('falha fechado: sem -Perfil (mesmo com OPENJARVIS_HOME) não escreve nada nem cai no ~\\.openjarvis', () {
      final e = env()..['OPENJARVIS_HOME'] = p.join(casa, '.openjarvis');
      final r = _ps('registar_biblioteca.ps1', ['-Acervo', acervo], env: e);
      expect(r.exitCode, isNot(0));
      expect(Directory(p.join(casa, '.openjarvis')).existsSync(), isFalse);
    });

    test('falha fechado: o -Perfil nunca é o ~\\.openjarvis do LaLa completo, nem relativo, nem de rede', () {
      final pessoal = p.join(casa, '.openjarvis');
      _escrever(p.join(pessoal, 'projetos.json'), '{"projetos": []}');
      for (final mau in [pessoal, r'relativo\lala', r'\\servidor\partilha\lala']) {
        final r = _ps('registar_biblioteca.ps1', ['-Acervo', acervo, '-Perfil', mau], env: env());
        expect(r.exitCode, isNot(0), reason: mau);
      }
      expect(File(p.join(pessoal, 'projetos.json')).readAsStringSync(), '{"projetos": []}');
    });
  });

  group('o que o DartRAD.iss e a LISTA dizem', () {
    final iss = _ler(p.join('installer', 'DartRAD.iss'));

    test('os índices já não vão com onlyifdoesntexist: passam pelo atualizar_biblioteca.ps1', () {
      expect(iss, isNot(contains('onlyifdoesntexist')));
      expect(
          RegExp(r'^Filename: "\{sys\}\\WindowsPowerShell\\v1\.0\\powershell\.exe";.*atualizar_biblioteca\.ps1',
                  multiLine: true)
              .hasMatch(iss),
          isTrue);
    });

    test('lala-ide-1-3-3: os índices e o projetos.json vão para o perfil do IDE, nunca para o .openjarvis', () {
      final run = [
        for (final l in iss.split('\n'))
          if (l.startsWith('Filename:') && l.contains('biblioteca.ps1')) l
      ];
      expect(run.where((l) => l.contains('atualizar_biblioteca.ps1') && l.contains(r'-Rag ""{localappdata}\DartRAD\lala\rag""')),
          hasLength(1));
      expect(run.where((l) => l.contains('registar_biblioteca.ps1') && l.contains(r'-Perfil ""{localappdata}\DartRAD\lala""')),
          hasLength(1));
      expect(run.any((l) => l.contains('.openjarvis')), isFalse);
    });

    test('segurança LOW: nenhum [Run] chama "powershell.exe" sem caminho', () {
      expect(iss, isNot(contains('Filename: "powershell.exe"')));
    });

    // m3-lancamento-22: os Excludes tiram a janela e a ponte, por isso o «LaLa completo» já não se configurava. O LaLa do
    // IDE é um só componente e o perfil é sempre o DartRAD; o completo instala-se à parte.
    test('m3-lancamento-22: o LaLa do IDE é um só componente, sem escolha entre «para o DartRAD» e «completo»', () {
      final nomes = RegExp(r'^Name: "(lala[^"]*)";', multiLine: true).allMatches(iss).map((m) => m.group(1)).toList();
      expect(nomes, ['lala', r'lala\tools'], reason: 'o LaLa e as ferramentas dele, mais nada');
      expect(iss, isNot(contains(r'lala\completo')));
      expect(iss, isNot(contains(r'lala\dartrad')));
      for (final chave in ['CompLaLaCompleto', 'CompLaLaDartRAD']) {
        expect(iss, isNot(contains(chave)), reason: 'a mensagem $chave sai, em pt e em en');
      }
      for (final lingua in ['pt', 'en']) {
        expect(iss, contains('\n$lingua.CompLaLa='));
      }
      // O lala tem de continuar num tipo e ser citado por um [Files]: sem isso não se escolhe sozinho.
      expect(iss, contains('\nName: "lala"; Description: "{cm:CompLaLa}"; Types: all\n'));
      expect(iss, contains('; Components: lala; '));
    });

    // Decisão do produto (18/12): no lugar da opção «LaLa completo» vai o link para a página dele, em pt e em en.
    test('m3-lancamento-22: a página dos componentes tem o link para a página do LaLa completo', () {
      expect(iss, contains('\npt.LaLaFullLink=O LaLa completo, com voz, instala-se à parte. Ver a página do LaLa\n'));
      expect(iss, contains('\nen.LaLaFullLink=The full LaLa, with voice, installs separately. See the LaLa page\n'));
      // As mesmas moradas das Opções do IDE (lib/ui/assistant_options.dart).
      final ide = _ler(p.join('lib', 'ui', 'assistant_options.dart'));
      for (final (lingua, url) in [('pt', 'https://lala.vbcsoftsuite.com/pt/'), ('en', 'https://lala.vbcsoftsuite.com/')]) {
        expect(iss, contains('\n$lingua.LaLaFullUrl=$url\n'));
        expect(ide, contains("'$url'"), reason: 'o IDE e o setup abrem a mesma página');
      }
      final i = iss.indexOf('procedure AddLaLaLink;');
      expect(i, greaterThan(0));
      final rotina = iss.substring(i, iss.indexOf('\nend;', i));
      expect(rotina, contains('Link.Parent := WizardForm.SelectComponentsPage;'));
      expect(rotina, contains("Link.Caption := CustomMessage('LaLaFullLink');"));
      expect(rotina, contains('Link.OnClick := @LaLaLinkClick;'));
      final wizard = iss.indexOf('procedure InitializeWizard;');
      expect(iss.substring(wizard, iss.indexOf('\nend;', wizard)), contains('  AddLaLaLink;\n'));
    });

    // Quem já tem o LaLa completo posto por nós não perde nada ao atualizar.
    test('m3-lancamento-22: a atualização não apaga nem reescreve a janela e a ponte de um LaLa completo', () {
      final copias = iss.split('\n').where((l) => l.startsWith(r'Source: "{#LaLaSrc}\*"')).toList();
      expect(copias, isNotEmpty);
      for (final l in copias) {
        expect(l, contains(r'Excludes: "\gui\jarvis_gui.pyw,\ponte,\Abrir LaLa.cmd,\LaLa remoto.cmd"'));
      }
      final i = iss.indexOf('\n[InstallDelete]\n');
      if (i >= 0) {
        final fim = iss.indexOf('\n[', i + 2);
        expect(iss.substring(i, fim), isNot(contains(r'\LaLa')), reason: 'nada do LaLa se apaga ao instalar');
      }
    });

    test('m3-lancamento-22: o Configurar LaLa.cmd grava sempre o perfil DartRAD', () {
      expect(iss, contains("'set \"DARTRAD_LALA_PERFIL=DartRAD\"' + #13#10 +"));
      expect('DARTRAD_LALA_PERFIL='.allMatches(iss).length, 1, reason: 'um só sítio escreve o perfil');
      expect(iss, isNot(contains('LaLaPerfil')), reason: 'já não há escolha a ler');
    });

    test('preparar_biblioteca.ps1 escreve o BIBLIOTECA.json de cada acervo a partir de FONTES_DA_BIBLIOTECA.json', () {
      final prep = _ler(p.join('installer', 'preparar_biblioteca.ps1'));
      expect(prep, contains('BIBLIOTECA.json'));
      expect(prep, contains('FONTES_DA_BIBLIOTECA.json'));
    });

    test('a "Flutter e Dart" tem menos de 60 dias e é da versão do Flutter do setup (refazer antes do setup)', () {
      final f = jsonDecode(File(p.join('installer', 'FONTES_DA_BIBLIOTECA.json')).readAsStringSync()) as Map;
      final flutter = RegExp(r'#define FlutterVersion "([^"]+)"').firstMatch(iss)!.group(1);
      expect(f['flutter'], flutter, reason: 'o Flutter do setup subiu: refaz a "Flutter e Dart" (LISTA, passo B)');
      final datas = [for (final e in f['fontes'] as List) DateTime.parse(e['data'] as String)];
      final maisVelha = datas.reduce((a, b) => a.isBefore(b) ? a : b);
      expect(DateTime.now().difference(maisVelha).inDays, lessThanOrEqualTo(60),
          reason: 'fontes da "Flutter e Dart" com mais de 60 dias: refaz a biblioteca (LISTA, passo B)');
    });

    test('a LISTA tem o passo da biblioteca e o do para-o-manual', () {
      final lista = _ler(p.join('installer', 'LISTA_VERIFICACAO.md'));
      expect(lista, contains('60 dias'));
      expect(lista, contains('para-o-manual'));
    });
  });

  group('BibliotecaInfo (o que o IDE mostra)', () {
    test('dataCurta escreve DD/MM/AAAA e ? sem data (janela do LaLa e janela Sobre)', () {
      expect(dataCurta(DateTime(2026, 12, 2)), '02/12/2026');
      expect(dataCurta(null), '?');
    });

    test('um BIBLIOTECA.json ou projetos.json maior do que o limite não é lido', () {
      final d = Directory.systemTemp.createTempSync('bib_grande_');
      addTearDown(() => d.deleteSync(recursive: true));
      final json = jsonEncode({'origem': 'dartrad-setup', 'nome': 'X', 'versao': '2026.12.11', 'indice': 'x.sqlite'});
      File(p.join(d.path, 'BIBLIOTECA.json')).writeAsStringSync(json);
      expect(BibliotecaInfo.ler(d.path, d.path), isNotNull);
      File(p.join(d.path, 'BIBLIOTECA.json'))
          .writeAsStringSync(json.replaceFirst('}', ', "x": "${'a' * kMaxJsonBiblioteca}"}'));
      expect(BibliotecaInfo.ler(d.path, d.path), isNull);
      File(p.join(d.path, 'projetos.json')).writeAsStringSync(' ' * (kMaxJsonBiblioteca + 1));
      expect(BibliotecaInfo.doPerfil(perfil: d.path), isEmpty);
    });

    test('lê a versão e as fontes, e avisa quando há um índice .anterior', () {
      _pacote(pacote, '2026.12.09');
      atualizar();
      final semAviso = BibliotecaInfo.ler(p.join(acervo, 'flutter-dart'), rag)!;
      expect(semAviso.versao, '2026.12.09');
      expect(semAviso.fontesData, DateTime(2026, 12, 2));
      expect(semAviso.indiceAnterior, isNull);

      _pacote(pacote, '2026.12.20');
      atualizar();
      final comAviso = BibliotecaInfo.ler(p.join(acervo, 'flutter-dart'), rag)!;
      expect(comAviso.indiceAnterior, p.join(rag, 'flutter-e-dart.sqlite.anterior'));
    });

    test('sem BIBLIOTECA.json (biblioteca do utilizador ou da 1.0) devolve null', () {
      Directory(p.join(acervo, 'minha')).createSync(recursive: true);
      expect(BibliotecaInfo.ler(p.join(acervo, 'minha'), rag), isNull);
    });
  });
}
