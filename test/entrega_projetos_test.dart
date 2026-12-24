// m4-importador-1-1-3: o relatório de entrega por projeto (duas apps reais) junta a
// conversão e a abertura do portão completo (portao.json) e a fidelidade (fidelidade.json).
import 'package:flutter_test/flutter_test.dart';

import '../tool/entrega_projetos.dart';

const _gate = <String, Object?>{
  'modo': 'completo',
  'projetos': {
    'studio_vieira': {
      'ecras': 24,
      'compilam': 24,
      'formularios': 24,
      'abrem': 19,
      'falhamAbrir': 1,
      'naoTestavel': 4,
      'comportamento': 3,
      'comportamentoFalham': 0,
      'erros': 0,
      'avisos': 0,
      'dynamic': 0,
      'convertidos': 159,
      'nosEmHosts': 132,
      'cobertura': 54.6,
      'hostsEstruturados': 3,
      'hostsOpacos': 20,
      'aRever': 64,
      'naoCompilam': <String>[],
      'naoAbrem': ['FormTopClientsChart'],
      'naoTestaveis': {'FormKpiTile': 'parâmetro `k` do tipo `_Kpi` sem valor de exemplo'},
    },
  },
  'detalhe': {
    'studio_vieira': {
      'naoAbrem': {'FormTopClientsChart': 'A RenderFlex overflowed by 16 pixels on the bottom.'},
    },
  },
};

const _fidelity = <String, Object?>{
  'codigo': {'commit': 'cac315e', 'alterados': <String>[]},
  'projetos': [
    {
      'projeto': 'studio_vieira',
      'total': {
        'formularios': 23,
        'medidos': 11,
        'passam': 9,
        'nota': 97,
        'notas': {'blocos': 0.95, 'texto': 1.0, 'posicao': 0.971, 'cor': 0.973},
        'naoMedidos': 12,
        'semOriginal': 8,
        'semTeste': 3,
        'originalNaoAbre': 1,
        'convertidoNaoAbre': 0,
        'defeitos': 195,
      },
      'ecras': [
        {'form': 'FormA', 'estado': 'medido', 'nota': 90, 'defeitos': 40},
        {'form': 'FormB', 'estado': 'medido', 'nota': 99, 'defeitos': 2},
        {'form': 'FormC', 'estado': 'sem original', 'motivo': 'classe privada'},
      ],
    },
  ],
};

void main() {
  test('a conversão e a abertura vêm do portão', () {
    final d = deliveryOf('studio_vieira', _gate, _fidelity);
    final md = renderDelivery([d]);
    expect(md, contains('## studio_vieira'));
    expect(md, contains('| ecrãs importados | 24 |'));
    expect(md, contains('| compilam | 24 |'));
    expect(md, contains('| cobertura (componentes nativos) | 54.6 % |'));
    expect(md, contains('| abrem | 19 de 24 |'));
  });

  test('os que não abrem e os não testáveis vêm com o motivo', () {
    final md = renderDelivery([deliveryOf('studio_vieira', _gate, _fidelity)]);
    expect(md, contains('- FormTopClientsChart: A RenderFlex overflowed by 16 pixels on the bottom.'));
    expect(md, contains('- FormKpiTile: parâmetro `k` do tipo `_Kpi` sem valor de exemplo'));
  });

  test('a fidelidade traz o commit com que foi medida, a nota e os piores ecrãs medidos', () {
    final md = renderDelivery([deliveryOf('studio_vieira', _gate, _fidelity)]);
    expect(md, contains('medida com o código cac315e'));
    expect(md, contains('| ecrãs medidos | 11 de 23 |'));
    expect(md, contains('| passam | 9 |'));
    expect(md, contains('| nota (0 a 100) | 97 |'));
    // (os piores, pelos defeitos: o FormA primeiro; o sem original não entra)
    expect(md.indexOf('FormA'), lessThan(md.indexOf('FormB')));
    expect(md, isNot(contains('| FormC |')));
  });

  test('sem a fidelidade, o relatório diz que não há medida', () {
    final md = renderDelivery([deliveryOf('studio_vieira', _gate, null)]);
    expect(md, contains('Sem medida de fidelidade'));
  });

  test('um projeto que o portão não tem diz isso, sem lançar', () {
    final md = renderDelivery([deliveryOf('pvcraft_autos_app', _gate, _fidelity)]);
    expect(md, contains('## pvcraft_autos_app'));
    expect(md, contains('O portão não tem este projeto'));
  });
}
