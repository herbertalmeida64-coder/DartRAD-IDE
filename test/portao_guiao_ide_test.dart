// m5-ide-1-2-6, critério 2: o guião base do IDE (criar projeto, pôr um componente, gravar, executar) corre
// no portão completo. Aqui, sem máquina: os argumentos com que o portão o chama e o veredicto que tira dele.
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/portao.dart' show ideScriptArgs, ideScriptVerdict;

void main() {
  test('o portão chama o guião base do IDE com uma saída absoluta dentro da pasta da corrida', () {
    final args = ideScriptArgs('C:/dartrad', 'C:/saidas/corrida');
    expect(args, [
      'run',
      p.join('C:/dartrad', 'tool', 'guiao_ide.dart'),
      '--guiao',
      p.join('C:/dartrad', 'tool', 'guioes', 'ide_base.json'),
      '--saida',
      p.join('C:/saidas/corrida', 'guiao-ide-base'),
    ]);
  });

  test('o veredicto: código 0 e FIM ok passa; outra coisa fecha o portão, com o passo que falhou', () {
    expect(ideScriptVerdict(0, ['ok 1 newProject X', 'FIM ok']), isNull);
    expect(
      ideScriptVerdict(1, ['ok 1 newProject X', 'FALHOU 5 menu paleta:Standard: não há a ação', 'FIM falhou']),
      'guião do IDE (ide_base): FALHOU 5 menu paleta:Standard: não há a ação',
    );
    expect(ideScriptVerdict(2, const []), 'guião do IDE (ide_base): não correu (código 2, sem registo)');
    // Um código 0 sem o FIM ok (o IDE fechou a meio) também não passa.
    expect(ideScriptVerdict(0, ['ok 1 newProject X']), 'guião do IDE (ide_base): não chegou ao fim (código 0)');
  });
}
