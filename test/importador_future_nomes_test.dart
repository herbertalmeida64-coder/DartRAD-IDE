// m4-importador-1-4-18. O valor lido do snapshot pode ter o nome
// da função chamada ou do Future vigiado pelo ecrã.
@Timeout(Duration(minutes: 3))
library;

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/results.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_types.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _source = r'''
import 'package:flutter/material.dart';

Future<bool> isBillingEnabled() async => true;

class BillingGateGuard extends StatelessWidget {
  const BillingGateGuard({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: FutureBuilder<bool>(
      future: isBillingEnabled(),
      builder: (context, snapshot) {
        final bool isBillingEnabled = snapshot.data ?? false;
        if (isBillingEnabled && snapshot.connectionState == ConnectionState.done) {
          return const Text('Ativo');
        }
        return const Text('Inativo');
      },
    ),
  );
}

class Members extends StatelessWidget {
  final Future<String> userProfile = Future.value('Ana');
  String label({required String userProfile}) => userProfile;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: FutureBuilder<String>(
      future: userProfile,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Text('A carregar');
        final userProfile = snapshot.data!;
        return Text('userProfile: $userProfile ' + label(userProfile: userProfile));
      },
    ),
  );
}
''';

List<ImportedScreen> _convert([String source = _source]) =>
    importFlutterSource(source, sourceImport: 'package:amostra/ecra.dart').screens;

String _field(String code, String type) {
  final name = RegExp('late $type (\\w+); // era uma variável do builder do FutureBuilder').firstMatch(code)?[1];
  expect(name, isNotNull, reason: code);
  return name!;
}

void main() {
  test('o valor booleano ganha nome próprio e a chamada à função de origem fica intacta', () {
    final code = _convert().first.code;
    final name = _field(code, 'bool');
    expect(name, isNot('isBillingEnabled'));
    expect(code, contains('await (isBillingEnabled())'));
    expect(code, contains('$name = _fbData ?? false;'));
    expect(code, contains('$name &&'));
  });

  test('o Future conserva o nome e só as leituras da variável mudam, incluindo a interpolação', () {
    final code = _convert().last.code;
    final name = _field(code, 'String');
    expect(name, isNot('userProfile'));
    expect(code, contains('final asked = userProfile;'));
    expect(code, contains('identical(_fbFuture, userProfile)'));
    expect(code, contains('userProfile: \$$name'));
    expect(code, contains('label(userProfile: $name)'));
    expect(code, contains('String label({required String userProfile}) => userProfile;'));
  });

  test('uma variável sem colisão conserva o nome', () {
    final src = _source.replaceFirst('bool isBillingEnabled =', 'bool ativo =').replaceFirst('isBillingEnabled &&', 'ativo &&');
    expect(_field(_convert(src).first.code, 'bool'), 'ativo');
  });

  test('o campo do ecrã não é substituído pelo do ListenableBuilder nem pelo do BlocBuilder', () {
    for (final (kind, expression) in [
      ('ListenableBuilder', 'ListenableBuilder(listenable: fonte, builder: (context, child)'),
      ('BlocBuilder', 'BlocBuilder<Contador, int>(builder: (context, estadoAtual)'),
    ]) {
      final code = _convert("""
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
class Contador extends Cubit<int> { Contador() : super(0); }
class Relatorio extends StatelessWidget {
  final fonte = ValueNotifier<int>(0);
  final int total = 90;
  @override
  Widget build(BuildContext context) => Scaffold(body: $expression {
    final int total = 3;
    return Text('Total \$total');
  }));
}
""").single.code;
      expect(code, contains('final int total = 90;'));
      expect(code, isNot(contains('=> $kind')), reason: code);
      final name = RegExp('late int (\\w+); // era uma variável do builder do $kind').firstMatch(code)?[1];
      expect(name, isNotNull, reason: code);
      expect(name, isNot('total'));
      expect(code, contains('Total \$$name'));
    }
  });

  test('uma guarda pura continua a proteger a segunda conta quando a primeira muda de nome', () {
    const source = r"""
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
class Contador extends Cubit<int> { Contador() : super(0); }
class Relatorio extends StatelessWidget {
  final int total = 90;
  bool verifica(int valor) => valor == 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: BlocBuilder<Contador, int>(builder: (context, estadoAtual) {
      final int total = estadoAtual + 1;
      if (total == 0) return const Text('Vazio');
      final int resto = 100 ~/ total;
      return Text('Resto $resto');
    }),
  );
}
""";
    final code = _convert(source).single.code;
    final name = RegExp(r'late int (\w+); // era uma variável do builder do BlocBuilder').firstMatch(code)?[1];
    expect(name, isNotNull, reason: code);
    expect(name, isNot('total'));
    expect(code, contains('if (!($name == 0)) resto = 100 ~/ $name;'), reason: code);
    final refused = _convert(source.replaceFirst('total == 0', 'verifica(total)')).single.code;
    expect(refused, contains('if (verifica(total))'), reason: refused);
    expect(refused, isNot(contains('era uma variável do builder do BlocBuilder')));
  });

  test('uma função do ficheiro usada fora do builder também conserva o nome', () {
    final source = _source
        .replaceFirst('future: isBillingEnabled(),', 'future: Future<bool>.value(true),')
        .replaceFirst('  @override', '  Future<bool> ler() => isBillingEnabled();\n  @override');
    final code = _convert(source).first.code;
    expect(_field(code, 'bool'), isNot('isBillingEnabled'), reason: code);
    expect(code, contains('=> isBillingEnabled();'));
  });

  test('as duas unidades geradas e as bases passam no analisador com o runtime do projeto', () async {
    final dir = Directory.systemTemp.createTempSync('nomes_future_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File write(String path, String content) => File(p.normalize(p.join(dir.path, path)))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
    final config = jsonDecode(File('.dart_tool/package_config.json').readAsStringSync()) as Map;
    write('.dart_tool/package_config.json', jsonEncode({
      'configVersion': 2,
      'packages': [
        for (final entry in config['packages'] as List)
          if (entry['name'] != 'dartrad_studio') entry,
        {'name': 'amostra', 'rootUri': '../', 'packageUri': 'lib/', 'languageVersion': '3.13'},
      ],
    }));
    write('pubspec.yaml', 'name: amostra\nenvironment:\n  sdk: ^3.13.0\n');
    write('lib/ecra.dart', _source);
    write('lib/rad/dartrad.dart', File('lib/runtime/dartrad.dart').readAsStringSync());
    final files = <File>[];
    for (final screen in _convert()) {
      final unit = unitName(screen.form.name);
      files.add(write('lib/forms/$unit.dart', screen.code));
      files.add(write('lib/forms/$unit.g.dart', generateFormBase(screen.form)));
    }
    expect(files, hasLength(4));
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final analysis = newAnalysisCollection([dir.path],
        sdkPath: flutter == null ? null : p.join(flutter, 'bin', 'cache', 'dart-sdk'));
    addTearDown(analysis.dispose);
    for (final file in files) {
      final unit = await analysis.contextFor(file.path).currentSession.getResolvedUnit(file.path);
      if (unit is! ResolvedUnitResult) fail('O analisador não abriu $file');
      expect([for (final d in unit.diagnostics) if (d.severity.name == 'error') d.message], isEmpty, reason: file.path);
    }
  });
}
