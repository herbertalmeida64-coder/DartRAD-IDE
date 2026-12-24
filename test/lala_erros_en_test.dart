// m5-ide-1-3-81: com o IDE em inglês, as mensagens de erro do LaLa saem em inglês; em português ficam.
import 'package:dartrad_studio/assistant/anthropic_client.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  const chaves = <String>[
    'Não encontrei o "LaLa remoto.cmd" em {0}.',
    'A ponte do LaLa não respondeu em 90 s. Vê a janela "{0}".',
    'Interrompido.',
    'Erro: {0}',
    'A resposta foi cortada (limite de tokens).',
    'O modelo recusou este pedido{0}. Reformula o pedido.',
    'O modelo {0} do {1} não aceita ferramentas: responde só em texto e não mexe no projeto.',
    'Biblioteca indisponível: {0}',
    'Alterações da última resposta revertidas.',
    'O {0} recusou este pedido; respondeu o {1}.',
    'Falta a chave do {0}. Abre Ferramentas ▸ Assistente… e cola a tua chave.',
  ];

  test('todas as mensagens do LaLa têm inglês', () {
    expect(missingTranslations('en', chaves), isEmpty);
  });

  test('em inglês a falta do "LaLa remoto.cmd" sai em inglês', () {
    ideLanguage.value = 'en';
    final s = trf('Não encontrei o "LaLa remoto.cmd" em {0}.', [r'C:\LaLa']);
    expect(s, contains('LaLa remoto.cmd'));
    expect(s, contains(r'C:\LaLa'));
    expect(s, isNot(contains('Não encontrei')));
  });

  test('em português fica o texto original', () {
    ideLanguage.value = 'pt';
    expect(trf('Não encontrei o "LaLa remoto.cmd" em {0}.', [r'C:\LaLa']),
        r'Não encontrei o "LaLa remoto.cmd" em C:\LaLa.');
  });

  test('os erros da API saem na língua do IDE', () {
    final e = ClaudeApiError(401, 'authentication_error', 'x');
    ideLanguage.value = 'en';
    expect(e.friendly, 'Invalid or revoked API key (401).');
    ideLanguage.value = 'pt';
    expect(e.friendly, 'Chave de API inválida ou revogada (401).');
  });
}
