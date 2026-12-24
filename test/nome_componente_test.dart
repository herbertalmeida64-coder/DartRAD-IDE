// lala-1-2-2: o nome livre de um componente (uniqueComponentName), função pura de lib/core sem Flutter,
// e o parseFormSpec com nomes reservados, repetidos e membros do TForm.
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/assistant/form_from_description.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/nome_componente.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('uniqueComponentName', () {
    test('um nome livre fica como veio (sem espaços à volta)', () {
      final r = uniqueComponentName(' EditNome ', 'Edit', const {'form1'});
      expect(r.name, 'EditNome');
      expect(r.replaced, isFalse);
    });

    test('uma palavra reservada do Dart troca-se pelo base com o primeiro número livre', () {
      final r = uniqueComponentName('Switch', 'Switch', const {'form1'});
      expect(r.name, 'Switch1');
      expect(r.replaced, isTrue);
    });

    test('um nome já usado (sem olhar a maiúsculas) troca-se e salta os números ocupados', () {
      final r = uniqueComponentName('Title', 'Label', const {'form1', 'title', 'label1'});
      expect(r.name, 'Label2');
      expect(r.replaced, isTrue);
    });

    test('um membro do TForm troca-se', () {
      final r = uniqueComponentName('Caption', 'Label', const {'form1'});
      expect(r.name, 'Label1');
      expect(r.replaced, isTrue);
    });

    test('um nome que não é identificador troca-se; vazio também, mas não conta como trocado', () {
      expect(uniqueComponentName('2 botões', 'Button', const {}).name, 'Button1');
      final vazio = uniqueComponentName('', 'TabSheet', const {});
      expect(vazio.name, 'TabSheet1');
      expect(vazio.replaced, isFalse);
    });

    test('não mexe no conjunto dos nomes usados', () {
      final used = <String>{'form1'};
      uniqueComponentName('Switch', 'Switch', used);
      expect(used, {'form1'});
    });
  });

  group('parseFormSpec com nomes reservados e repetidos', () {
    const spec = '''
{
  "caption": "Teste",
  "componentes": [
    {"tipo": "TSwitch", "nome": "Switch"},
    {"tipo": "TLabel", "nome": "Title", "propriedades": {"Caption": "Um"}},
    {"tipo": "TLabel", "nome": "Title", "propriedades": {"Caption": "Dois"}},
    {"tipo": "TLabel", "nome": "Caption", "propriedades": {"Caption": "Três"}}
  ],
  "eventos": [
    {"componente": "Switch", "evento": "OnClick"}
  ]
}''';

    test('«Switch» fica Switch1 e o campo compila', () {
      final r = parseFormSpec(spec, formName: 'Form1');
      expect(r.root.find('Switch1')?.type, 'TSwitch');
      final base = generateFormBase(r.root);
      expect(base, isNot(contains(' switch;')));
      expect(base, contains('switch1'));
      expect(parseString(content: base, throwIfDiagnostics: false).errors, isEmpty);
      expect(parseString(content: r.code, throwIfDiagnostics: false).errors, isEmpty);
    });

    test('o segundo «Title» e o membro «Caption» trocam-se, com um aviso por nome trocado', () {
      final r = parseFormSpec(spec, formName: 'Form1');
      // Sem Align, o _layout põe os componentes soltos num TScrollBox «ScrollCorpo».
      final corpo = r.root.find('ScrollCorpo');
      expect(corpo?.type, 'TScrollBox');
      expect([for (final c in corpo!.children) c.name], ['Switch1', 'Title', 'Label1', 'Label2']);
      for (final n in ['Switch', 'Title', 'Caption']) {
        expect(r.warnings.where((w) => w == 'Nome "$n" inválido ou repetido: trocado.'), hasLength(1), reason: n);
      }
    });

    test('um evento para o nome antigo fica com «esse componente não existe»', () {
      final r = parseFormSpec(spec, formName: 'Form1');
      expect(r.warnings, contains('Evento OnClick de "Switch": esse componente não existe.'));
      expect(r.root.find('Switch1')!.events, isEmpty);
    });
  });
}
