// As sugestões do painel do assistente e o pedido de formulário (m5-ide-1-4-32). Com o LaLa, o painel
// só conversa: as sugestões não pedem formulários e um pedido de formulário leva a Ficheiro ▸ Novo
// formulário a partir de descrição (com o texto já preenchido). Os outros fornecedores desenham no painel.
import '../l10n/ide_l10n.dart';

/// O texto da ligação que abre o Novo formulário a partir de descrição (traduz-se ao mostrar).
const ligacaoFormularioTexto = 'Criar formulário a partir desta descrição';

/// As sugestões com os fornecedores que desenham no painel (em português; traduzem-se ao mostrar).
const sugestoesPt = [
  'Faz um formulário de login com nome, palavra-passe e botão Entrar.',
  'Quando carrego em Cumprimentar, mostra também a hora.',
  'Porque é que o projeto não compila?',
];

/// As sugestões com o LaLa: nenhuma pede um formulário.
const sugestoesLalaPt = [
  'Como mostro uma lista de nomes num ListView?',
  'Quando carrego em Cumprimentar, mostra também a hora.',
  'Porque é que o projeto não compila?',
];

/// As sugestões do painel, na língua do IDE.
List<String> sugestoesDoPainel({required bool lala}) => [for (final s in lala ? sugestoesLalaPt : sugestoesPt) tr(s)];

const _verbos = {
  'faz', 'faça', 'faca', 'fazer', 'cria', 'crie', 'criar', 'gera', 'gere', 'gerar', 'desenha', 'desenhe',
  'desenhar', 'monta', 'monte', 'montar', 'make', 'create', 'build', 'design', 'generate',
};
const _nomes = {'formulário', 'formulario', 'ecrã', 'ecra', 'tela', 'página', 'pagina', 'form', 'screen', 'page'};
final _palavra = RegExp(r'[a-zà-ÿ]+');

/// Se [texto] pede que se faça um formulário (um verbo de fazer e um ecrã ou formulário, em pt ou en).
/// Uma pergunta sobre formulários («Como se valida um campo de formulário?») não é um pedido.
bool pedeFormulario(String texto) {
  final palavras = {for (final m in _palavra.allMatches(texto.toLowerCase())) m.group(0)!};
  return palavras.any(_verbos.contains) && palavras.any(_nomes.contains);
}
