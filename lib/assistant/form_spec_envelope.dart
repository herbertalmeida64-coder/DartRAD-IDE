// O envelope do pedido ao modelo para o formulário a partir de descrição (m5-ide-1-3-67): o que o Assistant
// manda ao fornecedor compatível (Ollama, LM Studio, a nuvem) e à ponte da LaLa. Funções públicas e sem nada do
// IDE (só o catálogo, o esquema e os fornecedores), para o banco de provas do LaLa montar EXATAMENTE o mesmo
// pedido que o IDE. Não muda o comportamento: test/form_envelope_test.dart compara com o de antes byte a byte.
import 'form_from_description.dart';
import 'openai_compat_client.dart' show compatChatBody;
import 'providers.dart';

/// O teto de tokens da resposta do formulário (o `max_tokens`, ou o parâmetro do preset).
const formSpecMaxTokens = 16000;

/// O corpo JSON do pedido do formulário a um fornecedor compatível, no modo [mode] (esquema estrito, json ou
/// texto; o recuo de um para o outro, se o servidor recusar o formato, é de quem chama). O sistema leva só os
/// tipos pedidos nos fornecedores locais (o URL decide) e o esquema só se manda no modo esquema; vai em streaming
/// e não manda temperatura nem num_ctx. Num fornecedor local o pedido do formulário leva `reasoning_effort` «none»
/// no fim do corpo ([formSpecThinkingOffFor], m5-ide-1-3-68), e nunca na nuvem; [thinkingOff] false tira-o (o
/// recuo quando o servidor recusa o campo).
Map<String, Object?> formSpecCompatBody(
  CompatProvider provider,
  String system,
  String user,
  FormSpecOutput mode, {
  bool thinkingOff = true,
}) {
  final local = isLocalUrl(provider.baseUrl);
  return compatChatBody(
    model: provider.model,
    preset: provider.presetInfo,
    messages: [
      // O fornecedor local leva só os tipos que a descrição pede; a nuvem leva o catálogo inteiro.
      {'role': 'system', 'content': formSpecSystemFor(system, user, local: local, pares: mode == FormSpecOutput.schema)},
      {'role': 'user', 'content': user},
    ],
    maxTokens: formSpecMaxTokens,
    stream: true,
    responseFormat: switch (mode) {
      FormSpecOutput.schema => {
        'type': 'json_schema',
        'json_schema': {'name': 'formulario', 'strict': true, 'schema': formSpecSchemaFor(user, local: local)},
      },
      FormSpecOutput.json => const {'type': 'json_object'},
      FormSpecOutput.text => null,
    },
    extraBody: thinkingOff && isFormSpecRequest(system) && formSpecThinkingOffFor(provider.baseUrl)
        ? const {'reasoning_effort': 'none'}
        : null,
  );
}

/// As mensagens do pedido do formulário à ponte da LaLa: uma só, do utilizador, com o sistema da seleção local,
/// uma linha em branco e o pedido; sem esquema nem response_format.
List<({String role, String text})> formSpecLalaMessages(String system, String user) => [
  (role: 'user', text: '${formSpecSystemFor(system, user, local: true)}\n\n$user'),
];
