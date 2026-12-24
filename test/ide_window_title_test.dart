// Título da janela do IDE: o projeto aberto e `*` quando há alterações por gravar.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ide/window_title.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sem projeto, com projeto, com alterações no desenho e no código, depois de gravar', () {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    final titles = <String>[];
    final wt = IdeWindowTitle(ctl, apply: titles.add);
    expect(titles, ['DartRAD IDE']);

    final proj = RadProject(dir: '.', name: 'Loja', forms: ['Form1'], mainForm: 'Form1', style: 'material');
    ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    expect(titles.last, 'Loja - DartRAD IDE');

    // Mudar uma propriedade no inspetor.
    final root = ctl.active!.root;
    ctl.setProp(root, root.meta.prop('Caption')!, 'Vendas');
    expect(titles.last, 'Loja* - DartRAD IDE');
    ctl.active!.markSaved();
    ctl.select(root); // qualquer aviso do controlador
    expect(titles.last, 'Loja - DartRAD IDE');

    // Escrever no editor de código não avisa o controlador: o título muda na mesma.
    ctl.active!.code.text += '\n// nota';
    expect(titles.last, 'Loja* - DartRAD IDE');
    final n = titles.length;
    ctl.active!.code.text += '\n// outra';
    expect(titles.length, n, reason: 'o mesmo título não se manda duas vezes');

    wt.dispose();
    ctl.active!.markSaved();
    ctl.select(null);
    expect(titles.length, n, reason: 'depois do dispose não ouve mais nada');
  });
}
