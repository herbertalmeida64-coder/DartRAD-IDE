// Escrever código a pedido de um agente externo (API local, MCP ou o assistente a responder-lhes) pede o
// "sim" do utilizador; o pedido do próprio utilizador no chat não pede.
import 'dart:convert';
import 'dart:io';

import 'package:dartrad_studio/assistant/agent_bridge.dart';
import 'package:dartrad_studio/assistant/assistant.dart';
import 'package:dartrad_studio/assistant/assistant_settings.dart';
import 'package:dartrad_studio/assistant/assistant_tools.dart';
import 'package:dartrad_studio/assistant/texto_externo.dart';
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late StudioController ctl;
  late AssistantTools tools;
  setUp(() {
    tmp = Directory.systemTemp.createTempSync('dartrad_seg_edit_');
    ctl = StudioController(settings: StudioSettings(), runtimeSource: '// runtime');
    ctl.loadInMemory(RadProject(dir: tmp.path, name: 'App', forms: ['Form1'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
    ]);
    tools = AssistantTools(ctl, AssistantSettings()..storageFile = File(p.join(tmp.path, 'assistente.json'))
      ..allowEdits = true);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  String codigo() => ctl.docs.first.code.text;
  // Um pedido de cada ferramenta que escreve código; todos teriam efeito.
  Map<String, Map<String, Object?>> pedidos() => {
        'editar_codigo': {'antigo': 'class TForm1 extends TForm1Base {', 'novo': 'class TForm1 extends TForm1Base { // x'},
        'substituir_codigo': {'codigo': 'class TForm1 extends TForm1Base {\n  // y\n}'},
        'ligar_evento': {'componente': 'Form1', 'evento': 'OnCreate', 'corpo': 'showMessage(\'z\');'},
      };

  test('sem quem pergunte, um agente externo não escreve código', () async {
    for (final e in pedidos().entries) {
      final antes = codigo();
      final r = await tools.run(e.key, e.value, origin: 'agente externo');
      expect(r.error, isTrue, reason: e.key);
      expect(r.text, contains('não autorizou'));
      expect(codigo(), antes, reason: e.key);
    }
  });

  test('o utilizador diz não: nada muda; diz sim: escreve, e foi perguntado com o código à vista', () async {
    final vistos = <String>[];
    var resposta = false;
    tools.confirmEdit = (agente, pre) async {
      vistos.add('$agente|$pre');
      return resposta;
    };
    final antes = codigo();
    expect((await tools.run('editar_codigo', pedidos()['editar_codigo']!, origin: 'agente externo (MCP)')).error, isTrue);
    expect(codigo(), antes);
    resposta = true;
    expect((await tools.run('editar_codigo', pedidos()['editar_codigo']!, origin: 'agente externo (MCP)')).error, isFalse);
    expect(codigo(), contains('// x'));
    expect(vistos, hasLength(2));
    expect(vistos.first, startsWith('agente externo (MCP)|editar_codigo'));
    expect(vistos.first, contains('// x'));
  });

  test('o assistente do IDE (sem origin) também pergunta, com o código à vista; ligar_evento sem corpo não', () async {
    final vistos = <String>[];
    var resposta = false;
    tools.confirmEdit = (a, pre) async {
      vistos.add('$a|$pre');
      return resposta;
    };
    final antes = codigo();
    expect((await tools.run('editar_codigo', pedidos()['editar_codigo']!)).error, isTrue);
    expect(codigo(), antes);
    resposta = true;
    expect((await tools.run('editar_codigo', pedidos()['editar_codigo']!)).error, isFalse);
    expect(codigo(), contains('// x'));
    expect(vistos, hasLength(2));
    expect(vistos.first, startsWith('${AssistantTools.ownAssistant}|editar_codigo'));
    expect(vistos.first, contains('// x'));
    final r = await tools.run('ligar_evento', {'componente': 'Form1', 'evento': 'OnClose'});
    expect(r.error, isFalse, reason: r.text);
    expect(vistos, hasLength(2));
  });

  test('sem quem pergunte, o assistente do IDE não escreve código (nenhum dos três caminhos)', () async {
    for (final e in pedidos().entries) {
      final antes = codigo();
      final r = await tools.run(e.key, e.value);
      expect(r.error, isTrue, reason: e.key);
      expect(r.text, contains('não autorizou'));
      expect(codigo(), antes, reason: e.key);
    }
  });

  test('o assistente com fornecedor compatível (Ollama, LM Studio…) também pergunta antes de escrever', () async {
    // O fornecedor compatível chama tools.run(..., origin: null), tal como o Claude.
    final perguntas = <String>[];
    tools.confirmEdit = (a, _) async {
      perguntas.add(a);
      return false;
    };
    final r = await tools.run('substituir_codigo', pedidos()['substituir_codigo']!, origin: null);
    expect(r.error, isTrue);
    expect(perguntas, [AssistantTools.ownAssistant]);
  });

  test('os invisíveis do código aparecem escritos no pedido de confirmação', () {
    expect(mostrarInvisiveis('a${String.fromCharCode(0x202E)}b'), 'a[U+202E]b');
  });

  test('pela API local (REST e MCP) a escrita também pede o "sim"', () async {
    final assistant = Assistant(ctl, AssistantSettings()..storageFile = File(p.join(tmp.path, 'a.json'))..allowEdits = true);
    final server = LocalAgentServer(assistant);
    await server.start(0, 'segredo');
    addTearDown(server.stop);
    final perguntas = <String>[];
    assistant.tools.confirmEdit = (agente, _) async {
      perguntas.add(agente);
      return false;
    };
    final cliente = HttpClient();
    addTearDown(() => cliente.close(force: true));
    Future<Map<String, Object?>> pedir(String caminho, Object corpo) async {
      final req = await cliente.post('127.0.0.1', server.port!, caminho);
      req.headers.set('authorization', 'Bearer segredo');
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode(corpo)));
      final res = await req.close().timeout(const Duration(seconds: 20));
      return jsonDecode(await utf8.decodeStream(res)) as Map<String, Object?>;
    }

    final antes = codigo();
    final rest = await pedir('/api/ferramentas/editar_codigo', pedidos()['editar_codigo']!);
    expect(rest['erro'], isTrue);
    final mcp = await pedir('/mcp', {
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'tools/call',
      'params': {'name': 'substituir_codigo', 'arguments': pedidos()['substituir_codigo']},
    });
    expect((mcp['result'] as Map)['isError'], isTrue);
    expect(codigo(), antes);
    expect(perguntas, ['agente externo', 'agente externo (MCP)']);
  });

  test('a caixa mostra o código todo, sem cortes', () async {
    final vistos = <String>[];
    tools.confirmEdit = (a, pre) async {
      vistos.add(pre);
      return false;
    };
    final codigoLongo = '${'// enchimento\n' * 1000}FIM_ESCONDIDO();';
    await tools.run('substituir_codigo', {'codigo': 'class TForm1 extends TForm1Base {}\n$codigoLongo'}, origin: 'agente externo');
    expect(vistos.single, contains('FIM_ESCONDIDO();'));
  });

  test('editar_codigo mostra o que sai, mesmo quando o novo é vazio (apagar)', () async {
    final vistos = <String>[];
    tools.confirmEdit = (a, pre) async {
      vistos.add(pre);
      return false;
    };
    await tools.run('editar_codigo', {'antigo': 'ANTIGO_QUE_SAI', 'novo': ''}, origin: 'agente externo');
    expect(vistos.single, contains('ANTIGO_QUE_SAI'));
  });
}
