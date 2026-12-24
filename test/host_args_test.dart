// O inspetor do código nos hosts (m5-ide-1-2-3): os argumentos do WidgetCode de um TWidgetHost lidos
// pelo analisador (só parse, sem servidor de linguagem), com o intervalo de cada um no código. Só os
// literais se editam, e a edição troca só esse intervalo: o resto do código fica byte a byte igual.
import 'package:dartrad_studio/core/host_args.dart';
import 'package:flutter_test/flutter_test.dart';

const _code = '''Padding(
  // margem à volta
  padding: const EdgeInsets.all(8),
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text('Olá', style: TextStyle(fontSize: 12.5, color: Color(0xFF112233))),
      Text("Adeus",   softWrap: false,),
      Icon(Icons.add, color: Colors.red),
      Text('Total: \$total'),
      ElevatedButton(onPressed: () => sair(), child: Text(titulo)),
      Container(color: Colors.red.shade100, width: -4),
      Divider(height: 1, thickness: Estilo.fina),
    ],
  ),
)''';

HostArg _arg(HostArgs a, String path) => a.args.firstWhere((x) => x.path == path,
    orElse: () => throw StateError('sem $path em ${a.args.map((x) => x.path).toList()}'));

/// O resultado de uma edição tem de ter os bytes de [code] iguais fora de [arg].
void _sameOutside(String code, HostArg arg, String out) {
  expect(out.substring(0, arg.offset), code.substring(0, arg.offset), reason: 'antes do argumento');
  final tail = code.length - arg.end;
  expect(out.substring(out.length - tail), code.substring(arg.end), reason: 'depois do argumento');
}

void main() {
  final a = hostArgs(_code);

  test('lê os argumentos com o caminho, o tipo e o intervalo de cada um', () {
    expect(a.error, isNull);
    final padding = _arg(a, 'Padding.padding>EdgeInsets.all.0');
    expect(padding.kind, HostArgKind.number);
    expect(_code.substring(padding.offset, padding.end), '8');
    expect(_arg(a, 'Padding.child>Column.mainAxisAlignment').kind, HostArgKind.enumValue);
    final ola = _arg(a, 'Padding.child>Column.children[0]>Text.0');
    expect(ola.kind, HostArgKind.string);
    expect(ola.value, 'Olá');
    expect(ola.source, "'Olá'");
    expect(_arg(a, 'Padding.child>Column.children[0]>Text.style>TextStyle.fontSize').value, 12.5);
    expect(_arg(a, 'Padding.child>Column.children[0]>Text.style>TextStyle.color').value, 0xFF112233);
    expect(_arg(a, 'Padding.child>Column.children[1]>Text.0').value, 'Adeus');
    expect(_arg(a, 'Padding.child>Column.children[1]>Text.softWrap').value, false);
    expect(_arg(a, 'Padding.child>Column.children[2]>Icon.color').kind, HostArgKind.color);
    expect(_arg(a, 'Padding.child>Column.children[5]>Container.width').value, -4);
    expect(_arg(a, 'Padding.child>Column.children[6]>Divider.height').value, 1);
  });

  test('o mesmo nome de argumento em níveis diferentes tem caminhos diferentes', () {
    final texts = a.args.where((x) => x.name == null && x.call == 'Text').map((x) => x.path).toSet();
    expect(texts, hasLength(4));
  });

  test('o enum dá a lista dos valores; o tipo vem só da forma do literal', () {
    final m = _arg(a, 'Padding.child>Column.mainAxisAlignment');
    expect(m.enumType, 'MainAxisAlignment');
    expect(m.value, 'center');
    expect(m.choices, containsAll(['start', 'center', 'end', 'spaceBetween']));
  });

  test('expressões, closures, referências, interpolações e enums desconhecidos ficam só de leitura', () {
    for (final path in [
      'Padding.child>Column.children[2]>Icon.0', // Icons.add: não é um enum conhecido
      'Padding.child>Column.children[3]>Text.0', // interpolação
      'Padding.child>Column.children[4]>ElevatedButton.onPressed', // closure
      'Padding.child>Column.children[4]>ElevatedButton.child>Text.0', // referência
      'Padding.child>Column.children[5]>Container.color', // Colors.red.shade100
      'Padding.child>Column.children[6]>Divider.thickness', // Estilo.fina
    ]) {
      expect(_arg(a, path).kind, HostArgKind.readOnly, reason: path);
    }
  });

  test('editar um texto troca só esse intervalo (comentários, espaços e vírgulas ficam)', () {
    final arg = _arg(a, 'Padding.child>Column.children[1]>Text.0');
    final r = editHostArg(a, _code, arg, "Até já, \$João's");
    expect(r.reason, isNull);
    final out = r.code!;
    _sameOutside(_code, arg, out);
    expect(_arg(hostArgs(out), arg.path).value, "Até já, \$João's");
  });

  test('editar número, booleano, enum e cor também só troca o intervalo', () {
    final edits = <String, Object>{
      'Padding.padding>EdgeInsets.all.0': 16,
      'Padding.child>Column.children[0]>Text.style>TextStyle.fontSize': 14.25,
      'Padding.child>Column.children[1]>Text.softWrap': true,
      'Padding.child>Column.mainAxisAlignment': 'spaceBetween',
      'Padding.child>Column.children[0]>Text.style>TextStyle.color': 0x80ABCDEF,
      'Padding.child>Column.children[2]>Icon.color': 0xFF00FF00,
      'Padding.child>Column.children[5]>Container.width': -2,
    };
    for (final MapEntry(key: path, value: v) in edits.entries) {
      final arg = _arg(a, path);
      final r = editHostArg(a, _code, arg, v);
      expect(r.reason, isNull, reason: path);
      _sameOutside(_code, arg, r.code!);
      final back = _arg(hostArgs(r.code!), path);
      expect(back.value, v, reason: path);
      expect(back.kind, arg.kind, reason: '$path: o tipo do literal não muda');
    }
  });

  test('recusa: o código já não é o que se analisou', () {
    final arg = _arg(a, 'Padding.padding>EdgeInsets.all.0');
    final r = editHostArg(a, _code.replaceFirst('margem', 'espaço'), arg, 4);
    expect(r.code, isNull);
    expect(r.reason, isNotNull);
  });

  test('recusa: argumentos só de leitura, um valor do tipo errado e um enum fora da lista', () {
    expect(editHostArg(a, _code, _arg(a, 'Padding.child>Column.children[3]>Text.0'), 'x').code, isNull);
    expect(editHostArg(a, _code, _arg(a, 'Padding.padding>EdgeInsets.all.0'), 'oito').code, isNull);
    expect(editHostArg(a, _code, _arg(a, 'Padding.child>Column.children[1]>Text.softWrap'), 1).code, isNull);
    expect(editHostArg(a, _code, _arg(a, 'Padding.child>Column.mainAxisAlignment'), 'meio').code, isNull);
    expect(editHostArg(a, _code, _arg(a, 'Padding.child>Column.mainAxisAlignment'), 'center); x(').code, isNull);
  });

  test('recusa: um argumento de outra análise (o intervalo já não tem o literal lido)', () {
    final outra = hostArgs("Text('a')");
    final arg = _arg(outra, 'Text.0');
    expect(editHostArg(a, _code, arg, 'b').code, isNull);
  });

  test('código que não é uma só expressão: erro e nenhum argumento', () {
    for (final bad in ['Text(', "Text('a'); void x() {}", '', 'class A {}']) {
      final r = hostArgs(bad);
      expect(r.error, isNotNull, reason: bad);
      expect(r.args, isEmpty, reason: bad);
    }
  });

  test('espaços, quebras de linha (também \\r\\n) e comentários no fim não impedem a leitura', () {
    for (final tail in ['\n', '\r\n', '  ', ' // fim', '\n// fim\n', ' /* fim */']) {
      final code = "Text('a')$tail";
      final r = hostArgs(code);
      expect(r.error, isNull, reason: 'com ${tail.codeUnits}');
      final arg = _arg(r, 'Text.0');
      final out = editHostArg(r, code, arg, 'b').code;
      expect(out, "Text('b')$tail");
    }
  });

  test('um literal inteiro fica inteiro; NaN, infinito e números enormes recusam-se', () {
    final code = 'Text(x, maxLines: 2, style: TextStyle(fontSize: 12.0))';
    final r = hostArgs(code);
    final maxLines = _arg(r, 'Text.maxLines');
    expect(editHostArg(r, code, maxLines, 2.5).code, isNull, reason: 'um int não passa a 2.5');
    expect(editHostArg(r, code, maxLines, 3.0).code, contains('maxLines: 3,'));
    expect(editHostArg(r, code, maxLines, 1e21).code, isNull);
    final size = _arg(r, 'Text.style>TextStyle.fontSize');
    expect(editHostArg(r, code, size, 14).code, contains('fontSize: 14)'));
    for (final bad in [double.nan, double.infinity, double.negativeInfinity]) {
      expect(editHostArg(r, code, size, bad).code, isNull, reason: '$bad');
      expect(editHostArg(r, code, maxLines, bad).code, isNull, reason: '$bad');
    }
  });

  test('cadeias de chamadas e cores que não se leem ficam só de leitura', () {
    final r = hostArgs('Icon(Icons.add, color: Color(0xFF000000).withOpacity(0.5), size: 0, '
        'shadows: [Shadow(color: Color(0x1FFFFFFFF))])');
    expect(r.error, isNull);
    expect(_arg(r, 'Icon.color').kind, HostArgKind.readOnly);
    expect(_arg(r, 'Icon.shadows[0]>Shadow.color').kind, HostArgKind.readOnly);
    expect(r.args.where((a) => a.path.contains('withOpacity') || a.path.contains('Color.0')), isEmpty);
  });

  test('o erro do analisador vem numa frase fixa, com o pormenor à parte', () {
    final r = hostArgs("Text('a'");
    expect(r.error, 'O código não se analisa.');
    expect(r.detail, isNotNull);
  });

  test('números negativos e inteiros continuam inteiros; a cor sai sempre como Color(0xAARRGGBB)', () {
    final arg = _arg(a, 'Padding.child>Column.children[2]>Icon.color');
    final out = editHostArg(a, _code, arg, 0xFF00FF00).code!;
    expect(out, contains('Icon(Icons.add, color: Color(0xFF00FF00))'));
    final n = _arg(a, 'Padding.child>Column.children[6]>Divider.height');
    expect(editHostArg(a, _code, n, -3).code, contains('Divider(height: -3,'));
  });
}
