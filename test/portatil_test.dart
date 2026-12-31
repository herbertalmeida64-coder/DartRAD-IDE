// A build portátil (um só .exe; lib/core/loja.dart, installer/compilar_portatil.ps1): sem a atualização
// própria e com as definições na pasta que o arrancador indica (DARTRAD_PORTATIL_DADOS).
// Corre-se duas vezes: normal e com `--dart-define=DARTRAD_PORTATIL=true`.
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/loja.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/procurar_atualizacoes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

String _ler(String caminho) => File(caminho).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  late Directory tmp;
  setUp(() => tmp = Directory.systemTemp.createTempSync('portatil_'));
  tearDown(() {
    useDartradDataDir(null);
    tmp.deleteSync(recursive: true);
  });

  final deOmissao = p.join(Platform.environment['APPDATA'] ?? Directory.systemTemp.path, 'DartRAD');

  test('a build normal não é portátil', () {
    expect(kBuildPortatil, isFalse);
  }, skip: kBuildPortatil ? 'esta corrida é a da portátil' : false);

  test('a build portátil não procura atualizações próprias', () {
    expect(kBuildPortatil, isTrue);
    expect(kAtualizacoesProprias, isFalse);
  }, skip: kBuildPortatil ? false : 'só com --dart-define=DARTRAD_PORTATIL=true');

  test('na portátil, as definições, o assistente e as atualizações vão para a pasta do arrancador', () {
    final dados = p.join(tmp.path, 'dados');
    expect(applyPortatilSettingsDir(portatil: true, env: {'DARTRAD_PORTATIL_DADOS': dados}), isTrue);
    expect(Directory(dados).existsSync(), isTrue);
    expect(p.dirname(StudioSettings.file.path), dados);
    expect(p.dirname(AssistantSettings.file.path), dados);
    expect(p.dirname(EstadoAtualizacoes.ficheiroPorOmissao.path), dados);
  });

  test('fora da portátil a variável não conta', () {
    expect(applyPortatilSettingsDir(portatil: false, env: {'DARTRAD_PORTATIL_DADOS': tmp.path}), isFalse);
    expect(dartradDataDir(), deOmissao);
  });

  test('sem a variável, vazia ou relativa, fica a pasta do utilizador', () {
    for (final env in [
      <String, String>{},
      {'DARTRAD_PORTATIL_DADOS': ''},
      {'DARTRAD_PORTATIL_DADOS': 'dados'},
    ]) {
      expect(applyPortatilSettingsDir(portatil: true, env: env), isFalse, reason: '$env');
      expect(dartradDataDir(), deOmissao);
    }
  });

  test('se a pasta não se pode criar, fica a do utilizador e o IDE abre na mesma', () {
    final ficheiro = File(p.join(tmp.path, 'x'))..writeAsStringSync('');
    expect(
      applyPortatilSettingsDir(portatil: true, env: {'DARTRAD_PORTATIL_DADOS': p.join(ficheiro.path, 'dados')}),
      isFalse,
    );
    expect(dartradDataDir(), deOmissao);
  });

  test('o main aplica a pasta antes de ler as definições', () {
    final main = _ler(p.join('lib', 'main.dart'));
    final aplica = main.indexOf('applyPortatilSettingsDir(portatil: kBuildPortatil, env: Platform.environment);');
    expect(aplica, greaterThan(0));
    expect(aplica, lessThan(main.indexOf('final settings = StudioSettings.load();')));
  });

  test('os guiões só juntam DARTRAD_PORTATIL com -Portatil, sem rede, e o arrancador usa os mesmos nomes', () {
    final c = _ler(p.join('installer', 'compilar_setup.ps1'));
    expect(c, contains(r"if ($Portatil) { $argsBuild += @('--no-pub', '--dart-define=DARTRAD_PORTATIL=true') }"));
    expect('--dart-define=DARTRAD_PORTATIL=true'.allMatches(c).length, 1);
    expect(c, contains(r"if ($Portatil) { $argsPub += '--offline' }"));
    expect(_ler(p.join('installer', 'compilar_pasta_neutra.ps1')), contains(r"if ($Portatil) { $argsSetup += '-Portatil' }"));
    final a = _ler(p.join('installer', 'portatil', 'Arrancador.cs'));
    expect(a, contains('psi.EnvironmentVariables["DARTRAD_PORTATIL_DADOS"] = dados;'));
    expect(a, contains('GetManifestResourceStream("ide.zip")'));
    expect(_ler(p.join('installer', 'compilar_portatil.ps1')), contains(',ide.zip'));
  });
}
