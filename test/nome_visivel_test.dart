// O nome visível do produto é «DartRAD IDE» (10/12/2026). Nenhum texto que o utilizador lê diz «DartRAD Studio»; ficam só os
// nomes internos (a pasta de dados, o identificador da biblioteca do LaLa, os caminhos de desenvolvimento, o pacote) e a
// menção «antes DartRAD Studio» da licença. Os projetos da 1.0 (cabeçalhos antigos) continuam a ser reconhecidos.
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/git_local.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/sample.dart';
import 'package:dartrad_studio/ide/window_title.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _velho = 'DartRAD Studio';

/// As linhas de lib/ que ainda dizem «DartRAD Studio» e porquê (nomes internos).
bool _interno(String ficheiro, String linha) {
  if (linha.contains(r'C:\Projetos')) return true; // caminhos de desenvolvimento
  if (ficheiro.endsWith('dados_desenho.dart')) return linha.contains('APPDATA') || linha.contains('.config/') || linha.contains("p.join(base, 'DartRAD Studio'");
  if (ficheiro.endsWith('assistant_settings.dart')) return linha.contains('kBibliotecaDartrad');
  if (ficheiro.endsWith('agent_bridge.dart')) return linha.contains("'origem'") || linha.contains("'nome': 'DartRAD Studio'");
  if ((ficheiro.endsWith('runtime_license.dart') || ficheiro.contains('lib/runtime/')) &&
      (linha.contains('antes DartRAD Studio') || linha.contains('formerly DartRAD Studio'))) {
    return true;
  }
  return false;
}

void main() {
  test('nenhum texto de lib/ diz «DartRAD Studio», fora dos nomes internos', () {
    final restos = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final linhas = f.readAsLinesSync();
      for (var i = 0; i < linhas.length; i++) {
        if (linhas[i].contains(_velho) && !_interno(f.path.replaceAll(r'\', '/'), linhas[i])) restos.add('${f.path}:${i + 1}: ${linhas[i].trim()}');
      }
    }
    expect(restos, isEmpty);
  });

  test('nenhum TextSpan de lib/ é só «Studio» (o nome partido: «DartRAD» + « Studio»)', () {
    final partido = RegExp(r'''text:\s*['"]\s*Studio\s*['"]''');
    final restos = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final linhas = f.readAsLinesSync();
      for (var i = 0; i < linhas.length; i++) {
        if (partido.hasMatch(linhas[i])) restos.add('${f.path}:${i + 1}: ${linhas[i].trim()}');
      }
    }
    expect(restos, isEmpty);
  });

  test('o título da janela, o Runner.rc, a janela nativa, o pubspec e os apoiantes dizem DartRAD IDE', () {
    expect(ideAppName, 'DartRAD IDE');
    final rc = File('windows/runner/Runner.rc').readAsStringSync();
    expect(rc, contains('"ProductName", "DartRAD IDE"'));
    expect(rc, isNot(contains(_velho)));
    expect(File('windows/runner/main.cpp').readAsStringSync(), contains('L"DartRAD IDE"'));
    expect(File('pubspec.yaml').readAsStringSync(), contains('description: "DartRAD IDE'));
    expect(File('assets/apoiantes.txt').readAsStringSync(), isNot(contains(_velho)));
    expect(File('README.md').readAsLinesSync().first, startsWith('# DartRAD IDE'));
  });

  test('o grupo da barra de tarefas e dos atalhos não muda: a classe da janela nativa e o pacote ficam', () {
    expect(File('windows/runner/win32_window.cpp').readAsStringSync(), contains('L"FLUTTER_RUNNER_WIN32_WINDOW"'));
    expect(File('pubspec.yaml').readAsStringSync(), contains('name: dartrad_studio'));
  });

  test('o texto que vai para os projetos do utilizador diz DartRAD IDE', () {
    expect(proposedGitignore, contains('DartRAD IDE'));
    expect(proposedGitignore, isNot(contains(_velho)));
    expect(sampleCode, isNot(contains(_velho)));
    final proj = RadProject(dir: '.', name: 'App', forms: ['Form1'], mainForm: 'Form1');
    expect(generateMain(proj), isNot(contains(_velho)));
    expect(generateMain(proj), contains('GERADO pelo DartRAD IDE'));
  });

  test('os literais que NÃO podem mudar com o nome: prefixo da assinatura, pasta de confiança, pontes', () {
    expect(kPrefixoAssinatura, 'DartRAD-Studio-update-v1\n', reason: 'mudá-lo faria os clientes 1.0 recusarem os manifestos novos');
    expect(designTrustStorePath().replaceAll(r'\', '/'), endsWith('DartRAD Studio/confianca_dados_desenho.json'));
    final ponte = File('lib/assistant/agent_bridge.dart').readAsStringSync();
    expect(ponte, contains("'origem': 'DartRAD Studio'"));
    expect(ponte, contains("'nome': 'DartRAD Studio'"));
  });

  test('a biblioteca do LaLa guarda o identificador antigo e mostra o rótulo novo', () {
    expect(kBibliotecaDartrad, _velho);
    expect(rotuloBiblioteca(kBibliotecaDartrad), 'DartRAD IDE');
    expect(rotuloBiblioteca('Flutter e Dart'), 'Flutter e Dart');
    expect(AssistantSettings().libraries, contains(kBibliotecaDartrad));
  });

  test('o ficheiro do setup chama-se DartRAD_IDE_<versão>_setup.exe e o URL aceita os dois padrões de nome', () {
    final nomes = ['DartRAD_Studio_1.0.1_setup.exe', 'DartRAD_IDE_1.0.1_setup.exe'];
    for (final n in nomes) {
      expect(urlPermitido(Uri.parse('https://vbcsoftsuite.com/descargas/$n')), isTrue, reason: n);
    }
  });

  test('um projeto da 1.0 (cabeçalho «pelo DartRAD Studio») reimporta-se sem duplicar formulários', () async {
    final raiz = await Directory.systemTemp.createTemp('dartrad_nome_1_0');
    addTearDown(() => raiz.delete(recursive: true));
    final tmp = Directory(p.join(raiz.path, 'projeto'))..createSync();
    File(p.join(tmp.path, 'pubspec.yaml')).writeAsStringSync('name: app_n\n\ndependencies:\n  flutter:\n    sdk: flutter\n');
    final fora = File(p.join((Directory(p.join(raiz.path, 'fora'))..createSync()).path, 'perfil.dart'))
      ..writeAsStringSync(r"""
import 'package:flutter/material.dart';

class PerfilScreen extends StatelessWidget {
  const PerfilScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('Perfil'));
}
""");
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(tmp.path);
    await importScreensIntoProject(io, proj, forms, [fora.path]);
    final antes = List.of(proj.forms);
    expect(forms.last.code, contains('convertido de PerfilScreen pelo DartRAD IDE'));
    // o que a 1.0 escreveu: o cabeçalho antigo
    final ultimo = forms.removeLast();
    forms.add((root: ultimo.root, code: ultimo.code.replaceAll('pelo DartRAD IDE', 'pelo DartRAD Studio')));
    await importScreensIntoProject(io, proj, forms, [fora.path]);
    expect(proj.forms, antes, reason: 'o ecrã já importado pela 1.0 não ganha um formulário novo');
  });
}
