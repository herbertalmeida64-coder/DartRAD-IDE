// Os avisos UNNECESSARY_NON_NULL_ASSERTION do portão 38a94cb9 (invoiceninja, os 14 *_list_item): no
// cartão de um widget, o campo anulável passa a parâmetro (local, promovível). Na cadeia do ramo à vista,
// `(entity!.isDeleted!) ? 0 : (entity!.isArchived) ? 1 : 2`, a 2.ª condição só corre depois da 1.ª
// inteira, por isso o `entity!` dela já está promovido e o `!` sobra.
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _src = '''
import 'package:flutter/material.dart';

class BaseEntity {
  bool? isDeleted;
  bool isArchived = false;
}

class EntityStateLabel extends StatelessWidget {
  const EntityStateLabel(this.entity);
  final BaseEntity? entity;
  @override
  Widget build(BuildContext context) {
    return entity!.isDeleted!
        ? Text('apagado', style: TextStyle(color: Colors.red))
        : entity!.isArchived
        ? Text('arquivado', style: TextStyle(color: Colors.orange))
        : Container();
  }
}

class ItemLista extends StatelessWidget {
  const ItemLista({super.key, this.entity});
  final BaseEntity? entity;
  @override
  Widget build(BuildContext context) => Column(children: [Text('item'), EntityStateLabel(entity), Text('fim')]);
}
''';

void main() {
  test('no cartão, a 2.ª condição da cadeia não repete o `!` de um parâmetro já promovido pela 1.ª', () {
    final s = importFlutterSource(_src, sourceImport: '../item.dart').screens.firstWhere((x) => x.code.contains('_cardEntityStateLabel('));
    final code = s.code;
    expect(code, contains('(entity!.isDeleted!)'), reason: 'a 1.ª condição promove o parâmetro');
    expect(code, contains('(entity.isArchived)'), reason: 'a 2.ª já o tem promovido');
    expect(code, isNot(contains('(entity!.isArchived)')));
  });

  test('com || na condição anterior o `!` fica (a promoção não é certa)', () {
    final src = _src.replaceFirst('return entity!.isDeleted!', 'return (false || entity!.isDeleted!)');
    final s = importFlutterSource(src, sourceImport: '../item.dart').screens.firstWhere((x) => x.code.contains('_cardEntityStateLabel('));
    expect(s.code, contains('(entity!.isArchived)'));
  });

  test('um `x!` dentro de uma closure na condição anterior não promove: o `!` fica', () {
    final src = _src.replaceFirst('return entity!.isDeleted!', 'return [1].any((_) => entity!.isDeleted!)');
    final s = importFlutterSource(src, sourceImport: '../item.dart').screens.firstWhere((x) => x.code.contains('_cardEntityStateLabel('));
    expect(s.code, contains('(entity!.isArchived)'));
  });

  test('um `x!` dentro de uma string na condição anterior não promove: o `!` fica', () {
    final src = _src.replaceFirst('return entity!.isDeleted!', "return 'entity!'.isEmpty");
    final s = importFlutterSource(src, sourceImport: '../item.dart').screens.firstWhere((x) => x.code.contains('_cardEntityStateLabel('));
    expect(s.code, contains('(entity!.isArchived)'));
  });
}
