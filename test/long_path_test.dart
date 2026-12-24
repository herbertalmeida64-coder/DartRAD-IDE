// Aviso do IDE ao criar ou abrir um projeto numa pasta de caminho comprido: a compilação
// para Windows pode falhar com FTK1011.
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('pasta curta: sem aviso; pasta comprida: aviso com o número de caracteres, nas duas línguas', () {
    expect(longPathWarning(r'C:\Projetos\MinhaApp'), isNull);
    final long = r'C:\Users\alguem\Documents\' + 'pasta comprida' * 6 + r'\MinhaApp';
    expect(long.length, greaterThanOrEqualTo(longProjectPath));
    final pt = longPathWarning(long)!;
    expect(pt, contains('${long.length} caracteres'));
    expect(pt, contains('FTK1011'));
    ideLanguage.value = 'en';
    final en = longPathWarning(long)!;
    expect(en, contains('${long.length} characters'));
    expect(en, contains('FTK1011'));
  });
}
