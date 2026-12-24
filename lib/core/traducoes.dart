// As versões por língua dos textos da app, no designer (m4-importador-1-1-8).
//
// No .rform, o texto de uma propriedade traduzível fica na língua do desenho (`"Caption": "Clientes"`)
// e cada versão ao lado, com a língua no nome (`"Caption@en": "Customers"`). Os textos do código vão
// num TTextos, com Items em linhas `texto=tradução`. O runtime e o codegen são do Produto; aqui fica o
// que o inspetor e o editor do TTextos precisam. Dart puro.
import 'meta.dart';
import 'model.dart';

/// A chave da versão de [prop] na língua [lang] (`Caption` + `en` → `Caption@en`).
String versionKey(String prop, String lang) => '$prop@$lang';

/// Uma língua aceite numa versão: o código ISO de duas ou três letras minúsculas, com região
/// opcional (`en`, `pt`, `pt_BR`).
final languageCode = RegExp(r'^[a-z]{2,3}(_[A-Z]{2})?$');

/// As línguas que já têm versões em [root] e nos componentes dentro dele, por ordem.
List<String> languagesIn(CompModel root) {
  final out = <String>{};
  for (final c in [root, ...root.descendants]) {
    for (final k in c.props.keys) {
      final at = k.indexOf('@');
      if (at > 0 && isTranslatable(k.substring(0, at))) out.add(k.substring(at + 1));
    }
    if (c.type == 'TTextos') {
      final lang = c.prop('Lang');
      if (lang is String && languageCode.hasMatch(lang)) out.add(lang);
    }
  }
  return out.toList()..sort();
}

/// As versões de [prop] em [c] (língua → texto), sem a da língua do desenho.
Map<String, String> versionsOf(CompModel c, String prop) => {
  for (final e in c.props.entries)
    if (e.key.startsWith('$prop@') && e.value is String) e.key.substring(prop.length + 1): e.value! as String,
};

/// Uma linha dos Items de um TTextos: o texto do código e a tradução.
typedef TextItem = ({String text, String translation});

/// Os Items de um TTextos em pares (`texto=tradução`; a primeira `=` separa, por isso a tradução pode
/// ter `=`). Uma linha sem `=` é um texto ainda sem tradução.
List<TextItem> parseTextItems(List<String> lines) => [
  for (final l in lines)
    if (l.trim().isNotEmpty)
      switch (l.indexOf('=')) {
        -1 => (text: l, translation: ''),
        final i => (text: l.substring(0, i), translation: l.substring(i + 1)),
      },
];

/// Os pares de volta em linhas `texto=tradução`, sem as linhas sem texto.
List<String> formatTextItems(List<TextItem> items) => [
  for (final e in items)
    if (e.text.trim().isNotEmpty) '${e.text}=${e.translation}',
];

/// O que fica mal no par [index] (em português; o IDE passa-o pelo tr()): um texto com `=` (a
/// tradução começaria a meio) ou repetido. Null se está bem.
String? textItemProblem(List<TextItem> items, int index) {
  final t = items[index].text;
  if (t.contains('=')) return 'O texto não pode ter "=": é o que separa o texto da tradução.';
  for (var i = 0; i < index; i++) {
    if (items[i].text == t && t.trim().isNotEmpty) return 'Este texto já está numa linha acima.';
  }
  return null;
}
