// A interface do fornecedor do assistente (m5-ide-1-2-8): o que o IDE pede a qualquer motor (a LaLa,
// o Claude ou um compatível com a OpenAI), sem saber qual é. A conversa com ferramentas continua no
// Assistant, um ciclo por tipo de motor (o formato das mensagens e das ferramentas é diferente).
import 'anthropic_client.dart' show CancelToken;
import 'providers.dart';

/// Um motor do assistente.
abstract interface class AssistantBackend {
  /// O tipo (a LaLa, o Claude ou um compatível).
  ProviderKind get kind;

  /// O nome que se mostra (por exemplo, no diálogo do formulário a partir de descrição).
  String get label;

  /// Um pedido só, sem ferramentas nem histórico (por exemplo, gerar um formulário a partir de uma
  /// descrição). [onText] recebe o texto inteiro até ao momento, a cada pedaço. Lança [StateError]
  /// com uma mensagem para o utilizador quando falta a chave.
  Future<String> generateOnce(String system, String user, {void Function(String fullText)? onText, CancelToken? cancel});

  /// Se o pedido do formulário a partir de descrição vai com a seleção do catálogo (os modelos locais) ou
  /// com o catálogo inteiro (o Claude e a nuvem).
  bool get selectsFormCatalog;

  /// Se o fornecedor é local (leva a seleção mais curta) ou da nuvem (a seleção com mais folga, quando a leva).
  bool get formCatalogLocal;
}
