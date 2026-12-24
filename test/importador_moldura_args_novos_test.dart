// m4-importador-1-2-7: o estado do filho sobrevive a argumentos novos. Uma moldura (TFrame, um filho
// com estado próprio) era refeita do zero quando um argumento mudava de valor (um int que o pai
// incrementa): o que se escrevera num campo dela e a rolagem perdiam-se. No Flutter o State
// fica (didUpdateWidget). Agora, com a chave mudada, a moldura recebe os valores novos
// (novosDe) e refresca os textos, sem ser refeita. Com uma `key:` escrita no original fica
// como antes: aí o Flutter também recria o State.
@Timeout(Duration(minutes: 2))
library;

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:flutter_test/flutter_test.dart';

/// O caso reduzido: um filho com estado (um campo de texto) e um argumento int que o pai muda.
String _fonte({String chamada = 'Campo(n: vezes)', String construtor = '{super.key, required this.n, this.titulo = \'x\'}'}) =>
    '''
import 'package:flutter/material.dart';

class Campo extends StatefulWidget {
  const Campo($construtor);
  final int n;
  final String titulo;

  @override
  State<Campo> createState() => _CampoState();
}

class _CampoState extends State<Campo> {
  final _nome = TextEditingController();

  @override
  Widget build(BuildContext context) => ListView(children: [
    Text('\${widget.titulo} vai em \${widget.n}'),
    TextField(controller: _nome),
  ]);
}

class PaiScreen extends StatefulWidget {
  const PaiScreen({super.key});

  @override
  State<PaiScreen> createState() => _PaiScreenState();
}

class _PaiScreenState extends State<PaiScreen> {
  int vezes = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      Expanded(child: $chamada),
      ElevatedButton(onPressed: () => setState(() => vezes++), child: const Text('Mais')),
    ]),
  );
}
''';

FlutterImportResult _importa(String fonte) {
  final r = importFlutterSource(fonte);
  for (final s in r.screens) {
    expect(parseString(content: s.code, throwIfDiagnostics: false).errors, isEmpty, reason: s.code);
  }
  return r;
}

String _pai(FlutterImportResult r) => r.screens.firstWhere((s) => s.className.contains('Pai')).code;

/// O código onde está a classe da moldura (TFrameCampo).
String _moldura(FlutterImportResult r) =>
    r.screens.map((s) => s.code).firstWhere((c) => c.contains('class TFrameCampo extends TFrameCampoBase'));

void main() {
  // (lote 67: os argumentos escreviam-se duas vezes, na criação e no novosArgumentos; um erro que já houvesse
  // neles contava a dobrar, e os tipos escritos à mão falhavam numa classe genérica. Agora a moldura nova
  // constrói-se uma vez, pelo children() do _put, e a que lá está copia dela os campos: novosDe.)
  test('o pai dá à moldura que lá está os campos da nova, sem repetir os argumentos', () {
    final pai = _pai(_importa(_fonte()));
    expect(pai, contains('_put(molduraCampo, [vezes], () => [TFrameCampo(this, n: vezes)], '
        'novos: (a, b) => a is TFrameCampo && b is TFrameCampo && a.novosDe(b));'), reason: pai);
    expect(pai, isNot(contains('novosArgumentos')));
  });

  test('a moldura tem o novosDe: copia os campos da outra e refresca os textos', () {
    final m = _moldura(_importa(_fonte()));
    expect(m, contains('bool novosDe(TFrameCampo o) {'), reason: m);
    expect(m, contains('this.n = o.n;'));
    expect(m, contains('this.titulo = o.titulo;'));
    final i = m.indexOf('bool novosDe(');
    expect(m.substring(i, m.indexOf('\n  }', i)), contains('parentChanged();'));
    expect(m.substring(i, m.indexOf('\n  }', i)), contains('return true;'));
  });

  // (o inventário do texto-fonte, importador_fonte_inventario_test: o _frameForClass escreve agora a lista
  // novosSet. Ela só leva nomes de campos da classe, nunca texto da origem; aqui a prova, linha a linha.)
  test('o novosDe só copia campos pelo nome: nenhum texto da origem lá entra', () {
    final m = _moldura(_importa(_fonte(
      chamada: "Campo(n: vezes, titulo: 'titulo \$vezes', onTap: () => vezes = 0)",
      construtor: "{super.key, required this.n, this.titulo = 'x', this.onTap}",
    ).replaceAll('final String titulo;', 'final String titulo;\n  final VoidCallback? onTap;')));
    final i = m.indexOf('bool novosDe(');
    final corpo = m.substring(m.indexOf('{', i) + 1, m.indexOf('\n  }', i)).trim().split('\n');
    final campo = RegExp(r'^this\.(\w+) = o\.\1;$');
    expect(corpo.map((l) => l.trim()), everyElement(anyOf(matches(campo), 'parentChanged();', 'return true;')),
        reason: corpo.join('\n'));
    expect(corpo.where((l) => campo.hasMatch(l.trim())), hasLength(3), reason: 'n, titulo e onTap');
  });

  // (ofuscacao_test: o nome de um tipo muda com --obfuscate. A moldura do mesmo tipo vê-se pelo `is`, no novos.)
  test('nem o pai nem a moldura usam o nome do tipo em tempo de execução', () {
    final r = _importa(_fonte());
    expect(_pai(r), isNot(contains('runtimeType')));
    expect(_moldura(r), isNot(contains('runtimeType')));
  });

  test('o _put, com a chave mudada e uma moldura do mesmo tipo, chama o novos e larga a nova', () {
    final pai = _pai(_importa(_fonte()));
    expect(pai, contains('bool Function(TControl, TControl)? novos'), reason: pai);
    final i = pai.indexOf('void _put(');
    final corpo = pai.substring(i, pai.indexOf('\n  }\n', i));
    final novos = corpo.indexOf('novos(panel.controls.single, nova)');
    expect(novos, greaterThan(0), reason: corpo);
    expect(corpo.indexOf('nova.release()'), greaterThan(novos), reason: 'a nova larga-se depois de copiada');
    expect(novos, lessThan(corpo.indexOf('c.release()')), reason: 'antes de largar a que lá está');
  });

  test('com uma key escrita no original, a moldura refaz-se como antes (o Flutter recria o State)', () {
    final pai = _pai(_importa(_fonte(chamada: 'Campo(key: ValueKey(vezes), n: vezes)')));
    expect(pai, contains('_put(molduraCampo, [vezes], () => [TFrameCampo(this, n: vezes)]);'), reason: pai);
    expect(pai, isNot(contains('novos: (a, b)')), reason: 'o _put não passa os valores novos');
  });

  test('um argumento que muda por dentro continua a refrescar, e também recebe os valores novos', () {
    final r = _importa(_fonte().replaceAll('Campo(n: vezes)', 'Campo(n: vezes, lista: lista)').replaceAll(
      'final String titulo;',
      'final String titulo;\n  final List<int> lista;',
    ).replaceAll("this.titulo = 'x'}", "this.titulo = 'x', required this.lista}").replaceAll(
      'int vezes = 0;',
      'int vezes = 0;\n  final lista = <int>[];',
    ));
    final pai = _pai(r);
    expect(pai, contains('refresh: true, novos: (a, b) => a is TFrameCampo && b is TFrameCampo && a.novosDe(b));'), reason: pai);
  });

  // Causa 1 do lote 67 (o EditableChipFieldExample do material_ui): numa classe genérica (ChipsInput<T>) os
  // tipos dos parâmetros têm o T, que a moldura não declara. Não se gera nada: a moldura refaz-se como antes.
  test('causa 1: a moldura de uma classe genérica não recebe os valores novos (refaz-se como antes)', () {
    final pai = _pai(_importa(_fonte()
        .replaceAll('class Campo extends StatefulWidget', 'class Campo<T> extends StatefulWidget')
        .replaceAll('State<Campo> createState() => _CampoState();', 'State<Campo<T>> createState() => _CampoState<T>();')
        .replaceAll('class _CampoState extends State<Campo>', 'class _CampoState<T> extends State<Campo<T>>')
        .replaceAll('final String titulo;', 'final String titulo;\n  final List<T> itens;')
        .replaceAll("this.titulo = 'x'}", "this.titulo = 'x', this.itens = const []}")));
    final linha = pai.split('\n').firstWhere((l) => l.contains('_put(molduraCampo'));
    expect(linha, isNot(contains('novos:')), reason: linha);
    expect(pai, isNot(contains('void novosDe(')));
    expect(pai, isNot(contains('void novosArgumentos(')));
  });

  // Causa 2 do lote 67 (o menu_drawer do invoiceninja): um argumento que lê um campo anulável sem `!`
  // (`localization.dashboard`) já dava erro na chave e na criação; repetido no novosArgumentos, dava mais um.
  test('causa 2: um argumento escreve-se uma vez só na criação (um erro que lá haja não se repete)', () {
    final pai = _pai(_importa(_fonte(chamada: "Campo(n: vezes, titulo: 'titulo \$vezes')")));
    final linha = pai.split('\n').firstWhere((l) => l.contains('_put(molduraCampo'));
    expect(RegExp(r"titulo: 'titulo \$vezes'").allMatches(linha), hasLength(1), reason: linha);
  });

  // Causa 3 do lote 67 (o import_export do invoiceninja): um handler passado à moldura (com um setState que o
  // formulário não tem) já dava erro na criação; repetido no novosArgumentos, dava mais um. (Aqui um handler
  // que passa a barreira, com nome de callback: um com o setState, ou com outro nome, fica de fora dela, e então
  // não há _put.)
  test('causa 3: um handler passado à moldura escreve-se uma vez só', () {
    final pai = _pai(_importa(_fonte(
      chamada: 'Campo(n: vezes, onTap: () => vezes = 0)',
      construtor: "{super.key, required this.n, this.titulo = 'x', this.onTap}",
    ).replaceAll('final String titulo;', 'final String titulo;\n  final VoidCallback? onTap;')));
    final linha = pai.split('\n').firstWhere((l) => l.contains('_put(molduraCampo'));
    expect('vezes = 0'.allMatches(linha), hasLength(1), reason: linha);
  });
}
