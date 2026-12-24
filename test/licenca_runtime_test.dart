// Licenças (história m2-seguranca-7): o runtime leva o aviso de direitos e a licença MIT, que vai
// para cada projeto; o código gerado para o utilizador é
// dele e não leva aviso nosso; o setup mostra a EULA em português e em inglês.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/runtime_license.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _titular = 'VBC SoftSuite';
const _contacto = 'contact@vbcsoftsuite.com';
const _spdx = 'SPDX-License-Identifier: MIT';

void main() {
  test('cada ficheiro do runtime começa pelo aviso de direitos e pelo SPDX', () {
    final ficheiros = Directory('lib/runtime').listSync().whereType<File>().where((f) => f.path.endsWith('.dart'));
    expect(ficheiros, isNotEmpty);
    for (final f in ficheiros) {
      final l = f.readAsLinesSync();
      expect(l[0], startsWith('// Copyright (c) 2026 $_titular. Licensed under the MIT License'), reason: f.path);
      expect(l[1], '// $_spdx', reason: f.path);
      expect(l[2], contains(kRuntimeLicenseFile), reason: f.path);
    }
  });

  test('a licença do runtime: MIT, pt e en, titular e contacto', () {
    for (final t in [_titular, _contacto, _spdx, 'LICENÇA DO DARTRAD RUNTIME', 'DARTRAD RUNTIME LICENSE',
        'Permission is hereby granted, free of charge', 'É concedida permissão, gratuitamente']) {
      expect(kRuntimeLicense, contains(t), reason: t);
    }
    expect(_spdx.allMatches(kRuntimeLicense), hasLength(2));
  });

  test('os cabeçalhos do runtime dizem DartRAD IDE (antes DartRAD Studio)', () {
    for (final f in Directory('lib/runtime').listSync().whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      expect(f.readAsLinesSync()[2], contains('feitas com o DartRAD IDE (antes DartRAD Studio); ver $kRuntimeLicenseFile'), reason: f.path);
    }
  });

  test('a licença do runtime tem os mesmos parágrafos da MIT em pt e en', () {
    final partes = kRuntimeLicense.split('DARTRAD RUNTIME LICENSE');
    expect(partes, hasLength(2));
    for (final t in ['gratuitamente', 'TAL COMO ESTÁ']) {
      expect(partes[0], contains(t), reason: t);
    }
    for (final t in ['free of charge', 'AS IS']) {
      expect(partes[1], contains(t), reason: t);
    }
  });

  group('um projeto gravado', () {
    late Directory tmp;
    setUp(() => tmp = Directory.systemTemp.createTempSync('dartrad_lic_'));
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<void> grava({bool adotado = false}) async {
      final io = ProjectIO(FlutterTool('flutter'), '// runtime');
      final proj = RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1', adopted: adotado);
      await io.saveProject(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
    }

    for (final adotado in [false, true]) {
      test('leva a licença do runtime em lib/rad${adotado ? ' (projeto Flutter adotado)' : ''}', () async {
        await grava(adotado: adotado);
        final f = File(p.join(tmp.path, 'lib', 'rad', kRuntimeLicenseFile));
        expect(f.existsSync(), isTrue);
        expect(f.readAsStringSync(), kRuntimeLicense);
      });
    }

    test('o código gerado para o utilizador não leva aviso nosso', () async {
      await grava();
      for (final f in [
        p.join(tmp.path, 'lib', 'main.dart'),
        p.join(tmp.path, 'lib', 'forms', 'form1.dart'),
        p.join(tmp.path, 'lib', 'forms', 'form1.g.dart'),
      ]) {
        final t = File(f).readAsStringSync();
        for (final aviso in ['Copyright', 'SPDX', 'VBC SoftSuite']) {
          expect(t, isNot(contains(aviso)), reason: '$f tem "$aviso"');
        }
      }
    });
  });

  group('a EULA no setup', () {
    for (final (lingua, ficheiro, frases) in [
      ('pt', 'LICENCA.pt.txt', ['LICENÇA DE UTILIZAÇÃO DO DARTRAD IDE', 'Licença MIT', 'É concedida permissão']),
      ('en', 'LICENSE.en.txt', ['DARTRAD IDE LICENSE AGREEMENT', 'MIT License', 'Permission is hereby granted']),
    ]) {
      test('$lingua: $ficheiro com BOM, titular, contacto, licença MIT', () {
        final f = File(p.join('installer', ficheiro));
        expect(f.existsSync(), isTrue);
        final bytes = f.readAsBytesSync();
        expect(bytes.take(3), [0xEF, 0xBB, 0xBF], reason: 'o Inno lê os acentos certos com o BOM');
        final t = utf8.decode(bytes.skip(3).toList());
        for (final s in ['VBC SoftSuite', _contacto, ...frases]) {
          expect(t, contains(s), reason: s);
        }
        expect(t, isNot(contains('<')), reason: 'sem marcadores por preencher');
      });

      test('$lingua: o .iss mostra-a antes de instalar (LicenseFile em [Languages])', () {
        final iss = File(p.join('installer', 'DartRAD.iss')).readAsStringSync();
        final linha = iss.split('\n').firstWhere((l) => l.startsWith('Name: "$lingua";'));
        expect(linha, contains('LicenseFile: "$ficheiro"'));
      });
    }
  });
}
