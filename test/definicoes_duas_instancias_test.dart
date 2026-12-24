// Duas instâncias do IDE abertas ao mesmo tempo partilham o %APPDATA%\DartRAD\settings.json. Cada uma lê-o
// ao arrancar e grava-o quando muda alguma coisa (e ao fechar). Antes, a que gravava por último escrevia o
// ficheiro inteiro com o que tinha lido no arranque: a confiança num projeto, os recentes e as opções
// mudadas pela outra perdiam-se (pendente da +15, "2.ª instância do IDE ao fechar").
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/git_local.dart' show gitTrustKey;
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('definicoes_2inst_');
    useDartradDataDir(dir.path);
    File(p.join(dir.path, 'settings.json')).writeAsStringSync('{"theme": "light", "recent": []}');
  });
  tearDown(() {
    useDartradDataDir(null);
    dir.deleteSync(recursive: true);
  });

  Map<String, Object?> disk() =>
      jsonDecode(File(p.join(dir.path, 'settings.json')).readAsStringSync()) as Map<String, Object?>;

  test('a confiança dada numa instância não se perde quando a outra grava depois', () {
    final a = StudioSettings.load(), b = StudioSettings.load();
    a.gitTrusted.add(gitTrustKey('C:/projetos/x'));
    a.save();
    b.layout['leftW'] = 320;
    b.save();
    expect(disk()['gitTrusted'], [gitTrustKey('C:/projetos/x')]);
    expect((disk()['layout'] as Map)['leftW'], 320);
  });

  test('os recentes das duas juntam-se: os desta primeiro, até 8', () {
    final a = StudioSettings.load(), b = StudioSettings.load();
    a.addRecent('C:/p/um.radproj');
    b.addRecent('C:/p/dois.radproj');
    expect(disk()['recent'], ['C:/p/dois.radproj', 'C:/p/um.radproj']);
  });

  test('um recente tirado numa instância não volta pela gravação dela', () {
    File(p.join(dir.path, 'settings.json')).writeAsStringSync('{"recent": ["C:/p/velho.radproj"]}');
    final a = StudioSettings.load();
    a.removeRecent('C:/p/velho.radproj');
    expect(disk()['recent'], isEmpty);
  });

  test('uma opção mudada numa instância fica, se a outra não a mudou', () {
    final a = StudioSettings.load(), b = StudioSettings.load();
    a.theme = 'dark';
    a.save();
    b.language = 'en';
    b.save();
    expect(disk()['theme'], 'dark', reason: 'a B não mexeu no tema: fica o da A');
    expect(disk()['language'], 'en');
    // Se a B mudar também o tema, vale a última.
    b.theme = 'system';
    b.save();
    expect(disk()['theme'], 'system');
  });

  test('a linha dos apoios já mostrada numa instância não volta noutra', () {
    final a = StudioSettings.load(), b = StudioSettings.load();
    a.supportNoticeShown = true;
    a.save();
    b.save();
    expect(disk()['supportNoticeShown'], isTrue);
  });

  test('se a troca do temporário falhar, o temporário não fica na pasta', () {
    // Uma pasta com o nome do settings.json: o rename falha (como com um antivírus a segurar o ficheiro).
    final alvo = Directory(p.join(dir.path, 'bloqueado', 'settings.json'))..createSync(recursive: true);
    final a = StudioSettings.load(from: File(alvo.path));
    a.theme = 'dark';
    a.save();
    expect(alvo.parent.listSync().map((e) => p.basename(e.path)), ['settings.json'],
        reason: 'sem temporário esquecido');
  });

  test('uma opção que a outra instância apagou não volta, se esta não a mudou', () {
    File(p.join(dir.path, 'settings.json')).writeAsStringSync('{"codeInsight": false, "layout": {"leftW": 300}}');
    final a = StudioSettings.load(), b = StudioSettings.load();
    a.codeInsight = null; // volta ao automático: a chave sai do ficheiro
    a.layout.remove('leftW');
    a.save();
    b.language = 'en';
    b.save();
    expect(disk().containsKey('codeInsight'), isFalse, reason: 'a B não mexeu no Code Insight');
    expect((disk()['layout'] as Map).containsKey('leftW'), isFalse);
    expect(disk()['language'], 'en');
  });

  test('uma opção nova desta instância grava-se, mesmo que o disco não a tenha', () {
    final a = StudioSettings.load();
    a.codeInsight = true;
    a.save();
    expect(disk()['codeInsight'], isTrue);
  });
}
