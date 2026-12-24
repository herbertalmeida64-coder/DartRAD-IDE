// m5-ide-1-3-63: o IDE avisa quando as ações do rodapé persistente (TFlowPanel com Footer) não cabem na
// janela escolhida (a Width e a Height do formulário). O Scaffold põe as ações numa linha se couberem e, se
// não, numa coluna que passa por baixo do ecrã (rodapé B, cbe85d9c: a 400×1000 a última começa em y=1056).
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/footer_check.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

({double width, double height}) _acao([double width = 120, double height = 48]) => (width: width, height: height);

void main() {
  group('footerActionsOffscreen', () {
    final cinco = [for (var i = 0; i < 5; i++) _acao()];

    test('a 400 de largura cinco ações de 120 passam a coluna e as três últimas ficam fora de 1000 de altura', () {
      // Reserva 48 + 16 + 1 = 65: o corpo acaba em 935, as ações começam em 943, 991, 1039, 1087 e 1135.
      expect(footerActionsOffscreen(actions: cinco, windowWidth: 400, windowHeight: 1000), 3);
    });

    test('a 1280 cabem numa linha e nenhuma fica fora', () {
      expect(footerActionsOffscreen(actions: cinco, windowWidth: 1280, windowHeight: 900), 0);
    });

    test('o limite da linha: ações mais 8 de intervalo cabem em largura menos 16; menos um píxel já é coluna', () {
      final tres = [_acao(100), _acao(100), _acao(100)];
      // 300 + 2 × 8 = 316, e a janela tem de dar 316 + 16 = 332.
      expect(footerActionsOffscreen(actions: tres, windowWidth: 332, windowHeight: 100), 0);
      expect(footerActionsOffscreen(actions: tres, windowWidth: 331, windowHeight: 100), greaterThan(0));
    });

    test('sem ações, ou com uma só mais larga do que a janela, não há nada fora', () {
      expect(footerActionsOffscreen(actions: const [], windowWidth: 400, windowHeight: 1000), 0);
      expect(footerActionsOffscreen(actions: [_acao(900)], windowWidth: 400, windowHeight: 1000), 0);
    });

    test('com mais ações a coluna sai mais; números que não são finitos não avisam', () {
      final sete = [for (var i = 0; i < 7; i++) _acao()];
      expect(footerActionsOffscreen(actions: sete, windowWidth: 400, windowHeight: 1000), 5);
      expect(footerActionsOffscreen(actions: cinco, windowWidth: double.nan, windowHeight: 1000), 0);
      expect(footerActionsOffscreen(actions: cinco, windowWidth: 400, windowHeight: double.infinity), 0);
    });
  });

  group('o aviso do controlador', () {
    late StudioController ctl;
    late CompModel form;
    late CompModel panel;

    setUp(() {
      ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
      addTearDown(ctl.dispose);
      form = newFormModel('Form1');
      ctl.loadInMemory(RadProject(dir: '.', name: 'T', forms: ['Form1'], mainForm: 'Form1'),
          [(root: form, code: initialUserUnit('Form1'))]);
      panel = ctl.addComponent('TFlowPanel', form, Offset.zero)!;
      for (var i = 0; i < 5; i++) {
        final b = ctl.addComponent('TButton', panel, Offset.zero)!;
        ctl.setProp(b, b.meta.prop('Width')!, 120);
        ctl.setProp(b, b.meta.prop('Height')!, 48);
      }
      ctl.setProp(form, form.meta.prop('Width')!, 400);
      ctl.setProp(form, form.meta.prop('Height')!, 1000);
    });

    List<String> avisos() => [
      for (final m in ctl.messages)
        if (m.kind == MsgKind.warning && m.text.contains('rodapé')) m.text,
    ];

    test('sem Footer não há aviso', () {
      expect(avisos(), isEmpty);
    });

    test('ligar o Footer a 400×1000 avisa quantas ações ficam fora e a janela; repetir o mesmo não repete o aviso', () {
      ctl.setProp(panel, panel.meta.prop('Footer')!, 'ffEnd');
      expect(avisos(), hasLength(1));
      expect(avisos().single, contains('3'));
      expect(avisos().single, contains('400×1000'));
      ctl.setProp(form, form.meta.prop('Caption')!, 'Outro título');
      expect(avisos(), hasLength(1), reason: 'o mesmo problema não se avisa outra vez');
    });

    test('alargar a janela tira o problema e deixa de avisar; voltar a estreitá-la avisa de novo', () {
      ctl.setProp(panel, panel.meta.prop('Footer')!, 'ffEnd');
      expect(avisos(), hasLength(1));
      ctl.setProp(form, form.meta.prop('Width')!, 1280);
      expect(avisos(), hasLength(1));
      ctl.setProp(form, form.meta.prop('Width')!, 400);
      expect(avisos(), hasLength(2));
    });

    test('num formulário que não é Material o rodapé não está ativo e não avisa', () {
      ctl.setProp(form, form.meta.prop('PageStyle')!, 'psCupertino');
      ctl.setProp(panel, panel.meta.prop('Footer')!, 'ffEnd');
      expect(avisos(), isEmpty);
    });

    test('uma ação escondida (Visible falso) não conta: avisa pelas que ficam visíveis', () {
      ctl.setProp(panel, panel.meta.prop('Footer')!, 'ffEnd');
      expect(avisos().single, contains('3'));
      // Esconder a 2.ª ação deixa 4 visíveis (504 > 384: coluna; começam em 943, 991, 1039, 1087): 2 fora, aviso novo.
      final b = panel.children;
      ctl.setProp(b[1], b[1].meta.prop('Visible')!, false);
      expect(avisos(), hasLength(2));
      expect(avisos().last, contains('Rodapé: 2 ações'));
      // Com 3 visíveis (360 + 16 = 376 <= 384) cabem numa linha: já nada fica fora e não há aviso novo.
      ctl.setProp(b[2], b[2].meta.prop('Visible')!, false);
      expect(avisos(), hasLength(2), reason: 'com 3 ações visíveis já nada fica fora, e não se avisa');
    });
  });
}
