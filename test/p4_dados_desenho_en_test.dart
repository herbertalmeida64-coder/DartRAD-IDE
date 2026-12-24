// P4 da 1.3 (dados de desenho): os avisos do dartrad_design/dados.dart vão para as Mensagens em
// português já preenchidos; em inglês o trLinha traduz-os pelos modelos de ideLinhasEnCore.
import 'dart:io';

import 'package:dartrad_studio/core/dados_desenho.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('um dados.dart sem envolver nem amostras: os avisos saem em inglês', () {
    final dir = Directory.systemTemp.createTempSync('p4_dados_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File(p.join(dir.path, designDataFile))
      ..createSync(recursive: true)
      ..writeAsStringSync('// vazio\n');
    final data = readDesignData(dir.path);
    expect(data.problems, [
      'Falta a função envolver(Widget app) no $designDataFile.',
      'Falta o mapa amostras no $designDataFile.',
    ]);
    ideLanguage.value = 'en';
    expect(data.problems.map(trLinha), [
      'The function envolver(Widget app) is missing in $designDataFile.',
      'The amostras map is missing in $designDataFile.',
    ]);
  });

  test('os outros avisos dos dados de desenho têm inglês', () {
    ideLanguage.value = 'en';
    const f = designDataFile;
    final casos = {
      'O $f não é um ficheiro do projeto (é um link, ou fica fora dele): não se lê.':
          'The $f is not a project file (it is a link, or lies outside it): it is not read.',
      'O $f é grande demais (mais de 1 MB): não se lê.': 'The $f is too big (more than 1 MB): it is not read.',
      'O $f não se pôde ler: Access denied.': 'The $f could not be read: Access denied.',
      'O $f não compila (linha 3): Expected a ;': 'The $f does not compile (line 3): Expected a ;',
      'Uma chave das amostras não é um texto simples (k): o DartRAD não a vê.':
          'A key of the amostras is not a plain string (k): DartRAD does not see it.',
      "A amostra 'Ficha.id' é de um formulário que o projeto não tem (Ficha).":
          "The sample 'Ficha.id' is for a form the project does not have (Ficha).",
    };
    casos.forEach((pt, en) => expect(trLinha(pt), en, reason: pt));
  });
}
