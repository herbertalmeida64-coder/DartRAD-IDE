// Traduções ALTA da 1.2.3 (A3): as mensagens do LaLa e dos fornecedores saem na língua do IDE.
import 'package:dartrad_studio/assistant/jarvis.dart';
import 'package:dartrad_studio/assistant/openai_compat_client.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('em inglês o LaLa parado e o código errado saem em inglês', () {
    ideLanguage.value = 'en';
    expect(JarvisError(0, 'sem resposta em 5 s').friendly,
        'LaLa is not answering (no answer within 5 s). Open "LaLa remoto.cmd" (or click "Start LaLa" in the panel).');
    expect(JarvisError(401, 'x').friendly, 'The LaLa bridge access code is wrong or missing.');
  });

  test('em português fica como era', () {
    ideLanguage.value = 'pt';
    expect(JarvisError(401, 'x').friendly, 'O código de acesso da ponte do LaLa está errado ou em falta.');
    expect(JarvisError(0, 'sem resposta em 5 s').friendly, startsWith('O LaLa não está a responder (sem resposta em 5 s).'));
  });

  test('em inglês os erros do fornecedor saem em inglês', () {
    ideLanguage.value = 'en';
    expect(CompatApiError(403, 'x').friendly, 'The key has no permission for this model (403).');
    expect(CompatApiError(0, 'recusada').friendly, 'No connection to the provider: recusada');
  });

  test('as mensagens novas têm todas inglês', () {
    expect(
        missingTranslations('en', const [
          'Não há agentes externos ligados.',
          'em falta',
          'Claude Sonnet 5.5 (mais rápido e barato)',
          'O URL base não é um endereço válido.',
          'Falta a chave.',
        ]),
        isEmpty);
  });
}
