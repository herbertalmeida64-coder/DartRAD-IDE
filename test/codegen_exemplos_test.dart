// Regressão do código gerado: os exemplos que vêm com o DartRAD Studio (o formulário de exemplo, a
// galeria e os modelos de projeto) geram exatamente o mesmo código, byte a byte, que no 42478ed
// (antes do TScrollHeader e do TScrollSection, 1-1-17). Um componente novo não pode mudar os .rform
// antigos. Se uma mudança ao codegen for de propósito, atualiza-se esta tabela no mesmo commit.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/modelos.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tamanho e FNV-1a de 32 bits do texto.
String _assinatura(String s) {
  var h = 0x811c9dc5;
  for (final c in s.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return '${s.length}:${h.toRadixString(16)}';
}

/// Os exemplos, pelo nome (o modelo de projeto / o formulário).
Map<String, CompModel> _exemplos() {
  final forms = <String, CompModel>{'sample': sampleForm(), 'gallery': galleryForm()};
  for (final t in projectTemplates) {
    for (final f in t.build()) {
      forms['${t.id}/${f.root.name}'] = f.root;
    }
  }
  return forms;
}

/// O código gerado no 42478ed; desde o renome para DartRAD IDE cada um tem 3 bytes a menos (o cabeçalho
/// diz «DartRAD IDE» em vez de «DartRAD Studio»); o resto é igual.
const _base = <String, String>{
  'sample': '6241:fc43842b',
  'gallery': '4934:c8950e9',
  'lista-detalhe/FormLista': '2501:b9064dea',
  'lista-detalhe/FormContacto': '4370:da9603ae',
  'login/FormLogin': '3699:e305677',
  'login/FormInicio': '5327:408a5a9b',
  'loja/FormCatalogo': '4205:7d34b095',
  'loja/FormProduto': '4123:cb10db6f',
  'loja/FormCarrinho': '3218:884d9b6',
  'painel/FormPainel': '2278:9f3f2309',
  'painel/FormResumo': '7119:74ed28e0',
  'painel/FormEncomendas': '3969:7d42a508',
  'painel/FormClientes': '2000:a393cad8',
  'painel/FormDefinicoes': '4128:19abdfc0',
};

void main() {
  test('os exemplos geram o mesmo código, byte a byte, que antes', () {
    final atual = {for (final e in _exemplos().entries) e.key: _assinatura(generateFormBase(e.value))};
    expect(atual, _base);
  });
}
