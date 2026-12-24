// Modo de automação do runtime (--dartrad-drive guiao.json): clica por nome de componente com
// toques verdadeiros, escreve, espera, verifica e tira capturas. Aqui o motor (RadDrive) corre
// dentro dos testes de widgets; a leitura do ficheiro e o código de saída do processo são
// provados com a app verdadeira em tool/verificar_produto.dart --drive.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<String> lines;
  late Map<String, Uint8List> saved;

  setUp(() {
    lines = [];
    saved = {};
  });

  /// Corre o guião [steps] (ou o texto [raw]) sobre o que está no ecrã do teste.
  Future<int> drive(
    WidgetTester tester, {
    Object? steps,
    String? raw,
    Future<String?> Function(double, double)? resize,
  }) => RadDrive(
    script: raw ?? jsonEncode(steps),
    log: lines.add,
    save: (path, png) async => saved[path] = png,
    pause: (d) => tester.pump(d),
    capture: () async => Uint8List.fromList([1, 2, 3]),
    resize: resize,
  ).run();

  /// Um formulário com um botão que conta os cliques num rótulo, uma caixa de texto e uma
  /// caixa de verificação.
  ({TForm form, TButton button, TLabel label, TEdit edit, TCheckBox check}) makeForm([String name = 'Form1']) {
    final f = TForm()
      ..name = name
      ..caption = 'Principal'
      ..width = 400
      ..height = 300;
    final label = f.add(
      TLabel()
        ..name = 'Label1'
        ..caption = '0'
        ..setBounds(10, 10, 200, 20),
    );
    var n = 0;
    final button = f.add(
      TButton()
        ..name = 'Button1'
        ..caption = 'Contar'
        ..setBounds(10, 40, 100, 32),
    );
    button.onClick = (_) => label.caption = '${++n}';
    final edit = f.add(
      TEdit()
        ..name = 'Edit1'
        ..setBounds(10, 90, 200, 40),
    );
    final check = f.add(
      TCheckBox()
        ..name = 'CheckBox1'
        ..caption = 'Aceito'
        ..setBounds(10, 140, 200, 32),
    );
    return (form: f, button: button, label: label, edit: edit, check: check);
  }

  Future<void> show(WidgetTester tester, TForm f) async {
    await tester.pumpWidget(RadApp(title: 'App', form: f));
    await tester.pumpAndSettle();
  }

  test('o main.dart gerado recebe os argumentos e passa-os ao Application.run', () {
    final main = generateMain(RadProject(dir: '.', name: 'X', forms: ['Form1'], mainForm: 'Form1'));
    expect(main, contains('Future<void> main(List<String> args) async {'));
    expect(main, contains('    args: args,'));
  });

  testWidgets('click toca no componente pelo nome e expect lê as propriedades', (tester) async {
    final t = makeForm();
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {'click': 'Button1'},
        {'click': 'button1'},
        {
          'expect': {'Label1.caption': '2', 'Button1.enabled': true, 'Form1.caption': 'Principal'},
        },
        {'click': 'CheckBox1'},
        {
          'expect': {'CheckBox1.checked': true},
        },
      ],
    );
    expect(lines, [
      'ok 1 click Button1',
      'ok 2 click button1',
      'ok 3 expect Label1.caption, Button1.enabled, Form1.caption',
      'ok 4 click CheckBox1',
      'ok 5 expect CheckBox1.checked',
      'FIM ok',
    ]);
    expect(code, 0);
    expect(t.label.caption, '2');
  });

  testWidgets('um botão desligado não se deixa clicar: o passo falha, com captura', (tester) async {
    final t = makeForm();
    t.button.enabled = false;
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {'click': 'Button1'},
        {'click': 'CheckBox1'},
      ],
    );
    expect(code, 1);
    expect(t.label.caption, '0');
    expect(t.check.checked, isFalse, reason: 'para no primeiro passo falhado');
    expect(lines.first, startsWith('FALHOU 1 click Button1: '));
    expect(lines.first, contains('tapado, desligado ou fora do ecrã'));
    expect(lines.last, 'FIM falhou');
    expect(saved.keys, ['falha.png']);
  });

  testWidgets('type escreve na caixa de texto como o teclado (corre o OnChange)', (tester) async {
    final t = makeForm();
    final seen = <String>[];
    t.edit.onChange = (_) => seen.add(t.edit.text);
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {
          'type': {'Edit1': 'Olá, mundo'},
        },
        {
          'expect': {'Edit1.text': 'Olá, mundo'},
        },
        {
          'type': {'Button1': 'x'},
        },
      ],
    );
    expect(seen, ['Olá, mundo']);
    expect(code, 1);
    expect(lines[2], 'FALHOU 3 type Button1: "Button1" não é uma caixa de texto');
  });

  testWidgets('expect que não bate certo diz o esperado e o que lá está', (tester) async {
    final t = makeForm();
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {
          'expect': {'Label1.caption': 'Olá'},
        },
      ],
    );
    expect(code, 1);
    expect(lines.first, 'FALHOU 1 expect Label1.caption: Label1.caption devia ser "Olá", está "0"');
  });

  testWidgets('nome que não existe: a mensagem diz o nome procurado e os formulários abertos', (tester) async {
    final t = makeForm();
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {'click': 'Botao9'},
      ],
    );
    expect(code, 1);
    expect(lines.first, 'FALHOU 1 click Botao9: não encontro "Botao9"; formulários abertos: Form1');
  });

  testWidgets('sem qualificar vale o formulário de cima; Form1.Button1 chega ao de baixo pelo nome', (tester) async {
    final a = makeForm();
    final b = makeForm('Form2');
    await show(tester, a.form);
    b.form.show();
    await tester.pumpAndSettle();

    final code = await drive(
      tester,
      steps: [
        {'click': 'Button1'},
        {
          'expect': {'Form2.Label1.caption': '1', 'Form1.Label1.caption': '0', 'Label1.caption': '1'},
        },
        // O de baixo existe, mas está tapado pelo Form2: o toque não lhe chega.
        {'click': 'Form1.Button1'},
      ],
    );
    expect(code, 1);
    expect(b.label.caption, '1');
    expect(a.label.caption, '0');
    expect(lines[2], startsWith('FALHOU 3 click Form1.Button1: '));
  });

  testWidgets('waitFor espera que o componente apareça; passado o limite, falha', (tester) async {
    final t = makeForm();
    t.check.visible = false;
    t.button.onClick = (_) => Future<void>.delayed(const Duration(milliseconds: 700), () => t.check.visible = true);
    await show(tester, t.form);
    var code = await drive(
      tester,
      steps: [
        {'click': 'Button1'},
        {'waitFor': 'CheckBox1'},
        {'click': 'CheckBox1'},
      ],
    );
    expect(code, 0);
    expect(t.check.checked, isTrue);

    lines.clear();
    t.check.visible = false;
    await tester.pumpAndSettle();
    code = await drive(
      tester,
      steps: [
        {'waitFor': 'CheckBox1', 'timeout': 300},
      ],
    );
    expect(code, 1);
    expect(lines.first, startsWith('FALHOU 1 waitFor CheckBox1: passaram 300 ms'));
  });

  testWidgets('dialog clica pelo texto no botão de uma caixa do runtime', (tester) async {
    final t = makeForm();
    bool? answer;
    t.button.onClick = (_) async {
      await showMessage('Aviso');
      answer = await confirmDlg('Apagar', 'Tens a certeza?');
    };
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {'click': 'Button1'},
        // Com a caixa aberta, o formulário por baixo não se alcança.
        {'dialog': 'OK'},
        {'dialog': 'Confirmar'},
        {'click': 'CheckBox1'},
        {'dialog': 'OK', 'timeout': 200},
      ],
    );
    expect(answer, isTrue);
    expect(t.check.checked, isTrue);
    expect(code, 1);
    expect(lines.sublist(0, 4), [
      'ok 1 click Button1',
      'ok 2 dialog OK',
      'ok 3 dialog Confirmar',
      'ok 4 click CheckBox1',
    ]);
    expect(lines[4], 'FALHOU 5 dialog OK: passaram 200 ms: não há nenhuma caixa aberta com o botão "OK"');
  });

  testWidgets('screenshot grava no caminho pedido, relativo à pasta do guião; close acaba ali', (tester) async {
    final t = makeForm();
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {'screenshot': 'capturas/ecra1.png'},
        {'wait': 200},
        {'close': true},
        {'click': 'Button1'},
      ],
    );
    expect(code, 0);
    expect(saved.keys, ['capturas/ecra1.png']);
    expect(lines, ['ok 1 screenshot capturas/ecra1.png', 'ok 2 wait 200', 'ok 3 close', 'FIM ok']);
    expect(t.label.caption, '0');
  });

  testWidgets('guião inválido: código 2 e nada corre', (tester) async {
    final t = makeForm();
    await show(tester, t.form);
    Future<void> invalid(Object? steps, String why, {String? raw}) async {
      lines.clear();
      final code = await drive(tester, steps: steps, raw: raw);
      expect(code, 2, reason: '$steps');
      expect(lines.single, startsWith('INVALIDO '));
      expect(lines.single, contains(why));
      expect(t.label.caption, '0');
    }

    await invalid(null, 'JSON', raw: '[{"click": ');
    await invalid({'click': 'Button1'}, 'lista de passos');
    await invalid([
      {'click': 'Button1'},
      {'carregar': 'Button1'},
    ], 'passo 2');
    await invalid([
      {'click': 5},
    ], 'passo 1');
    await invalid([
      {'screenshot': r'C:\Windows\x.png'},
    ], 'dentro da pasta do guião');
    await invalid([
      {'screenshot': '/tmp/x.png'},
    ], 'dentro da pasta do guião');
    await invalid([
      {'screenshot': '../fora.png'},
    ], 'dentro da pasta do guião');
    await invalid([
      {
        'expect': {'Label1': 'x'},
      },
    ], 'Nome.propriedade');
  });

  testWidgets('limite total: o guião não fica pendurado para sempre', (tester) async {
    final t = makeForm();
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: {
        'timeout': 1000,
        'steps': [
          {'wait': 600},
          {'wait': 600},
          {'click': 'Button1'},
        ],
      },
    );
    expect(code, 1);
    expect(lines, contains(startsWith('FALHOU 2 wait 600: passou o limite total de 1000 ms')));
    expect(t.label.caption, '0');
  });

  /// Uma concha (FormShell) com barra de navegação e um TFormHost, e dois formulários
  /// hospedados (FormA à vista primeiro, depois FormB).
  ({TForm shell, TNavigationBar nav, TFormHost host, TForm a, TForm b}) makeShell() {
    final shell = TForm()
      ..name = 'FormShell'
      ..width = 400
      ..height = 500;
    final nav = shell.add(
      TNavigationBar()
        ..name = 'NavMain'
        ..align = TAlign.alBottom
        ..height = 80,
    );
    nav.add(
      TNavItem()
        ..name = 'NavInicio'
        ..caption = 'Início',
    );
    nav.add(
      TNavItem()
        ..name = 'NavDevocional'
        ..caption = 'Devocional',
    );
    shell.add(
      TLabel()
        ..name = 'LabelTitulo'
        ..caption = 'Concha'
        ..align = TAlign.alTop
        ..height = 24,
    );
    final host = shell.add(
      TFormHost()
        ..name = 'HostMain'
        ..align = TAlign.alClient,
    );
    TForm page(String name) {
      final f = TForm()..name = name;
      f.add(
        TLabel()
          ..name = 'LabelTitulo'
          ..caption = name
          ..setBounds(10, 10, 200, 20),
      );
      f.add(
        TButton()
          ..name = 'Btn$name'
          ..caption = name
          ..setBounds(10, 40, 120, 32),
      );
      return f;
    }

    return (shell: shell, nav: nav, host: host, a: page('FormA'), b: page('FormB'));
  }

  testWidgets('nome sem qualificar: primeiro o formulário de cima, depois os outros abertos (o que hospeda)', (
    tester,
  ) async {
    final t = makeShell();
    t.host.form = t.a;
    await show(tester, t.shell);
    // O formulário de cima é o FormA (hospedado); a barra está no FormShell.
    var code = await drive(
      tester,
      steps: [
        {
          'expect': {'NavMain.itemIndex': 0, 'LabelTitulo.caption': 'FormA', 'FormShell.LabelTitulo.caption': 'Concha'},
        },
      ],
    );
    expect(lines, ['ok 1 expect NavMain.itemIndex, LabelTitulo.caption, FormShell.LabelTitulo.caption', 'FIM ok']);
    expect(code, 0);

    // Com o FormB por cima, LabelTitulo é dele; BtnFormA só existe no FormA (aberto, escondido).
    t.host.form = t.b;
    await tester.pumpAndSettle();
    lines.clear();
    code = await drive(
      tester,
      steps: [
        {
          'expect': {'LabelTitulo.caption': 'FormB', 'BtnFormA.caption': 'FormA'},
        },
        {'click': 'Botao9'},
      ],
    );
    expect(lines[0], 'ok 1 expect LabelTitulo.caption, BtnFormA.caption');
    expect(lines[1], 'FALHOU 2 click Botao9: não encontro "Botao9"; formulários abertos: FormShell, FormA, FormB');
  });

  testWidgets('nome que existe em mais de um dos outros formulários: falha e lista os candidatos', (tester) async {
    final t = makeShell();
    t.b.findComponent('LabelTitulo')!.name = 'LabelB';
    t.host.form = t.a;
    await show(tester, t.shell);
    t.host.form = t.b;
    await tester.pumpAndSettle();
    final code = await drive(
      tester,
      steps: [
        {
          'expect': {'LabelTitulo.caption': 'x'},
        },
      ],
    );
    expect(code, 1);
    expect(
      lines.first,
      'FALHOU 1 expect LabelTitulo.caption: "LabelTitulo" existe em mais de um formulário; '
      'escreve FormShell.LabelTitulo ou FormA.LabelTitulo',
    );
  });

  testWidgets('click num TNavItem e num separador (TTabSheet) pelo nome do item', (tester) async {
    final t = makeShell();
    t.host.form = t.a;
    final chosen = <String>[];
    t.nav.onChange = (_) => chosen.add(t.nav.items[t.nav.itemIndex].name);
    final pc = t.a.add(
      TPageControl()
        ..name = 'PageControl1'
        ..setBounds(10, 90, 300, 200),
    );
    pc.add(
      TTabSheet()
        ..name = 'TabSheet1'
        ..caption = 'Um',
    );
    final two = pc.add(
      TTabSheet()
        ..name = 'TabSheet2'
        ..caption = 'Dois',
    );
    two.add(
      TLabel()
        ..name = 'LabelDois'
        ..caption = 'página dois'
        ..setBounds(8, 8, 150, 20),
    );
    await show(tester, t.shell);
    final code = await drive(
      tester,
      steps: [
        {
          // Antes de alguém lhe mexer: lê-se pelo getter, com o valor por omissão.
          'expect': {'PageControl1.activePageIndex': 0},
        },
        {'click': 'NavDevocional'},
        {'click': 'TabSheet2'},
        {'waitFor': 'LabelDois'},
        {
          'expect': {'NavMain.itemIndex': 1, 'PageControl1.activePageIndex': 1},
        },
      ],
    );
    expect(lines.last, 'FIM ok', reason: lines.join('\n'));
    expect(code, 0);
    expect(chosen, ['NavDevocional']);
    expect(pc.activePageIndex, 1);
  });

  testWidgets('expect count: os itens de um TListView, de um TListBox e as linhas de um TMemo', (tester) async {
    final t = makeForm();
    final lv = t.form.add(
      TListView()
        ..name = 'ListView1'
        ..setBounds(220, 10, 170, 120),
    );
    lv.items = [TListItem(title: 'a'), TListItem(title: 'b'), TListItem(title: 'c')];
    final lb = t.form.add(
      TListBox()
        ..name = 'ListBox1'
        ..setBounds(220, 140, 170, 80),
    );
    lb.items.assign(['x', 'y']);
    final memo = t.form.add(
      TMemo()
        ..name = 'Memo1'
        ..setBounds(10, 180, 200, 80),
    );
    memo.lines.assign(['1', '2', '3', '4']);
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {
          'expect': {'ListView1.count': 3, 'ListBox1.count': 2, 'Memo1.count': 4},
        },
        {
          'expect': {'Button1.count': 0},
        },
      ],
    );
    expect(lines[0], 'ok 1 expect ListView1.count, ListBox1.count, Memo1.count');
    expect(lines[1], 'FALHOU 2 expect Button1.count: "Button1" (TButton) não tem a propriedade count');
    expect(code, 1);
  });

  testWidgets('expect verifica todas as propriedades e lista todas as que falharam, uma por linha', (tester) async {
    final t = makeForm();
    await show(tester, t.form);
    final code = await drive(
      tester,
      steps: [
        {
          'expect': {
            'Label1.caption': 'Olá',
            'Button1.enabled': true,
            'CheckBox1.checked': true,
            'Botao9.caption': 'x',
          },
        },
      ],
    );
    expect(code, 1);
    expect(lines, [
      'FALHOU 1 expect Label1.caption, Button1.enabled, CheckBox1.checked, Botao9.caption: 3 falharam',
      '  Label1.caption devia ser "Olá", está "0"',
      '  CheckBox1.checked devia ser "true", está "false"',
      '  não encontro "Botao9"; formulários abertos: Form1',
      'FIM falhou',
    ]);
  });

  testWidgets('scroll roda a roda do rato sobre o componente: a área que desliza anda', (tester) async {
    final f = TForm()
      ..name = 'Form1'
      ..width = 400
      ..height = 300;
    final box = f.add(
      TScrollBox()
        ..name = 'Box1'
        ..align = TAlign.alClient
        ..padding = 0
        ..gap = 0,
    );
    for (var i = 0; i < 40; i++) {
      box.add(
        TLabel()
          ..name = 'L$i'
          ..caption = 'linha $i'
          ..autoSize = false
          ..setBounds(0, 0, 200, 40),
      );
    }
    await show(tester, f);
    final before = tester.getTopLeft(find.text('linha 5')).dy;
    final code = await drive(
      tester,
      steps: [
        {
          'scroll': {'Box1': 120},
        },
      ],
    );
    expect(lines, ['ok 1 scroll Box1', 'FIM ok']);
    expect(code, 0);
    expect(tester.getTopLeft(find.text('linha 5')).dy, before - 120);

    // Para cima; e um nome que não está no ecrã falha.
    lines.clear();
    expect(
      await drive(
        tester,
        steps: [
          {
            'scroll': {'Box1': -120},
          },
          {
            'scroll': {'Nada': 10},
          },
        ],
      ),
      1,
    );
    expect(tester.getTopLeft(find.text('linha 5')).dy, before);
    expect(lines.first, 'ok 1 scroll Box1');
    expect(lines[1], startsWith('FALHOU 2 scroll Nada'));

    // Guião inválido: um número por componente.
    lines.clear();
    expect(
      await drive(
        tester,
        steps: [
          {
            'scroll': {'Box1': 'muito'},
          },
        ],
      ),
      2,
    );
    expect(lines.single, contains('"scroll" pede {"Nome": píxeis}'));
  });

  testWidgets('resize muda o tamanho da janela e espera que a app o tenha', (tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final t = makeForm();
    await show(tester, t.form);
    final asked = <String>[];
    var code = await drive(
      tester,
      steps: [
        {
          'resize': [360, 640],
        },
        {'click': 'Button1'},
      ],
      resize: (w, h) async {
        asked.add('$w x $h');
        tester.view.physicalSize = Size(w, h);
        return null;
      },
    );
    expect(lines, ['ok 1 resize 360 × 640', 'ok 2 click Button1', 'FIM ok']);
    expect(code, 0);
    expect(asked, ['360.0 x 640.0']);
    expect(tester.getSize(find.byType(RadApp)), const Size(360, 640));

    // A janela não ficou com o tamanho pedido (o sistema não deixou): o passo falha e diz com qual ficou.
    lines.clear();
    code = await drive(
      tester,
      steps: [
        {
          'resize': [100, 640],
          'timeout': 300,
        },
      ],
      resize: (w, h) async {
        tester.view.physicalSize = Size(136, h);
        return null;
      },
    );
    expect(code, 1);
    expect(lines.first, 'FALHOU 1 resize 100 × 640: a janela ficou com 136 × 640');

    // Sem como mudar a janela (fora do Windows): diz porquê.
    lines.clear();
    code = await drive(
      tester,
      steps: [
        {
          'resize': [360, 640],
        },
      ],
    );
    expect(code, 1);
    expect(lines.first, startsWith('FALHOU 1 resize 360 × 640: '));

    lines.clear();
    code = await drive(
      tester,
      steps: [
        {
          'resize': [360],
        },
      ],
    );
    expect(code, 2);
    expect(lines.single, contains('"resize" pede [largura, altura]'));
  });
}
