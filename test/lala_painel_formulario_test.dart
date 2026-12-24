// m5-ide-1-4-32: com o LaLa, o painel do assistente só conversa. As sugestões não pedem formulários e
// um pedido de formulário mostra a ligação para Ficheiro ▸ Novo formulário a partir de descrição.
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/assistant_sugestoes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('com o LaLa, nenhuma sugestão pede um formulário (pt e en)', () {
    for (final lang in ['pt', 'en']) {
      ideLanguage.value = lang;
      final s = sugestoesDoPainel(lala: true);
      expect(s, hasLength(3), reason: lang);
      expect(s.where(pedeFormulario), isEmpty, reason: '$lang: $s');
    }
  });

  test('com os fornecedores que desenham, as sugestões são as de hoje', () {
    ideLanguage.value = 'en';
    expect(sugestoesDoPainel(lala: false), [
      'Make a login form with name, password and a Sign in button.',
      'When I press Greet, also show the time.',
      'Why does the project not compile?',
    ]);
  });

  test('um pedido de formulário reconhece-se em pt e en', () {
    for (final t in [
      'Faz um formulário de login com nome, palavra-passe e botão Entrar.',
      'cria um ecrã de registo com email e telefone',
      'Make a login form with name, password and a Sign in button.',
      'Create a screen with a list of products',
    ]) {
      expect(pedeFormulario(t), isTrue, reason: t);
    }
    for (final t in [
      'Porque é que o projeto não compila?',
      'Why does the project not compile?',
      'Como se valida um campo de formulário em Flutter?',
      'What is a Form widget?',
    ]) {
      expect(pedeFormulario(t), isFalse, reason: t);
    }
  });

  test('a ligação tem texto em pt e en', () {
    expect(missingTranslations('en', [ligacaoFormularioTexto, ...sugestoesLalaPt]), isEmpty);
  });
}
