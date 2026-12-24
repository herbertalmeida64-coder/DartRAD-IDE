// m4-importador-1-2-29 (contributo do Produto): os atalhos de ponto do Dart 3.10 (`const .only(top: 50)`, `.all(8)`,
// `.symmetric(…)`) têm de dar o MESMO desenho que a forma escrita por extenso (`const EdgeInsets.only(top: 50)`).
// Hoje o `_call` (flutter_import.dart) só vê InstanceCreationExpression/MethodInvocation, não o
// DotShorthandConstructorInvocation, e o `padding()` devolve null: o ecrã fica com a margem de omissão (8) em vez de
// 50 (FormPopupMenuApp3 do material_ui_example: y −42; 132 de 295 ficheiros do exemplo usam atalhos).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

String _src(String body) =>
    '''
import 'package:flutter/material.dart';

class Atalhos extends StatelessWidget {
  const Atalhos({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: $body,
    );
  }
}
''';

/// O desenho do ecrã de [body] (tipos, nomes e props dos descendentes), para comparar duas escritas da mesma coisa.
List<String> _drawing(String body) {
  final s = importFlutterSource(_src(body)).screens.single;
  return [for (final c in s.form.descendants) '${c.type} ${c.name} ${c.props}'];
}

/// Todos os valores numéricos das props de [body] (para provar que o 50 chegou ao desenho).
Set<num> _numbers(String body) => {
  for (final CompModel c in importFlutterSource(_src(body)).screens.single.form.descendants)
    for (final v in c.props.values)
      if (v is num) v,
};

void main() {
  group('os atalhos de ponto dão o mesmo desenho que a forma por extenso', () {
    test('padding: const .only(top: 50) dá 50, não 8', () {
      const explicit = '''SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 50),
          child: Text('x'),
        ),
      )''';
      const shorthand = '''SafeArea(
        child: Padding(
          padding: const .only(top: 50),
          child: Text('x'),
        ),
      )''';
      expect(_numbers(explicit), contains(50), reason: 'a forma por extenso chega ao desenho');
      expect(_numbers(shorthand), contains(50));
      expect(_drawing(shorthand), _drawing(explicit));
    });

    test('padding: .all(12), .symmetric(horizontal: 12) e .fromLTRB(…)', () {
      for (final (extenso, atalho) in [
        ('EdgeInsets.all(12)', '.all(12)'),
        ('EdgeInsets.symmetric(horizontal: 12, vertical: 4)', '.symmetric(horizontal: 12, vertical: 4)'),
        ('EdgeInsets.fromLTRB(4, 12, 4, 4)', '.fromLTRB(4, 12, 4, 4)'),
      ]) {
        final a = 'Padding(padding: const $extenso, child: Text(\'x\'))';
        final b = 'Padding(padding: const $atalho, child: Text(\'x\'))';
        expect(_drawing(b), _drawing(a), reason: atalho);
      }
    });

    // (era o `margin:` de um Container, que nenhuma das formas lê: passava pela razão errada; o
    // Card lê a margem, no _cardMargin. A lacuna do Container tem história própria.)
    test('margin: de um Card, sem const', () {
      const a = "Card(margin: EdgeInsets.only(left: 24), child: Text('x'))";
      const b = "Card(margin: .only(left: 24), child: Text('x'))";
      expect(_numbers(a), contains(24), reason: 'a forma por extenso chega ao desenho');
      expect(_numbers(b), contains(24));
      expect(_drawing(b), _drawing(a));
    });

    test('BorderRadius.circular no atalho: borderRadius: .circular(12)', () {
      const a = "Container(decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(12)), child: Text('x'))";
      const b = "Container(decoration: BoxDecoration(color: Colors.blue, borderRadius: .circular(12)), child: Text('x'))";
      expect(_drawing(b), _drawing(a));
    });
  });
}
