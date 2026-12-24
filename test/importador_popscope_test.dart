// Fila do Líder (10/12): o evento OnCloseQuery do TForm a partir do PopScope. Já convertia o
// `PopScope(canPop: false, onPopInvokedWithResult: (didPop, r) { if (!didPop) X; }, child: Scaffold)`;
// passa a converter também o corpo com `if (didPop) return;` à cabeça (o LoginFlow do finamp), o
// corpo que não lê o didPop (com canPop: false ele é sempre false: o MainApp do pilipala, com o
// onPopInvoked) e a seta `=> X`. Com um `await`, o formCloseQuery é async (o runtime espera por
// ele antes de ler o canClose). O que lê o didPop ou o resultado, e o canPop que não é false, ficam
// no host.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _screen(String pop) => '''
import 'package:flutter/material.dart';

class Pagina extends StatefulWidget {
  const Pagina({super.key});
  @override
  State<Pagina> createState() => _PaginaState();
}

class _PaginaState extends State<Pagina> {
  bool editado = false;

  Future<void> guardar() async {}
  void sair() {}

  @override
  Widget build(BuildContext context) {
    return PopScope(
      $pop,
      child: Scaffold(appBar: AppBar(title: const Text('Página')), body: const Text('Corpo')),
    );
  }
}
''';

ImportedScreen _import(String pop) => importFlutterSource(_screen(pop)).screens.single;

bool _query(ImportedScreen s) => s.code.contains('formCloseQuery(TComponent sender)');

void main() {
  test('o corpo com `if (didPop) return;` à cabeça e um await: formCloseQuery async com o resto', () {
    final s = _import('canPop: false,\n      onPopInvokedWithResult: (didPop, result) async {\n'
        '        if (didPop) return;\n        await guardar();\n        sair();\n      }');
    expect(s.code, isNot(contains('=> PopScope(')));
    expect(s.code, contains('Future<void> formCloseQuery(TComponent sender) async {'));
    expect(s.code, contains('await guardar();'));
    expect(s.code, contains('canClose = false;'));
  });

  test('o onPopInvoked que não lê o didPop: o corpo todo vai para o OnCloseQuery', () {
    final s = _import('canPop: false,\n      onPopInvoked: (bool didPop) {\n        sair();\n      }');
    expect(_query(s), isTrue);
    expect(s.code, contains('void formCloseQuery(TComponent sender) {'));
    expect(s.code, contains('sair();'));
  });

  test('a seta `=> X` com o canPop false', () {
    final s = _import('canPop: false,\n      onPopInvokedWithResult: (_, __) => sair()');
    expect(_query(s), isTrue);
    expect(s.code, contains('sair();'));
  });

  test('um pop dentro do OnCloseQuery é «fecha mesmo» (canClose = true), não um close() que voltava a perguntar', () {
    final s = _import('canPop: false,\n      onPopInvokedWithResult: (didPop, r) async {\n'
        '        if (didPop) return;\n        await guardar();\n        if (context.mounted) Navigator.pop(context);\n      }');
    final q = s.code.substring(s.code.indexOf('formCloseQuery(TComponent sender)'));
    final body = q.substring(0, q.indexOf('\n  }'));
    expect(body, contains('canClose = true'));
    expect(body, isNot(contains('close(')));
    final maybe = _import('canPop: false,\n      onPopInvoked: (didPop) {\n        Navigator.maybePop(context);\n      }');
    expect(maybe.code, contains('=> PopScope('), reason: 'o maybePop voltava ao PopScope');
  });

  test('fica no host: o canPop que não é false, e o corpo que lê o didPop fora do guarda', () {
    expect(_import('canPop: !editado,\n      onPopInvokedWithResult: (_, __) => sair()').code, contains('=> PopScope('));
    expect(
      _import('canPop: false,\n      onPopInvokedWithResult: (didPop, r) {\n        if (didPop) return;\n        print(didPop);\n      }')
          .code,
      contains('=> PopScope('),
    );
  });

  test('o close() com parênteses dentro (close(resultado(1))) também passa a canClose = true', () {
    final s = _import('canPop: false,\n      onPopInvokedWithResult: (didPop, r) {\n'
        '        if (didPop) return;\n        Navigator.of(context).pop(editado ? (1 + 2) : 0);\n      }');
    final q = s.code.substring(s.code.indexOf('formCloseQuery(TComponent sender)'));
    final body = q.substring(0, q.indexOf('\n  }'));
    expect(body, isNot(contains('close(')));
    expect(body, contains('canClose = true'));
  });

  test('um pop dentro de um showDialog no corpo fecha o diálogo, não o formulário: fica no host', () {
    final s = _import('canPop: false,\n      onPopInvokedWithResult: (didPop, r) async {\n'
        '        if (didPop) return;\n        await showDialog<void>(context: context, builder: (c) => '
        "TextButton(onPressed: () => Navigator.pop(context), child: const Text('Ok')));\n      }");
    expect(s.code, contains('=> PopScope('));
  });

  testWidgets('runtime: um close() chamado durante o OnCloseQuery fecha já, sem voltar a perguntar', (tester) async {
    var perguntas = 0;
    final f = TForm()..titleBar = false;
    f.onCloseQuery = (_) {
      perguntas++;
      f.close();
    };
    await tester.pumpWidget(MaterialApp(navigatorKey: radNavigatorKey, home: const Scaffold(body: Text('Casa'))));
    radNavigatorKey.currentState!.push(MaterialPageRoute<void>(builder: (_) => TFormView(form: f)));
    await tester.pumpAndSettle();
    f.close();
    await tester.pumpAndSettle();
    expect(perguntas, 1);
    expect(find.text('Casa'), findsOneWidget);
  });
}
