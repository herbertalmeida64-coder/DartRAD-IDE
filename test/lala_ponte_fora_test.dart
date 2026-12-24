// lala-ide-1-4-4 (P2 do épico lala-ide-1-4): o IDE já não lê o código de acesso da ponte do LaLa (~/.openjarvis) nem
// mostra o campo do endereço dela: o painel e os formulários falam direto com o Ollama. A definição `jarvisUrl` de um
// projeto antigo não se apaga nem se reescreve; se tiver um endereço personalizado, as Opções do LaLa dizem, uma só
// vez e em pt/en, que o IDE já não usa a ponte.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

String _fonte(String caminho) => File(caminho).readAsStringSync();

void main() {
  test('o IDE já não lê o código de acesso da ponte (ponte_token.txt)', () {
    final jarvis = _fonte('lib/assistant/jarvis.dart');
    final assistant = _fonte('lib/assistant/assistant.dart');
    expect(jarvis, isNot(contains('readPonteToken')));
    expect(jarvis, isNot(contains('ponte_token')));
    expect(assistant, isNot(contains('readPonteToken')));
  });

  test('o cliente da ponte e o arranque dela saíram do IDE (sem JarvisClient, jarvisFactory nem ponteStartArgs)', () {
    final jarvis = _fonte('lib/assistant/jarvis.dart');
    final assistant = _fonte('lib/assistant/assistant.dart');
    expect(jarvis, isNot(contains('class JarvisClient')));
    expect(jarvis, isNot(contains('ponteStartArgs')));
    expect(jarvis, isNot(contains('ponteCmd')));
    expect(assistant, isNot(contains('jarvisFactory')));
    expect(assistant, isNot(contains('JarvisClient')));
    expect(File('test/ponte_arranque_test.dart').existsSync(), isFalse);
  });

  test('as Opções do LaLa já não têm o campo do endereço da ponte nem a nota do código de acesso', () {
    final opcoes = _fonte('lib/ui/assistant_options.dart');
    expect(opcoes, isNot(contains('_jarvisUrl')));
    expect(opcoes, isNot(contains('Ponte do LaLa')));
    expect(opcoes, isNot(contains('ponte_token')));
  });

  test('o endereço por omissão não dá aviso; um personalizado dá um só, em pt e en', () {
    expect(lalaPonteUrlWarning('http://127.0.0.1:8765'), isNull);
    expect(lalaPonteUrlWarning(''), isNull);
    final pt = lalaPonteUrlWarning('http://127.0.0.1:9999')!;
    expect(pt, contains('já não usa a ponte'));
    final antes = ideLanguage.value;
    addTearDown(() => ideLanguage.value = antes);
    ideLanguage.value = 'en';
    expect(lalaPonteUrlWarning('http://127.0.0.1:9999')!, contains('no longer uses the bridge'));
  });

  test('a definição jarvisUrl de um projeto antigo não se apaga nem se reescreve ao gravar', () async {
    final tmp = await Directory.systemTemp.createTemp('dartrad_ponte_fora');
    addTearDown(() => tmp.delete(recursive: true));
    final f = File('${tmp.path}${Platform.pathSeparator}assistente.json')
      ..writeAsStringSync(jsonEncode({'jarvisUrl': 'http://127.0.0.1:9999'}));
    final s = AssistantSettings.load(f);
    expect(s.jarvisUrl, 'http://127.0.0.1:9999');
    s.save();
    final gravado = jsonDecode(f.readAsStringSync()) as Map<String, Object?>;
    expect(gravado['jarvisUrl'], 'http://127.0.0.1:9999');
  });
}
