// O portão e os dados de desenho (m4-importador-1-1-20): só corre o dados.dart de uma cópia de
// medição confiado (o rascunho que o próprio portão escreveu, ou o do projeto em que o utilizador
// confiou, com o mesmo hash), sem fugas no lib/, e num processo sem shell e com o ambiente limpo.
import 'dart:io';

import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/portao_dados.dart';

void main() {
  late Directory tmp;
  late String copy, source, store, userStore;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('portao_dados_');
    copy = p.join(tmp.path, 'saida', 'projetos', 'app');
    source = p.join(tmp.path, 'origem', 'app');
    for (final d in [copy, source]) {
      Directory(p.join(d, 'lib')).createSync(recursive: true);
      File(p.join(d, 'lib', 'main.dart')).writeAsStringSync('void main() {}\n');
    }
    store = p.join(tmp.path, 'saida', 'confianca_portao.json');
    userStore = p.join(tmp.path, 'perfil', 'confianca_dados_desenho.json');
  });

  tearDown(() => tmp.deleteSync(recursive: true));

  void writeDados(String dir, String text) {
    Directory(p.join(dir, designDataDir)).createSync(recursive: true);
    File(p.join(dir, designDataFile)).writeAsStringSync(text);
  }

  DesignRunState check() =>
      designRunCheck(copyDir: copy, sourceDir: source, store: store, userStore: userStore).state;

  test('sem dados.dart na cópia: não há nada a correr', () {
    expect(check(), DesignRunState.semDados);
  });

  test('o rascunho que o portão escreve na cópia é confiado (o hash do que escreveu)', () {
    expect(writeDraftTrusted(copyDir: copy, draft: designDataTemplate(), store: store), isTrue);
    expect(check(), DesignRunState.confiado);
    // (só na cópia: a origem fica como estava)
    expect(File(p.join(source, designDataFile)).existsSync(), isFalse);
  });

  test('o rascunho nunca escreve por cima de um dados.dart que já lá está', () {
    writeDados(copy, '// do utilizador\n');
    expect(writeDraftTrusted(copyDir: copy, draft: designDataTemplate(), store: store), isFalse);
    expect(File(p.join(copy, designDataFile)).readAsStringSync(), '// do utilizador\n');
  });

  test('mudado depois de confiado: volta a ficar por confiar', () {
    writeDraftTrusted(copyDir: copy, draft: designDataTemplate(), store: store);
    File(p.join(copy, designDataFile)).writeAsStringSync('${designDataTemplate()}// mudado\n');
    expect(check(), DesignRunState.porConfiar);
  });

  test('o dados.dart do projeto: só com a confiança do utilizador na origem e o mesmo hash', () {
    const dados = '// amostras do utilizador\n';
    writeDados(source, dados);
    writeDados(copy, dados);
    expect(check(), DesignRunState.porConfiar, reason: 'sem confiança do utilizador');
    expect(trustDesignData(source, store: userStore), isTrue);
    expect(check(), DesignRunState.confiado);
    // (a cópia diferente da origem em que se confiou: não corre)
    writeDados(copy, '$dados// outro\n');
    expect(check(), DesignRunState.porConfiar);
  });

  test('o pubspec e o lock que o banco reescreve na cópia não tiram a confiança dada na origem', () {
    const dados = '// amostras do utilizador\n';
    writeDados(source, dados);
    writeDados(copy, dados);
    File(p.join(source, designDataDir, 'amostras.dart')).writeAsStringSync('// mais\n');
    File(p.join(copy, designDataDir, 'amostras.dart')).writeAsStringSync('// mais\n');
    File(p.join(source, 'pubspec.yaml')).writeAsStringSync('name: app\ndependencies:\n  x:\n    path: ../x\n');
    File(p.join(source, 'pubspec.lock')).writeAsStringSync('# lock da origem\n');
    // (o banco põe os caminhos absolutos e o flutter_test, e o lock sai do pub get da cópia)
    File(p.join(copy, 'pubspec.yaml')).writeAsStringSync('name: app\ndependencies:\n  x:\n    path: C:/x\n');
    expect(trustDesignData(source, store: userStore), isTrue);
    expect(check(), DesignRunState.confiado);
    // um ficheiro do dartrad_design diferente na cópia: não corre
    File(p.join(copy, designDataDir, 'amostras.dart')).writeAsStringSync('// outro\n');
    expect(check(), DesignRunState.porConfiar);
    // um ficheiro a mais no dartrad_design da cópia: não corre
    File(p.join(copy, designDataDir, 'amostras.dart')).writeAsStringSync('// mais\n');
    File(p.join(copy, designDataDir, 'extra.dart')).writeAsStringSync('// extra\n');
    expect(check(), DesignRunState.porConfiar);
    File(p.join(copy, designDataDir, 'extra.dart')).deleteSync();
    expect(check(), DesignRunState.confiado);
    // o pubspec da origem mudado depois da confiança: volta a pedir (a confiança do utilizador cobre-o)
    File(p.join(source, 'pubspec.yaml')).writeAsStringSync('name: app\n');
    expect(check(), DesignRunState.porConfiar);
  });

  test('com uma fuga no lib/ (a app importa o dartrad_design) não se corre, e diz-se onde', () {
    writeDraftTrusted(copyDir: copy, draft: designDataTemplate(), store: store);
    File(p.join(copy, 'lib', 'fuga.dart')).writeAsStringSync("import '../dartrad_design/dados.dart';\n");
    final r = designRunCheck(copyDir: copy, sourceDir: source, store: store, userStore: userStore);
    expect(r.state, DesignRunState.fuga);
    expect(r.leaks.single, endsWith('fuga.dart'));
  });

  test('o ambiente do processo é o limpo do Produto, sem os segredos do pai', () {
    final env = designRunEnvironment({'PATH': r'C:\x', 'SystemRoot': r'C:\Windows', 'DARTRAD_TOKEN': 'segredo'});
    expect(env['PATH'], r'C:\x');
    expect(env['SYSTEMROOT'], r'C:\Windows');
    expect(env.containsKey('DARTRAD_TOKEN'), isFalse);
    expect(env['NoDefaultCurrentDirectoryInExePath'], '1');
  });

  test("a confiança do portão é um ficheiro por cópia (os projetos medem-se em paralelo)", () {
    final a = designGateStore(p.join(tmp.path, 'saida', 'projetos', 'app'));
    final b = designGateStore(p.join(tmp.path, 'saida', 'projetos', 'outra'));
    expect(a, isNot(b), reason: "um ficheiro partilhado perdia entradas e chocava no .tmp");
    expect(p.isWithin(p.join(tmp.path, 'saida'), a), isTrue);
  });

  test("sem nenhum teste acabado, a corrida não correu: não conta formulários como falhas", () {
    final units = {'form_a': 'FormA', 'form_b': 'FormB'};
    final semResultado = <String, Object?>{};
    designOutcome(semResultado, units, ok: {}, failed: {}, exitCode: 124);
    expect(semResultado['estado'], 'naoCorreu');
    expect(semResultado['motivo'], contains('124'));
    expect(semResultado['falham'], isEmpty);
    expect(semResultado['abrem'], isEmpty);
    final comResultado = <String, Object?>{};
    designOutcome(comResultado, units, ok: {'form_a'}, failed: {}, exitCode: 1);
    expect(comResultado['abrem'], ['FormA']);
    expect((comResultado['falham']! as Map).keys, ['FormB']);
    expect(comResultado.containsKey('estado'), isFalse, reason: 'o estado (confiado) fica o de antes');
  });
}
