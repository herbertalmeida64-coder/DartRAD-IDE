@Timeout(Duration(minutes: 2))
library;

import 'dart:io';

import 'package:dartrad_studio/core/flutter_import.dart';
import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:flutter_test/flutter_test.dart';

import 'importador_store_connector_test.dart' show fonteResumo;

void main() {
  test('o relatório isolado explica a origem e mantém a revisão do cartão', () {
    final r = importFlutterSource(fonteResumo(), sourceImport: '../original.dart');
    final s = r.screens.single;
    expect(s.todos, hasLength(1));
    expect(s.todos.single, contains('HostCartao'));
    final texto = r.report('original.dart');
    expect(texto, contains('StoreProvider'));
    expect(texto, contains('FormConsulta'));
    expect(texto, contains('Estado'));
    expect(texto, contains('Resumo'));
    expect(texto, contains('HostCartao'));
  });

  test('a seta já suportada conserva a nota local', () {
    final r = importFlutterSource(fonteResumo(converter: '(s) => Resumo.fromStore(s)'));
    expect(r.screens.single.todos.where((t) => t.contains('StoreProvider')), hasLength(1));
  });

  test('uma fábrica aninhada conserva a ligação no contexto original', () {
    final fonte = fonteResumo()
        .replaceFirst('=> StoreConnector', '=> Center(child: StoreConnector')
        .replaceFirst('  );\n}', '  ));\n}');
    final r = importFlutterSource(fonte, sourceImport: '../original.dart');
    final s = r.screens.single;
    expect(s.code, contains('StoreConnector<Estado, Resumo>'));
    expect(s.code, isNot(contains('_bindStore(')));
    expect(r.report('original.dart'), isNot(contains('## Estado dos formulários')));
  });

  test('dois ficheiros recebem uma instrução comum com os dois modelos e formulários', () async {
    final raiz = await Directory.systemTemp.createTemp('dartrad_relatorio_store_');
    addTearDown(() => raiz.delete(recursive: true));
    final projeto = Directory('${raiz.path}/projeto')..createSync();
    File('${projeto.path}/pubspec.yaml').writeAsStringSync(
      'name: teste_store\n\ndependencies:\n  flutter:\n    sdk: flutter\n',
    );
    final a = File('${raiz.path}/consulta.dart')..writeAsStringSync(fonteResumo());
    final b = File('${raiz.path}/extrato.dart')
      ..writeAsStringSync(fonteResumo().replaceAll('Consulta', 'Extrato').replaceAll('Resumo', 'Saldo'));
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final (proj, forms) = await io.adoptProject(projeto.path);
    final texto = await importScreensIntoProject(io, proj, forms, [a.path, b.path]);
    expect('StoreProvider'.allMatches(texto), hasLength(1));
    expect(texto, contains(RegExp(r'FormConsulta[^\n]*Resumo')));
    expect(texto, contains(RegExp(r'FormExtrato[^\n]*Saldo')));
    expect('HostCartao'.allMatches(texto), hasLength(2));
    final outra = await importScreensIntoProject(io, proj, forms, [a.path], replaceExisting: true);
    expect('StoreProvider'.allMatches(outra), hasLength(1));
    expect(outra, contains(RegExp(r'FormConsulta[^\n]*Resumo')));
    expect(outra, isNot(contains('FormConsulta2')));
    expect(outra, isNot(contains('FormExtrato')));
  });
}
