// O inspetor do código nos hosts, fatia 2 (m5-ide-1-2-3): os hosts importados guardam o código numa
// linha `host.builder = (context) => <expressão>;` da unidade. Lê-se e edita-se por offsets, sem tocar
// no resto da unidade; ao reimportar, compara-se com o código guardado na importação (ImportedCode) e
// só se reaplica a edição quando a origem não mudou.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/host_args.dart';
import 'package:dartrad_studio/core/host_builder.dart';
import 'package:dartrad_studio/core/host_compare.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';

const _expr = '''Padding(
      padding: const EdgeInsets.all(8), // margem
      child: Text('Olá', textAlign: TextAlign.center),
    )''';

String _unit([String expr = _expr]) => '''
import 'package:flutter/material.dart';

// O código do utilizador, que nunca se toca.
class Form1 extends Form1Base {
  void formCreate(TComponent sender) {
    final x = 1; // host1.builder = isto é um comentário
    host1.builder = (context) => $expr;
    host2.builder = (context) => const Text('outro');
    ligar(x);
  }

  void ligar(int x) {}
}
''';

HostArg _arg(HostArgs a, String path) => a.args.firstWhere((x) => x.path == path);

void main() {
  group('o builder na unidade', () {
    test('acha a expressão do host, com o intervalo dela na unidade', () {
      final u = _unit();
      final b = hostBuilder(u, 'Host1')!;
      expect(b.reason, isNull);
      expect(b.code, _expr);
      expect(u.substring(b.start, b.end), _expr);
      expect(hostBuilder(u, 'Host2')!.code, "const Text('outro')");
      expect(hostBuilder(u, 'Host3'), isNull, reason: 'sem builder na unidade');
    });

    test('editar um argumento só muda esse pedaço: a unidade inteira fica igual à volta', () {
      final u = _unit();
      final b = hostBuilder(u, 'Host1')!;
      final a = hostArgs(b.code);
      final arg = _arg(a, 'Padding.child>Text.0');
      final r = editHostBuilderArg(u, b, a, arg, 'Adeus');
      expect(r.reason, isNull);
      final at = b.start + arg.offset;
      expect(r.unit, u.replaceRange(at, b.start + arg.end, "'Adeus'"));
      expect((r.step!.at, r.step!.old, r.step!.now), (at, "'Olá'", "'Adeus'"));
      expect(r.step!.pre, u.substring(at - r.step!.pre.length, at));
    });

    test('acha só o builder do host certo: this.host1, host10, strings e comentários não contam', () {
      String u(String body) => 'class F extends FBase {\n  void formCreate(TComponent sender) {\n    $body\n  }\n}\n';
      final a = hostBuilder(u("this.host1.builder = (context) => Text('a');"), 'Host1')!;
      expect(a.reason, isNull);
      expect(a.code, "Text('a')");
      final b = u("host10.builder = (context) => Text('x');\n    final s = 'host1.builder = (context) => y';");
      expect(hostBuilder(b, 'Host1'), isNull);
      expect(hostBuilder(b, 'Host10')!.code, "Text('x')");
    });

    test('um builder com erros de sintaxe fica só de leitura', () {
      final b = hostBuilder(_unit("Padding(child: Text('a', )"), 'Host1');
      expect(b, isNotNull);
      expect(b!.reason, isNotNull);
    });

    test('desfazer: um literal curto que calhe na mesma posição depois de a unidade mudar não chega', () {
      const curto = 'Padding(padding: const EdgeInsets.all(8), child: Text(x, maxLines: 1))';
      final u = _unit(curto);
      final b = hostBuilder(u, 'Host1')!;
      final a = hostArgs(b.code);
      final r = editHostBuilderArg(u, b, a, _arg(a, 'Padding.child>Text.maxLines'), 2);
      final step = r.step!;
      // Mete-se texto antes do builder de modo a que, na mesma posição, fique outro "2".
      final at = step.at;
      final unit = r.unit!;
      final mexida = '${unit.substring(0, at - 5)}2${unit.substring(at - 5)}';
      final engano = '${mexida.substring(0, at)}2${mexida.substring(at + 1)}';
      expect(engano.substring(at, at + 1), '2');
      expect(undoHostCodeStep(engano, step), isNull);
    });

    test('recusa: a unidade mudou entre a leitura e a edição', () {
      final u = _unit();
      final b = hostBuilder(u, 'Host1')!;
      final a = hostArgs(b.code);
      final mudou = u.replaceFirst('margem', 'espaço à volta');
      final r = editHostBuilderArg(mudou, b, a, _arg(a, 'Padding.padding>EdgeInsets.all.0'), 4);
      expect(r.unit, isNull);
      expect(r.reason, isNotNull);
    });

    test('só de leitura, com o motivo: dois builders, um corpo { }, dentro de um if ou de uma closure', () {
      String with2(String body) => '''
class F extends FBase {
  void formCreate(TComponent sender) {
    $body
  }
}
''';
      for (final body in [
        "host1.builder = (context) => Text('a');\n    host1.builder = (context) => Text('b');",
        "host1.builder = (context) { return Text('a'); };",
        "if (x) host1.builder = (context) => Text('a');",
        "lista.forEach((e) { host1.builder = (context) => Text('a'); });",
      ]) {
        final b = hostBuilder(with2(body), 'Host1');
        expect(b, isNotNull, reason: body);
        expect(b!.reason, isNotNull, reason: body);
      }
    });

    test('desfazer um passo: só repõe o literal se ainda lá estiver o novo; senão recusa', () {
      final u = _unit();
      final b = hostBuilder(u, 'Host1')!;
      final a = hostArgs(b.code);
      final r = editHostBuilderArg(u, b, a, _arg(a, 'Padding.child>Text.0'), 'Adeus');
      final step = r.step!;
      // Escrever noutro sítio da unidade (depois do builder) não impede o desfazer.
      final escrito = r.unit!.replaceFirst('ligar(x);', 'ligar(x);\n    ligar(2);');
      final back = undoHostCodeStep(escrito, step);
      expect(back, u.replaceFirst('ligar(x);', 'ligar(x);\n    ligar(2);'));
      expect(redoHostCodeStep(back!, step), escrito);
      // Escrever por cima do literal: recusa.
      expect(undoHostCodeStep(r.unit!.replaceFirst("'Adeus'", "'Outro'"), step), isNull);
      // Escrever antes do builder (as posições mudam): recusa, não estraga nada.
      expect(undoHostCodeStep('// novo\n${r.unit!}', step), isNull);
    });
  });

  group('reimportar: comparar e reaplicar', () {
    const base = "Text('Olá', textAlign: TextAlign.center)";
    const meu = "Text('Adeus', textAlign: TextAlign.center)";
    const origemNova = "Text('Olá', textAlign: TextAlign.end)";

    test('os quatro estados, e "sem original guardado" sem o ImportedCode', () {
      expect(compareHost(imported: base, mine: base, origin: base).state, HostCompareState.same);
      expect(compareHost(imported: base, mine: meu, origin: base).state, HostCompareState.editedHere);
      expect(compareHost(imported: base, mine: base, origin: origemNova).state, HostCompareState.changedAtOrigin);
      final ambos = compareHost(imported: base, mine: meu, origin: origemNova);
      expect(ambos.state, HostCompareState.changedBoth);
      expect(ambos.diffs.map((d) => d.path), containsAll(['Text.0', 'Text.textAlign']));
      expect(compareHost(imported: null, mine: meu, origin: origemNova).state, HostCompareState.noOriginal);
    });

    test('substituir: só se reaplica quando a origem está igual ao ImportedCode', () {
      expect(reapplyHostEdit(imported: base, mine: meu, origin: base).code, meu);
      expect(reapplyHostEdit(imported: base, mine: base, origin: origemNova).code, origemNova);
    });

    test('mudou nos dois: fica a origem e a edição vai anotada para o relatório, nunca em silêncio', () {
      final r = reapplyHostEdit(imported: base, mine: meu, origin: origemNova);
      expect(r.code, origemNova);
      expect(r.notes, isNotEmpty);
      expect(r.notes.join('\n'), contains("'Adeus'"));
      final sem = reapplyHostEdit(imported: null, mine: meu, origin: origemNova);
      expect(sem.code, origemNova);
      expect(sem.notes.join('\n'), contains('sem original guardado'));
    });

    test('o projeto já igual à origem: nada a anotar', () {
      expect(reapplyHostEdit(imported: base, mine: origemNova, origin: origemNova).notes, isEmpty);
    });

    test('uma edição fora dos argumentos (código à mão) vai inteira para o relatório', () {
      const aMao = "Text('Olá', textAlign: TextAlign.center) // à mão";
      final r = reapplyHostEdit(imported: base, mine: '$aMao\n', origin: origemNova);
      expect(r.code, origemNova);
      expect(r.notes.join('\n'), contains('// à mão'));
    });
  });

  group('o ImportedCode no .rform', () {
    CompModel form() {
      final root = newFormModel('Form1');
      final h = CompModel(type: 'TWidgetHost', name: 'Host1', props: {
        'AutoSize': true,
        hostImportedCodeKey: "Text('SEGREDO_DO_ORIGINAL')",
      });
      root.children.add(h);
      h.parent = root;
      return root;
    }

    test('nunca vai para o código gerado', () {
      expect(generateFormBase(form()), isNot(contains('SEGREDO_DO_ORIGINAL')));
      expect(generateFormBase(form()), isNot(contains(hostImportedCodeKey)));
    });

    test('o .rform abre e grava igual: a prop fica, e o código gerado é o mesmo que sem ela', () {
      final text = encodeForm(form());
      final back = decodeForm(text);
      expect(encodeForm(back), text);
      final sem = form()..find('Host1')!.props.remove(hostImportedCodeKey);
      expect(generateFormBase(back), generateFormBase(sem));
    });
  });
}
