// m4-importador-1-2-31, regra 5 do grau ESCOPO: o resolvedor marca os nomes que o ficheiro do ecrã
// escreve e que a unidade gerada não vê: os que o analisador não resolve, e os privados de topo de
// outro ficheiro da biblioteca (um `part`). Os privados do próprio ficheiro (vão para a unidade) e os
// públicos (vêm pelo import do ficheiro) não contam.
@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('os nomes escondidos: por resolver e privados de um part; não os do próprio ficheiro', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_nomes_escondidos');
    addTearDown(() => tmp.delete(recursive: true));
    final root = '${tmp.path}/app';
    File('$root/pubspec.yaml')
      ..createSync(recursive: true)
      ..writeAsStringSync('name: res_app\nenvironment:\n  sdk: ^3.7.0\n');
    File('$root/.dart_tool/package_config.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '{"configVersion":2,"packages":[{"name":"res_app","rootUri":"../","packageUri":"lib/","languageVersion":"3.7"}]}',
      );
    final ecra = File('$root/lib/ecra.dart')
      ..createSync(recursive: true)
      ..writeAsStringSync('''
part 'estilos.dart';

final _local = 'local';
final publico = 'publico';

class Ecra {
  final String nome = '';
  bool _tabela = false;
  int _conta = 0;
  String titulo() => _local + publico + _doPart + nome + naoExiste + doPartPublico;
  void muda() {
    _tabela = !_tabela;
    _conta++;
    _conta += 2;
  }
}
''');
    File('$root/lib/estilos.dart').writeAsStringSync('''
part of 'ecra.dart';

final _doPart = 'part';
final doPartPublico = 'part publico';
''');

    final r = await resolveTypes(ecra.path);

    expect(r.hidden, containsAll(['_doPart', 'naoExiste']));
    expect(r.hidden, isNot(contains('_local')), reason: 'privado do próprio ficheiro: vai para a unidade');
    expect(r.hidden, isNot(contains('publico')));
    expect(r.hidden, isNot(contains('doPartPublico')), reason: 'público: vem pelo import do ficheiro');
    expect(r.hidden, isNot(contains('nome')));
    // (o lado esquerdo de uma atribuição não tem `element` no analisador: não é «por resolver»;
    // era o +212 de notas do lote 61, `_table = !_table` num projeto real)
    expect(r.hidden, isNot(contains('_tabela')));
    expect(r.hidden, isNot(contains('_conta')));
  });
}
