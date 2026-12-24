// m4-importador-1-3-41: um ListView.builder cujo item tem um FutureBuilder passava no `fits` do L3 (_itemList) e o
// FutureBuilder do item virava um loader do FORMULÁRIO: `_fbData = await (busca(i))` num `_fbLoad()` chamado no
// OnCreate. Não compila (o `i` só existe no item) e, se compilasse, todos os itens liam o mesmo `_fbData`. O `fits`
// não olhava para os loaders, loaderCalls e startLines que a tentativa acrescentou, e o recuo não os repunha (nem os
// declaredTypes nem os handlers), ao contrário do recuo da B1 (layoutCalcBox).
@Timeout(Duration(minutes: 2))
library;

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _src = r'''
import 'package:flutter/material.dart';

class Ecra extends StatefulWidget {
  const Ecra({super.key});

  @override
  State<Ecra> createState() => _EcraState();
}

class _EcraState extends State<Ecra> {
  final itens = <String>['a', 'b'];

  Future<String> busca(int i) async => 'x$i';

  @override
  Widget build(BuildContext context) => Scaffold(
        body: ListView.builder(
          itemCount: itens.length,
          itemBuilder: (context, i) => FutureBuilder<String>(
            future: busca(i),
            builder: (context, s) => Text(s.data ?? '...'),
          ),
        ),
      );
}
''';

void main() {
  test('o FutureBuilder do item de um ListView.builder não vira um loader do formulário', () {
    final code = importFlutterSource(_src).screens.single.code;
    expect(code, isNot(contains('_fbLoad')), reason: code);
    expect(code, isNot(contains('_fbData')), reason: code);
    expect(code, isNot(contains('_fbLoading')), reason: code);
  });

  test('sem FutureBuilder, o mesmo ListView.builder continua a ser um TItemList com o modelo', () {
    final code = importFlutterSource(_src.replaceFirst(
      RegExp(r'FutureBuilder<String>\([\s\S]*?\n          \),'),
      "Text(itens[i]),",
    )).screens.single.code;
    expect(code, contains('itemList1.onItem'), reason: code);
    expect(code, contains("(item['Label"), reason: code);
  });
}
