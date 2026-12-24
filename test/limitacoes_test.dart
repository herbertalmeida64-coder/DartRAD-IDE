// Limitações da 1.1 (história m1-candidata-4; a lista passou à da 1.1 a 08/12): a secção do README e a página
// da Ajuda (F1) dizem as mesmas limitações, as da lista da 1.1, e o README já não fala das da versão anterior.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Cada limitação da 1.1 e um padrão que a reconhece (sem contar maiúsculas).
final _limits = <String, RegExp>{
  'depuração só no Windows': RegExp(r'depura[çc][ãa]o[\s\S]{0,80}s[óo] no Windows', caseSensitive: false),
  'Code Insight só do DartRAD': RegExp(r'Code Insight[\s\S]{0,120}DartRAD', caseSensitive: false),
  'assistente só vê o projeto aberto': RegExp(r'assistente[\s\S]{0,80}projeto aberto', caseSensitive: false),
  'não visto em telemóvel': RegExp(r'n[ãa]o visto num telem[óo]vel', caseSensitive: false),
  'moldura dos campos': RegExp(r'moldura[\s\S]{0,80}campos|campos[\s\S]{0,80}moldura', caseSensitive: false),
  'campos de texto sem as medidas do Material 3': RegExp(
    r'campos de texto[\s\S]{0,80}medidas do Material 3',
    caseSensitive: false,
  ),
  'botão de menu na barra': RegExp(r'bot[ãa]o de menu[\s\S]{0,120}barra', caseSensitive: false),
  'cor do ícone no TListTile': RegExp(r'cor do [íi]cone[\s\S]{0,80}TListTile', caseSensitive: false),
  'cartões 8 px mais estreitos numa coluna centrada': RegExp(
    r'cart[õo]es[\s\S]{0,120}coluna centrada[\s\S]{0,120}8 px',
    caseSensitive: false,
  ),
  'exceções de fidelidade': RegExp(r'exce[çc][õo]es de fidelidade', caseSensitive: false),
  'imagens da internet no designer (espaço reservado)': RegExp(
    r'imagens da internet no designer[\s\S]{0,200}espa[çc]o reservado',
    caseSensitive: false,
  ),
};

/// As limitações da 1.0 que deixaram de o ser (m4-importador-1-1-10, 1-1-11 e 1-1-12): já não
/// aparecem nem no README nem na Ajuda.
final _solved = <String, RegExp>{
  'borda dos cartões pelo tema': RegExp(r'borda[\s\S]{0,80}cart[õo]es[\s\S]{0,120}tema', caseSensitive: false),
  'ícone dos botões com ícone à esquerda': RegExp(r'TextButton\.icon[\s\S]{0,160}[íi]cone', caseSensitive: false),
  'titleMedium a negrito': RegExp(r'titleMedium[\s\S]{0,120}negrito', caseSensitive: false),
  // A 1.1 tem depurador (Executar ▸ Depurar, no Windows).
  'sem depurador integrado (usa-se o VS Code)': RegExp(r'sem depurador integrado', caseSensitive: false),
};

/// Os itens de uma lista em Markdown (cada um começa por "- "), para cada padrão casar dentro de um só.
List<String> _items(String text) => text.replaceAll('\r\n', '\n').split(RegExp(r'\n- ')).skip(1).toList();

/// Se algum item de [text] tem a limitação [rx].
bool _has(String text, RegExp rx) => _items(text).any(rx.hasMatch);

/// A secção "## Limitações da 1.1" do README (até à secção seguinte ou ao fim).
String _readmeSection() {
  final readme = File('README.pt.md').readAsStringSync().replaceAll('\r\n', '\n');
  final start = readme.indexOf('\n## Limitações da 1.1\n');
  expect(start, greaterThanOrEqualTo(0), reason: 'falta a secção "## Limitações da 1.1" no README');
  final next = readme.indexOf('\n## ', start + 1);
  return readme.substring(start, next < 0 ? readme.length : next);
}

void main() {
  test('o README tem a secção "Limitações da 1.1" no lugar da antiga', () {
    final readme = File('README.pt.md').readAsStringSync();
    expect(readme, isNot(contains('## Limitações conhecidas')));
    expect(readme.split('\n').take(4).join('\n'), contains('English: [README.md](README.md)'));
    final section = _readmeSection();
    expect(RegExp(r'\b0\.[45]\b').hasMatch(section), isFalse, reason: 'ainda fala da 0.4 ou da 0.5');
    expect(section, contains('Docs/ajuda/limitacoes.md'), reason: 'aponta para a página da Ajuda');
  });

  test('a fidelidade diz-se com a verdade: em quantos ecrãs do banco foi medida, nunca "todos"', () {
    // Só os ecrãs de projetos de terceiros contam (os casos reduzidos do banco não entram em números públicos).
    final measured = RegExp(
      r'fidelidade medida em \d+ de \d+ ecr[ãa]s de projetos de terceiros do banco',
      caseSensitive: false,
    );
    final all = RegExp(r'todos os ecr[ãa]s', caseSensitive: false);
    for (final path in ['README.pt.md', 'Docs/ajuda/limitacoes.md']) {
      final text = File(path).readAsStringSync();
      expect(measured.hasMatch(text), isTrue, reason: '$path: falta "fidelidade medida em N de M ecrãs do banco"');
      expect(all.hasMatch(text), isFalse, reason: '$path: diz "todos os ecrãs"');
    }
  });

  test('a secção do README tem as limitações da lista da 1.1', () {
    final section = _readmeSection();
    for (final MapEntry(key: name, value: rx) in _limits.entries) {
      expect(_has(section, rx), isTrue, reason: 'falta no README: $name');
    }
  });

  test('as limitações resolvidas (borda pelo tema, botões .icon, titleMedium) já não aparecem', () {
    final section = _readmeSection();
    final page = File('Docs/ajuda/limitacoes.md').readAsStringSync();
    for (final MapEntry(key: name, value: rx) in _solved.entries) {
      expect(_has(section, rx), isFalse, reason: 'ainda no README: $name');
      expect(_has(page, rx), isFalse, reason: 'ainda na Ajuda: $name');
    }
  });

  test('a Ajuda (Docs/ajuda/limitacoes.md) tem as mesmas limitações da lista da 1.0 que o README', () {
    final page = File('Docs/ajuda/limitacoes.md').readAsStringSync();
    expect(page, contains('# Limitações da 1.1'));
    // Só os itens da lista contam (a linha das palavras-chave não).
    for (final MapEntry(key: name, value: rx) in _limits.entries) {
      expect(_has(page, rx), isTrue, reason: 'falta na Ajuda: $name');
    }
  });

  // 09/12: o README dizia ainda que mudar o nome de um ficheiro Dart não corrige os import; a Ajuda já dizia
  // que corrige com o Code Insight ligado. Os dois dizem o mesmo, em pt e en.
  test('o README e a Ajuda dizem o mesmo sobre mudar o nome de um ficheiro (corrige com o Code Insight)', () {
    for (final f in ['README.pt.md', 'Docs/ajuda/limitacoes.md']) {
      final t = File(f).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
      expect(t, contains('mudar-lhe o nome só os corrige com o Code Insight ligado'), reason: f);
      expect(t, isNot(contains('mudar o nome ou eliminar um ficheiro Dart não corrige')), reason: f);
    }
    for (final f in ['README.md', 'Docs/ajuda/en/limitacoes.md']) {
      final t = File(f).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');
      expect(t, contains('renaming one only fixes them with'), reason: f);
    }
  });
}
