// Casos reduzidos do curto do degrau 9 (8160a70): com o LayoutBuilder do painel_ecra de um projeto real
// convertido, o FormPainelCorpo deixou de compilar (as variáveis do build() passaram a campos,
// e um campo não se promove dentro de um `if` de uma lista) e ganhou avisos (um `?? 0` num
// valor que o Dart sabe não ser nulo).
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('um campo anulável testado num if de uma lista leva o ! (era uma local do build)', () {
    const code = '''
class TFrameCurva extends TFrameCurvaBase {
  late List<int> ev;
  List<int>? pv;
  late int fimX;
  void formCreate() {
    hostLinha.builder = (context) => Coluna(children: [
      if (pv != null) Linha(pontos: pv, cor: 1),
      Linha(pontos: ev),
    ]);
  }
  void _prepareBuild() {
    fimX = [ev.last, if (pv != null) pv.last].reduce((a, b) => a > b ? a : b);
  }
}
''';
    final out = promoteFieldConditions(code, <String>{});
    expect(out, contains('if (pv != null) Linha(pontos: pv!, cor: 1)'));
    expect(out, contains('if (pv != null) pv!.last'));
    // O ev não é testado: fica como está.
    expect(out, contains('[ev.last,'));
    expect(out, contains('Linha(pontos: ev)'));
  });

  test('um if de uma lista com uma local do mesmo nome: o Dart promove-a, não leva !', () {
    const code = '''
class TFrameCurva extends TFrameCurvaBase {
  List<int>? pv;
  int f() {
    final List<int>? pv = null;
    return [if (pv != null) pv.last].length;
  }
}
''';
    expect(promoteFieldConditions(code, <String>{}), contains('if (pv != null) pv.last'));
  });

  test('o else de um if de uma lista (pv == null) também leva o !; uma segunda passagem não mexe', () {
    const code = """
class TFrameCurva extends TFrameCurvaBase {
  List<int>? pv;
  int? a;
  int f() => [if (pv == null) 0 else pv.last, if (a != null && pv != null) a + pv.first].length;
}
""";
    final out = promoteFieldConditions(code, <String>{});
    expect(out, contains('if (pv == null) 0 else pv!.last'));
    expect(out, contains('if (a != null && pv != null) a! + pv!.first'));
    expect(promoteFieldConditions(out, <String>{}), out);
  });

  test('um parâmetro de uma closure ou a variável de um for com o nome do campo: não leva !', () {
    const code = """
class TFrameCurva extends TFrameCurvaBase {
  List<int>? pv;
  List<List<int>?> xs = [];
  Object f() => xs.map((pv) => [if (pv != null) pv.last]);
  Object g() => [for (final pv in xs) if (pv != null) pv.last];
}
""";
    final out = promoteFieldConditions(code, <String>{});
    expect(out, contains('xs.map((pv) => [if (pv != null) pv.last])'));
    expect(out, contains('for (final pv in xs) if (pv != null) pv.last'));
  });

  group('a posição de uma barra de progresso', () {
    const source = '''
import 'package:flutter/material.dart';

class Barra extends StatelessWidget {
  const Barra({super.key, required this.pct});
  final double pct;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(value: pct.clamp(0, 1));
}
''';
    final at = source.indexOf('pct.clamp(0, 1)');
    final span = '$at:${at + 'pct.clamp(0, 1)'.length}';

    String code(ResolvedTypes? resolved) =>
        (resolved == null ? importFlutterSource(source) : importFlutterSource(source, resolved: resolved)).screens.single.code;

    test('com o tipo resolvido e não anulável: sem ?? 0 (era o aviso dead_null_aware)', () {
      final out = code(ResolvedTypes({span: 'num'}, const {}));
      expect(out, contains('.position = (pct.clamp(0, 1)) * 100;'));
      expect(out, isNot(contains('?? 0) * 100')));
    });

    test('um nome solto (o tipo registado pode ser o promovido, e o nome passa a campo): fica o ?? 0', () {
      const solto = """
import 'package:flutter/material.dart';

class Barra extends StatelessWidget {
  const Barra({super.key, this.pct});
  final double? pct;

  @override
  Widget build(BuildContext context) {
    final p = pct;
    if (p == null) return const Text('-');
    return CircularProgressIndicator(value: p);
  }
}
""";
      final i = solto.indexOf('value: p') + 'value: '.length;
      final out = importFlutterSource(solto, resolved: ResolvedTypes({'$i:${i + 1}': 'double'}, const {}))
          .screens
          .single
          .code;
      expect(out, isNot(contains('.position = (p) * 100;')));
    });

    test('anulável ou sem tipos: fica o ?? 0, como hoje', () {
      expect(code(ResolvedTypes({span: 'double?'}, const {})), contains('.position = (pct.clamp(0, 1) ?? 0) * 100;'));
      expect(code(null), contains('.position = (pct.clamp(0, 1) ?? 0) * 100;'));
    });
  });
}
