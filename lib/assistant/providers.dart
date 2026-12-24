// Os fornecedores do assistente além da LaLa e do Claude (m5-ide-1-2-8): serviços compatíveis com a
// API de chat da OpenAI (POST {baseUrl}/chat/completions, Authorization: Bearer, tools e SSE).
//
// As predefinições vêm da documentação oficial de cada um, lida a 09/12/2026 (ver
// reports\assistente-outros-fornecedores.md). O que cada uma aceita fica escrito aqui, por
// predefinição: nada se adivinha em tempo de execução. Os nomes dos modelos não ficam fixos: o ecrã
// pede-os ao fornecedor (GET {baseUrl}/models).

/// Uma predefinição de fornecedor.
class ProviderPreset {
  const ProviderPreset({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.docs,
    this.beta = false,
    this.keyRequired = true,
    this.tokenParam = 'max_tokens',
    this.sendsToolChoice = true,
    this.streamWithTools = true,
  });

  final String id;
  final String name;

  /// O URL base (sem a barra final); vazio no «Outro», onde o utilizador o escreve.
  final String baseUrl;

  /// A página da documentação oficial de onde vêm estes valores.
  final String docs;

  /// O modo compatível ainda está em beta na documentação do fornecedor.
  final bool beta;

  /// Pede chave (o «Outro», para o Ollama e o LM Studio locais, não pede).
  final bool keyRequired;

  /// O nome do limite de tokens da resposta: a OpenAI deixou o `max_tokens` (obsoleto) pelo
  /// `max_completion_tokens`; os outros usam o `max_tokens`.
  final String tokenParam;

  /// Se se manda o `tool_choice` (o Ollama não o aceita).
  final bool sendsToolChoice;

  /// Com tools, pede-se a resposta em streaming. Uma predefinição que falhe a prova real com tools em
  /// streaming passa a false aqui (decisão 3 do Líder, 09/12): nunca se decide a correr.
  final bool streamWithTools;

  /// O nome que se mostra (o Gemini leva «(beta)»).
  String get label => beta ? '$name (beta)' : name;
}

/// As predefinições, pela ordem do ecrã.
const providerPresets = <ProviderPreset>[
  ProviderPreset(
      id: 'openai',
      name: 'ChatGPT (OpenAI)',
      baseUrl: 'https://api.openai.com/v1',
      docs: 'https://developers.openai.com/api/reference/resources/chat',
      tokenParam: 'max_completion_tokens'),
  ProviderPreset(
      id: 'deepseek',
      name: 'DeepSeek',
      baseUrl: 'https://api.deepseek.com',
      docs: 'https://api-docs.deepseek.com/guides/tool_calls/'),
  ProviderPreset(
      id: 'gemini',
      name: 'Gemini (Google)',
      baseUrl: 'https://generativelanguage.googleapis.com/v1beta/openai',
      docs: 'https://aistudio.google.com/docs/openai',
      beta: true),
  ProviderPreset(
      id: 'mistral',
      name: 'Mistral',
      baseUrl: 'https://api.mistral.ai/v1',
      docs: 'https://docs.mistral.ai/capabilities/function_calling/'),
  ProviderPreset(
      id: 'groq',
      name: 'Groq',
      baseUrl: 'https://api.groq.com/openai/v1',
      docs: 'https://console.groq.com/docs/tool-use'),
  ProviderPreset(
      id: 'openrouter',
      name: 'OpenRouter',
      baseUrl: 'https://openrouter.ai/api/v1',
      docs: 'https://openrouter.ai/docs/guides/features/tool-calling'),
  ProviderPreset(
      id: 'outro',
      name: 'Outro (Ollama, LM Studio…)',
      baseUrl: '',
      docs: 'https://docs.ollama.com/api/openai-compatibility',
      keyRequired: false,
      sendsToolChoice: false),
];

ProviderPreset? presetById(String id) {
  for (final p in providerPresets) {
    if (p.id == id) return p;
  }
  return null;
}

const _loopback = {'localhost', '127.0.0.1', '::1', '[::1]'};

/// Se [url] aponta para o próprio PC (http ou https a localhost, 127.0.0.1 ou ::1).
bool isLocalUrl(String url) {
  final u = Uri.tryParse(url.trim());
  return u != null && _loopback.contains(u.host.toLowerCase());
}

/// Se o pedido do formulário a este endereço desliga o pensamento (`reasoning_effort` «none», m5-ide-1-3-68): só no
/// próprio PC (o Ollama). O qwen3 pensava, enchia o contexto de 4096 tokens e o servidor descartava o pedido de
/// sistema em silêncio. Na nuvem nunca se manda o campo.
bool formSpecThinkingOffFor(String baseUrl) => isLocalUrl(baseUrl);

/// O host de [url] (o que o aviso «o código sai deste PC para …» mostra), ou o próprio texto.
String hostOf(String url) {
  final u = Uri.tryParse(url.trim());
  return u == null || u.host.isEmpty ? url : u.host;
}

/// Porque é que [key] (já sem os espaços das pontas) não serve de chave, ou null se serve. Uma chave é uma
/// só palavra de caracteres ASCII visíveis: com quebras de linha, espaços no meio ou controlos (o que sobra de
/// uma colagem de duas linhas ou de «Bearer …») não vai para o cabeçalho. A frase é fixa: nunca leva a chave.
String? providerKeyProblem(String key) {
  for (final u in key.codeUnits) {
    if (u <= 0x20 || u >= 0x7f) {
      return 'A chave tem espaços, quebras de linha ou caracteres que não servem. Cole só a chave, numa linha.';
    }
  }
  return null;
}

/// Porque [url] não serve de URL base (null se serve): só https, ou http no próprio PC; sem
/// utilizador, consulta nem fragmento (nunca uma chave no URL).
String? baseUrlProblem(String url) {
  final t = url.trim();
  final u = Uri.tryParse(t);
  if (t.isEmpty || u == null || !u.hasScheme || u.host.isEmpty) return 'O URL base não é um endereço válido.';
  if (u.userInfo.isNotEmpty || u.hasQuery || u.hasFragment) {
    return 'O URL base não pode ter utilizador, consulta (?…) nem fragmento (#…): a chave vai à parte.';
  }
  if (u.scheme == 'https') return null;
  if (u.scheme == 'http' && isLocalUrl(t)) return null;
  return 'Só https, ou http no próprio PC (localhost, 127.0.0.1).';
}

/// Um fornecedor compatível acrescentado pelo utilizador (guardado no assistente.json, em
/// `providers[]`). A chave fica no [keyEnc], cifrada com o DPAPI, e nunca sai em texto.
class CompatProvider {
  CompatProvider({
    required this.id,
    required this.preset,
    required this.name,
    required this.baseUrl,
    required this.model,
    this.keyEnc,
    this.tools = true,
    this.confirmedBaseUrl,
  });

  /// Identificador único na lista (nunca 'lala' nem 'claude').
  final String id;

  /// A predefinição ([ProviderPreset.id]); uma desconhecida conta como o «Outro».
  String preset;
  String name;
  String baseUrl;
  String model;
  String? keyEnc;

  /// Usar ferramentas (false: só texto, como a LaLa).
  bool tools;

  /// O URL base que o utilizador confirmou no 1.º uso (o aviso de que o código sai do PC). Muda o
  /// URL, pede-se outra vez.
  String? confirmedBaseUrl;

  ProviderPreset get presetInfo => presetById(preset) ?? presetById('outro')!;

  bool get hasKey => keyEnc != null;

  /// Porque não se pode usar (null se pode).
  String? get problem => baseUrlProblem(baseUrl);

  /// O código e as descrições saem deste PC.
  bool get leavesPc => !isLocalUrl(baseUrl);

  bool get needsConfirmation => leavesPc && confirmedBaseUrl != baseUrl;

  void confirm() => confirmedBaseUrl = baseUrl;

  Map<String, Object?> toJson() => {
        'id': id,
        'preset': preset,
        'name': name,
        'baseUrl': baseUrl,
        'model': model,
        'keyEnc': keyEnc,
        'tools': tools,
        'confirmedBaseUrl': confirmedBaseUrl,
      };

  /// null se [j] não tiver um id utilizável.
  static CompatProvider? fromJson(Map<String, Object?> j) {
    final id = j['id'];
    if (id is! String || id.isEmpty || id == 'lala' || id == 'claude') return null;
    return CompatProvider(
      id: id,
      preset: j['preset'] as String? ?? 'outro',
      name: j['name'] as String? ?? id,
      baseUrl: j['baseUrl'] as String? ?? '',
      model: j['model'] as String? ?? '',
      keyEnc: j['keyEnc'] as String?,
      tools: j['tools'] as bool? ?? true,
      confirmedBaseUrl: j['confirmedBaseUrl'] as String?,
    );
  }

  /// Sem a chave (nem cifrada): é o que pode aparecer num registo ou numa mensagem.
  @override
  String toString() => 'CompatProvider($id, $preset, ${hostOf(baseUrl)}, $model, chave: ${hasKey ? 'sim' : 'não'})';
}

/// O tipo de um fornecedor na lista do ecrã.
enum ProviderKind { lala, claude, compat }

/// Uma linha da lista de fornecedores do ecrã: a LaLa e o Claude (fixos) e os compatíveis.
class ProviderEntry {
  const ProviderEntry({
    required this.id,
    required this.label,
    required this.kind,
    required this.hasKey,
    required this.leavesPc,
    this.host = '',
  });

  final String id;
  final String label;
  final ProviderKind kind;
  final bool hasKey;

  /// O código sai deste PC (o aviso fica visível).
  final bool leavesPc;

  /// Para onde vai (o aviso mostra-o).
  final String host;
}
