// Traduções ALTA da 1.2.3 (A2): o projeto de exemplo e a galeria criam-se na língua do IDE.
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> _textos(CompModel c) => [
      for (final k in const ['Caption', 'Text', 'TextHint'])
        if (c.props[k] is String && (c.props[k] as String).isNotEmpty) c.props[k] as String,
      for (final k in const ['Items', 'Lines'])
        if (c.props[k] is List) ...(c.props[k] as List).map((e) => '$e'),
      for (final f in c.children) ..._textos(f),
    ];

void main() {
  test('em português o exemplo fica como era', () {
    final t = _textos(sampleForm('pt'));
    expect(t, containsAll(['Olá DartRAD', 'Olá, DartRAD!', 'Cumprimentar', '&Ficheiro', 'Escreve o teu nome']));
    expect(sampleCodeFor('pt'), contains("'Escreve primeiro o teu nome.'"));
    expect(sampleForm().toJson(), sampleForm('pt').toJson());
  });

  test('em inglês o exemplo sai em inglês', () {
    final t = _textos(sampleForm('en'));
    expect(t, containsAll(['Hello DartRAD', 'Hello, DartRAD!', 'Greet', '&File', 'Type your name']));
    for (final pt in ['Cumprimentar', '&Ficheiro', '&Ajuda', 'Em maiúsculas', 'Limpar histórico', 'Como te chamas?']) {
      expect(t, isNot(contains(pt)));
    }
    final code = sampleCodeFor('en');
    expect(code, contains("'Type your name first.'"));
    expect(code, isNot(contains("'Cumprimentar'")));
    expect(code, isNot(contains('carrega em Cumprimentar')));
    expect(code, isNot(contains('cumprimento n.º')));
    // os nomes dos componentes e dos eventos não mudam
    expect(code, contains('btnCumprimentarClick'));
  });

  test('em inglês a galeria sai em inglês', () {
    final t = _textos(galleryForm('en'));
    expect(t, containsAll(['Component gallery', 'Save', 'Cancel']));
    expect(t, isNot(contains('Gravar')));
  });
}
