// m5-ide-1-2-12, itens 2 e 3 do parecer C2: o esquema do «Novo formulário a partir de descrição» tem um ramo por
// tipo com as propriedades desse tipo (o 9B pôs Label num TEdit), os erros vêm localizados e há uma repetição, no
// máximo, com eles; se falhar outra vez, mostra-se o rascunho sem o criar.
import 'package:dartrad_studio/assistant/anthropic_client.dart' show CancelToken;
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/ui/form_description_dialog.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

List<Map> _branches(Map<String, Object?> schema) =>
    (((schema[r'$defs'] as Map)['componente'] as Map)['oneOf'] as List).cast<Map>();

Map _branch(Map<String, Object?> schema, String type) => _branches(schema).firstWhere(
  (b) => (((b['properties'] as Map)['tipo'] as Map)['enum'] as List).first == type,
);

List<Object?> _propNames(Map branch) =>
    (((((branch['properties'] as Map)['propriedades'] as Map)['items'] as Map)['properties'] as Map)['nome']
            as Map)['enum']
        as List;

const _labelNoEdit = '''
{"caption": "Contacto", "componentes": [
  {"tipo": "TEdit", "nome": "EditNome", "propriedades": {"Label": "Nome", "TextHint": "O seu nome"}},
  {"tipo": "TComboBox", "nome": "ComboTipo", "propriedades": {"Label": "Tipo", "Items": ["A", "B"]}},
  {"tipo": "TCoisa", "nome": "X", "propriedades": {}}
], "eventos": []}''';

const _certo = '''
{"caption": "Contacto", "componentes": [
  {"tipo": "TEdit", "nome": "EditNome", "propriedades": {"LabelText": "Nome"}}
], "eventos": []}''';

void main() {
  group('o esquema por tipo', () {
    test('um ramo por tipo, cada um só com as propriedades do seu tipo', () {
      final s = formSpecSchema(types: ['TEdit', 'TComboBox']);
      expect(_branches(s), hasLength(2));
      final edit = _propNames(_branch(s, 'TEdit'));
      expect(edit, containsAll(['LabelText', 'TextHint', 'Align', 'Font.Size']));
      expect(edit, isNot(contains('Label')), reason: 'o TEdit não tem Label (o erro do 9B)');
      expect(_propNames(_branch(s, 'TComboBox')), contains('Label'));
      final b = _branch(s, 'TEdit');
      expect(b['additionalProperties'], isFalse);
      expect(b['required'], unorderedEquals(['tipo', 'nome', 'propriedades', 'filhos']));
      expect((((b['properties'] as Map)['filhos'] as Map)['items'] as Map)[r'$ref'], r'#/$defs/componente');
    });

    test('os filhos fixos dos pares têm ramo próprio; sem seleção, todos os tipos', () {
      final s = formSpecSchema(types: ['TPageControl']);
      expect(_propNames(_branch(s, 'TTabSheet')), contains('Caption'));
      expect(_branches(formSpecSchema()).length, greaterThan(20));
    });
  });

  group('os erros localizados', () {
    test('propriedade e tipo que não existem são erros; com o componente, o tipo e as que há', () {
      final r = parseFormSpec(_labelNoEdit, formName: 'Form2');
      expect(r.errors, hasLength(2));
      expect(r.errors.first, contains('EditNome (TEdit)'));
      expect(r.errors.first, contains('"Label"'));
      expect(r.errors.first, contains('LabelText'), reason: 'diz as propriedades que o tipo tem');
      expect(r.errors.last, contains('TCoisa'));
      expect(r.warnings, containsAll(r.errors), reason: 'os erros também são avisos');
      expect(parseFormSpec(_certo, formName: 'Form2').errors, isEmpty);
    });

    test('o pedido da repetição leva os erros e a resposta anterior, e a descrição lê-se na mesma', () {
      final user = formSpecUserPrompt('um contacto com nome', 'Form2');
      final again = formSpecRetryPrompt(user, _labelNoEdit, ['EditNome (TEdit): erro']);
      expect(again, startsWith(user));
      expect(again, contains('EditNome (TEdit): erro'));
      expect(again, contains('"TCoisa"'));
      expect(formSpecDescription(again), 'um contacto com nome');
    });
  });

  group('a repetição no diálogo', () {
    Future<List<String>> run(WidgetTester tester, List<String> answers) async {
      final users = <String>[];
      Future<String> gen(String system, String user, {void Function(String)? onText, CancelToken? cancel}) async {
        users.add(user);
        return answers[users.length - 1];
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: Scaffold(
            body: FormFromDescriptionDialog(
              defaultName: 'Form2',
              existing: const [],
              engine: 'LaLa',
              generate: gen,
              initialDescription: 'um contacto com nome',
              generateNow: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return users;
    }

    testWidgets('com erros, repete uma vez com eles; certo à segunda, fica pronto a criar', (tester) async {
      final users = await run(tester, [_labelNoEdit, _certo]);
      expect(users, hasLength(2));
      expect(users[1], contains('EditNome (TEdit)'));
      expect(find.byKey(const ValueKey('rascunho-com-erros')), findsNothing);
      expect(find.text('Criar formulário'), findsOneWidget);
    });

    testWidgets('JSON que não se lê também conta para a repetição', (tester) async {
      final users = await run(tester, ['não sei', _certo]);
      expect(users, hasLength(2));
      expect(users[1], contains('JSON'));
    });

    testWidgets('errado duas vezes: não repete mais e mostra o rascunho sem o criar', (tester) async {
      final users = await run(tester, [_labelNoEdit, _labelNoEdit, _certo]);
      expect(users, hasLength(2));
      expect(find.byKey(const ValueKey('rascunho-com-erros')), findsOneWidget);
      expect(find.text('Criar formulário'), findsNothing);
      expect(find.text('Criar o rascunho'), findsOneWidget);
    });
  });
}
