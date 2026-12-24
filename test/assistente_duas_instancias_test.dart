// O assistente.json com duas instâncias do IDE abertas (relatório da Interface, quadro\interface-segunda-instancia.md):
// cada instância gravava o ficheiro inteiro com o que tinha lido no arranque, e sem a gravação segura; a última
// apagava o que a outra mudou, incluindo a chave do Assistente (encriptada). Agora o save junta com o disco: cada
// opção fica a desta instância se ela a mudou desde que leu, senão a do disco (também quando a outra a apagou).
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;
  late File f;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('assistente_');
    f = File('${dir.path}/assistente.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Map<String, Object?> disco() => jsonDecode(f.readAsStringSync()) as Map<String, Object?>;

  test('cada instância muda uma opção: ficam as duas', () {
    AssistantSettings.load(f).save(); // o ficheiro de partida
    final a = AssistantSettings.load(f), b = AssistantSettings.load(f);
    a.model = 'claude-sonnet-5-5';
    a.save();
    b.effort = 'low';
    b.save();
    expect(disco()['model'], 'claude-sonnet-5-5', reason: 'a B não apaga o que a A mudou');
    expect(disco()['effort'], 'low');
  });

  test('a chave guardada numa não se perde quando a outra grava outra coisa', () {
    AssistantSettings.load(f).save();
    final a = AssistantSettings.load(f), b = AssistantSettings.load(f);
    a.apiKeyEnc = 'CIFRADO-DPAPI'; // o que o SecretStore devolve (encriptado)
    a.save();
    b.provider = 'claude';
    b.save();
    expect(disco()['apiKeyEnc'], 'CIFRADO-DPAPI');
    expect(disco()['provider'], 'claude');
  });

  test('a chave apagada numa não volta quando a outra grava', () {
    final inicio = AssistantSettings.load(f)..apiKeyEnc = 'CIFRADO-DPAPI';
    inicio.save();
    final a = AssistantSettings.load(f), b = AssistantSettings.load(f);
    a.apiKeyEnc = null; // "Apagar a chave"
    a.save();
    b.effort = 'low';
    b.save();
    expect(disco().containsKey('apiKeyEnc') && disco()['apiKeyEnc'] != null, isFalse);
    expect(AssistantSettings.load(f).apiKeyEnc, isNull);
  });

  test('os agentes: a lista da instância que os mudou', () {
    AssistantSettings.load(f).save();
    final a = AssistantSettings.load(f), b = AssistantSettings.load(f);
    a.agents.add(ExternalAgent(name: 'revisor', url: 'http://127.0.0.1:9000'));
    a.save();
    b.showThinking = false;
    b.save();
    final agentes = disco()['agents']! as List;
    expect(agentes, hasLength(1));
    expect((agentes.single as Map)['name'], 'revisor');
    expect(disco()['showThinking'], false);
  });

  test('a mesma instância grava várias vezes: vale sempre o último valor dela', () {
    final a = AssistantSettings.load(f);
    a.model = 'x';
    a.save();
    a.model = 'y';
    a.save();
    expect(disco()['model'], 'y');
  });

  test('um ficheiro estragado no disco: fica o desta instância, inteiro', () {
    final a = AssistantSettings.load(f)..model = 'z';
    f.writeAsStringSync('{ estragado');
    a.save();
    expect(disco()['model'], 'z');
    expect(disco()['provider'], a.provider);
  });

  test('as bibliotecas mudadas e gravadas duas vezes na mesma instância ficam (a lista não se partilha)', () {
    AssistantSettings.load(f).save();
    final a = AssistantSettings.load(f);
    a.libraries.add('Delphi');
    expect(a.save(), isTrue);
    a.libraries.remove('Flutter e Dart');
    a.save();
    expect(disco()['libraries'], ['DartRAD Studio', 'Delphi']);
  });

  test('as duas instâncias arrancam sem o ficheiro: a segunda a gravar não pisa a primeira', () {
    final a = AssistantSettings.load(f), b = AssistantSettings.load(f); // ainda não há ficheiro
    a.provider = 'claude';
    a.save();
    b.model = 'claude-sonnet-5-5';
    b.save();
    expect(disco()['provider'], 'claude', reason: 'a B não tinha mudado o provider');
    expect(disco()['model'], 'claude-sonnet-5-5');
  });

  test('um ficheiro estragado no arranque e depois bom no disco: esta instância não o pisa', () {
    f.writeAsStringSync('{ estragado');
    final a = AssistantSettings.load(f);
    final b = AssistantSettings.load(f)..apiKeyEnc = 'CIFRADO-DPAPI';
    b.save(); // a outra instância repara-o
    a.effort = 'low';
    a.save();
    expect(disco()['apiKeyEnc'], 'CIFRADO-DPAPI');
    expect(disco()['effort'], 'low');
  });

  test('a gravação é segura: não fica nenhum ficheiro temporário ao lado', () {
    AssistantSettings.load(f)
      ..model = 'w'
      ..save();
    expect(dir.listSync().map((e) => e.uri.pathSegments.last), ['assistente.json']);
  });
}
