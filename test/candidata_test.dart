// O passo obrigatório antes da tag de uma candidata (ordem de 08/12, 2.ª verificação da 1.0.0+13).
// Com o DartRAD Studio que o setup instalou numa pasta com espaço: criar um projeto novo e o de exemplo
// como o IDE os cria, pub get, compilar para Windows e executar, com o Flutter que o setup instalou.
//
// Só corre pelo installer\verificar_candidata.ps1, que instala o setup e passa a pasta do programa em
// DARTRAD_CANDIDATA_APP e a dos projetos em DARTRAD_CANDIDATA_PROJETOS. Sem elas, fica de fora.
@Timeout(Duration(minutes: 40))
library;

import 'dart:io';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Corre um comando e falha o teste com as últimas linhas se não sair com 0.
Future<void> _correr(String exe, List<String> args, String dir, Duration limite) async {
  final r = await Process.run(exe, args, workingDirectory: dir, runInShell: true).timeout(limite);
  final saida = '${r.stdout}\n${r.stderr}'.trim().split('\n');
  final fim = saida.skip(saida.length > 30 ? saida.length - 30 : 0).join('\n');
  expect(r.exitCode, 0, reason: '$exe ${args.join(' ')} em $dir:\n$fim');
}

void main() {
  final app = Platform.environment['DARTRAD_CANDIDATA_APP'];
  final projetos = Platform.environment['DARTRAD_CANDIDATA_PROJETOS'];
  if (app == null || projetos == null) {
    test('candidata (só pelo installer\\verificar_candidata.ps1)', () {}, skip: 'sem DARTRAD_CANDIDATA_APP');
    return;
  }
  final flutter = p.join(app, 'flutter', 'bin', 'flutter.bat');
  final assets = p.join(app, 'data', 'flutter_assets', 'lib', 'runtime');

  setUpAll(() {
    expect(app.contains(' ') && projetos.contains(' '), isTrue,
        reason: 'a candidata verifica-se em pastas com espaço: $app, $projetos');
    expect(File(flutter).existsSync(), isTrue, reason: 'o setup não instalou o Flutter em $flutter');
    Directory(projetos).createSync(recursive: true);
  });

  StudioController controlador() {
    // O runtime e as unidades são os que o setup instalou, não os do repositório.
    String ler(String f) => File(p.join(assets, f)).readAsStringSync();
    final unidades = {
      for (final e in radUnits.entries) e.key: ler(e.value.file),
      for (final u in radUnits.values)
        for (final x in u.extra) x: ler(x),
    };
    final settings = StudioSettings()..flutterPath = flutter;
    return StudioController(settings: settings, runtimeSource: ler('dartrad.dart'), unitSources: unidades);
  }

  for (final (nome, exemplo) in [('novo_projeto', false), ('exemplo', true)]) {
    test('$nome: criar, pub get, compilar para Windows e executar', () async {
      final dir = p.join(projetos, nome);
      expect(Directory(dir).existsSync(), isFalse, reason: 'a pasta $dir já existe: o guião começa sempre limpo');
      final ctl = controlador();
      final ok = await ctl.newProject(nome, projetos, sample: exemplo);
      final falha = ctl.lastCreateFailure;
      expect(ok, isTrue, reason: 'criar: ${falha?.message}\n${falha?.lines.join('\n')}');

      await _correr(flutter, ['pub', 'get'], dir, const Duration(minutes: 10));
      await _correr(flutter, ['build', 'windows', '--debug'], dir, const Duration(minutes: 25));

      final exe = p.join(dir, 'build', 'windows', 'x64', 'runner', 'Debug', '$nome.exe');
      expect(File(exe).existsSync(), isTrue, reason: 'a compilação não deixou $exe');
      final proc = await Process.start(exe, [], workingDirectory: p.dirname(exe));
      final saiu = await proc.exitCode.timeout(const Duration(seconds: 15), onTimeout: () => -999);
      proc.kill();
      expect(saiu, -999, reason: '$exe fechou sozinho (código $saiu) antes de 15 s');
    });
  }
}
