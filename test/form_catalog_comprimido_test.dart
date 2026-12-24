// m5-ide-1-3-66. O catálogo do assistente encolhe sem perder informação: as propriedades que 42 componentes
// repetem (a letra além do tamanho e da cor) e as 7 dos contentores de fluxo passam a uma regra única, com a lista
// explícita dos tipos (como já se fazia com o gradiente da caixa). O pedido inteiro fica abaixo de 18 000.
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:flutter_test/flutter_test.dart';

const _pages = {'Standard', 'Additional', 'Layout', 'Data'};
const _fontExtra = ['Font.Weight', 'Font.LineHeight', 'Font.LetterSpacing'];
const _flowGroup = [
  'Gap',
  'Padding',
  'PaddingVertical',
  'PaddingTop',
  'PaddingBottom',
  'AlignItems',
  'MaxContentWidth',
];

/// As propriedades da linha de um tipo, uma a uma (os enumerados com os valores): a comparação é por propriedade
/// inteira, não por texto (Gap está dentro de RunGap, Padding dentro de ContentPadding).
Set<String> _props(String catalog, String type) {
  final line = _line(catalog, type);
  final body = line.substring(line.indexOf(': ') + 2).split(' | ').first;
  return body.split(', ').toSet();
}

String _line(String catalog, String type) =>
    catalog.split('\n').firstWhere((l) => l.startsWith('$type:') || l.startsWith('$type ['));

/// A regra de um grupo: a linha que começa por [intro]; os tipos vão no primeiro parêntese.
String? _rule(String catalog, String intro) {
  for (final l in catalog.split('\n')) {
    if (l.startsWith(intro)) return l;
  }
  return null;
}

List<String> _typesOf(String rule) =>
    RegExp(r'\(([^)]*)\) têm também').firstMatch(rule)!.group(1)!.split(', ');

bool _hasAll(CompMeta c, List<String> keys) =>
    keys.every((k) => c.props.any((p) => p.key == k && !p.designOnly));

/// A propriedade como aparece no catálogo (os enumerados com os valores).
String _text(CompMeta c, String key) {
  final p = c.props.firstWhere((p) => p.key == key);
  return p.type == PType.enumeration ? '$key(${radEnumNames[p.enumType]!.join('|')})' : key;
}

void main() {
  final comps = [for (final c in radComponents) if (_pages.contains(c.page)) c];

  test('o pedido com o catálogo inteiro fica abaixo de 18 000 caracteres, nos dois pedidos', () {
    expect(formSpecSystemPrompt().length, lessThanOrEqualTo(18000));
    expect(formSpecSystemPrompt(pares: true).length, lessThanOrEqualTo(18000));
  });

  for (final (name, intro, keys) in [
    ('a letra', 'Os componentes com letra', _fontExtra),
    ('os contentores de fluxo', 'Os contentores de fluxo', _flowGroup),
  ]) {
    test('$name: a regra lista os tipos e as propriedades e as linhas deixam de as repetir', () {
      final catalog = formSpecCatalog();
      final rule = _rule(catalog, intro);
      expect(rule, isNotNull);
      final members = [for (final c in comps) if (_hasAll(c, keys)) c];
      expect(members, isNotEmpty);
      expect(_typesOf(rule!), [for (final c in members) c.type]);
      for (final k in keys) {
        expect(rule, contains(_text(members.first, k)), reason: k);
      }
      for (final c in members) {
        for (final k in keys) {
          expect(_props(catalog, c.type).contains(_text(c, k)), isFalse, reason: '${c.type} $k');
        }
      }
      // Um componente que só tem parte do grupo conserva essas propriedades na sua linha.
      for (final c in comps.where((c) => !_hasAll(c, keys))) {
        for (final k in keys.where((k) => c.props.any((p) => p.key == k && !p.designOnly))) {
          expect(_props(catalog, c.type).any((t) => t == k || t.startsWith('$k(') || t == '$k[]'), isTrue, reason: '${c.type} $k');
        }
      }
    });
  }

  test('com a seleção, a regra só traz os tipos pedidos e some quando nenhum é do grupo', () {
    final letra = comps.firstWhere((c) => _hasAll(c, _fontExtra)).type;
    final some = formSpecCatalog(only: [letra, 'TMainMenu']);
    expect(_typesOf(_rule(some, 'Os componentes com letra')!), [letra]);
    expect(_rule(formSpecCatalog(only: ['TMainMenu']), 'Os componentes com letra'), isNull);
    expect(_rule(formSpecCatalog(only: ['TMainMenu']), 'Os contentores de fluxo'), isNull);
  });

  test('o catálogo inteiro deixa de passar o gatilho da nuvem', () {
    expect(formCatalogTooBigForCloud(), isFalse);
  });
}
