// P3 da 1.3 (depurador): os avisos do DebugClient vêm com marcas e valores, para o ecrã os traduzir.
import 'package:dartrad_studio/core/dap_cliente.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

DebugClient _client() => DebugClient(flutterExecutable: 'flutter', killTree: (_) async {});

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('um dispositivo inválido avisa com marca e valor', () async {
    final c = _client();
    final avisos = <(String, List<Object?>)>[];
    c.onNotice = (t, a) => avisos.add((t, a));
    await c.start('/proj', '-x', const {});
    expect(avisos, hasLength(1));
    expect(avisos.single.$1, 'A depuração não arrancou: dispositivo inválido ("{0}").');
    expect(avisos.single.$2, ['-x']);
    ideLanguage.value = 'en';
    expect(trf(avisos.single.$1, avisos.single.$2), 'Debugging did not start: invalid device ("-x").');
    await c.dispose();
  });

  test('sem onNotice o aviso vai para o onOutput já preenchido', () async {
    final c = _client();
    final out = <String>[];
    c.onOutput = out.add;
    await c.start('/proj', '', const {});
    expect(out, ['A depuração não arrancou: dispositivo inválido ("").']);
    await c.dispose();
  });

  test('os avisos do depurador têm todos inglês', () {
    expect(
        missingTranslations('en', const [
          'A depuração não arrancou: dispositivo inválido ("{0}").',
          'O depurador não arrancou: {0}',
          'A depuração não arrancou: {0}',
          'Não foi possível parar: {0}',
        ]),
        isEmpty);
  });
}
