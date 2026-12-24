// Os avisos de «Descrever o formulário» (o que o IDE corrigiu na resposta do modelo) saem na língua do IDE: em
// inglês saíam em português (11/12, captura 06-descricao-en).
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uma resposta que provoca um aviso de cada tipo.
const _resposta = r'''
{"caption": "X", "componentes": [
  {"tipo": "TTextField", "nome": "Campo", "filhos": [{"tipo": "TEdit", "nome": "EditA"}]},
  {"tipo": "TNaoExiste", "nome": "Nada"},
  {"tipo": "TLabel", "nome": "EditA", "propriedades": {"Caption": "dup", "Cor": "vermelho", "Align": "alMeio", "Width": "largo"}},
  {"tipo": "TButton", "nome": "class", "filhos": [{"tipo": "TLabel", "nome": "Dentro"}]},
  {"tipo": "TTabSheet", "nome": "Aba", "filhos": [{"tipo": "TLabel", "nome": "NaAba"}]},
  {"tipo": "TNavItem", "nome": "Item"},
  {"tipo": "TPanel", "nome": "Painel", "propriedades": [{"nome": "Caption", "valor": "a"}, {"nome": "Caption", "valor": "b"}, {"x": 1}]}
],
"eventos": [
  {"componente": "Fantasma", "evento": "OnClick", "codigo": "x();"},
  {"componente": "EditA", "evento": "OnVoar", "codigo": ""},
  {"componente": "Dentro", "evento": "OnClick", "codigo": "a();"},
  {"componente": "Dentro", "evento": "OnClick", "codigo": "b();"},
  {"componente": "Painel", "evento": "OnClick", "codigo": "showMessage('sem fecho';"}
]}''';

/// Palavras que só um aviso em português tem.
final _pt = RegExp(r'\b(não|ficou|ficaram|repetid[oa]|trocado|contentor|valor|formulário|procedimento|filhos)\b');

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('em inglês, nenhum aviso sai em português', () {
    ideLanguage.value = 'en';
    final r = parseFormSpec(_resposta, formName: 'Form2');
    expect(r.warnings.length, greaterThanOrEqualTo(8), reason: r.warnings.join('\n'));
    for (final w in r.warnings) {
      expect(_pt.hasMatch(w.split('\n').first), isFalse, reason: w);
    }
    final todos = r.warnings.join('\n');
    expect(todos, contains('Type "TTextField" does not exist in DartRAD'));
    expect(todos, contains('has no property "Cor"'));
    expect(todos, contains('has no event "OnVoar"'));
  });

  test('em português, os avisos ficam como estavam', () {
    ideLanguage.value = 'pt';
    final w = parseFormSpec(_resposta, formName: 'Form2').warnings.join('\n');
    expect(w, contains('Tipo "TTextField" não existe no DartRAD'));
    expect(w, contains('não tem a propriedade "Cor"'));
    expect(w, contains('não tem o evento "OnVoar"'));
  });
}
