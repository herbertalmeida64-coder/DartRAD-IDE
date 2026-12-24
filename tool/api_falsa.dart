// API falsa do Claude para testar o assistente sem gastar créditos.
//   dart run tool/api_falsa.dart [porta]
// e depois arrancar o DartRAD com DARTRAD_API_URL=http://127.0.0.1:<porta>
// e ANTHROPIC_API_KEY=qualquer-coisa. Responde sempre com a mesma conversa:
// ver o projeto → pôr um botão e escrever o OnClick → verificar → resumo.
import 'dart:convert';
import 'dart:io';

Map<String, Object?> _tool(String id, String name, Map<String, Object?> input) =>
    {'type': 'tool_use', 'id': id, 'name': name, 'input': input};

final _turns = <(List<Map<String, Object?>>, String)>[
  (
    [
      {'type': 'thinking', 'thinking': 'Vou ver o formulário antes de mexer.'},
      {'type': 'text', 'text': 'Vou ver o formulário.'},
      _tool('t1', 'ver_projeto', {}),
    ],
    'tool_use'
  ),
  (
    [
      {'type': 'text', 'text': 'Ponho o botão por baixo da resposta e ligo o OnClick.'},
      _tool('t2', 'adicionar_componente', {
        'tipo': 'TButton',
        'nome': 'BtnHora',
        'propriedades': {
          'Left': 328,
          'Top': 136,
          'Width': 176,
          'Height': 32,
          'Caption': 'Que horas são?',
          'Style': 'bsOutlined',
          'Anchors': ['akTop', 'akRight'],
        },
      }),
      _tool('t3', 'ligar_evento', {
        'componente': 'BtnHora',
        'evento': 'OnClick',
        'corpo': r"labelResposta.caption = 'São ${timeToStr(now())}.';",
      }),
    ],
    'tool_use'
  ),
  (
    [_tool('t4', 'verificar_codigo', {})],
    'tool_use'
  ),
  (
    [
      {
        'type': 'text',
        'text': 'Pus o botão **BtnHora** ("Que horas são?") ao lado da resposta, ancorado à direita, '
            'e o OnClick escreve a hora na `labelResposta`:\n\n```dart\n'
            r"labelResposta.caption = 'São ${timeToStr(now())}.';"
            '\n```\n\nO `flutter analyze` não encontrou problemas.',
      },
    ],
    'end_turn'
  ),
];

Future<void> main(List<String> args) async {
  final port = args.isEmpty ? 47911 : int.parse(args.first);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  stdout.writeln('API falsa em http://127.0.0.1:$port');
  var n = 0;
  await for (final req in server) {
    final body = jsonDecode(await utf8.decoder.bind(req).join()) as Map<String, Object?>;
    final (blocks, stop) = _turns[n % _turns.length];
    stdout.writeln('pedido ${++n}: ${(body['messages'] as List).length} mensagens, '
        'modelo ${body['model']}, ${(body['tools'] as List?)?.length ?? 0} ferramentas');
    req.response.headers.contentType = ContentType('text', 'event-stream', charset: 'utf-8');
    void ev(Map<String, Object?> e) => req.response.write('event: ${e['type']}\ndata: ${jsonEncode(e)}\n\n');
    ev({
      'type': 'message_start',
      'message': {
        'id': 'msg_$n',
        'model': body['model'],
        'usage': {'input_tokens': 900, 'cache_read_input_tokens': 7000, 'cache_creation_input_tokens': 0, 'output_tokens': 1},
      },
    });
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      if (b['type'] == 'tool_use') {
        ev({'type': 'content_block_start', 'index': i, 'content_block': {...b, 'input': {}}});
        ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'input_json_delta', 'partial_json': jsonEncode(b['input'])}});
      } else if (b['type'] == 'thinking') {
        ev({'type': 'content_block_start', 'index': i, 'content_block': {'type': 'thinking', 'thinking': ''}});
        ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'thinking_delta', 'thinking': b['thinking']}});
        ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'signature_delta', 'signature': 'falsa'}});
      } else {
        ev({'type': 'content_block_start', 'index': i, 'content_block': {'type': 'text', 'text': ''}});
        ev({'type': 'content_block_delta', 'index': i, 'delta': {'type': 'text_delta', 'text': b['text']}});
      }
      ev({'type': 'content_block_stop', 'index': i});
    }
    ev({'type': 'message_delta', 'delta': {'stop_reason': stop}, 'usage': {'output_tokens': 420}});
    ev({'type': 'message_stop'});
    await req.response.close();
  }
}
