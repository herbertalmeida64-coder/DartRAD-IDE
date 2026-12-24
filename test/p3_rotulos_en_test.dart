// P3 da 1.3 (rótulos soltos): a dica da contagem de erros e avisos das Mensagens na língua do IDE.
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('em português fica como era', () {
    expect(contagemMensagens(1, erro: true), '1 erro');
    expect(contagemMensagens(3, erro: false), '3 avisos');
  });

  test('em inglês sai em inglês', () {
    ideLanguage.value = 'en';
    expect(contagemMensagens(1, erro: true), '1 error');
    expect(contagemMensagens(2, erro: true), '2 errors');
    expect(contagemMensagens(1, erro: false), '1 warning');
    expect(contagemMensagens(5, erro: false), '5 warnings');
  });
}
