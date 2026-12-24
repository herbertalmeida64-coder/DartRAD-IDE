// O LaLa local no IDE (lala-ide-1-4-4/-6): a conversa e os formulários vão direto ao Ollama (assistant.dart); aqui
// fica a biblioteca: a pesquisa nos índices RAG com o rag.py, através de tool/jarvis_biblioteca.py corrido com o
// Python do ambiente do LaLa e o perfil do IDE. Nada disto sai do PC.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/windows_tools.dart';
import '../l10n/ide_l10n.dart' show ideLanguage, tr, trf;

class JarvisError implements Exception {
  JarvisError(this.status, this.message, {this.model});
  final int status;
  final String message;

  /// O modelo pedido, quando se sabe (para a frase do modelo que não está instalado).
  final String? model;

  /// A ponte diz que o modelo não existe (o Ollama: `model "x" not found, try pulling it first`).
  static final _semModelo = RegExp(
    r'''model\s+["']?([\w.:/-]+)["']?\s+not\s+found|modelo\s+n[ãa]o\s+encontrado(?::\s*([\w.:/-]+))?''',
    caseSensitive: false,
  );

  /// lala-1-1-7: em vez do erro da ponte, uma frase clara (sem descarregar nada).
  String? get _modeloEmFalta {
    final m = _semModelo.firstMatch(message);
    if (m == null) return null;
    final nome = m[1] ?? m[2] ?? model;
    if (nome == null || nome.isEmpty) {
      return tr('O modelo escolhido não está instalado na LaLa; instala-o ou escolhe outro nas Opções.');
    }
    return trf('O modelo {0} não está instalado na LaLa; instala-o ou escolhe outro nas Opções.', [nome]);
  }

  String get friendly => _modeloEmFalta ?? switch (status) {
        0 => trf(
            'O LaLa não está a responder ({0}). Abre o "LaLa remoto.cmd" '
            '(ou carrega em "Ligar o LaLa" no painel).',
            [tr(message)]),
        401 => tr('O código de acesso da ponte do LaLa está errado ou em falta.'),
        429 => tr('O LaLa está a responder a outro pedido. Tenta daqui a pouco.'),
        _ => trf('Erro do LaLa ({0}): {1}', [status, tr(message)]),
      };

  @override
  String toString() => friendly;
}

class JarvisStatus {
  JarvisStatus({required this.version, required this.model, required this.models, required this.busy});
  final String version;
  final String model;
  final List<String> models;
  final bool busy;
}

/// O perfil próprio do LaLa no IDE (lala-ide-1-3-3): `%LOCALAPPDATA%\DartRAD\lala`, isolado do `~/.openjarvis` do
/// LaLa completo (sem a memória, o perfil, as skills nem as notas do utilizador). As bibliotecas do IDE vivem aqui
/// (projetos.json só com as 2 bibliotecas do IDE, e os índices em rag\); o setup põe-nas lá.
/// null sem LOCALAPPDATA (nunca o USERPROFILE nem a pasta atual): os scripts falham fechado.
String? ideLalaProfileDir() {
  final local = Platform.environment['LOCALAPPDATA']?.trim() ?? '';
  return local.isEmpty ? null : p.join(local, 'DartRAD', 'lala');
}

/// Um trecho encontrado numa biblioteca do Jarvis.
class LibraryHit {
  LibraryHit({required this.library, required this.file, required this.where, required this.score, required this.text});
  final String library;
  final String file;
  final String where;
  final double score;
  final String text;

  String get source => '$library · $file ($where)';

  factory LibraryHit.fromJson(Map<String, Object?> j) => LibraryHit(
        library: '${j['biblioteca']}',
        file: '${j['arquivo']}',
        where: '${j['local']}',
        score: (j['nota'] as num?)?.toDouble() ?? 0,
        text: '${j['texto']}',
      );
}

class JarvisLibrary {
  JarvisLibrary({required this.root, required this.scriptSource, this.indexScriptSource = '', String? profile})
      : profile = profile ?? ideLalaProfileDir();

  /// Pasta do projeto Jarvis (tem gui\rag.py e OpenJarvis\.venv).
  String root;

  /// O perfil do LaLa que os scripts recebem em OPENJARVIS_HOME: o do IDE ([ideLalaProfileDir], lala-ide-1-3-3).
  /// Só os testes passam outro (uma pasta fora do perfil do utilizador). null: os scripts recebem um
  /// OPENJARVIS_HOME vazio e falham fechado (nunca herdam o do ambiente).
  final String? profile;

  /// O conteúdo de tool/jarvis_biblioteca.py (vai para uma pasta temporária).
  final String scriptSource;

  /// O conteúdo de tool/jarvis_indexar.py.
  final String indexScriptSource;

  String get python => p.join(root, 'OpenJarvis', '.venv', 'Scripts', 'python.exe');
  String get gui => p.join(root, 'gui');
  bool get available => File(python).existsSync() && File(p.join(gui, 'rag.py')).existsSync();

  /// Argumentos do python: -I (isolado: não lê PYTHON* do ambiente nem põe a pasta do script ou a atual no
  /// sys.path, para um .py plantado ao lado não ser importado) e -X utf8 (o PYTHONIOENCODING deixa de contar com -I).
  static List<String> pythonArgs(String script, List<String> rest) => ['-I', '-X', 'utf8', script, ...rest];

  /// Escreve [source] numa pasta temporária nova e só nossa, corre [run] com o caminho do script e apaga a pasta
  /// no fim, mesmo se [run] falhar (antes ia para um nome fixo na raiz do TEMP, que outro processo podia trocar).
  static Future<T> withScript<T>(String source, String name, Future<T> Function(String path) run) async {
    final dir = await Directory.systemTemp.createTemp('dartrad_jarvis_');
    try {
      final f = File(p.join(dir.path, 'dartrad_jarvis_$name.py'));
      await f.writeAsString(source, flush: true);
      return await run(f.path);
    } finally {
      try {
        await dir.delete(recursive: true);
      } on FileSystemException {
        // Fica no TEMP; não impede a resposta.
      }
    }
  }

  Future<Object?> _run(Map<String, Object?> request) async {
    // A build da Store não traz o tool/jarvis_biblioteca.py (main.dart passa '').
    if (scriptSource.isEmpty) throw JarvisError(0, 'esta versão do DartRAD IDE não consulta as bibliotecas do LaLa');
    if (!available) throw JarvisError(0, 'não encontrei o LaLa em $root');
    return withScript(scriptSource, 'biblioteca', (script) => _runScript(script, request));
  }

  Future<Object?> _runScript(String script, Map<String, Object?> request) async {
    // O perfil do IDE, sempre (lala-ide-1-3-3): o script falha fechado sem ele, nunca lê o ~/.openjarvis.
    final proc = await startProcess(python, pythonArgs(script, [gui]),
        environment: {'HF_HUB_OFFLINE': '1', 'OPENJARVIS_HOME': profile ?? ''});
    proc.stdin.add(utf8.encode(jsonEncode(request)));
    await proc.stdin.close();
    final out = proc.stdout.transform(const Utf8Decoder(allowMalformed: true)).join();
    final err = proc.stderr.transform(const Utf8Decoder(allowMalformed: true)).join();
    final code = await proc.exitCode.timeout(const Duration(seconds: 90), onTimeout: () {
      proc.kill();
      return -1;
    });
    final text = await out;
    if (code != 0) {
      final e = (await err).trim().split('\n').where((l) => l.trim().isNotEmpty).lastOrNull ?? 'código $code';
      throw JarvisError(500, 'pesquisa na biblioteca falhou: $e');
    }
    return jsonDecode(text);
  }

  /// As bibliotecas que o Jarvis conhece (do projetos.json) e se têm índice.
  Future<List<({String name, bool indexed})>> list() async {
    final r = await _run({'listar': true});
    return [
      for (final e in (r as List? ?? const []))
        if (e is Map) (name: '${e['nome']}', indexed: e['indexado'] == true),
    ];
  }

  Future<List<LibraryHit>> search(String query, List<String> libraries, {int count = 5}) async {
    if (query.trim().isEmpty || libraries.isEmpty) return const [];
    final r = await _run({'consulta': query, 'bibliotecas': libraries, 'quantos': count});
    return [
      for (final e in (r as List? ?? const []))
        if (e is Map) LibraryHit.fromJson(Map<String, Object?>.from(e)),
    ];
  }

  /// Volta a indexar (só o que mudou). Corre em segundo plano; [onLine] recebe o progresso.
  Future<int> reindex(List<String> libraries, void Function(String line) onLine) async {
    if (!available) throw JarvisError(0, 'não encontrei o LaLa em $root');
    // A build da Store não traz o tool/jarvis_indexar.py (main.dart passa '').
    if (indexScriptSource.isEmpty) throw JarvisError(0, 'esta versão do DartRAD IDE não refaz os índices do LaLa');
    return withScript(indexScriptSource, 'indexar', (script) => _reindex(script, libraries, onLine));
  }

  Future<int> _reindex(String script, List<String> libraries, void Function(String line) onLine) async {
    final proc = await startProcess(python, ['-u', ...pythonArgs(script, [gui, ...libraries])],
        environment: {'HF_HUB_OFFLINE': '1', 'OPENJARVIS_HOME': profile ?? ''});
    final a = proc.stdout
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(onLine)
        .asFuture<void>();
    final b = proc.stderr
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter())
        .listen(onLine)
        .asFuture<void>();
    final code = await proc.exitCode;
    await Future.wait([a, b]);
    return code;
  }
}

/// Instruções curtas para o Jarvis (o modelo local tem contexto pequeno).
/// A língua em que o assistente responde: a do IDE, salvo se o utilizador pedir outra na pergunta (C2, 11/12: com o
/// IDE em inglês, a regra fixa de «português de Portugal» dava respostas em português).
String responseLanguageLine() => ideLanguage.value == 'en'
    ? 'Answer in English, unless the user asks for another language.'
    : 'Responde em português de Portugal (não do Brasil), salvo se o utilizador pedir outra língua.';

const jarvisInstructions = '''
És o assistente do DartRAD IDE, um IDE ao estilo Delphi que gera apps Flutter (Windows, Android, Web). Responde curto e prático.
Regras do DartRAD (código Dart, não Pascal):
- Componentes são campos em lowerCamelCase: Button1 → `button1`, EditEmail → `editEmail`. Propriedades com minúscula: Caption → `caption`, Font.Size → `fontSize`, TextHint → `textHint`. Mudar uma propriedade redesenha (sem setState).
- Eventos: `void button1Click(TComponent sender) { ... }` dentro de `class TForm1 extends TForm1Base`, sem @override. Nome = componente + evento sem "On" (OnChange → `edit1Change`, OnCreate → `formCreate`). Se espera algo, `Future<void> ... async` e depois de cada await `if (!mounted) return;`.
- Enumerados com o tipo: `TAlign.alClient`, `TKeyboardType.ktEmail`, `TThemeMode.tmDark`, `TProgressStyle.pbMarquee`. Cores: `clRed`, `clPrimary`, `clErrorContainer` ou `Color(0xFF6C217E)`.
- Listas: `listBox1.items.add('x')` (TStrings: add, delete, indexOf, count, text, assign). TListView: `listView1.items = [TListItem(title: ..., subtitle: ..., icon: Icons.x, data: obj)]` e no OnItemClick `listView1.selectedItem!.data`.
- Validar: `edit1.errorText = 'Obrigatório';` (vazio = sem erro). Perguntar: `await confirmDlg('Título', 'Pergunta')`, `await showMessage(msg)`, `showSnackBar('Guardado')`, `await inputBox(titulo, pergunta)`. Conversões: intToStr, strToIntDef(s, 0), floatToStr, strToFloatDef, dateToStr, timeToStr(now()).
- Formulários: `TForm2().show();`, `final r = await TForm2().showModal();` (no outro: `close(r)`), `close();`, `await replaceWith(TInicio());`. Antes de fechar: evento OnCloseQuery com `canClose = false`. O import de form2.dart é posto sozinho.
- Ecrãs que se adaptam: TScrollBox (Align alClient) com os filhos em coluna; TFlowPanel (fdRow = linha), TGridPanel, TExpander. Nestes, Left/Top não contam: conta a ordem.
- Tema e línguas: `Application.themeMode`, `Application.seedColor`, `Application.locale`, CaptionKey + `Application.translate`.
- Não se edita o .g.dart nem o .rform (o desenho muda-se no designer). A classe base gerada (TForm1Base, no form1.g.dart) não se edita: o código do utilizador vai sempre na classe TForm1 da unidade do formulário (form1.dart), nunca dentro da classe base. Pacotes do pub.dev entram no pubspec.yaml; widgets Flutter feitos em código entram num TWidgetHost (`widgetHost1.builder = (context) => ...`).
Usa só propriedades e métodos que existam (estão na referência da biblioteca, ficheiros referencia/*.md); se não tiveres a certeza, diz. Quando sugerires código, mostra só o procedimento (ou o corpo) num bloco ```dart, pronto a inserir. Se usares os trechos da biblioteca, diz de que ficheiro vieram.''';
