// Na raiz da worktree, com o ambiente isolado dos testes, passar a pasta do
// projeto de confiança que já fixou material_ui no pubspec.lock. A opção
// --material-ui escolhe essa biblioteca para o original. O programa mostra
// a pasta temporária onde correr flutter pub get --enforce-lockfile e
// flutter test --no-pub test. A seguir, usar --comparar <pasta temporária>
// na worktree para verificar as medidas recolhidas pelo portão. Para a prova
// da checkbox, passar --cupertino-ui tanto na preparação como na comparação.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/model.dart' show unitName;

import '../../../tool/fidelidade.dart' as fidelidade;

const _amostras = {
  'form_oficina_material': (form: 'TFormOficinaMaterial', original: 'OficinaMaterialScreen'),
  'form_pigmento': (form: 'TFormPigmento', original: 'PigmentoScreen'),
  'form_turno': (form: 'TFormTurno', original: 'TurnoScreen'),
  'form_revisao_material': (form: 'TFormRevisaoMaterial', original: 'RevisaoMaterialScreen'),
};
const _amostrasCupertino = {
  'form_conferencia': (form: 'TFormConferencia', original: 'ConferenciaScreen'),
};

// O formato do teste de abertura é o que o portão lê. O tema exterior escuro
// torna visível uma fuga do tema para dentro da MaterialApp que se importou.
Map<String, String> _testesDoPortao(String unidade, String form, String ecra, String fonte, String biblioteca) {
  final turnos = unidade == 'form_turno';
  final app = turnos
      ? 'origem.MaterialApp(debugShowCheckedModeBanner: false, localizationsDelegates: const [DefaultMaterialLocalizations.delegate, '
          'DefaultCupertinoLocalizations.delegate], home: Theme(data: ThemeData(), child: form.widget()))'
      : 'MaterialApp(debugShowCheckedModeBanner: false, theme: ThemeData(useMaterial3: false, brightness: Brightness.dark), home: form.widget())';
  final abertura = fidelidade.GateTest.parse('''
import 'dart:typed_data';
import 'package:flutter/material.dart';
${turnos ? "import '$biblioteca' as origem;\nimport 'package:flutter/cupertino.dart' show DefaultCupertinoLocalizations;" : ''}
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/forms/$unidade.dart';

class _Assets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(key);
}

void main() {
  testWidgets('abre o formulário', (tester) async {
    final form = $form();
    // A primeira exceção
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _Assets(),
        child: $app,
      ),
    );
  });
}
''')!;
  final original = (call: 'const orig.$ecra()', import: "import '../lib/$fonte.dart' as orig;", why: null, expose: null);
  return {
    'test/${unidade}_original_test.dart': abertura.fidelityTest(unidade, 'original', original),
    'test/${unidade}_convertido_test.dart': abertura.fidelityTest(unidade, 'convertido', null),
  };
}

void _comparar(String pasta, Iterable<String> unidades) {
  final resultados = <String, Object?>{};
  for (final unidade in unidades) {
    for (final (largura, altura) in fidelidade.sizes) {
      final medida = '$unidade.${largura}x$altura';
      Map<String, Object?> ler(String lado) {
        final ficheiro = File('$pasta/_fidelidade/$unidade.$lado.${largura}x$altura.json');
        final arvore = jsonDecode(ficheiro.readAsStringSync()) as Map<String, Object?>;
        if (arvore['erro'] != null || arvore['transbordo'] == true) {
          throw StateError('$medida ($lado): erro=${arvore["erro"]}, transbordo=${arvore["transbordo"]}');
        }
        return arvore;
      }

      final diff = fidelidade.compareMeasures(ler('original'), ler('convertido'), 0);
      resultados[medida] = diff;
      final falhas = diff.entries.where((e) => e.value is List && (e.value as List).isNotEmpty);
      stdout.writeln('$medida: ${diff["semDefeito"]}/${diff["textos"]} textos iguais, '
          '${diff["fundosDiferentes"]} fundos diferentes. ${falhas.map((e) => e.key).join(", ")}');
      if (diff['textos'] == 0 || diff['fundosDiferentes'] != 0 || falhas.isNotEmpty) exitCode = 1;
    }
  }
  File('$pasta/_fidelidade/comparacao.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(resultados));
}

void main(List<String> args) {
  final cupertino = args.contains('--cupertino-ui');
  final amostras = cupertino ? _amostrasCupertino : _amostras;
  final caminhos = args.where((a) => !a.startsWith('--'));
  if (args.contains('--comparar')) {
    _comparar(caminhos.single, amostras.keys);
    return;
  }
  final banco = caminhos.single;
  final pacote = args.contains('--material-ui');
  final fontes = File.fromUri(Platform.script).parent;
  final sdk = cupertino ? 'package:flutter/cupertino.dart' : 'package:flutter/material.dart';
  final biblioteca = cupertino ? 'package:cupertino_ui/cupertino_ui.dart' : pacote ? 'package:material_ui/material_ui.dart' : sdk;
  final fonte = cupertino ? 'oficina_cupertino' : 'oficina_material';
  final original = File('${fontes.path}/$fonte.dart').readAsStringSync().replaceFirst(sdk, biblioteca);
  final teste = File('${fontes.path}/${fonte}_test.dart.in')
      .readAsStringSync().replaceFirst("'$sdk' as origem", "'$biblioteca' as origem");
  final ecras = importFlutterSource(original, sourceImport: '../$fonte.dart').screens;
  final ficheiros = {
    'lib/$fonte.dart': original,
    for (final ecra in ecras) ...{
      'lib/forms/${unitName(ecra.form.name)}.dart': ecra.code,
      'lib/forms/${unitName(ecra.form.name)}.g.dart': generateFormBase(ecra.form),
    },
    'lib/rad/dartrad.dart': File('lib/runtime/dartrad.dart').readAsStringSync(),
    'test/${fonte}_test.dart': teste,
    for (final entrada in amostras.entries)
      ..._testesDoPortao(entrada.key, entrada.value.form, entrada.value.original, fonte, biblioteca),
    for (final nome in ['pubspec.yaml', 'pubspec.lock']) nome: File('$banco/$nome').readAsStringSync(),
  };
  final destino = Directory.systemTemp.createTempSync('importador2-oficina-').path;
  for (final entrada in ficheiros.entries) {
    File('$destino/${entrada.key}')
      ..createSync(recursive: true)
      ..writeAsStringSync(entrada.value);
  }
  stdout.writeln(destino);
}
