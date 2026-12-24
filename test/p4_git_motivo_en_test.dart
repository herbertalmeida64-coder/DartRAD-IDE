// P4 da 1.3 (LOW da Segurança na P3): o motivo de «Recusado: {0}.» vem do gitCommandProblem em
// português; em inglês sai traduzido dentro da frase.
import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/git_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('o motivo da recusa sai em inglês dentro da frase', () {
    ideLanguage.value = 'en';
    const casos = {
      'comando do git não permitido: push': 'Refused: git command not allowed: push.',
      'o add só leva caminhos explícitos depois de "--"': 'Refused: the add only takes explicit paths after "--".',
      'o add sem caminhos': 'Refused: the add without paths.',
      'o add não leva "-A": só caminhos de ficheiros': 'Refused: the add does not take "-A": only file paths.',
      'o commit só com a mensagem num ficheiro (-F)': 'Refused: the commit only with the message in a file (-F).',
      'o commit não leva --amend': 'Refused: the commit does not take --amend.',
    };
    casos.forEach((motivo, en) => expect(gitResultText(GitResult(false, 'Recusado: {0}.', [motivo])), en, reason: motivo));
  });

  test('um caminho como valor não passa pelo trLinha', () {
    ideLanguage.value = 'en';
    final r = GitResult(false, 'Recusado: "{0}" está fora da pasta do projeto.', ['o add sem caminhos']);
    expect(gitResultText(r), 'Refused: "o add sem caminhos" is outside the project folder.');
  });

  test('em português a frase fica igual', () {
    expect(gitResultText(GitResult(false, 'Recusado: {0}.', ['o add sem caminhos'])), 'Recusado: o add sem caminhos.');
  });

  test('o motivo vem do gitCommandProblem tal como o teste o escreve', () {
    expect(gitCommandProblem('add', ['--']), 'o add sem caminhos');
    expect(gitCommandProblem('push', []), 'comando do git não permitido: push');
  });
}
