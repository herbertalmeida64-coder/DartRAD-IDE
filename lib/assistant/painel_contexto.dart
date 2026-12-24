// O contexto do painel do LaLa por ação (m5-ide-1-2-12, parecer C2): o formulário aberto (as propriedades dos
// componentes e o código da unidade) só vai no pedido quando a pergunta fala dele ou há um componente selecionado.
// Numa pergunta genérica (JSON, listas, Futures) o formulário só puxava a resposta para o código gerado.
import '../core/model.dart';

/// As palavras que dizem que a pergunta é sobre o formulário, em português e em inglês (sem acentos).
const _formWords = {
  'formulario', 'formularios', 'form', 'forms', 'ecra', 'ecras', 'tela', 'telas', 'screen', 'screens', //
  'janela', 'janelas', 'window', 'componente', 'componentes', 'component', 'components', //
  'botao', 'botoes', 'button', 'buttons', 'campo', 'campos', 'field', 'fields', //
  'evento', 'eventos', 'event', 'events', 'propriedade', 'propriedades', 'property', 'properties', //
  'inspetor', 'inspector', 'desenho', 'design', 'layout', 'controlo', 'controlos', 'control', 'controls', //
  'rotulo', 'rotulos',
};

/// Os prefixos dos nomes dos componentes que só dizem o tipo (EditEmail: «edit» não diz nada, «email» diz).
const _typePrefixes = {
  'edit', 'btn', 'button', 'label', 'lbl', 'combo', 'memo', 'panel', 'list', 'check', 'radio', 'image', 'img', //
  'timer', 'scroll', 'box', 'tab', 'sheet', 'form', 'nav', 'item', 'page', 'control', 'grid', 'chart', 'switch', //
  'text', 'txt', 'group', 'card', 'flow', 'layer', 'menu', 'popup', 'date', 'time', 'track', 'progress', 'icon',
};

String _fold(String s) {
  const from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

/// As palavras de um nome em PascalCase ou camelCase (EditEmail → edit, email).
Iterable<String> _nameParts(String name) =>
    RegExp(r'[A-Z]?[a-z]+|[A-Z]+(?![a-z])|[0-9]+').allMatches(name).map((m) => _fold(m[0]!));

/// Se o pedido do painel leva o formulário: a pergunta fala dele (formulário, ecrã, botão, campo, evento,
/// propriedade…), diz o nome de um componente (inteiro ou uma parte que não seja só o tipo) ou há um componente
/// [selected] (o próprio formulário selecionado não conta).
bool panelWantsForm(String question, CompModel root, CompModel? selected) {
  if (selected != null && !selected.isRoot) return true;
  final words = _fold(question).split(RegExp('[^a-z0-9]+')).where((w) => w.isNotEmpty).toSet();
  if (words.any(_formWords.contains)) return true;
  for (final c in [root, ...root.descendants]) {
    if (words.contains(_fold(c.name))) return true;
    for (final part in _nameParts(c.name)) {
      if (part.length >= 3 && !_typePrefixes.contains(part) && words.contains(part)) return true;
    }
  }
  return false;
}
