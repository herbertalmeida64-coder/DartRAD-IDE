// Os testes com o servidor de linguagem VERDADEIRO (confianca_real_test, lsp_servidor_real_test) não
// escrevem na cache verdadeira do analisador (<LOCALAPPDATA>\.dartServer): cada um lança o servidor com uma
// ANALYZER_STATE_LOCATION_OVERRIDE só dele, apagada no fim (nota da Segurança, 09/12: o plugin falso do
// confianca_real_test deixava lá o .plugin_manager). Aqui prova-se que a variável chega ao processo filho.
import 'dart:io';

import 'package:dartrad_studio/core/windows_tools.dart' show systemTool;
import 'package:flutter_test/flutter_test.dart';

import 'cache_analisador_temporaria.dart';

void main() {
  test('o processo lançado vê a cache do analisador temporária', () async {
    final cache = temporaryAnalyzerCache();
    final proc = await starterWithAnalyzerCache(cache.path)(systemTool('cmd'), [
      '/c',
      'echo %ANALYZER_STATE_LOCATION_OVERRIDE%',
    ]);
    final out = await proc.stdout.transform(const SystemEncoding().decoder).join();
    await proc.exitCode;
    expect(out.trim(), cache.path);
  }, skip: Platform.isWindows ? null : 'o cmd só existe no Windows');

  test('a pasta é do TEMP, nunca a .dartServer verdadeira', () {
    final cache = temporaryAnalyzerCache();
    expect(cache.existsSync(), isTrue);
    expect(cache.path, startsWith(Directory.systemTemp.path));
    expect(cache.path.toLowerCase(), isNot(contains('.dartserver')));
  });
}
