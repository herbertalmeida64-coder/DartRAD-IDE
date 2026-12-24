// Definições do assistente: %APPDATA%\DartRAD\assistente.json
// (as chaves ficam encriptadas com DPAPI, nunca em texto simples).
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/dart.dart' show DartSha256;
import 'package:path/path.dart' as p;

import '../core/atomic_write.dart';
import '../core/project_io.dart' show dartradDataDir;
import '../l10n/ide_l10n.dart' show tr;

import 'providers.dart';
import 'secret_store.dart';

/// Outro agente que o assistente pode consultar por API.
/// O endereço por omissão da ponte do LaLa completo. O IDE já não a usa (lala-ide-1-4-4), mas a definição de um
/// projeto antigo fica como está.
const lalaPonteUrlPadrao = 'http://127.0.0.1:8765';

/// O aviso (pt/en) de que o IDE já não usa a ponte, quando a definição guardada tem um endereço personalizado; null
/// sem aviso. A definição não se apaga nem se reescreve.
String? lalaPonteUrlWarning(String jarvisUrl) {
  final u = jarvisUrl.trim();
  if (u.isEmpty || u == lalaPonteUrlPadrao) return null;
  return tr('O IDE já não usa a ponte do LaLa: o LaLa fala direto com o Ollama. O endereço da ponte que tinhas '
      'guardado fica como está, mas já não conta.');
}

class ExternalAgent {
  ExternalAgent({
    required this.name,
    required this.url,
    this.kind = 'webhook',
    this.model = 'claude-opus-5-5',
    this.description = '',
    this.keyEnc,
  });

  /// Nome curto (sem espaços): é assim que o Claude o chama.
  String name;
  String url;

  /// 'anthropic' = API de mensagens do Claude (outra chave, outro modelo,
  /// ou um serviço compatível); 'webhook' = POST JSON {"pergunta": ...}
  /// que responde {"resposta": ...}.
  String kind;
  String model;

  /// Para que serve (o Claude lê isto para decidir quando o consultar).
  String description;
  String? keyEnc;

  Map<String, Object?> toJson() => {
        'name': name,
        'url': url,
        'kind': kind,
        'model': model,
        'description': description,
        'keyEnc': keyEnc,
      };

  factory ExternalAgent.fromJson(Map<String, Object?> j) => ExternalAgent(
        name: j['name'] as String? ?? 'agente',
        url: j['url'] as String? ?? '',
        kind: j['kind'] as String? ?? 'webhook',
        model: j['model'] as String? ?? 'claude-opus-5-5',
        description: j['description'] as String? ?? '',
        keyEnc: j['keyEnc'] as String?,
      );
}

/// Junta as opções desta instância ([mine]) com as do disco ([disk]), gravadas por outra instância do IDE depois
/// de esta as ler ([seen], o que ela leu ou gravou da última vez): cada opção fica a desta, se esta a mudou desde
/// que leu; senão, a do disco, também quando a outra a apagou (uma chave apagada não volta). Uma opção sem valor
/// não se escreve. Como o mergeSettingsJson do settings.json, mas sem casos especiais e com as remoções.
Map<String, Object?> mergeAssistantJson(Map<String, Object?> mine, Map<String, Object?> disk, Map<String, Object?> seen) {
  bool same(Object? a, Object? b) => jsonEncode(a) == jsonEncode(b);
  return {
    for (final k in {...mine.keys, ...disk.keys}) k: ?(same(mine[k], seen[k]) ? disk[k] : mine[k]),
  };
}

/// O identificador da biblioteca do IDE no LaLa (projetos.json, índice): não muda com o nome do produto, para não
/// partir as instalações já indexadas. O que se MOSTRA é [rotuloBiblioteca].
const kBibliotecaDartrad = 'DartRAD Studio';

/// O nome da biblioteca como o utilizador o lê («DartRAD IDE»; as outras ficam como estão).
String rotuloBiblioteca(String nome) => nome == kBibliotecaDartrad ? 'DartRAD IDE' : nome;

/// O modelo local por omissão da LaLa (lala-1-1-7: estrutura 60/60 no banco e o mais leve). Nunca se
/// descarrega: os modelos são do utilizador.
const kJarvisModelPadrao = 'qwen3:4b';

class AssistantSettings {
  /// Motor do assistente como as versões antigas o leem: 'jarvis' (local, o padrão) ou 'claude' (API,
  /// créditos). Com um fornecedor compatível ativo fica 'jarvis', para um DartRAD antigo cair no local.
  /// Mudá-lo (o ecrã de hoje) escolhe a LaLa ou o Claude.
  String get provider => _provider;
  set provider(String v) {
    _provider = v;
    _activeCompat = null;
  }

  String _provider = 'jarvis';

  /// O fornecedor compatível ativo (o id em [providers]), ou null: a LaLa ou o Claude, pelo [provider].
  String? _activeCompat;

  /// Os fornecedores compatíveis com a OpenAI que o utilizador acrescentou (m5-ide-1-2-8).
  final List<CompatProvider> providers = [];

  /// O fornecedor ativo: 'lala', 'claude' ou o id de um dos [providers].
  String get activeProvider => _activeCompat ?? (_provider == 'claude' ? 'claude' : 'lala');

  /// Escolhe o fornecedor ativo. Um id que não existe, ou com o URL base inseguro, é um erro.
  set activeProvider(String id) {
    if (id == 'lala' || id == 'claude') {
      provider = id == 'claude' ? 'claude' : 'jarvis';
      return;
    }
    final p = compatById(id);
    if (p == null) throw ArgumentError.value(id, 'id', 'fornecedor desconhecido');
    if (p.problem != null) throw ArgumentError.value(id, 'id', p.problem);
    _provider = 'jarvis';
    _activeCompat = id;
  }

  /// O fornecedor compatível ativo (null se for a LaLa ou o Claude).
  CompatProvider? get activeCompat => _activeCompat == null ? null : compatById(_activeCompat!);

  CompatProvider? compatById(String id) {
    for (final p in providers) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Tira um fornecedor compatível; se era o ativo, volta a LaLa.
  void removeProvider(String id) {
    providers.removeWhere((p) => p.id == id);
    if (_activeCompat == id) provider = 'jarvis';
  }

  /// A lista do ecrã: a LaLa, o Claude (com a chave de sempre) e os compatíveis.
  List<ProviderEntry> get allProviders => [
        const ProviderEntry(id: 'lala', label: 'LaLa', kind: ProviderKind.lala, hasKey: true, leavesPc: false),
        ProviderEntry(
            id: 'claude',
            label: 'Claude',
            kind: ProviderKind.claude,
            hasKey: apiKeyEnc != null,
            leavesPc: !isLocalUrl(baseUrl),
            host: hostOf(baseUrl)),
        for (final p in providers)
          ProviderEntry(
              id: p.id,
              label: p.name,
              kind: ProviderKind.compat,
              hasKey: p.hasKey,
              leavesPc: p.leavesPc,
              host: hostOf(p.baseUrl)),
      ];

  /// Guarda (cifrada com o DPAPI) a chave do fornecedor compatível [id]; vazia, apaga-a.
  Future<void> setProviderKey(String id, String? key) async {
    final p = compatById(id);
    if (p == null) throw ArgumentError.value(id, 'id', 'fornecedor desconhecido');
    final k = key?.trim() ?? '';
    final bad = providerKeyProblem(k);
    if (bad != null) throw FormatException(bad); // frase fixa: nunca leva a chave
    p.keyEnc = k.isEmpty ? null : await SecretStore.protect(k);
    _providerKeys.remove(id);
    save();
  }

  /// A chave do fornecedor compatível [id], só a guardada (decisão 7: nada do ambiente).
  Future<String?> providerKey(String id) async {
    final p = compatById(id);
    if (p == null || p.keyEnc == null) return null;
    return _providerKeys[id] ??= await SecretStore.unprotect(p.keyEnc);
  }

  final Map<String, String?> _providerKeys = {};

  /// Jarvis: a ponte local, a pasta do projeto Jarvis, o modelo ('' = o da ponte; por omissão o
  /// [kJarvisModelPadrao]) e as bibliotecas RAG onde pesquisar (nomes do projetos.json do Jarvis).
  String jarvisUrl = lalaPonteUrlPadrao;
  String jarvisRoot = defaultJarvisRoot();
  String jarvisModel = kJarvisModelPadrao;
  final List<String> libraries = ['Flutter e Dart', kBibliotecaDartrad];

  String model = 'claude-opus-5-5';
  String effort = 'high';
  bool allowEdits = true;
  bool showThinking = true;
  String baseUrl = 'https://api.anthropic.com';
  String? apiKeyEnc;
  final List<ExternalAgent> agents = [];

  /// API local para outros agentes se ligarem ao DartRAD (MCP + REST).
  bool serverEnabled = false;
  int serverPort = 47800;
  String? serverTokenEnc;

  /// Onde gravar (null = %APPDATA%\DartRAD\assistente.json). Os testes usam outro.
  File? storageFile;

  String? _apiKeyCache;
  String? _tokenCache;

  /// O que esta instância leu do disco (ou gravou da última vez): para saber o que ela própria mudou.
  Map<String, Object?> _seen = {};

  /// A pasta de desenvolvimento do LaLa: a da variável DARTRAD_LALA_DEV ou, sem ela, uma pasta `LaLa`
  /// (com gui/rag.py) ao lado de uma das pastas acima da pasta atual (m3-lancamento-6: nenhum caminho
  /// das pastas de desenvolvimento fica escrito no binário). Sem nenhuma, ''.
  /// Num exe release é sempre '' (sem procura).
  static String get devRoot => _releaseBuild ? '' : _devRootEntre(Platform.environment, Directory.current.path, 'LaLa', 'DARTRAD_LALA_DEV');

  /// O nome da pasta de desenvolvimento antiga, de antes de o projeto mudar de sítio (nome interno de
  /// pasta, que não se vê: o lala_name_test aceita esta linha e só esta).
  static const _nomePastaAntiga = 'Jarvis';

  /// A pasta de desenvolvimento antiga ([_nomePastaAntiga]): só como reserva.
  static String get oldDevRoot => _releaseBuild
      ? ''
      : _devRootEntre(Platform.environment, Directory.current.path, _nomePastaAntiga, 'DARTRAD_LALA_DEV_ANTIGA');

  /// Para os testes: o mesmo que [devRoot]/[oldDevRoot] com outro ambiente e outra pasta atual.
  static String devRootPara(Map<String, String> env, String atual, {bool antiga = false}) => antiga
      ? _devRootEntre(env, atual, _nomePastaAntiga, 'DARTRAD_LALA_DEV_ANTIGA')
      : _devRootEntre(env, atual, 'LaLa', 'DARTRAD_LALA_DEV');

  static String _devRootEntre(Map<String, String> env, String atual, String nome, String variavel) {
    final dado = env[variavel];
    if (dado != null && dado.isNotEmpty) return dado;
    var dir = p.normalize(p.absolute(atual));
    while (true) {
      final c = p.join(dir, nome);
      if (_isJarvis(c)) return c;
      final pai = p.dirname(dir);
      if (pai == dir) return '';
      dir = pai;
    }
  }

  /// A pasta do LaLa, pela ordem:
  ///  1. a do ecossistema VBC SoftSuite, irmã da do DartRAD (C:\VBC SoftSuite\LaLa), onde o setup 0.5 a põe;
  ///  2. dentro da pasta do executável (o setup 0.4 punha-a em `DartRAD\LaLa`);
  ///  3. a de desenvolvimento ([devRoot]); se não estiver lá e estiver na antiga ([oldDevRoot]), essa.
  /// [dev] e [oldDev] só mudam nos testes.
  ///
  /// Num exe release (o que vai no setup) as pastas de desenvolvimento nunca contam: qualquer conta
  /// do PC pode criar pastas na raiz de C:\, e o IDE correria o python.exe que lá pusessem. Sem LaLa
  /// instalado, fica a pasta irmã onde o setup o põe ([release] só muda nos testes).
  static String defaultJarvisRoot([String? exe, String? devDado, String? oldDevDado, bool? release]) {
    final dir = p.dirname(exe ?? Platform.resolvedExecutable);
    for (final c in [p.join(p.dirname(dir), 'LaLa'), p.join(dir, 'LaLa')]) {
      if (_isJarvis(c)) return c;
    }
    if (release ?? _releaseBuild) return p.join(p.dirname(dir), 'LaLa');
    final dev = devDado ?? devRoot, oldDev = oldDevDado ?? oldDevRoot;
    if (dev.isEmpty && oldDev.isEmpty) return p.join(p.dirname(dir), 'LaLa');
    if (!_isJarvis(dev) && _isJarvis(oldDev)) return oldDev;
    return dev;
  }

  static bool _isJarvis(String dir) => File(p.join(dir, 'gui', 'rag.py')).existsSync();

  /// O mesmo que o kReleaseMode do Flutter, sem depender dele.
  static const _releaseBuild = bool.fromEnvironment('dart.vm.product');

  /// Uma das pastas de desenvolvimento do LaLa ([devRoot], [oldDevRoot]).
  ///
  /// As duas pastas antigas (a do LaLa e a do Jarvis, de antes) reconhecem-se pelo SHA-256 do caminho
  /// normalizado em minúsculas, sem o caminho escrito no binário; contam sempre, também num exe release.
  /// As achadas pela pasta atual só contam fora do release ([release] só muda nos testes).
  static bool isDevRoot(String dir, {bool? release}) {
    final n = p.normalize(dir).toLowerCase();
    final h = const DartSha256().hashSync(utf8.encode(n)).bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    if (_devRootsAntigos.contains(h)) return true;
    if (release ?? _releaseBuild) return false;
    return [devRoot, oldDevRoot].any((d) => d.isNotEmpty && n == p.normalize(d).toLowerCase());
  }

  /// SHA-256 das duas pastas de desenvolvimento antigas, normalizadas e em minúsculas.
  static const _devRootsAntigos = {
    '2fe90d8d353aa8d554750270ba7849d2c60520c1737706dc820b412a5f6ccbc7',
    'c392f21e2508470d9b54c26c3c1520a9de1a3a7563673e190da6825626c13c54',
  };

  /// A marca de que o assistente.json já foi gravado com o [kJarvisModelPadrao] por omissão.
  static const _marcaModeloPadrao = 'jarvisModelPadrao';

  static File get file => File(p.join(dartradDataDir(), 'assistente.json'));

  static AssistantSettings load([File? f]) {
    final s = AssistantSettings()..storageFile = f;
    try {
      final file = f ?? AssistantSettings.file;
      if (file.existsSync()) {
        final j = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
        s.provider = j['provider'] as String? ?? s.provider;
        s.jarvisUrl = j['jarvisUrl'] as String? ?? s.jarvisUrl;
        final root = j['jarvisRoot'] as String?;
        // Num exe release, uma pasta de desenvolvimento gravada por uma versão antiga não conta.
        final devSaved = root != null && isDevRoot(root);
        if (root != null && !(_releaseBuild && devSaved) && (_isJarvis(root) || !_isJarvis(s.jarvisRoot))) {
          s.jarvisRoot = root;
        }
        // Um ficheiro de antes do qwen3:4b por omissão (sem a marca) com o modelo vazio não o escolheu: passa
        // à omissão. Um modelo escolhido fica; o vazio gravado já com a marca foi escolhido e também fica.
        final model = j['jarvisModel'] as String? ?? '';
        s.jarvisModel = model.isEmpty && j[_marcaModeloPadrao] == null ? kJarvisModelPadrao : model;
        if (j['libraries'] is List) {
          s.libraries
            ..clear()
            ..addAll([for (final l in j['libraries'] as List) '$l']);
        }
        s.model = j['model'] as String? ?? s.model;
        s.effort = j['effort'] as String? ?? s.effort;
        s.allowEdits = j['allowEdits'] as bool? ?? true;
        s.showThinking = j['showThinking'] as bool? ?? true;
        s.baseUrl = j['baseUrl'] as String? ?? s.baseUrl;
        s.apiKeyEnc = j['apiKeyEnc'] as String?;
        s.serverEnabled = j['serverEnabled'] as bool? ?? false;
        s.serverPort = (j['serverPort'] as num?)?.toInt() ?? 47800;
        s.serverTokenEnc = j['serverTokenEnc'] as String?;
        for (final a in (j['agents'] as List? ?? const [])) {
          s.agents.add(ExternalAgent.fromJson(Map<String, Object?>.from(a as Map)));
        }
        for (final p in (j['providers'] as List? ?? const [])) {
          if (p is! Map) continue;
          final c = CompatProvider.fromJson(Map<String, Object?>.from(p));
          if (c != null && s.compatById(c.id) == null) s.providers.add(c);
        }
        // Um ativo que já não existe, ou com o URL base inseguro (o ficheiro mexido à mão): a LaLa.
        final active = j['activeProvider'];
        if (active is String && active != 'lala' && active != 'claude') {
          final c = s.compatById(active);
          if (c != null && c.problem == null) {
            s._provider = 'jarvis';
            s._activeCompat = active;
          }
        }
      }
    } catch (_) {}
    // O que esta instância escreveria agora (o lido, com as omissões no que faltou ou falhou): assim "não
    // mexi" é sempre "igual ao que li", mesmo sem ficheiro ou com ele estragado.
    s._seen = s._copy(s._toJson());
    return s;
  }

  /// Uma cópia funda (as listas não se partilham com os campos, que a interface muda no sítio).
  Map<String, Object?> _copy(Map<String, Object?> m) => jsonDecode(jsonEncode(m)) as Map<String, Object?>;

  /// As opções desta instância, como se gravam.
  Map<String, Object?> _toJson() => {
        'provider': provider,
        'jarvisUrl': jarvisUrl,
        'jarvisRoot': jarvisRoot,
        'jarvisModel': jarvisModel,
        _marcaModeloPadrao: 1,
        'libraries': [...libraries],
        'model': model,
        'effort': effort,
        'allowEdits': allowEdits,
        'showThinking': showThinking,
        'baseUrl': baseUrl,
        'apiKeyEnc': apiKeyEnc,
        'serverEnabled': serverEnabled,
        'serverPort': serverPort,
        'serverTokenEnc': serverTokenEnc,
        'agents': [for (final a in agents) a.toJson()],
        // Só com um fornecedor compatível: quem não os usa fica com o ficheiro de antes, igual.
        'activeProvider': _activeCompat,
        'providers': providers.isEmpty ? null : [for (final p in providers) p.toJson()],
      };

  /// Grava as opções (juntas com as que outra instância gravou entretanto). Devolve se gravou; uma falha não
  /// regista nem mostra nada do conteúdo (o ficheiro guarda a chave do Assistente, encriptada).
  bool save([File? f]) {
    try {
      final file = f ?? storageFile ?? AssistantSettings.file;
      file.parent.createSync(recursive: true);
      final mine = _toJson();
      // Outra instância do IDE pode ter gravado entretanto (o ficheiro é partilhado): junta-se em vez de se
      // pisar. Sem o ficheiro, ou com ele estragado, fica o desta instância inteiro.
      var out = mine;
      if (file.existsSync()) {
        try {
          final j = jsonDecode(file.readAsStringSync());
          if (j is Map<String, Object?>) out = mergeAssistantJson(mine, j, _seen);
        } on FormatException {
          // estragado: fica o desta instância
        }
      }
      // Gravação segura (temporário e rename): duas instâncias a gravar ao mesmo tempo nunca o deixam a meio.
      file.writeTextAtomicSync(const JsonEncoder.withIndent('  ').convert(out));
      _seen = _copy(out);
      return true;
    } catch (_) {
      // Sem registo nem mensagem com o conteúdo: o ficheiro guarda a chave do Assistente (encriptada).
      return false;
    }
  }

  /// De onde vem a chave: variável de ambiente, guardada, ou nenhuma.
  String get keySource => (Platform.environment['ANTHROPIC_API_KEY'] ?? '').isNotEmpty
      ? 'variável de ambiente ANTHROPIC_API_KEY'
      : apiKeyEnc != null
          ? 'guardada (encriptada)'
          : 'em falta';

  bool get hasKey => keySource != 'em falta';

  Future<String?> apiKey() async {
    final env = Platform.environment['ANTHROPIC_API_KEY'];
    if (env != null && env.isNotEmpty) return env;
    return _apiKeyCache ??= await SecretStore.unprotect(apiKeyEnc);
  }

  Future<void> setApiKey(String? key) async {
    final k = key?.trim() ?? '';
    final bad = providerKeyProblem(k);
    if (bad != null) throw FormatException(bad); // frase fixa: nunca leva a chave
    apiKeyEnc = k.isEmpty ? null : await SecretStore.protect(k);
    _apiKeyCache = k.isEmpty ? null : k;
    save();
  }

  /// O token do servidor local. Sem nenhum guardado, cria e grava um. Com um guardado que não se consegue ler
  /// (o DPAPI falhou), usa um token só desta sessão e NÃO substitui o guardado: quem o configurou nos clientes
  /// não o perde por uma falha passageira; o botão de gerar um novo ([newServerToken]) é que o troca.
  Future<String> serverToken() async {
    final t = _tokenCache ?? await SecretStore.unprotect(serverTokenEnc);
    if (t != null) return _tokenCache = t;
    if (serverTokenEnc == null || serverTokenEnc!.isEmpty) return newServerToken();
    return _tokenCache = _randomToken();
  }

  static String _randomToken() {
    final r = Random.secure();
    return List.generate(32, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  Future<String> newServerToken() async {
    final t = _randomToken();
    serverTokenEnc = await SecretStore.protect(t);
    _tokenCache = t;
    save();
    return t;
  }
}
