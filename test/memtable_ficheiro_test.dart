// TMemTable com FileName e AutoSave (m4-importador-1-1-7, achado 1 da prova do zero): os dados ficam
// no disco sem código. Lê o JSON ao abrir (sem ficheiro, o JsonData é o começo) e grava a cada Post e
// Delete; um nome sem pasta fica na pasta de dados da app (Application.dataDir).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_memtable_'));
  tearDown(() {
    Application.dataDir = null;
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  TMemTable tabela(String fileName, {String jsonData = '', bool autoSave = true}) => TMemTable()
    ..name = 'Clientes'
    ..fileName = fileName
    ..jsonData = jsonData
    ..autoSave = autoSave;

  List<Object?> nomes(TMemTable t) => [for (final r in t.rows) r['nome']];

  test('cria, grava, fecha e reabre com os mesmos registos', () async {
    final f = p.join(tmp.path, 'clientes.json');
    final t = tabela(f);
    await t.open();
    expect(t.isEmpty, isTrue);
    t.insert({'nome': 'Ana', 'idade': 30, 'ativo': true});
    await t.post();
    t.insert({'nome': 'Rui', 'idade': 41, 'ativo': false});
    await t.post();
    expect(File(f).existsSync(), isTrue, reason: 'o AutoSave gravou a cada Post');
    t.close();

    final outra = tabela(f);
    await outra.open();
    expect(outra.rows, [
      {'nome': 'Ana', 'idade': 30, 'ativo': true},
      {'nome': 'Rui', 'idade': 41, 'ativo': false},
    ]);
  });

  test('sem ficheiro, começa pelo JsonData; depois manda o ficheiro', () async {
    final f = p.join(tmp.path, 'dados', 'clientes.json');
    final t = tabela(f, jsonData: '[{"nome": "Exemplo"}]');
    await t.open();
    expect(nomes(t), ['Exemplo']);
    expect(File(f).existsSync(), isFalse, reason: 'abrir não grava');
    t.insert({'nome': 'Ana'});
    await t.post();
    expect(File(f).existsSync(), isTrue, reason: 'a pasta cria-se ao gravar');

    final outra = tabela(f, jsonData: '[{"nome": "Exemplo"}]');
    await outra.open();
    expect(nomes(outra), ['Exemplo', 'Ana'], reason: 'o ficheiro ganha ao JsonData');
  });

  test('editar e apagar também ficam gravados', () async {
    final f = p.join(tmp.path, 'clientes.json');
    final t = tabela(f, jsonData: '[{"nome": "Ana"}, {"nome": "Rui"}, {"nome": "Eva"}]');
    await t.open();
    t.moveTo(1);
    t['nome'] = 'Rui Silva';
    await t.post();
    t.moveTo(2);
    await t.delete();

    final outra = tabela(f);
    await outra.open();
    expect(nomes(outra), ['Ana', 'Rui Silva']);
  });

  test('com AutoSave desligado só grava com saveToFile()', () async {
    final f = p.join(tmp.path, 'clientes.json');
    final t = tabela(f, autoSave: false);
    await t.open();
    t.insert({'nome': 'Ana'});
    await t.post();
    expect(File(f).existsSync(), isFalse);
    await t.saveToFile();
    expect(jsonDecode(File(f).readAsStringSync()), [
      {'nome': 'Ana'},
    ]);
  });

  test('gravar não deixa o ficheiro temporário para trás e substitui o anterior', () async {
    final f = p.join(tmp.path, 'clientes.json');
    final t = tabela(f);
    await t.open();
    t.insert({'nome': 'Ana'});
    await t.post();
    t.insert({'nome': 'Rui'});
    await t.post();
    expect(Directory(tmp.path).listSync().map((e) => p.basename(e.path)), ['clientes.json']);
  });

  test('datas gravam-se em texto ISO 8601', () async {
    final f = p.join(tmp.path, 'clientes.json');
    final t = tabela(f);
    await t.open();
    t.insert({'nome': 'Ana', 'desde': DateTime.utc(2026, 12, 7)});
    await t.post();
    expect(File(f).readAsStringSync(), contains('2026-12-07T00:00:00.000Z'));
  });

  test('um ficheiro estragado: o Open falha com o motivo e o ficheiro fica como estava', () async {
    final f = File(p.join(tmp.path, 'clientes.json'))..writeAsStringSync('{não é uma lista');
    final t = tabela(f.path);
    var erros = 0;
    t.onError = (_) => erros++;
    await t.open();
    expect(erros, 1);
    expect(t.lastError, isA<FormatException>());
    expect(f.readAsStringSync(), '{não é uma lista', reason: 'não se escreve por cima do que não se leu');
  });

  test('um ficheiro que não se leu não é gravado por cima (nem com AutoSave)', () async {
    final f = File(p.join(tmp.path, 'clientes.json'))..writeAsStringSync('{não é uma lista');
    final t = tabela(f.path);
    final erros = <Object?>[];
    t.onError = (_) => erros.add(t.lastError);
    await t.open();
    t.insert({'nome': 'Ana'});
    await t.post();
    expect(f.readAsStringSync(), '{não é uma lista', reason: 'os dados do ficheiro não se perdem');
    expect(erros.last, isA<StateError>());
    expect('${erros.last}', contains('clientes.json'));
  });

  test('gravar antes de a abertura acabar não apaga o ficheiro', () async {
    final f = File(p.join(tmp.path, 'clientes.json'))..writeAsStringSync('[{"nome": "Ana"}, {"nome": "Rui"}]');
    final t = tabela(f.path);
    var erros = 0;
    t.onError = (_) => erros++;
    t.insert({'nome': 'Eva'});
    await t.post();
    expect(jsonDecode(f.readAsStringSync()), hasLength(2));
    expect(erros, 1);
  });

  test('se gravar falhar, o erro vai para o OnError', () async {
    // A "pasta" é um ficheiro: não se consegue criar o ficheiro lá dentro.
    final bloqueio = File(p.join(tmp.path, 'bloqueio'))..writeAsStringSync('x');
    final t = tabela(p.join(bloqueio.path, 'clientes.json'));
    var erros = 0;
    t.onError = (_) => erros++;
    await t.open();
    t.insert({'nome': 'Ana'});
    await t.post();
    expect(erros, 1);
    expect(t.lastError, isA<FileSystemException>());
    expect(nomes(t), ['Ana'], reason: 'o registo fica na memória');
  });

  test('um nome sem pasta fica na pasta de dados da app (Application.dataDir)', () async {
    Application.dataDir = tmp.path;
    final t = tabela('clientes.json');
    expect(t.filePath, p.join(tmp.path, 'clientes.json'));
    await t.open();
    t.insert({'nome': 'Ana'});
    await t.post();
    expect(File(p.join(tmp.path, 'clientes.json')).existsSync(), isTrue);
  });

  group('a pasta de dados por omissão', () {
    test('Windows: %APPDATA%\\<título da app>', () {
      expect(
        radDefaultDataDir(title: 'Clientes', os: 'windows', env: {'APPDATA': r'C:\Users\x\AppData\Roaming'}, temp: r'C:\t'),
        r'C:\Users\x\AppData\Roaming\Clientes',
      );
    });

    test('o título sem caracteres que o disco não aceita; sem título, DartRAD', () {
      expect(radDefaultDataDir(title: 'A: "B"/C?', os: 'linux', env: {'HOME': '/h'}, temp: '/t'),
          '/h/.local/share/A_ _B__C_');
      expect(radDefaultDataDir(title: '  ', os: 'linux', env: {'HOME': '/h'}, temp: '/t'), '/h/.local/share/DartRAD');
    });

    test('nomes que o Windows reserva ou recusa não dão uma pasta inválida', () {
      String pasta(String title) =>
          radDefaultDataDir(title: title, os: 'windows', env: {'APPDATA': r'C:\A'}, temp: r'C:\t');
      expect(pasta('CON'), r'C:\A\CON_');
      expect(pasta('lpt1'), r'C:\A\lpt1_');
      expect(pasta('..'), r'C:\A\DartRAD');
      expect(pasta('Loja. '), r'C:\A\Loja');
    });

    test('Linux, macOS e Android', () {
      expect(radDefaultDataDir(title: 'C', os: 'linux', env: {'HOME': '/h'}, temp: '/t'), '/h/.local/share/C');
      expect(radDefaultDataDir(title: 'C', os: 'linux', env: {'HOME': '/h', 'XDG_DATA_HOME': '/x'}, temp: '/t'), '/x/C');
      expect(radDefaultDataDir(title: 'C', os: 'macos', env: {'HOME': '/h'}, temp: '/t'), '/h/Library/Application Support/C');
      expect(radDefaultDataDir(title: 'C', os: 'android', env: {}, temp: '/data/user/0/pt.app/cache'),
          '/data/user/0/pt.app/app_flutter/C');
    });
  });

  test('metadados e ajuda (pt e en)', () {
    final meta = radMeta['TMemTable']!;
    expect(meta.prop('FileName')!.def, '');
    expect(meta.prop('AutoSave')!.def, true);
    for (final prop in ['FileName', 'AutoSave']) {
      expect(propHelp('TMemTable', prop, lang: 'pt'), isNotEmpty);
      expect(propHelp('TMemTable', prop, lang: 'en'), isNotEmpty);
    }
  });
}
