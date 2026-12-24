// A lista do Code Insight mostra o tipo de cada sugestão (classe, constante, método…) na língua do IDE: em
// inglês saía «classe» e «constante» (11/12, captura do site). Os tipos continuam em português nos dados.
import 'package:dartrad_studio/core/insight.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/code_editor.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _tipos = {
  'método': 'method',
  'propriedade': 'property',
  'variável': 'variable',
  'classe': 'class',
  'enumerado': 'enum',
  'palavra': 'keyword',
  'constante': 'constant',
  'biblioteca': 'library',
  'símbolo': 'symbol',
  'componente': 'component',
  'evento': 'event',
  'parâmetro': 'parameter',
  'rotina': 'routine',
};

/// A lista mostra 9 linhas de cada vez: os tipos vão em grupos que cabem.
Future<void> _lista(WidgetTester t, List<String> tipos) async {
  t.view.physicalSize = const Size(1440, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final code = TextEditingController(text: 'x');
  await t.pumpWidget(MaterialApp(
    theme: ideTheme(),
    home: Scaffold(
      body: SizedBox(
        width: 900,
        height: 600,
        child: CodeEditor(
          controller: code,
          insight: (before, explicit) => (
            items: [for (final (i, k) in tipos.indexed) Member('nome$i', k, 'T')],
            prefix: '',
          ),
        ),
      ),
    ),
  ));
  code.selection = const TextSelection.collapsed(offset: 1);
  await t.pump();
  t.state<CodeEditorState>(find.byType(CodeEditor)).openSuggestions();
  await t.pumpAndSettle();
}

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  final grupos = [_tipos.keys.take(7).toList(), _tipos.keys.skip(7).toList()];
  for (final (g, tipos) in grupos.indexed) {
    testWidgets('em inglês, os tipos da lista saem em inglês (grupo ${g + 1})', (t) async {
      ideLanguage.value = 'en';
      await _lista(t, tipos);
      for (final pt in tipos) {
        expect(find.text(_tipos[pt]!), findsWidgets, reason: '$pt → ${_tipos[pt]}');
        expect(find.text(pt), findsNothing, reason: '«$pt» em português num IDE em inglês');
      }
    });

    testWidgets('em português, ficam como estão (grupo ${g + 1})', (t) async {
      ideLanguage.value = 'pt';
      await _lista(t, tipos);
      for (final pt in tipos) {
        expect(find.text(pt), findsWidgets, reason: pt);
      }
    });
  }
}
