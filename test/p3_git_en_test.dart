// P3 da 1.3 (git): as recusas do commit vêm do core como texto com marcas e saem na língua do IDE.
import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/git_dialogs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('a recusa de um caminho de fora vem com marca e valor', () async {
    final r = await GitRepo('git', '.').commit(['../fora.txt'], 'm');
    expect(r.ok, isFalse);
    expect(r.output, 'Recusado: "{0}" está fora da pasta do projeto.');
    expect(r.args, ['../fora.txt']);
    expect(gitResultText(r), 'Recusado: "../fora.txt" está fora da pasta do projeto.');
  });

  test('em inglês as recusas saem em inglês', () async {
    ideLanguage.value = 'en';
    expect(gitResultText(await GitRepo('git', '.').commit([], 'm')), 'Nothing chosen for the commit.');
    expect(gitResultText(await GitRepo('git', '.').commit(['../f'], 'm')), 'Refused: "../f" is outside the project folder.');
  });

  test('a saída do git passa como veio', () {
    ideLanguage.value = 'en';
    expect(gitResultText(const GitResult(true, '[main abc] {0} feito')), '[main abc] {0} feito');
  });

  test('as mensagens do git têm todas inglês', () {
    expect(
        missingTranslations('en', const [
          'Nada escolhido para o commit.',
          'Recusado: um caminho vazio.',
          'Recusado: "{0}" está fora da pasta do projeto.',
          'Recusado: {0}.',
          'O git não respondeu a tempo.',
          'Sem git.',
        ]),
        isEmpty);
  });
}
