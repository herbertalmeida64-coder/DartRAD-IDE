// A build da Microsoft Store (lib/core/loja.dart, m6-plataformas-1-3-2): com --dart-define=DARTRAD_LOJA=true
// a procura de atualizações própria não arranca nem aparece; sem ela (a build do setup Inno) fica igual.
// Corre-se duas vezes: `flutter test test/loja_test.dart` e o mesmo com `--dart-define=DARTRAD_LOJA=true`.
import 'dart:io';

import 'package:dartrad_studio/core/loja.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String caminho) => File(caminho).readAsStringSync();

void main() {
  test('a build normal (setup Inno) procura atualizações como antes', () {
    expect(kBuildLoja, isFalse);
    expect(kAtualizacoesProprias, isTrue);
  }, skip: kBuildLoja ? 'esta corrida é a da Store' : false);

  test('com DARTRAD_LOJA=true a procura própria fica desligada', () {
    expect(kBuildLoja, isTrue);
    expect(kAtualizacoesProprias, isFalse);
  }, skip: kBuildLoja ? false : 'só com --dart-define=DARTRAD_LOJA=true');

  test('cada sítio que procura ou mostra as atualizações passa pelo kAtualizacoesProprias', () {
    final studio = _ler(p.join('lib', 'ui', 'studio_page.dart'));
    expect(studio, contains('if (mounted && kAtualizacoesProprias) unawaited(procurarAtualizacoesAoArrancar(context, ctl));'));
    expect(studio, contains('autoUpdates: kAtualizacoesProprias ? ctl.settings.atualizacoesAutomaticas : null,'));
    expect(studio, contains('onCheckNow: kAtualizacoesProprias ? () => procurarAtualizacoesNoMenu(context, ctl) : null'));
    expect(RegExp(r"if \(kAtualizacoesProprias\)\s+_item\(tr\('Procurar atualizações…'\)").hasMatch(studio), isTrue);
    expect(RegExp(r'procurarAtualizacoes(AoArrancar|NoMenu)\(').allMatches(studio).length, 3,
        reason: 'nenhuma chamada nova sem passar pelo kAtualizacoesProprias');
    final escolha = _ler(p.join('lib', 'ui', 'modern', 'style_choice.dart'));
    expect(RegExp(r'if \(kAtualizacoesProprias\) \.\.\.\[\s+ConstrainedBox\(\s+constraints: const BoxConstraints\(maxWidth: 560\),\s+child: AutoUpdatesCheckbox')
        .hasMatch(escolha), isTrue);
    final menu = _ler(p.join('lib', 'ui', 'atualizacoes_menu.dart'));
    expect('if (!kAtualizacoesProprias) return;'.allMatches(menu).length, 2,
        reason: 'o verificador nem arranca na build da Store, também se chamado de outro sítio');
  });

  test('a build da Store não carrega o indexador do LaLa, e refazer os índices dá um erro claro', () {
    expect(_ler(p.join('lib', 'main.dart')),
        contains("indexScriptSource: kBuildLoja ? '' : await rootBundle.loadString('tool/jarvis_indexar.py'),"));
    final jarvis = _ler(p.join('lib', 'assistant', 'jarvis.dart'));
    expect(jarvis, contains('if (indexScriptSource.isEmpty) throw JarvisError('));
    expect(jarvis, contains('if (scriptSource.isEmpty) throw JarvisError('));
    expect(_ler(p.join('lib', 'main.dart')),
        contains("scriptSource: kBuildLoja ? '' : await rootBundle.loadString('tool/jarvis_biblioteca.py'),"));
  });

  test('o compilar_setup só junta DARTRAD_LOJA com -Loja, e a build normal leva os mesmos argumentos', () {
    final c = _ler(p.join('installer', 'compilar_setup.ps1'));
    expect(c, contains(r"""$argsBuild = @('build', 'windows', '--release', '--obfuscate', "--split-debug-info=$simbolos")"""));
    expect(c, contains(r"if ($Loja) { $argsBuild += '--dart-define=DARTRAD_LOJA=true' }"));
    expect('--dart-define=DARTRAD_LOJA=true'.allMatches(c).length, 1, reason: r'só no if ($Loja)');
    expect(c, contains(r'if (Test-Path -LiteralPath $marcaLoja) { Remove-Item -LiteralPath $marcaLoja -Force }'),
        reason: 'uma build normal apaga a marca da Store que houver');
    expect(c.indexOf(r'if ($Loja) {'), lessThan(c.indexOf("Passo '4/6")), reason: 'a -Loja para antes do setup Inno');
    final neutra = _ler(p.join('installer', 'compilar_pasta_neutra.ps1'));
    expect(neutra, contains(r"if ($Loja) { $argsSetup += '-Loja' }"));
    final iss = _ler(p.join('installer', 'DartRAD.iss'));
    expect(iss, isNot(contains('DARTRAD_LOJA')));
    expect(iss, isNot(contains('dartrad_loja')));
  });
}
