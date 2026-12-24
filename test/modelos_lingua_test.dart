// Traduções ALTA da 1.2.3 (A5): os modelos de Ficheiro ▸ Novo criam-se na língua do IDE.
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/modelos.dart';
import 'package:dartrad_studio/core/modelos_en.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _textos(CompModel c) => [
      for (final k in const ['Caption', 'Text', 'TextHint', 'Hint', 'Items', 'Lines', 'Title'])
        if (c.props[k] is String) c.props[k] as String else if (c.props[k] is List) ...(c.props[k] as List).map((e) => '$e'),
      for (final f in c.children) ..._textos(f),
    ];

/// Plicas por linha: um número ímpar (fora de comentários) quer dizer um texto partido.
List<String> _linhasPartidas(String code) => [
      for (final l in code.split('\n'))
        if (!l.trimLeft().startsWith('//') && "'".allMatches(l.replaceAll(r"\'", '')).length.isOdd) l,
    ];

void main() {
  test('em português os modelos ficam como eram', () {
    for (final t in projectTemplates) {
      final a = t.build(), b = formsNaLingua(t.build(), 'pt');
      expect([for (final f in b) f.code], [for (final f in a) f.code]);
      expect([for (final f in b) f.root.toJson()], [for (final f in a) f.root.toJson()]);
      expect(codigoNaLingua(t.files.values.join('\n'), 'pt'), t.files.values.join('\n'));
    }
  });

  test('em inglês os textos dos ecrãs saem em inglês', () {
    final todos = [
      for (final t in projectTemplates)
        for (final f in formsNaLingua(t.build(), 'en')) ..._textos(f.root),
    ];
    expect(todos, containsAll(['Contacts', 'Add to cart', 'Sign in', 'Orders', 'Settings']));
    for (final pt in ['Novo contacto', 'Adicionar ao carrinho', 'Terminar sessão', 'Últimas encomendas', 'Definições']) {
      expect(todos, isNot(contains(pt)));
    }
  });

  test('em inglês o código e os ficheiros de apoio não ficam com textos partidos', () {
    for (final t in projectTemplates) {
      for (final f in formsNaLingua(t.build(), 'en')) {
        expect(_linhasPartidas(f.code), isEmpty, reason: '${t.id}/${f.root.name}');
        expect(f.code, isNot(contains('Unidade do formulário')));
      }
      for (final e in t.files.entries) {
        expect(_linhasPartidas(codigoNaLingua(e.value, 'en')), _linhasPartidas(e.value), reason: e.key);
      }
    }
  });

  test('os nomes dos componentes e dos eventos não mudam', () {
    for (final t in projectTemplates) {
      final a = t.build(), b = formsNaLingua(t.build(), 'en');
      for (var i = 0; i < a.length; i++) {
        expect(b[i].root.name, a[i].root.name);
        expect(b[i].root.events, a[i].root.events);
      }
    }
  });

  test('o título do modelo sai em inglês', () {
    expect(textoNaLingua('Área reservada', 'en'), 'Members area');
    expect(textoNaLingua('Área reservada', 'pt'), 'Área reservada');
  });
}
