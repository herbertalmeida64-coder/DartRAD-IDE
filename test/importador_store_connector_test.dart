import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

const _fabrica = '(origem) { return Resumo.fromStore(origem); }';

String fonteResumo({
  String converter = _fabrica,
  String extras = '',
  String widget = 'Cartao(dados: resultado)',
}) => '''
import 'package:flutter/material.dart';
import 'pecas.dart';

class Consulta extends StatelessWidget {
  const Consulta({super.key});
  @override
  Widget build(BuildContext context) => StoreConnector<Estado, Resumo>(
    $extras
    converter: $converter,
    builder: (context, resultado) {
      return $widget;
    },
  );
}
''';

ImportedScreen _importar(String fonte) =>
    importFlutterSource(fonte, sourceImport: '../original.dart').screens.single;

void main() {
  test('o bloco de uma fábrica equivale à seta e mantém o cartão ligado ao estado', () {
    final bloco = _importar(fonteResumo());
    final seta = _importar(fonteResumo(converter: '(origem) => Resumo.fromStore(origem)'));
    expect(bloco.code, isNot(contains('=> StoreConnector<')));
    expect(bloco.code, contains('Resumo _vmOf() => Resumo.fromStore(_store);'));
    expect('Resumo.fromStore('.allMatches(bloco.code), hasLength(1));
    expect('_vm = _vmOf();'.allMatches(bloco.code), hasLength(2));
    expect('listenStream(_store.onChange'.allMatches(bloco.code), hasLength(1));
    expect(bloco.code, contains('Cartao(dados: _vm)'));
    expect(bloco.converted, seta.converted);
    expect(bloco.hostedWidgets, seta.hostedWidgets);
  });

  test('o texto do modelo fica editável e é atualizado quando o estado muda', () {
    final s = _importar(fonteResumo(widget: 'Text(resultado.titulo)'));
    expect(s.form.descendants.where((c) => c.type == 'TLabel'), hasLength(1));
    expect(s.code, contains('_vm.titulo'));
    expect(s.code, contains('listenStream(_store.onChange'));
    expect(s.code, isNot(contains('=> StoreConnector<')));
  });

  test('não desloca efeitos, outros argumentos ou fábricas de outro tipo', () {
    for (final converter in [
      '(s) { registar(); return Resumo.fromStore(s); }',
      '(s) async { return Resumo.fromStore(s); }',
      '(s) { return Especial.fromStore(s); }',
      '(s) { return Resumo.fromStore(outro); }',
      '(s) { return Resumo.fromStore(s, contexto); }',
      '(s) { return Resumo.fromStore(trocar(s)); }',
      '(s) { return Resumo.carregar(s); }',
    ]) {
      final s = _importar(fonteResumo(converter: converter));
      expect(s.code, contains('=> StoreConnector<'), reason: converter);
      expect(s.code, contains(converter));
      expect(s.code, isNot(contains('listenStream(')));
    }
  });

  test('preserva a identidade, o ciclo de vida e os rótulos homónimos', () {
    for (final fonte in [
      fonteResumo(extras: "key: const ValueKey('consulta'),"),
      fonteResumo(extras: 'distinct: true,'),
      fonteResumo(extras: 'onInit: iniciar,'),
      fonteResumo(widget: 'Cartao(resultado: resultado)'),
    ]) {
      final s = _importar(fonte);
      expect(s.code, contains('=> StoreConnector<'), reason: fonte);
      expect(s.code, isNot(contains('listenStream(')));
      expect(s.code, isNot(contains('Cartao(_vm:')));
    }
  });
}
