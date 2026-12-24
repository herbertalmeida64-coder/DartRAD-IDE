// m5-ide-1-3-72 / -71: o texto do «Motivo:» (que a pessoa pode copiar para um pedido de ajuda) nunca leva caminhos
// absolutos nem o nome de utilizador: a pasta do projeto vira «<projeto>», a pasta do perfil e o que sobra de caminho
// absoluto reduzem-se ao nome do ficheiro, e o texto sai limpo de cores ANSI, controlos, C1 e bidi.
import 'package:dartrad_studio/core/redacao.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const projeto = r'C:\Users\Maria Silva\proj';

  test('a pasta do projeto vira «<projeto>» (com / ou \\, maiúsculas e %20)', () {
    expect(
      redactForReport(r'C:\Users\Maria Silva\proj\lib\main.dart:5:3: Error: x', projectDirs: [projeto]),
      r'<projeto>\lib\main.dart:5:3: Error: x',
    );
    expect(
      redactForReport('c:/users/maria silva/proj/lib/main.dart:5:3', projectDirs: [projeto]),
      '<projeto>/lib/main.dart:5:3',
    );
    expect(
      redactForReport('file:///C:/Users/Maria%20Silva/proj/lib/main.dart:5:3', projectDirs: [projeto]),
      '<projeto>/lib/main.dart:5:3',
    );
  });

  test('sem a pasta do projeto, um caminho absoluto reduz-se ao nome do ficheiro (nunca a conta)', () {
    final r = redactForReport(r'C:\Users\Maria Silva\outra\lib\main.dart:5:3: Error: x');
    expect(r, 'main.dart:5:3: Error: x');
    expect(r, isNot(contains('Maria')));
    expect(r, isNot(contains('Silva')));
  });

  test('file:/// com a conta: sem a conta', () {
    for (final t in [
      'file:///C:/Users/Maria/proj/lib/main.dart:5:3',
      'file:///C:/Users/Maria%20Silva/proj/lib/main.dart:5:3',
      'file:////servidor/partilha/Maria/main.dart:5:3',
    ]) {
      final r = redactForReport(t);
      expect(r, isNot(contains('Maria')), reason: t);
      expect(r, isNot(contains('servidor')), reason: t);
      expect(r, endsWith('main.dart:5:3'), reason: t);
    }
  });

  test('só a pasta do perfil, sem mais nada, mostra «C:\\Users\\<utilizador>»', () {
    expect(redactForReport(r'a pasta C:\Users\Maria falhou'), r'a pasta C:\Users\<utilizador> falhou');
  });

  test('a pasta do perfil e a da cache dadas pelo ambiente também saem', () {
    final r = redactForReport(
      r'D:\Perfis\ana\AppData\Local\Pub\Cache\hosted\x-1.0\lib\x.dart:1:1',
      homes: [r'D:\Perfis\ana'],
    );
    expect(r, isNot(contains('ana')));
    expect(r, 'x.dart:1:1');
  });

  test('caminhos Unix e de rede reduzem-se ao nome', () {
    expect(redactForReport('/home/maria/p/lib/main.dart:2:1'), 'main.dart:2:1');
    expect(redactForReport('/Users/maria/p/lib/main.dart:2:1'), 'main.dart:2:1');
    expect(redactForReport(r'\\servidor\partilha\x\f.dart:9:9'), 'f.dart:9:9');
  });

  test('o texto normal não se estraga (barras em palavras e URLs, ratios, mensagens)', () {
    for (final t in [
      'Error: Unable to start Chrome.',
      'e/ou 100/200 feito',
      'http://localhost:8080/x',
      'https://pub.dev/packages/x',
      'a / b',
    ]) {
      expect(redactForReport(t), t);
    }
  });

  test('um URL ao lado de um caminho: o «p:/» de «http://» não é uma letra de unidade', () {
    expect(redactForReport(r'C:\x\y and http://a.b/c'), 'y and http://a.b/c');
    expect(redactForReport(r'ver https://pub.dev/packages/x em C:\Users\Maria\p\a.dart:1:1'), 'ver https://pub.dev/packages/x em a.dart:1:1');
    expect(redactForReport('ftp://h/x e file:///C:/Users/Maria/p/b.dart'), 'ftp://h/x e b.dart');
  });

  test('limpa ANSI, controlos, C1 e bidi/invisíveis', () {
    final r = redactForReport('a\u001b[31mb\u202Ec\u0085d\u2066e\u200Bf\uFEFFg\u0001h');
    expect(r, 'abc' ' d' 'efg h');
  });

  test('caminho com espaços depois da conta («OneDrive - Acme/Docs…») não deixa cauda (m5-ide-1-3-74, LOW)', () {
    final r = redactForReport(r'C:\Users\Maria Silva\OneDrive - Acme\Docs\proj\lib\x.dart:3:1: Error: x');
    expect(r, 'x.dart:3:1: Error: x');
    expect(r, isNot(contains('Acme')));
    expect(r, isNot(contains('OneDrive')));
    expect(redactForReport(r'ver C:\Dados Acme Lda\Clientes X\a.dart: falhou'), 'ver a.dart: falhou');
  });

  test('letra de unidade colada a uma palavra («ErrorC:/Users/Maria…») também se redige (m5-ide-1-3-74, LOW)', () {
    final r = redactForReport(r'ErrorC:\Users\Maria\x.dart:1:1');
    expect(r, 'Errorx.dart:1:1');
    expect(r, isNot(contains('Maria')));
    expect(redactForReport('ErrorC:/Users/Maria/x.dart'), isNot(contains('Maria')));
    expect(redactForReport(r'falhaD:\Clientes\Acme\y.dart'), 'falhay.dart');
    // um URL continua intacto
    expect(redactForReport('http://a.b/c e https://d.e/f'), 'http://a.b/c e https://d.e/f');
  });

  test('a cauda com espaços não come texto normal; um URL com «users» fica intacto (Segurança, -74)', () {
    expect(redactForReport(r'Cannot open C:\proj\a.dart and see docs/foo'), 'Cannot open a.dart and see docs/foo');
    expect(redactForReport(r'C:\proj\a.dart tem 1/2 do total'), 'a.dart tem 1/2 do total');
    expect(redactForReport(r'C:\proj\a.dart e responda sim/não'), 'a.dart e responda sim/não');
    expect(redactForReport('/home/maria/proj/x.dart e a/b'), 'x.dart e a/b');
    expect(redactForReport('http://users/foo/bar'), 'http://users/foo/bar');
    expect(redactForReport('ftp://Users/x'), 'ftp://Users/x');
    // limite conhecido: «\» seguido de espaços e depois «/» deixa cauda (C:\Dados Acme/x)
  });
}
