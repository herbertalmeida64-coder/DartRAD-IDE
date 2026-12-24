// m5-ide-1-2-24 (a regressão de um projeto real no lote 60, culpado: m5-ide-1-2-20): esse projeto aponta por `path:` ABSOLUTO
// para o projeto irmão numa pasta irmã, que não é da cópia, da origem nem da pasta-mãe da origem. Sem o
// lib/ do projeto irmão o gerado fica sem AppL10n/delegates e 10 formulários caem com «Null check operator».
// Decisão do Líder (15/12): uma lista PRÓPRIA (tool/banco/leitura_path.txt) que só autoriza LER os nomes do lib/ de
// um path:, nunca executar; só entradas EXATAS, cada uma com o motivo e o projeto que a pede; a lista de confiança
// da execução não muda.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tool/portao_seguro.dart';

void main() {
  const dest = r'C:\saida\projetos\tenda_bible';
  const src = r'C:\Users\exemplo\Documents\Delphi Projetos\IgrejaAnglicanaTenda\packages\tenda_bible';
  const tendaApp = r'C:\Users\exemplo\Documents\Delphi Projetos\IgrejaAnglicanaTenda-dartrad\app';
  const tendaBible = r'C:\Users\exemplo\Documents\Delphi Projetos\IgrejaAnglicanaTenda-dartrad\packages\tenda_bible';

  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_leitura_'));
  tearDown(() => tmp.deleteSync(recursive: true));

  String lista(String text) {
    final f = File(p.join(tmp.path, 'leitura_path.txt'))..writeAsStringSync(text);
    return f.path;
  }

  bool ok(String dep, {List<String> readable = const []}) =>
      pathDependencyReadable(dep, dest: dest, src: src, trusted: const [], readable: readable);

  group('readReadablePaths: só entradas exatas, com motivo e projeto', () {
    test('uma entrada por linha: caminho | motivo | projeto; comentários e linhas vazias ignoram-se', () {
      final f = lista('# a lista de leitura\n\n$tendaApp | AppL10n e os delegates do tenda | tenda\n');
      expect(readReadablePaths(f), [p.normalize(tendaApp)]);
    });

    test('sem motivo ou sem projeto, ou relativa, ou com «..»: não autoriza nada', () {
      final f = lista(
        '$tendaApp | só o motivo\n'
        '$tendaApp |  | tenda\n'
        'packages\\x | motivo | tenda\n'
        r'C:\a\..\Windows | motivo | tenda'
        '\n',
      );
      expect(readReadablePaths(f), isEmpty);
    });

    test('%USERPROFILE% expande-se na leitura (o nome do utilizador não vai escrito no repositório)', () {
      final f = lista(
        r'%USERPROFILE%\Documents\Delphi Projetos\IgrejaAnglicanaTenda-dartrad\app | motivo | tenda'
        '\n'
        r'%userprofile%\Documents\Delphi Projetos\IgrejaAnglicanaTenda-dartrad\packages\tenda_bible | motivo | tenda'
        '\n',
      );
      expect(readReadablePaths(f, env: const {'USERPROFILE': r'C:\Users\exemplo'}), [p.normalize(tendaApp), p.normalize(tendaBible)]);
    });

    test('%USERPROFILE% sem valor, ou que leva a «..» ou a um caminho relativo, não autoriza nada', () {
      final f = lista(r'%USERPROFILE%\x | motivo | tenda' '\n');
      expect(readReadablePaths(f, env: const {}), isEmpty, reason: 'sem USERPROFILE');
      expect(readReadablePaths(f, env: const {'USERPROFILE': 'relativo'}), isEmpty, reason: 'relativo');
      expect(readReadablePaths(f, env: const {'USERPROFILE': r'C:\a\..\Windows'}), isEmpty, reason: 'com «..»');
    });

    test('sem o ficheiro, nenhuma', () {
      expect(readReadablePaths(p.join(tmp.path, 'nao_existe.txt')), isEmpty);
    });
  });

  group('pathDependencyReadable com a lista de leitura', () {
    test('(i) o tenda: sem a lista o tenda_app não se lê (a regressão); com as duas entradas lê-se', () {
      expect(ok(tendaApp), isFalse, reason: 'é o que partiu o lote 60');
      expect(ok(tendaApp, readable: [tendaApp, tendaBible]), isTrue);
      expect(ok(tendaBible, readable: [tendaApp, tendaBible]), isTrue);
    });

    test('(ii) uma pasta fora das duas listas continua sem leitura', () {
      expect(ok(r'C:\Users\exemplo\.ssh', readable: [tendaApp, tendaBible]), isFalse);
      expect(ok(r'C:\Users\exemplo\Documents\Delphi Projetos\IgrejaAnglicanaTenda-seguranca\app', readable: [tendaApp]), isFalse);
    });

    test('(iv) só entradas exatas: a pasta-mãe e a filha de uma entrada não passam', () {
      expect(ok(p.dirname(tendaApp), readable: [tendaApp]), isFalse, reason: 'a mãe');
      expect(ok('$tendaApp\\lib', readable: [tendaApp]), isFalse, reason: 'a filha');
      expect(ok('$tendaApp\\..\\..\\Windows', readable: [tendaApp]), isFalse, reason: 'a que sai por «..»');
      expect(ok(tendaApp.toUpperCase(), readable: [tendaApp]), isTrue, reason: 'maiúsculas contam como o mesmo caminho');
    });
  });

  group('o portão usa a lista de leitura', () {
    test('o scan do portão passa a lista de leitura à regra', () {
      final portao = File(p.join('tool', 'portao.dart')).readAsStringSync();
      expect(portao, contains('readReadablePaths(readablePathsFile())'));
      expect(portao, contains('readable: readable'));
    });
  });
}
