// TSaveDialog e TSelectDirectoryDialog (unidade files, o file_picker de hoje): a lógica prova-se sem o plugin, com
// uma função no lugar do FilePicker (como o openUrl do TLinks).
import 'dart:typed_data';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/ide/registry_ui.dart' show createRuntime;
import 'package:dartrad_studio/runtime/dartrad_files.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Gravou = ({String fileName, int bytes, String? title, String? dir});

void main() {
  group('radSafeFileName', () {
    test('tira separadores, «..», controlo, direção e invisíveis; acrescenta a extensão de omissão; corta aos 120', () {
      expect(radSafeFileName('relatorio.pdf'), 'relatorio.pdf');
      expect(radSafeFileName('../../etc/passwd'), 'passwd');
      expect(radSafeFileName(r'C:\Windows\System32\x.dll'), 'x.dll');
      expect(radSafeFileName('a/b\\c.txt'), 'c.txt');
      expect(radSafeFileName('a:b*c?d"e<f>g|h.txt'), 'a_b_c_d_e_f_g_h.txt');
      expect(radSafeFileName('\u202Etxt.exe\u200B'), 'txt.exe');
      expect(radSafeFileName('..'), 'ficheiro');
      expect(radSafeFileName('...'), 'ficheiro');
      expect(radSafeFileName(''), 'ficheiro');
      expect(radSafeFileName('   '), 'ficheiro');
      expect(radSafeFileName('nota', defaultExt: 'txt'), 'nota.txt');
      expect(radSafeFileName('nota', defaultExt: '.csv'), 'nota.csv');
      expect(radSafeFileName('nota.md', defaultExt: 'txt'), 'nota.md', reason: 'já tem extensão');
      expect(radSafeFileName('nota', defaultExt: 'a/../b'), 'nota', reason: 'extensão de omissão inválida');
      expect(radSafeFileName('x' * 500).length, lessThanOrEqualTo(120));
      expect(radSafeFileName('${'x' * 200}.pdf', defaultExt: 'txt').endsWith('.pdf'), isTrue, reason: 'a extensão sobrevive ao corte');
      expect(radSafeFileName('CON.txt'), '_CON.txt', reason: 'nome reservado do Windows');
    });
  });

  group('endurecimento (Segurança)', () {
    test('um InitialDir de rede (UNC, WebDAV, URL, shell:) não chega à caixa: o Windows autenticava-se no anfitrião', () async {
      for (final d in [r'\atacante\partilha', '//atacante/x', r'\?\C:\x', r'\.\pipe\x', r'\h@SSL\x', 'https://x/y', 'file://h/x', 'shell:Downloads', 'SHELL:::{guid}', 'C:/ok\u0000x']) {
        String? visto = 'por-definir';
        await (TSaveDialog()..initialDir = d).executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
          visto = initialDirectory;
          return null;
        });
        expect(visto, isNull, reason: d);
        visto = 'por-definir';
        await (TSelectDirectoryDialog()..initialDir = d).executeWith(({dialogTitle, initialDirectory}) async {
          visto = initialDirectory;
          return null;
        });
        expect(visto, isNull, reason: d);
      }
      String? ok;
      await (TSaveDialog()..initialDir = r'C:\Docs\Faturas').executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
        ok = initialDirectory;
        return null;
      });
      expect(ok, r'C:\Docs\Faturas');
    });

    test('lista branca: só um caminho local de verdade chega à caixa (letra de unidade ou raiz unix, sem dois separadores seguidos nem «:»)', () async {
      for (final d in [r'/\h\s', r'\/h\s', r'/\h@SSL\s', r'file:\h\x', 'C:relativo', r'\x', 'x:y:z', 'content://p/x', 'docs/a', '~/docs']) {
        String? visto = 'por-definir';
        await (TSaveDialog()..initialDir = d).executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
          visto = initialDirectory;
          return null;
        });
        expect(visto, isNull, reason: d);
      }
      for (final d in [r'C:\Docs', 'D:/dados/x', '/home/ana/docs', '/tmp']) {
        String? visto;
        await (TSaveDialog()..initialDir = d).executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
          visto = initialDirectory;
          return null;
        });
        expect(visto, d, reason: d);
      }
    });

    test('tab, LF e CR saem dos nomes', () {
      expect(radSafeFileName('a\tb\nc\rd.txt'), 'abcd.txt');
    });

    test('Filter Delphi com vários pares: a primeira extensão', () async {
      String? nome;
      await (TSaveDialog()
            ..fileName = 'dados'
            ..filter = 'CSV (*.csv)|*.csv|Texto (*.txt)|*.txt')
          .executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
        nome = fileName;
        return null;
      });
      expect(nome, 'dados.csv');
    });

    test('path e lastError: depois de gravar, cancelar ou falhar, o path nunca fica com o caminho antigo; a falha distingue-se do cancelamento', () async {
      final d = TSaveDialog()..fileName = 'a.txt';
      await d.executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async => Uri.file('C:/x/a.txt'));
      expect(d.path, endsWith('a.txt'));
      expect(d.lastError, isNull);
      await d.executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async => null);
      expect(d.path, '', reason: 'cancelou');
      expect(d.lastError, isNull, reason: 'cancelar não é um erro');
      final ok = await d.executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async => throw Exception('disco cheio'));
      expect(ok, isFalse);
      expect(d.path, '');
      expect(d.lastError, contains('disco cheio'));
      await d.executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async => null);
      expect(d.lastError, isNull, reason: 'a chamada seguinte limpa-o');
    });

    test('um erro de programação (Error) não se engole', () async {
      final d = TSaveDialog()..fileName = 'a.txt';
      await expectLater(
        d.executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async => throw ArgumentError('mau')),
        throwsArgumentError,
      );
    });

    test('nomes enganadores: espaços repetidos, pontos falsos e invisíveis raros saem', () {
      expect(radSafeFileName('fatura.pdf${' ' * 35}.exe'), 'fatura.pdf .exe');
      expect(radSafeFileName('fatura\u2024pdf', defaultExt: 'exe'), 'faturapdf.exe');
      expect(radSafeFileName('a\u2027b\uFE52c\uFF0Ed.txt'), 'abcd.txt');
      expect(radSafeFileName('a\u3164b\u2800c\u034Fd\uFE0Fe.txt'), 'abcde.txt');
      expect(radSafeFileName('\u200D', defaultExt: 'txt'), 'ficheiro.txt', reason: 'só invisíveis: nome vazio');
    });

    test('nomes reservados completos, o corte sem substitutos soltos nem ponto final', () {
      for (final n in ['COM0', 'LPT0', 'COM¹', 'LPT²', r'CONIN$', r'CONOUT$', 'CON .txt', 'nul', 'aux.log']) {
        expect(radSafeFileName(n).startsWith('_'), isTrue, reason: n);
      }
      final emoji = '${'a' * 119}😀';
      final cortado = radSafeFileName(emoji);
      expect(cortado.length, lessThanOrEqualTo(120));
      expect(cortado.codeUnits.last >= 0xD800 && cortado.codeUnits.last <= 0xDBFF, isFalse, reason: 'sem substituto solto');
      final ponto = radSafeFileName('${'a' * 119}.b');
      expect(ponto.endsWith('.'), isFalse);
    });

    test('Filter: «*.csv» e o estilo Delphi «Texto (*.txt)|*.txt» dão a extensão certa', () async {
      for (final (f, esperado) in [('*.csv', 'dados.csv'), ('Texto (*.txt)|*.txt', 'dados.txt'), ('.md;txt', 'dados.md'), ('', 'dados')]) {
        String? nome;
        await (TSaveDialog()
              ..fileName = 'dados'
              ..filter = f)
            .executeWith(Uint8List(1), ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
          nome = fileName;
          return null;
        });
        expect(nome, esperado, reason: f);
      }
    });

    test('saveText recusa um texto de mais de 64 milhões de unidades sem o codificar', () async {
      final d = TSaveDialog()..fileName = 'a.txt';
      var chamadas = 0;
      final grande = 'x' * (TSaveDialog.maxBytes + 1);
      expect(
        await d.saveTextWith(grande, ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
          chamadas++;
          return null;
        }),
        isFalse,
      );
      expect(chamadas, 0);
    });
  });

  group('TSaveDialog', () {
    Future<Uri?> Function({required String fileName, required Uint8List bytes, String? dialogTitle, String? initialDirectory})
    gravador(List<_Gravou> log, Uri? resposta) =>
        ({required fileName, required bytes, dialogTitle, initialDirectory}) async {
          log.add((fileName: fileName, bytes: bytes.length, title: dialogTitle, dir: initialDirectory));
          return resposta;
        };

    test('grava os bytes pela caixa e devolve o caminho que o utilizador escolheu', () async {
      final log = <_Gravou>[];
      final d = TSaveDialog()
        ..title = 'Guardar relatório'
        ..fileName = 'relatorio'
        ..defaultExt = 'pdf'
        ..initialDir = 'C:/Docs';
      final ok = await d.executeWith(Uint8List.fromList([1, 2, 3]), gravador(log, Uri.file('C:/Docs/outro.pdf')));
      expect(ok, isTrue);
      expect(log.single.fileName, 'relatorio.pdf');
      expect(log.single.bytes, 3);
      expect(log.single.title, 'Guardar relatório');
      expect(log.single.dir, 'C:/Docs');
      expect(d.path, endsWith('outro.pdf'));
      expect(d.fileName, 'outro.pdf', reason: 'o nome escolhido');
    });

    test('cancelar (a caixa devolve null) dá false e não muda o nome nem o caminho', () async {
      final log = <_Gravou>[];
      final d = TSaveDialog()..fileName = 'a.txt';
      expect(await d.executeWith(Uint8List(1), gravador(log, null)), isFalse);
      expect(d.path, '');
      expect(d.fileName, 'a.txt');
    });

    test('saveText grava em UTF-8; o corte de 64 MB e os bytes vazios recusam-se sem abrir a caixa', () async {
      final log = <_Gravou>[];
      final d = TSaveDialog()..fileName = 'a.txt';
      expect(await d.saveTextWith('olá', gravador(log, Uri.file('C:/a.txt'))), isTrue);
      expect(log.single.bytes, 4, reason: 'á ocupa dois bytes');
      log.clear();
      expect(await d.executeWith(Uint8List(TSaveDialog.maxBytes + 1), gravador(log, Uri.file('C:/a.txt'))), isFalse);
      expect(log, isEmpty);
      expect(await d.executeWith(Uint8List(0), gravador(log, Uri.file('C:/a.txt'))), isFalse);
      expect(log, isEmpty);
    });

    test('uma falha da caixa (o plugin lança) dá false, sem lançar', () async {
      final d = TSaveDialog()..fileName = 'a.txt';
      final ok = await d.executeWith(
        Uint8List(1),
        ({required fileName, required bytes, dialogTitle, initialDirectory}) async => throw Exception('sem plugin'),
      );
      expect(ok, isFalse);
    });

    test('o nome vem limpo: um .rform de fora não leva a caixa a gravar para ../', () async {
      final log = <_Gravou>[];
      final d = TSaveDialog()..fileName = '../../Windows/System32/x.dll';
      await d.executeWith(Uint8List(1), gravador(log, null));
      expect(log.single.fileName, 'x.dll');
    });

    test('o Filter dá a extensão de omissão quando não há DefaultExt (a primeira)', () async {
      final log = <_Gravou>[];
      final d = TSaveDialog()
        ..fileName = 'dados'
        ..filter = 'csv;txt';
      await d.executeWith(Uint8List(1), gravador(log, null));
      expect(log.single.fileName, 'dados.csv');
    });
  });

  group('TSelectDirectoryDialog', () {
    test('devolve a pasta escolhida; cancelar dá false e caminho vazio', () async {
      String? pedido;
      final d = TSelectDirectoryDialog()
        ..title = 'Pasta de destino'
        ..initialDir = 'C:/Docs';
      expect(
        await d.executeWith(({dialogTitle, initialDirectory}) async {
          pedido = '$dialogTitle|$initialDirectory';
          return 'C:/Docs/Faturas';
        }),
        isTrue,
      );
      expect(pedido, 'Pasta de destino|C:/Docs');
      expect(d.path, 'C:/Docs/Faturas');
      expect(await d.executeWith(({dialogTitle, initialDirectory}) async => null), isFalse);
      expect(d.path, '', reason: 'cancelou: sem caminho');
      expect(await d.executeWith(({dialogTitle, initialDirectory}) async => ''), isFalse);
    });

    test('uma falha do plugin dá false, sem lançar', () async {
      final d = TSelectDirectoryDialog();
      expect(await d.executeWith(({dialogTitle, initialDirectory}) async => throw Exception('x')), isFalse);
    });
  });

  group('infraestrutura', () {
    test('os dois entram na unidade files (a de hoje, com o file_picker), não visuais, na página System', () {
      final u = radUnits['files']!;
      expect(u.packages.keys, contains('file_picker'));
      for (final t in ['TSaveDialog', 'TSelectDirectoryDialog']) {
        expect(radMeta[t]!.unit, 'files');
        expect(radMeta[t]!.nonVisual, isTrue);
        expect(radMeta[t]!.page, 'System');
        expect(radMeta[t]!.hints, isNotEmpty);
        expect(createRuntime(t).className, t);
      }
      expect(unitsUsedBy(['TSaveDialog', 'TSelectDirectoryDialog']), {'files'});
    });

    test('o código gerado importa a unidade e escreve as propriedades', () {
      final form = CompModel(type: 'TForm', name: 'Form1', children: [
        CompModel(type: 'TSaveDialog', name: 'SaveDialog1')
          ..props['FileName'] = 'relatorio'
          ..props['DefaultExt'] = 'pdf',
      ]);
      final code = generateFormBase(form);
      expect(code, contains("import '../rad/dartrad_files.dart';"));
      expect(code, contains('saveDialog1 = TSaveDialog()'));
      expect(code, contains("..fileName = 'relatorio'"));
    });
  });
}
