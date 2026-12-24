// m5-ide-1-2-12, item 3 do parecer C2: no painel do LaLa o formulário (as propriedades dos componentes e o código
// da unidade) só entra no pedido quando a pergunta fala dele ou há um componente selecionado. Uma pergunta genérica
// sobre JSON puxou a resposta para o TForm1Base (11/12).
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/painel_contexto.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

CompModel _form() {
  final root = newFormModel('Form1')
    ..children.addAll([
      CompModel(type: 'TEdit', name: 'EditEmail'),
      CompModel(type: 'TButton', name: 'BtnGravar'),
    ]);
  for (final c in root.children) {
    c.parent = root;
  }
  return root;
}

void main() {
  group('quando a pergunta fala do formulário', () {
    final root = _form();
    bool wants(String q, {CompModel? sel}) => panelWantsForm(q, root, sel);

    test('uma pergunta genérica não leva o formulário', () {
      expect(wants('Como leio um ficheiro JSON em Dart?'), isFalse);
      expect(wants('What is a Future in Dart?'), isFalse);
      expect(wants('Dá-me código para ordenar uma lista'), isFalse);
    });

    test('falar do formulário, do ecrã, de um componente ou de um evento leva-o (pt e en)', () {
      expect(wants('O que falta neste formulário?'), isTrue);
      expect(wants('Como ponho o ecrã em duas colunas?'), isTrue);
      expect(wants('Add a field to this screen'), isTrue);
      expect(wants('Que evento uso quando carrego no botão?'), isTrue);
      expect(wants('Which property sets the hint?'), isTrue);
    });

    test('o nome de um componente, inteiro ou em parte, leva-o', () {
      expect(wants('Como valido o email?'), isTrue);
      expect(wants('o que faz o btnGravar?'), isTrue);
      expect(wants('E o Form1?'), isTrue);
      expect(wants('Como edito um JSON?'), isFalse, reason: '«Edit» é o prefixo do tipo, não diz nada');
    });

    test('um componente selecionado leva-o; o próprio formulário selecionado não conta', () {
      expect(wants('Como leio um JSON?', sel: root.children.first), isTrue);
      expect(wants('Como leio um JSON?', sel: root), isFalse);
    });
  });

  group('o pedido do painel', () {
    late StudioController ctl;
    late Assistant a;
    setUp(() {
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      ctl.loadInMemory(RadProject(dir: r'C:\x', name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
        (root: _form(), code: initialUserUnit('Form1')),
      ]);
      a = Assistant(ctl, AssistantSettings());
    });

    test('pergunta genérica: sem as propriedades nem o código; diz qual é o formulário aberto', () {
      final p = a.jarvisPromptFor('Como leio um ficheiro JSON em Dart?', const []);
      expect(p, isNot(contains('[Propriedades dos componentes deste formulário]')));
      expect(p, isNot(contains('[Código de form1.dart]')));
      expect(p, contains('[Formulário aberto]'));
      expect(p, contains('[Pedido]\nComo leio um ficheiro JSON em Dart?'));
    });

    test('pergunta sobre o formulário: com as propriedades e o código', () {
      final p = a.jarvisPromptFor('O que falta neste formulário?', const []);
      expect(p, contains('[Propriedades dos componentes deste formulário]'));
      expect(p, contains('[Código de form1.dart]'));
    });
  });
}
