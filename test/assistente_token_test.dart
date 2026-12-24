// O token do servidor local do Assistente: sem nenhum guardado cria e grava um; com um guardado que não se
// consegue ler (o DPAPI falhou) usa um token só desta sessão e NÃO substitui o guardado.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File f;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('assistente_token_');
    f = File('${dir.path}/assistente.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, Object?> disco() => jsonDecode(f.readAsStringSync()) as Map<String, Object?>;

  test('sem token guardado cria um, grava-o e a seguir devolve o mesmo', () async {
    final s = AssistantSettings.load(f);
    final t = await s.serverToken();
    expect(t, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(disco()['serverTokenEnc'], isNotNull);
    expect(await AssistantSettings.load(f).serverToken(), t);
  });

  test('um token guardado que não se lê não é substituído: serve um token da sessão', () async {
    final s = AssistantSettings.load(f)..serverTokenEnc = 'dpapi:lixo-de-outra-conta';
    s.save();
    final t = await s.serverToken();
    expect(t, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(await s.serverToken(), t, reason: 'o mesmo durante a sessão');
    expect(disco()['serverTokenEnc'], 'dpapi:lixo-de-outra-conta', reason: 'o guardado fica como está');
    // O botão de gerar um novo é que o troca.
    final novo = await s.newServerToken();
    expect(novo, isNot(t));
    expect(disco()['serverTokenEnc'], isNot('dpapi:lixo-de-outra-conta'));
  });
}
