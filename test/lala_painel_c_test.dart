// lala-ide-1-3 (P3, opção C): o painel do assistente com o LaLa fala direto com o Ollama (127.0.0.1:11434/v1), pelo
// caminho dos fornecedores compatíveis com tools=false fixo: sem a ponte, sem o motor, sem ferramentas e sem alterar o
// projeto. A pesquisa na biblioteca é por script, não pela ponte. Sem o Ollama, diz como o ligar.
import 'dart:io';

import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';

import 'openai_compat_test.dart' show FakeOpenAi, Resposta, fim, texto;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;
  late FakeOpenAi api;
  late Directory tmp;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('dartrad_lala_c');
    api = FakeOpenAi();
    await api.start();
  });
  tearDown(() async {
    await api.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  Assistant assistente({String? ollama, bool allowEdits = true}) {
    final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'T', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    final s = AssistantSettings()
      ..storageFile = File('${tmp.path}${Platform.pathSeparator}assistente.json')
      ..allowEdits = allowEdits;
    return Assistant(
      ctl,
      s,
      lalaOllamaUrl: ollama ?? api.url,
    );
  }

  test('a conversa do painel vai direto ao Ollama: sem ponte, sem ferramentas, mesmo com allowEdits', () async {
    api.respostas.add(Resposta.sse([texto('Olá! '), texto('Em que ajudo?'), fim('stop')]));
    final a = assistente();
    expect(a.usingJarvis, isTrue);
    final r = await a.send('Olá');
    expect(r, 'Olá! Em que ajudo?');
    expect(a.items.where((i) => i.kind == ChatKind.assistant).single.text, 'Olá! Em que ajudo?');
    final corpo = api.pedidos.single.corpo!;
    expect(corpo.containsKey('tools'), isFalse);
    expect(corpo.containsKey('tool_choice'), isFalse);
    expect(corpo['stream'], true);
    expect(corpo['model'], kJarvisModelPadrao);
  });

  test('o raciocínio antes da resposta não aparece no painel', () async {
    api.respostas.add(Resposta.sse([texto('<think>a pensar…</think>Resposta final'), fim('stop')]));
    final a = assistente();
    expect(await a.send('Olá'), 'Resposta final');
    expect(a.items.where((i) => i.kind == ChatKind.assistant).single.text, 'Resposta final');
  });

  test('a segunda pergunta leva a conversa anterior', () async {
    api.respostas
      ..add(Resposta.sse([texto('Primeira'), fim('stop')]))
      ..add(Resposta.sse([texto('Segunda'), fim('stop')]));
    final a = assistente();
    await a.send('Pergunta um');
    await a.send('Pergunta dois');
    final msgs = (api.pedidos.last.corpo!['messages'] as List).map((m) => '${(m as Map)['content']}').join('\n');
    expect(msgs, contains('Pergunta um'));
    expect(msgs, contains('Primeira'));
    expect(msgs, contains('Pergunta dois'));
  });

  test('o Ollama desligado diz como o ligar, sem falar da ponte', () async {
    final fechado = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final porta = fechado.port;
    await fechado.close();
    final a = assistente(ollama: 'http://127.0.0.1:$porta/v1');
    await a.send('Olá');
    final erro = a.items.where((i) => i.kind == ChatKind.error).single.text;
    expect(erro, contains('Ollama'));
    expect(erro, isNot(contains('ponte')));
    expect(a.busy, isFalse);
  });
}
