// P4 da 1.3 (project_files e flutter_tool): a recusa de um caminho ou argumento para o cmd e a falha
// ao mandar para a Reciclagem chegam às Mensagens em português; em inglês o trLinha traduz-as.
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('as recusas do flutter_tool e a falha da Reciclagem têm inglês', () {
    ideLanguage.value = 'en';
    const casos = {
      r'C:\f\flutter.bat: caminho recusado: tem um carácter que o cmd interpretaria':
          r'C:\f\flutter.bat: path refused: it has a character that cmd would interpret',
      r'C:\f\flutter.bat: argumento recusado: tem um carácter que o cmd interpretaria ("a&b")':
          r'C:\f\flutter.bat: argument refused: it has a character that cmd would interpret ("a&b")',
      'caminho recusado: tem um carácter que o cmd interpretaria':
          'path refused: it has a character that cmd would interpret',
      'o PowerShell saiu com o código 5': 'PowerShell exited with code 5',
      'código 5 do cliente': 'código 5 do cliente',
      'não foi eliminado': 'it was not deleted',
    };
    casos.forEach((pt, en) => expect(trLinha(pt), en, reason: pt));
  });

  test('uma linha do flutter em inglês passa como está', () {
    ideLanguage.value = 'en';
    const l = 'Error: Cannot run with sound null safety';
    expect(trLinha(l), l);
  });
}
