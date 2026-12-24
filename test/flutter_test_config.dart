// Corre antes de cada ficheiro de teste (o flutter test procura este ficheiro na pasta test/).
// Nenhum teste corre com o APPDATA nem o LOCALAPPDATA verdadeiros (regra do Líder, 09/12), nem com o TEMP partilhado
// (m5-ide-1-2-9, 11/12): se o sítio
// onde o IDE grava as definições ou as opções do Assistente cair numa dessas pastas, o ficheiro de teste
// falha antes de correr, sem gravar nada. Ver tool/appdata_isolado.dart.
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/secret_store.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:path/path.dart' as p;

import '../tool/appdata_isolado.dart';

Future<String> cofreFalso(bool proteger, String entrada) async {
  if (proteger) return 'falso-${entrada.split('').reversed.join()}';
  if (!entrada.startsWith('falso-')) throw Exception('DPAPI falhou: não é deste cofre');
  return entrada.substring(6).split('').reversed.join();
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final violations = appDataViolations(Platform.environment, [
    StudioSettings.file.path, // settings.json, com os recentes
    AssistantSettings.file.path, // assistente.json
    p.join(dartradDataDir(), 'atualizacoes.json'),
  ]);
  // E o TEMP/TMP próprio da corrida (m5-ide-1-2-9): no %TEMP% partilhado, o portão perdeu pastas a meio.
  final temp = tempViolation(Platform.environment);
  if (temp != null) violations.add(temp);
  if (violations.isNotEmpty) throw StateError(appDataGuardMessage(violations));
  // Nenhum teste usa o DPAPI da conta: um cofre falso, reversível. O teste do
  // DPAPI verdadeiro (secret_store_test.dart) tira-o de propósito.
  SecretStore.cofreDeTestes = cofreFalso;
  await testMain();
}
