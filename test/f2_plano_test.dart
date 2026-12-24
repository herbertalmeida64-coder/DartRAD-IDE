// m5-ide-1-2-5 (F2), 2.º passo: o plano de mudar o nome de um símbolo, sem IDE nem servidor.
// Condições do Líder: lista e contagem antes de aplicar; um desfazer repõe os bytes; se um ficheiro
// mudou entre a resposta e a aplicação, recusa-se tudo; tudo ou nada; sem operações de ficheiro.
import 'dart:io';

import 'package:dartrad_studio/core/atomic_write.dart';
import 'package:dartrad_studio/ide/symbol_rename.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Map<String, Object?> range(int l, int a, int b) => {
  'start': {'line': l, 'character': a},
  'end': {'line': l, 'character': b},
};

void main() {
  late Directory root;
  late String a, b;
  setUp(() {
    root = Directory.systemTemp.createTempSync('f2_plano');
    Directory(p.join(root.path, 'lib', 'rad')).createSync(recursive: true);
    a = p.join(root.path, 'lib', 'a.dart');
    b = p.join(root.path, 'lib', 'b.dart');
    File(a).writeAsStringSync('int total = 1;\nint x = total;\n');
    File(b).writeAsStringSync("import 'a.dart';\r\nvar y = total;\r\n");
  });
  tearDown(() => root.deleteSync(recursive: true));

  Map<String, Object?> edit(Map<String, List<Map<String, Object?>>> byPath) => {
    'changes': {for (final e in byPath.entries) Uri.file(e.key).toString(): e.value},
  };
  String? disk(String f) => File(f).existsSync() ? File(f).readAsStringSync() : null;
  void write(String f, String t) => File(f).writeAsStringSync(t);

  test('o nome novo só aceita um identificador Dart que não seja palavra reservada', () {
    for (final ok in ['soma', '_soma2', r'$x']) {
      expect(isDartIdentifier(ok), isTrue, reason: ok);
    }
    for (final bad in ['', '2x', 'a-b', 'a b', 'class', 'if', 'void', 'ção']) {
      expect(isDartIdentifier(bad), isFalse, reason: bad);
    }
  });

  test('os nomes do desenhador recusam-se: componente, evento e símbolo de um .g.dart', () {
    const names = {'Button1', 'Button1Click'};
    expect(designerNameRefusal('Button1', names, a), isNotNull);
    expect(designerNameRefusal('Button1Click', names, a), isNotNull);
    expect(designerNameRefusal('total', const {}, p.join(root.path, 'lib', 'forms', 'form1.g.dart')), isNotNull);
    expect(designerNameRefusal('total', names, a), isNull);
  });

  test('o plano lista os ficheiros e conta as alterações', () {
    final plan = planRename(
      root.path,
      edit({
        a: [
          {'range': range(0, 4, 9), 'newText': 'soma'},
          {'range': range(1, 8, 13), 'newText': 'soma'},
        ],
        b: [
          {'range': range(1, 8, 13), 'newText': 'soma'},
        ],
      }),
      disk,
    );
    expect(plan.refusal, isNull);
    expect(plan.files.keys.map(p.basename), unorderedEquals(['a.dart', 'b.dart']));
    expect(plan.changes, 3);
  });

  test('condição 3: operações de ficheiro recusam tudo', () {
    final plan = planRename(root.path, {
      'documentChanges': [
        {
          'textDocument': {'uri': Uri.file(a).toString(), 'version': 1},
          'edits': [
            {'range': range(0, 4, 9), 'newText': 'soma'},
          ],
        },
        {'kind': 'rename', 'oldUri': Uri.file(a).toString(), 'newUri': Uri.file(b).toString()},
      ],
    }, disk);
    expect(plan.refusal, contains('ficheiro'));
    expect(plan.files, isEmpty);
  });

  test('uma edição num .g.dart, em lib/rad ou fora do projeto recusa tudo', () {
    for (final bad in [
      p.join(root.path, 'lib', 'forms', 'form1.g.dart'),
      p.join(root.path, 'lib', 'rad', 'x.dart'),
      p.join(Directory.systemTemp.path, 'fora_f2.dart'),
    ]) {
      final plan = planRename(
        root.path,
        edit({
          a: [
            {'range': range(0, 4, 9), 'newText': 'soma'},
          ],
          bad: [
            {'range': range(0, 0, 1), 'newText': 'z'},
          ],
        }),
        disk,
      );
      expect(plan.refusal, isNotNull, reason: bad);
      expect(plan.files, isEmpty, reason: bad);
    }
  });

  test('sem edições não há nada a aplicar', () {
    expect(planRename(root.path, null, disk).refusal, isNotNull);
    expect(planRename(root.path, edit({}), disk).refusal, isNotNull);
  });

  test('condição 1: aplica em todos e um só desfazer repõe os bytes', () {
    final beforeA = File(a).readAsBytesSync(), beforeB = File(b).readAsBytesSync();
    final plan = planRename(
      root.path,
      edit({
        a: [
          {'range': range(0, 4, 9), 'newText': 'soma'},
          {'range': range(1, 8, 13), 'newText': 'soma'},
        ],
        b: [
          {'range': range(1, 8, 13), 'newText': 'soma'},
        ],
      }),
      disk,
    );
    final r = applyRenamePlan(plan, disk, write);
    expect(r.refusal, isNull);
    expect(File(a).readAsStringSync(), 'int soma = 1;\nint x = soma;\n');
    expect(File(b).readAsStringSync(), "import 'a.dart';\r\nvar y = soma;\r\n");
    expect(undoRename(r.undo!, disk, write), isNull);
    expect(File(a).readAsBytesSync(), beforeA);
    expect(File(b).readAsBytesSync(), beforeB);
  });

  Map<String, Object?> twoFiles() => edit({
    a: [
      {'range': range(0, 4, 9), 'newText': 'soma'},
    ],
    b: [
      {'range': range(1, 8, 13), 'newText': 'soma'},
    ],
  });

  test('revisão HIGH 2: uma escrita que falha a meio repõe os ficheiros já escritos e recusa tudo', () {
    final beforeA = File(a).readAsStringSync(), beforeB = File(b).readAsStringSync();
    final plan = planRename(root.path, twoFiles(), disk);
    var n = 0;
    void failSecond(String f, String t) {
      if (++n == 2) throw const FileSystemException('bloqueado');
      write(f, t);
    }

    final r = applyRenamePlan(plan, disk, failSecond);
    expect(r.refusal, contains('bloqueado'));
    expect(r.undo, isNull);
    expect(File(a).readAsStringSync(), beforeA);
    expect(File(b).readAsStringSync(), beforeB);
  });

  test('Segurança (perda de dados): um escritor que corta a meio e lança deixa o ficheiro como estava', () {
    final beforeA = File(a).readAsStringSync(), beforeB = File(b).readAsStringSync();
    final plan = planRename(root.path, twoFiles(), disk);
    var n = 0;
    void halfAndThrow(String f, String t) {
      if (++n == 2) {
        File(f).writeAsStringSync(t.substring(0, t.length ~/ 2)); // metade
        throw const FileSystemException('disco cheio');
      }
      write(f, t);
    }

    final r = applyRenamePlan(plan, disk, halfAndThrow);
    expect(r.refusal, contains('disco cheio'));
    expect(File(a).readAsStringSync(), beforeA);
    expect(File(b).readAsStringSync(), beforeB, reason: 'o que falhou a meio também se repõe');
  });

  test('escrita atómica: se o rename falhar, o original fica e não sobra temporário', () {
    final before = File(a).readAsStringSync();
    // Só leitura: o rename por cima falha no Windows.
    final ro = Process.runSync('attrib', ['+R', a]);
    addTearDown(() => Process.runSync('attrib', ['-R', a]));
    if (ro.exitCode != 0) return;
    expect(() => writeTextAtomic(a, 'outro'), throwsA(isA<FileSystemException>()));
    expect(File(a).readAsStringSync(), before);
    final sobras = Directory(p.dirname(a)).listSync().where((e) => e.path.endsWith('.tmp'));
    expect(sobras, isEmpty);
    writeTextAtomic(b, 'novo\n');
    expect(File(b).readAsStringSync(), 'novo\n');
    expect(Directory(p.dirname(b)).listSync().where((e) => e.path.endsWith('.tmp')), isEmpty);
  });

  test('escrita atómica: um hard link no projeto para um ficheiro de fora não muda o de fora', () async {
    if (!Platform.isWindows) return;
    final fora = Directory.systemTemp.createTempSync('f2_fora_');
    addTearDown(() => fora.deleteSync(recursive: true));
    final alvo = File(p.join(fora.path, 'alvo.dart'))..writeAsStringSync('int total = 0;\n');
    final link = p.join(root.path, 'lib', 'ligado.dart');
    final r = await Process.run('cmd', ['/c', 'mklink', '/H', link, alvo.path]);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
    writeTextAtomic(link, 'int soma = 0;\n');
    expect(File(link).readAsStringSync(), 'int soma = 0;\n');
    expect(alvo.readAsStringSync(), 'int total = 0;\n', reason: 'o ficheiro de fora não pode mudar');
  });

  test('o mesmo ficheiro por dois caminhos (uma junção) conta uma vez no plano', () async {
    if (!Platform.isWindows) return;
    final j = p.join(root.path, 'atalho');
    final r = await Process.run('cmd', ['/c', 'mklink', '/J', j, p.join(root.path, 'lib')]);
    if (r.exitCode != 0) return;
    final plan = planRename(root.path, {
      'changes': {
        Uri.file(a).toString(): [
          {'range': range(0, 4, 9), 'newText': 'soma'},
        ],
        Uri.file(p.join(j, 'a.dart')).toString(): [
          {'range': range(1, 8, 13), 'newText': 'soma'},
        ],
      },
    }, disk);
    expect(plan.refusal, isNull);
    expect(plan.files, hasLength(1));
    expect(plan.changes, 2);
  });

  test('2.ª revisão MEDIUM: se a reposição também falha, a mensagem diz que ficheiros ficaram mudados', () {
    final plan = planRename(root.path, twoFiles(), disk);
    var n = 0;
    void failAfterFirst(String f, String t) {
      if (++n >= 2) throw const FileSystemException('bloqueado');
      write(f, t);
    }

    final r = applyRenamePlan(plan, disk, failAfterFirst);
    expect(r.refusal, contains('a.dart'), reason: 'o a.dart ficou mudado e a mensagem tem de o dizer');
    expect(r.refusal, contains('à mão'));
  });

  test('revisão HIGH 3: o desfazer recusa se um ficheiro mudou depois da aplicação (não apaga o que se escreveu)', () {
    final plan = planRename(root.path, twoFiles(), disk);
    final r = applyRenamePlan(plan, disk, write);
    File(a).writeAsStringSync('${File(a).readAsStringSync()}// escrito depois\n');
    final escrito = File(a).readAsStringSync(), bDepois = File(b).readAsStringSync();
    expect(undoRename(r.undo!, disk, write), contains('a.dart'));
    expect(File(a).readAsStringSync(), escrito);
    expect(File(b).readAsStringSync(), bDepois, reason: 'tudo ou nada: o b também fica');
  });

  test('revisão HIGH 3: o desfazer de várias aplicações juntas (um comando) repõe o primeiro antes', () {
    final original = File(a).readAsStringSync();
    final p1 = planRename(root.path, edit({a: [{'range': range(0, 4, 9), 'newText': 'soma'}]}), disk);
    final r1 = applyRenamePlan(p1, disk, write);
    final p2 = planRename(root.path, edit({a: [{'range': range(0, 4, 8), 'newText': 'cont'}]}), disk);
    final r2 = applyRenamePlan(p2, disk, write);
    expect(undoRename(r1.undo!.merge(r2.undo!), disk, write), isNull);
    expect(File(a).readAsStringSync(), original);
  });

  test('revisão MEDIUM: intervalos sobrepostos ou fora do texto recusam tudo', () {
    final overlap = planRename(
      root.path,
      edit({
        a: [
          {'range': range(0, 4, 9), 'newText': 'soma'},
          {'range': range(0, 6, 11), 'newText': 'x'},
        ],
      }),
      disk,
    );
    expect(overlap.refusal, contains('não batem certo'));
    final fora = planRename(
      root.path,
      edit({
        a: [
          {'range': range(7, 0, 3), 'newText': 'x'},
        ],
      }),
      disk,
    );
    expect(fora.refusal, contains('não batem certo'));
  });

  test('revisão MEDIUM: um .G.DART em maiúsculas também é código gerado', () {
    final gen = p.join(root.path, 'lib', 'forms', 'FORM1.G.DART');
    File(gen)
      ..createSync(recursive: true)
      ..writeAsStringSync('int total = 0;\n');
    final plan = planRename(
      root.path,
      edit({
        gen: [
          {'range': range(0, 4, 9), 'newText': 'soma'},
        ],
      }),
      disk,
    );
    expect(plan.refusal, contains('gerado'));
  });

  test('revisão MEDIUM: o mesmo ficheiro com maiúsculas diferentes conta uma vez (as edições juntam-se)', () {
    if (!Platform.isWindows) return;
    final plan = planRename(root.path, {
      'changes': {
        Uri.file(a).toString(): [
          {'range': range(0, 4, 9), 'newText': 'soma'},
        ],
        Uri.file(a.toUpperCase()).toString(): [
          {'range': range(1, 8, 13), 'newText': 'soma'},
        ],
      },
    }, disk);
    expect(plan.refusal, isNull);
    expect(plan.files, hasLength(1));
    expect(plan.changes, 2);
    applyRenamePlan(plan, disk, write);
    expect(File(a).readAsStringSync(), 'int soma = 1;\nint x = soma;\n');
  });

  test('condição 2: se um ficheiro mudou depois da resposta, recusa-se tudo e nada muda', () {
    final plan = planRename(
      root.path,
      edit({
        a: [
          {'range': range(0, 4, 9), 'newText': 'soma'},
        ],
        b: [
          {'range': range(1, 8, 13), 'newText': 'soma'},
        ],
      }),
      disk,
    );
    File(b).writeAsStringSync("import 'a.dart';\r\nvar y = total; // mudou\r\n");
    final beforeA = File(a).readAsStringSync();
    final r = applyRenamePlan(plan, disk, write);
    expect(r.refusal, contains('b.dart'));
    expect(r.undo, isNull);
    expect(File(a).readAsStringSync(), beforeA);
  });
}
