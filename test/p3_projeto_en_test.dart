// P3 da 1.3 (projeto): os RadError vêm com marcas e valores; o trf traduz o erro que vai dentro.
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/l10n/marcas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('o RadError guarda o modelo e os valores; a message fica preenchida', () {
    final e = RadError('Projeto não encontrado: {0}', ['/x.radproj']);
    expect(e, isA<ComMarcas>());
    expect(e.modelo, 'Projeto não encontrado: {0}');
    expect(e.valores, ['/x.radproj']);
    expect(e.message, 'Projeto não encontrado: /x.radproj');
    expect('$e', 'Projeto não encontrado: /x.radproj');
  });

  test('em inglês o trf traduz também o erro que vai como valor', () async {
    final io = ProjectIO(FlutterTool('flutter'), '// runtime');
    final dir = Directory.systemTemp.createTempSync('p3_projeto_');
    addTearDown(() => dir.deleteSync(recursive: true));
    Object? erro;
    try {
      await io.openProject(p.join(dir.path, 'nada.radproj'));
    } on RadError catch (e) {
      erro = e;
    }
    expect(erro, isA<RadError>());
    ideLanguage.value = 'en';
    expect(trf('Não foi possível abrir o projeto: {0}', [erro]),
        'Could not open the project: Project not found: ${p.join(dir.path, 'nada.radproj')}');
  });

  test('um valor sem marcas passa como era', () {
    ideLanguage.value = 'en';
    expect(trf('Não foi possível abrir o projeto: {0}', ['Projeto não encontrado: x']),
        'Could not open the project: Projeto não encontrado: x');
  });

  test('os erros do projeto têm todos inglês', () {
    expect(
        missingTranslations('en', const [
          'Nome inválido: "{0}". Usa letras, números e _ (a começar por letra).',
          'A pasta já existe e não está vazia: {0}',
          'flutter create falhou (código {0}).',
          'Falta o código do ficheiro {0} da unidade "{1}".',
          'Não é um projeto Flutter (falta o pubspec.yaml): {0}',
          'Projeto não encontrado: {0}',
          'Projeto inválido ({0}): {1}',
          'Formulário inválido ({0}): {1}',
          'Formulário inválido ({0}): o nome "{1}" não é um identificador.',
          'Nome de formulário inválido: "{0}".',
        ]),
        isEmpty);
  });
}
