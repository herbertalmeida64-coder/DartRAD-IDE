// O marcador da origem de uma unidade importada não depende do nome do produto: um ecrã já importado
// reconhece-se pelo `// rad:convertido-de <Classe>` ou pelo texto dos projetos antigos.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _ecra = '''
import 'package:flutter/material.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Olá'));
}
''';

void main() {
  test('a unidade nova leva o marcador, e a origem lê-se dele', () {
    final code = importFlutterSource(_ecra).screens.single.code;
    expect(code, contains('\n// rad:convertido-de LoginScreen\n'));
    expect(originOf(code), 'LoginScreen');
    // Sem o texto para pessoas (outro nome do produto, ou apagado), continua a reconhecer-se.
    final semTexto = code.replaceAll(RegExp('^// Unidade do formulário.*\n', multiLine: true), '');
    expect(originOf(semTexto), 'LoginScreen');
    // Os ficheiros do Windows têm CRLF.
    expect(originOf(semTexto.replaceAll('\n', '\r\n')), 'LoginScreen');
  });

  test('o texto dos projetos já gravados continua a reconhecer-se', () {
    for (final nome in ['DartRAD', 'DartRAD Studio', 'DartRAD IDE']) {
      expect(originOf('// Unidade do formulário FormX: convertido de XPage pelo $nome.\nclass A {}'), 'XPage');
    }
  });

  test('sem marcador nem texto antigo não há origem', () {
    expect(originOf('// Unidade do formulário Form1.\nclass A {}'), isNull);
    // Só como comentário no início de uma linha: dentro de uma string do código não conta.
    expect(originOf("final s = 'x // rad:convertido-de Falso';"), isNull);
  });
}
