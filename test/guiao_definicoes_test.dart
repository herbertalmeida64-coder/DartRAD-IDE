// Os guiões do IDE (--dartrad-drive) não escrevem nas definições do utilizador (a lista dos projetos
// de confiança, os recentes, o assistente, as atualizações): o guiao_ide.dart lança o IDE com uma
// pasta de definições própria (DARTRAD_SETTINGS_DIR), que só se aceita no modo --dartrad-drive fora
// de release.
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/procurar_atualizacoes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('guiao_definicoes_'));
  tearDown(() {
    useDartradDataDir(null);
    tmp.deleteSync(recursive: true);
  });

  test('sem guião, a pasta das definições é a do utilizador (%APPDATA%\\DartRAD)', () {
    expect(applyDriveSettingsDir(drive: null, env: {'DARTRAD_SETTINGS_DIR': tmp.path}), isFalse);
    expect(
      p.dirname(StudioSettings.file.path),
      p.join(Platform.environment['APPDATA'] ?? Directory.systemTemp.path, 'DartRAD'),
    );
  });

  test('com um guião e a variável, as definições, o assistente e as atualizações vão para a pasta própria', () {
    expect(applyDriveSettingsDir(drive: 'g.json', env: {'DARTRAD_SETTINGS_DIR': tmp.path}), isTrue);
    expect(p.dirname(StudioSettings.file.path), tmp.path);
    expect(p.dirname(AssistantSettings.file.path), tmp.path);
    expect(p.dirname(EstadoAtualizacoes.ficheiroPorOmissao.path), tmp.path);
  });

  test('o ficheiro de definições do utilizador não muda quando um guião grava (confiança e recentes)', () {
    final user = StudioSettings.file;
    final before = user.existsSync() ? user.readAsBytesSync() : null;
    final beforeTime = user.existsSync() ? user.lastModifiedSync() : null;
    applyDriveSettingsDir(drive: 'g.json', env: {'DARTRAD_SETTINGS_DIR': tmp.path});
    final s = StudioSettings.load()
      ..gitTrusted.add('c:\\guiao\\projeto')
      ..addRecent(p.join(tmp.path, 'P.radproj'));
    s.save();
    expect(File(p.join(tmp.path, 'settings.json')).readAsStringSync(), contains('guiao'));
    useDartradDataDir(null);
    if (before == null) {
      expect(user.existsSync(), isFalse);
    } else {
      expect(user.readAsBytesSync(), before);
      expect(user.lastModifiedSync(), beforeTime);
    }
  });

  test('o guiao_ide.dart lança o IDE com a pasta de definições própria', () {
    final src = File('tool/guiao_ide.dart').readAsStringSync();
    expect(src, contains('DARTRAD_SETTINGS_DIR'));
  });
}
