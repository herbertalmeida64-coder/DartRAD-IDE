// A barreira única do texto-fonte que vai para o _updateTexts (m4-importador-1-2-31; desenho na
// história, lido pela Segurança a 15/12/2026). Todas as emissões de texto da origem para o
// _updateTexts tiram o texto por [_Fonte.fonte]; nenhuma por `text(…)` direto (o teste de inventário,
// importador_fonte_inventario_test, falha se aparecer uma).
part of 'flutter_import.dart';

/// O grau da barreira. ESCOPO: o código gerado compila e não sai do ecrã (todas as emissões).
/// ESTRITO: o ESCOPO e só nomes do próprio ecrã, campos, parênteses e `?:` (o estilo do passo D).
/// A INTEGRIDADE (m4-importador-1-2-33) não é um grau de [_Fonte.recusaFonte]: é
/// [_Fonte.recusaIntegridade], para os handlers, os TWidgetHost e os cartões.
enum _Grau { escopo, estrito }

/// Os nomes que nenhum texto de UI precisa e se recusam em qualquer posição (regra 6, ajuste A da
/// Segurança). Exceções estreitas, contadas no banco a 15/12 (29 linhas) e fechadas pela Segurança:
/// `Platform.` com um membro de [_membrosPlatform] (só leem) e o widget `Link(…, uri: …)` do
/// url_launcher (o Link do dart:io é posicional e nunca tem `uri:`).
const _nomesRecusados = {
  'Process', 'File', 'Directory', 'Link', 'Platform', 'HttpClient', 'Socket', 'ServerSocket',
  'RawSocket', 'WebSocket', 'Isolate', 'exit', 'DynamicLibrary', 'Pointer',
  // (parecer (b) da Segurança, m4-importador-1-2-33; contados no banco a 15/12: stdin 3 e stdout 2,
  // só num projeto real; os outros, nenhum)
  'stdin', 'stdout', 'stderr', 'HttpServer', 'HttpOverrides', 'RandomAccessFile', 'FileSystemEntity',
  'ProcessInfo', 'InternetAddress',
};

/// Os membros de `Platform` que passam (lista fechada pela Segurança, 15/12/2026). O pathSeparator
/// entrou por decisão da Segurança no lote 65 (uma String constante, '/' ou '\\', sem I/O nem dado
/// do utilizador: o menu_drawer do invoiceninja); nada além dele.
const _membrosPlatform = {
  'isAndroid', 'isIOS', 'isLinux', 'isMacOS', 'isWindows', 'isFuchsia', 'operatingSystem',
  'operatingSystemVersion', 'pathSeparator',
};

/// As bibliotecas cujo prefixo de import (`import 'dart:io' as io;`) se recusa em qualquer posição
/// (regra 6 com prefixo; parecer da Segurança de 15/12/2026).
/// (+ dart:html e dart:js*, parecer (b) da Segurança; nenhum import no banco a 15/12)
const _bibliotecasRecusadas = {
  'dart:io', 'dart:ffi', 'dart:isolate', 'dart:mirrors', 'dart:html', 'dart:js', 'dart:js_interop',
  'dart:js_util',
};

/// As palavras de diretiva e de declaração que não podem estar numa expressão (regra 3).
const _palavrasDiretiva = {'import', 'export', 'part', 'library', 'external'};

/// Os nomes do State que o _updateTexts tem sempre à vista.
const _nomesDoState = {'context', 'widget', 'mounted'};

/// Os nomes de argumento cujo valor é um callback (não corre ao avaliar a expressão).
final _nomeDeCallback = RegExp(r'^on[A-Z]\w*$|[bB]uilder$|[cC]allback$');

/// Os argumentos do Flutter cujo valor é um callback e que não seguem o padrão de [_nomeDeCallback]
/// (m4-importador-1-2-32, lista fechada aceite pela Segurança).
const _callbacksDoFlutter = {'confirmDismiss', 'validator', 'selector'};

/// Os começos dos erros de sintaxe do ficheiro, por raiz da árvore (m4-importador-1-2-34): lidos uma
/// vez por ecrã (os cartões partilham a raiz).
final _errosDaRaiz = Expando<List<int>>('erros de sintaxe');

/// Até onde se segue um método do ecrã à procura de um setState/_updateTexts (regra 4).
const _fundoChamadas = 4;

extension _Fonte on _Converter {
  /// O texto de [e] para o código gerado, ou null: recusado pela barreira de [grau]. Na recusa
  /// junta uma nota (sem texto da origem: só [onde] e o motivo) e a propriedade fica com o valor
  /// do desenho. [avisa] falso: sem nota (o estilo do passo D, que já recusava em silêncio o que
  /// a leitura ao converter trata de outra maneira).
  String? fonte(Expression e, _Grau grau, {required String onde, bool avisa = true}) {
    final motivo = recusaFonte(e, grau);
    if (motivo == null) return _reconstruido(e);
    if (avisa) todos.add('Texto que depende do estado não passou: ${_notaSegura(onde)} ($motivo).');
    return null;
  }

  /// Os argumentos de [a] para o código gerado (`x, nome: y`), cada valor pela barreira ESCOPO; null
  /// se algum for recusado (com a nota de [fonte]). [semKey]: sem o `key:`.
  String? fonteArgs(ArgumentList a, {required String onde, bool semKey = false}) {
    final out = <String>[];
    for (final x in a.arguments) {
      final nome = x is NamedArgument ? x.name.lexeme : null;
      if (semKey && nome == 'key') continue;
      final cod = fonte(x.argumentExpression, _Grau.escopo, onde: onde);
      if (cod == null) return null;
      out.add(nome == null ? cod : '$nome: $cod');
    }
    return out.join(', ');
  }

  /// O texto de [e] reconstruído pelos tokens (condições 1 a 3 da Segurança à regra 2): cada token
  /// como está na fonte (já com as trocas de nomes do importador, que mantêm o comprimento) e, entre
  /// dois tokens, nada ou um espaço. Os comentários e as quebras de linha ficam de fora: nada do que
  /// se emite deixa um `//` aberto, e tudo fica numa linha (um texto de várias linhas é recusado).
  String _reconstruido(Expression e) {
    final b = StringBuffer();
    for (Token? t = e.beginToken; t != null && !t.isEof; t = t.next) {
      b.write(src.substring(t.offset, t.end));
      if (identical(t, e.endToken)) break;
      final next = t.next;
      if (next != null && next.offset > t.end) b.write(' ');
    }
    return b.toString();
  }

  /// A barreira de INTEGRIDADE (m4-importador-1-2-33): o texto-fonte que vai para um handler, um
  /// TWidgetHost ou um cartão. Só as regras 2 (o texto é o que a árvore leu; aqui pode ter várias
  /// linhas, porque se copia com as linhas dele), 3 (sem anotações nem diretivas) e 6 (sem os nomes
  /// recusados). Sem o escopo de nomes (os handlers usam muitos) e sem a regra 1: o `part of` não
  /// recusa mais aqui (a unidade de um `part of` já não compila os nomes da biblioteca, e isso é um
  /// erro do analyze, não um texto que corra). Antes da regra 2, o erro de sintaxe, como na
  /// [recusaFonte] (m4-importador-1-2-34). O motivo, ou null.
  String? recusaIntegridade(AstNode n) => _temErroDeSintaxe(n)
      ? 'erro de sintaxe'
      : _lidoPelaArvore(n, variasLinhas: true) ?? _tokenProibido(n);

  /// Se [n] passa a barreira de INTEGRIDADE; se não, junta a nota (só [onde] e o motivo).
  bool integro(AstNode n, {required String onde}) {
    final motivo = recusaIntegridade(n);
    if (motivo == null) return true;
    todos.add('${_notaSegura(onde)}: o código original não passou a barreira de integridade ($motivo): ficou de fora.');
    return false;
  }

  /// O aviso por unidade (parecer (a) da Segurança, m4-importador-1-2-33): o código gerado [codigo]
  /// (que leva o código original do ecrã) usa um nome da regra 6. Um alias num campo
  /// (`final p = Process.run;`) passa na barreira da expressão; o aviso diz que o nome está lá. Pelos
  /// tokens: um nome num comentário ou num texto não conta. Uma nota por unidade.
  void avisoDaUnidade(String codigo) {
    final usados = <String>{};
    final unit = parseString(content: codigo, throwIfDiagnostics: false).unit;
    for (Token? t = unit.beginToken; t != null && !t.isEof; t = t.next) {
      if (t.type == TokenType.IDENTIFIER && _nomesRecusados.contains(t.lexeme) && !_excecaoRecusado(t)) {
        usados.add(t.lexeme);
      }
    }
    if (usados.isEmpty) return;
    todos.add(
      'O código do ecrã usa ${(usados.toList()..sort()).join(', ')} (nomes do dart:io e afins): revê-o antes '
      'de correr a app. O importador não os copiou para os procedimentos, os hosts nem os cartões.'
      // (num `part of` a INTEGRIDADE não verifica os nomes da biblioteca: um typedef do ficheiro-biblioteca
      // passa. Pedido da Segurança a 15/12, LOW aceite)
      '${_partOf ? ' Os nomes da biblioteca não foram verificados.' : ''}',
    );
  }

  /// O motivo por que [e] não passa a barreira de [grau], ou null.
  String? recusaFonte(Expression e, _Grau grau) {
    // (num `part of` a unidade não tem os imports da biblioteca: só passam expressões feitas de nomes
    // do próprio ecrã, como no ESTRITO; o resto é recusado. Lote 61: a recusa de tudo dava 38 notas
    // no wonderous, metade em linhas que compilavam)
    // (o ESTRITO, o estilo, emite `TextStyle`/`FontStyle`, que a unidade de um `part of` não tem)
    if (_partOf && (grau == _Grau.estrito || !_soNomesDoEcra(e))) return 'o ficheiro é um `part of`';
    // (as regras de árvore correm sobre a árvore recuperada, e o texto copiado da origem é outro:
    // parecer da Segurança a 15/12, m4-importador-1-2-34)
    if (_temErroDeSintaxe(e)) return 'erro de sintaxe';
    if (_lidoPelaArvore(e) case final m?) return m;
    if (_tokenProibido(e) case final m?) return m;
    // (o _updateTexts é síncrono: um `await` nunca compila lá. O analisador pode guardá-lo na árvore
    // mesmo num build síncrono, com o erro; por isso não basta a regra 2)
    if (_temAwait(e)) return 'await';
    if (_chamaAtualizacao(e)) return 'chama o setState ou o _updateTexts';
    // (o _updateTexts lê o estado, não o muda: LOW da Segurança, m4-importador-1-2-32)
    if (_temAtribuicao(e)) return 'atribuição';
    if (_nomeForaDeVista(e) case final n?) return 'nome fora da unidade: ${_notaSegura(n)}';
    if (grau == _Grau.estrito) {
      if (!_plainStyle(e, branch: true)) return 'não é só nomes, campos e `?:`';
      if (!_ownNames(e)) return 'nome que não é do próprio ecrã';
    }
    return null;
  }

  /// Se o analisador dá um erro de sintaxe dentro de [e] (ou logo a seguir: o `)` que falta é dado no
  /// token seguinte). Pela fonte [src] do ecrã, quando a árvore de [e] é a dela (o mesmo comprimento);
  /// numa árvore de um trecho feito pelo importador, só os tokens sintéticos ([_lidoPelaArvore]).
  bool _temErroDeSintaxe(AstNode e) {
    final raiz = e.root;
    if (raiz is! CompilationUnit || raiz.end != src.length) return false;
    final erros = _errosDaRaiz[raiz] ??= [
      for (final d in parseString(content: src, throwIfDiagnostics: false).errors) d.offset,
    ];
    return erros.any((o) => o >= e.offset && o <= e.end);
  }

  /// Se todos os nomes de partida de [e] são declarados dentro dela, na classe do ecrã ou do State.
  bool _soNomesDoEcra(Expression e) {
    final cls = e.thisOrAncestorOfType<ClassDeclaration>();
    final daClasse = <String>{};
    cls?.accept(_NomesDeclarados(daClasse));
    for (final m in cls?.body.members.whereType<MethodDeclaration>() ?? const <MethodDeclaration>[]) {
      daClasse.add(m.name.lexeme);
    }
    final raizes = _RaizesDaExpressao(e);
    e.accept(raizes);
    return raizes.raizes.every((r) => r.$2 || _nomesDoState.contains(r.$1) || daClasse.contains(r.$1));
  }

  static bool _temAwait(Expression e) {
    // (a própria expressão pode ser o callback: o argumento `onTap: () async { await … }` de um cartão)
    if (e is FunctionExpression && _ehCallback(e)) return false;
    var achou = false;
    e.accept(_Awaits((a) {
      if (!_numCallback(a, e)) achou = true;
    }));
    return achou;
  }

  /// Se a função literal [f] é um callback: o valor de um argumento com nome de callback (`on…`,
  /// `…builder`, `…callback`). Só esse não corre ao avaliar; uma função passada a um método que a corre
  /// logo (`forEach`, `map`, `where`, `then`, `orElse:`…) ou chamada logo continua a ser vista (parecer
  /// da Segurança a 8740d3de: um setState aí dava recursão no _updateTexts gerado).
  static bool _ehCallback(FunctionExpression f) {
    if (_chamadaLogo(f)) return false;
    AstNode? p = f.parent;
    while (p is ParenthesizedExpression) {
      p = p.parent;
    }
    if (p is! NamedArgument) return false;
    final nome = p.name.lexeme;
    return _nomeDeCallback.hasMatch(nome) || _callbacksDoFlutter.contains(nome);
  }

  /// Se [e] muda um nome que não é seu: uma atribuição (`=`, `+=`…) ou um `++`/`--` fora de um
  /// callback, a não ser num nome declarado dentro da própria expressão.
  static bool _temAtribuicao(Expression e) {
    if (e is FunctionExpression && _ehCallback(e)) return false;
    // (os nomes declarados dentro da expressão, num bloco de uma função literal também: uma sombra de
    // um campo com o mesmo nome passa, como na regra 5)
    final locais = <String>{};
    e.accept(_NomesDeclarados(locais));
    var achou = false;
    e.accept(_Atribuicoes((no, alvo) {
      if (_numCallback(no, e)) return;
      if (alvo is SimpleIdentifier && locais.contains(alvo.name)) return;
      achou = true;
    }));
    return achou;
  }

  /// Se a função literal [f] é chamada logo (`(() { … })()`, com ou sem parênteses à volta).
  static bool _chamadaLogo(FunctionExpression f) {
    AstNode? p = f.parent;
    while (p is ParenthesizedExpression) {
      p = p.parent;
    }
    return p is FunctionExpressionInvocation;
  }

  /// Se [n] está no corpo de um callback ([_ehCallback]) entre [n] e [raiz]: esse corpo não corre ao
  /// avaliar a expressão (lote 61: os `onChanged: (v) => setState(…)` dos argumentos dos cartões, e os
  /// `onTap: () async { await … }`).
  static bool _numCallback(AstNode n, AstNode raiz) {
    for (AstNode? a = n.parent; a != null && !identical(a, raiz); a = a.parent) {
      if (a is FunctionExpression && _ehCallback(a)) return true;
    }
    return false;
  }

  static String _semEspacos(String s) => s.replaceAll(RegExp(r'\s'), '');

  /// Regra 2: os tokens de [e] são os que a árvore leu, e sem textos de várias linhas. O que se emite
  /// é a reconstrução pelos tokens ([_reconstruido]), sem os comentários. Pelos tokens e não
  /// pelo [text]: o importador reescreve o `src` (o `snapshot.data` de um FutureBuilder passa a um
  /// campo), e o texto reescrito já não é o da árvore. Um token que a recuperação de erros saltou (o
  /// `await` num build síncrono) ou inventou (sintético, vazio) dá diferença.
  static String? _lidoPelaArvore(AstNode e, {bool variasLinhas = false}) {
    final b = StringBuffer();
    for (Token? t = _inicio(e); t != null && !t.isEof; t = t.next) {
      // (um token que a recuperação de erros inventou tem o lexema certo e nenhum texto na origem: o
      // toSource e os lexemas coincidem, mas o que se copia não o tem; m4-importador-1-2-33 e 1-2-34)
      if (t.isSynthetic && !_pedacoVazioDeTexto(t)) return 'texto que o analisador não leu';
      // (um texto de aspas triplas com quebras não cabe numa linha: recusa-se; a INTEGRIDADE copia
      // com as linhas, e aceita-o)
      if (!variasLinhas && t.type == TokenType.STRING && t.lexeme.contains('\n')) {
        return 'texto em várias linhas';
      }
      b.write(t.lexeme);
      if (identical(t, e.endToken)) break;
    }
    if (_semVirgulaFinal(_semEspacos(b.toString())) != _semVirgulaFinal(_semEspacos(e.toSource()))) {
      return 'texto que o analisador não leu';
    }
    return null;
  }

  /// O pedaço de texto vazio que o analisador põe entre duas interpolações seguidas (`'$a${b}'`): tem
  /// comprimento 0, por isso conta como sintético, mas não foi inventado pela recuperação de erros (lote
  /// 64: recusava linhas válidas do padroes e de três projetos reais). Um erro de verdade
  /// continua a ser apanhado pelo [_Fonte._temErroDeSintaxe].
  static bool _pedacoVazioDeTexto(Token t) =>
      t.type == TokenType.STRING &&
      t.length == 0 &&
      (t.next?.type == TokenType.STRING_INTERPOLATION_EXPRESSION ||
          t.next?.type == TokenType.STRING_INTERPOLATION_IDENTIFIER);

  /// O primeiro token de [e] que conta: num nó anotado (uma classe, um campo, uma declaração), o da
  /// primeira anotação ou o que vem depois do comentário de documentação, que o toSource não escreve
  /// (a sonda da 1-2-33 no banco: 506 das 1405 classes; com este início, nenhuma).
  static Token _inicio(AstNode e) => e is AnnotatedNode
      ? (e.metadata.isEmpty ? e.firstTokenAfterCommentAndMetadata : e.metadata.first.beginToken)
      : e.beginToken;

  /// Sem a vírgula final de uma lista, de um mapa ou de argumentos (`[a, b,]`): o toSource não a
  /// escreve e ela não muda nada (as listas escritas em várias linhas, os segmentos de um
  /// SegmentedButton).
  static String _semVirgulaFinal(String s) => s.replaceAll(RegExp(r',(?=[\]\)\}])'), '');

  /// Uma anotação, uma palavra de diretiva fora de um identificador, ou um nome da lista recusada.
  String? _tokenProibido(AstNode e) {
    final ids = _IdsDaExpressao();
    e.accept(ids);
    final unit = e.root is CompilationUnit ? e.root as CompilationUnit : null;
    final prefixos = <String>{
      for (final d in unit?.directives ?? const <Directive>[])
        if (d is ImportDirective && _bibliotecasRecusadas.contains(d.uri.stringValue))
          if (d.prefix case final p?) p.name,
    };
    for (Token? t = _inicio(e); t != null && !t.isEof; t = t.next) {
      final lx = t.lexeme;
      if (lx == '@') return 'anotação';
      if (prefixos.contains(lx) && ids.offsets.contains(t.offset)) return 'nome recusado: prefixo de $lx';
      if (_palavrasDiretiva.contains(lx) && !ids.offsets.contains(t.offset)) return 'palavra de diretiva';
      if (_nomesRecusados.contains(lx) && !_excecaoRecusado(t)) return 'nome recusado: $lx';
      if (lx.startsWith('Mirror') || (lx == 'apply' && t.previous?.previous?.lexeme == 'Function')) {
        return 'nome recusado: $lx';
      }
      if (identical(t, e.endToken)) break;
    }
    return null;
  }

  /// `Platform.<membro de [_membrosPlatform]>` e `Link(…, uri: …)` sem alvo (o widget do
  /// url_launcher). `Platform` sozinho, `Link.algo` e `Link` como valor recusam-se.
  static bool _excecaoRecusado(Token t) {
    final next = t.next;
    if (t.lexeme == 'Platform') {
      final membro = next?.lexeme == '.' ? next?.next?.lexeme : null;
      return membro != null && _membrosPlatform.contains(membro);
    }
    if (t.lexeme == 'Link' && next?.lexeme == '(' && t.previous?.lexeme != '.') {
      // até ao `)` que fecha: um argumento `uri:` ao primeiro nível
      var d = 0;
      for (Token? x = next; x != null && !x.isEof; x = x.next) {
        final l = x.lexeme;
        if (l == '(' || l == '[' || l == '{') d++;
        if (l == ')' || l == ']' || l == '}') {
          d--;
          if (d == 0) break;
        }
        if (d == 1 && l == 'uri' && x.next?.lexeme == ':') return true;
      }
    }
    return false;
  }

  /// Se [e] chama o setState, o _updateTexts, ou um método do ecrã que (até [_fundoChamadas]
  /// passos, sem repetir) chame um deles.
  bool _chamaAtualizacao(Expression e) {
    final cls = e.thisOrAncestorOfType<ClassDeclaration>();
    final metodos = <String, MethodDeclaration>{
      for (final m in cls?.body.members.whereType<MethodDeclaration>() ?? const <MethodDeclaration>[])
        m.name.lexeme: m,
    };
    final vistos = <String>{};
    bool chama(AstNode n, int fundo) {
      final c = _ChamadasSemAlvo(n);
      n.accept(c);
      for (final nome in c.nomes) {
        if (nome == 'setState' || nome == '_updateTexts') return true;
        final m = metodos[nome];
        if (m == null || fundo >= _fundoChamadas || !vistos.add(nome)) continue;
        if (chama(m.body, fundo + 1)) return true;
      }
      return false;
    }

    // (a própria expressão pode ser o callback: o argumento `onChanged: (v) { setState(…); }` de um
    // cartão, que passa pela barreira inteiro; lote 61, 1023b773)
    if (e is FunctionExpression && _ehCallback(e)) return false;
    return chama(e, 0);
  }

  /// O primeiro nome de partida de [e] que não está à vista na unidade gerada, ou null.
  /// À vista: os declarados dentro da própria expressão (no âmbito deles), os da classe do ecrã
  /// (campos, getters, métodos, parâmetros, locais, variáveis de ciclo e de padrão: o conjunto é
  /// por classe, e uma sombra passa: LOW, aceite pela Segurança), os do State ([_nomesDoState]), os
  /// de topo da unidade, e os que o resolvedor não marcou como escondidos ([ResolvedTypes.hidden]:
  /// por resolver, ou privados de outro ficheiro da biblioteca). Sem o resolvedor, um nome público
  /// que não é de nenhum destes vem de um import (que vai para a unidade).
  String? _nomeForaDeVista(Expression e) {
    final cls = e.thisOrAncestorOfType<ClassDeclaration>();
    final daClasse = <String>{};
    cls?.accept(_NomesDeclarados(daClasse));
    for (final m in cls?.body.members.whereType<MethodDeclaration>() ?? const <MethodDeclaration>[]) {
      daClasse.add(m.name.lexeme);
    }
    final unit = e.root is CompilationUnit ? e.root as CompilationUnit : null;
    final deTopo = <String>{
      for (final d in unit?.declarations ?? const <CompilationUnitMember>[])
        ...switch (d) {
          ClassDeclaration() => [d.namePart.typeName.lexeme],
          FunctionDeclaration() => [d.name.lexeme],
          TopLevelVariableDeclaration() => [for (final v in d.variables.variables) v.name.lexeme],
          // (os enums, mixins, extensões e typedefs do ficheiro também: o _TableSelection do lote 61)
          EnumDeclaration(:final namePart) => [namePart.typeName.lexeme],
          MixinDeclaration(:final name) => [name.lexeme],
          ExtensionDeclaration(:final name?) => [name.lexeme],
          GenericTypeAlias(:final name) => [name.lexeme],
          _ => const <String>[],
        },
    };
    final raizes = _RaizesDaExpressao(e);
    e.accept(raizes);
    for (final (nome, local) in raizes.raizes) {
      if (local || _nomesDoState.contains(nome)) continue;
      // (os nomes do ecrã e da unidade estão à vista; o `hidden` do resolvedor só estreita os outros)
      if (daClasse.contains(nome) || deTopo.contains(nome)) continue;
      if (resolved.hidden.contains(nome)) return nome;
      // (um privado que não é da classe nem da unidade não se vê pelo import do ficheiro)
      if (nome.startsWith('_')) return nome;
    }
    return null;
  }

  /// [s] para uma nota: sem crases, sem caracteres de controlo nem quebras, até 60 caracteres
  /// (ajuste D: a nota não copia texto da origem).
  static String _notaSegura(String s) {
    final limpo = s.replaceAll(RegExp(r'[`\x00-\x1F\x7F]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return limpo.length <= 60 ? limpo : '${limpo.substring(0, 57)}...';
  }
}

/// As posições dos identificadores de uma expressão (usos, parâmetros, variáveis de padrão, tipos):
/// `part` e `external` são nomes legais; só contam como palavra de diretiva fora de um identificador.
class _IdsDaExpressao extends RecursiveAstVisitor<void> {
  final offsets = <int>{};

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    offsets.add(node.offset);
    super.visitSimpleIdentifier(node);
  }

  @override
  void visitFormalParameterList(FormalParameterList node) {
    for (final p in node.parameters) {
      if (p.name case final n?) offsets.add(n.offset);
    }
    super.visitFormalParameterList(node);
  }

  @override
  void visitDeclaredVariablePattern(DeclaredVariablePattern node) {
    offsets.add(node.name.offset);
    super.visitDeclaredVariablePattern(node);
  }

  // (os nomes declarados também são identificadores: uma variável local `part`, a de um for-in
  // `library` ou uma função local `export` não são palavras de diretiva; o TimePicker do
  // invoiceninja, lote 65)
  @override
  void visitVariableDeclaration(VariableDeclaration node) {
    offsets.add(node.name.offset);
    super.visitVariableDeclaration(node);
  }

  @override
  void visitDeclaredIdentifier(DeclaredIdentifier node) {
    offsets.add(node.name.offset);
    super.visitDeclaredIdentifier(node);
  }

  @override
  void visitFunctionDeclaration(FunctionDeclaration node) {
    offsets.add(node.name.offset);
    super.visitFunctionDeclaration(node);
  }

  @override
  void visitCatchClauseParameter(CatchClauseParameter node) {
    offsets.add(node.name.offset);
    super.visitCatchClauseParameter(node);
  }

  @override
  void visitNamedType(NamedType node) {
    offsets.add(node.name.offset);
    super.visitNamedType(node);
  }
}

/// Os nomes das funções chamadas sem alvo (`f()`, `setState(…)`) e os tear-offs do setState e do
/// _updateTexts, para a regra 4.
class _ChamadasSemAlvo extends RecursiveAstVisitor<void> {
  _ChamadasSemAlvo(this.raiz);

  /// O nó que se avalia: os callbacks dentro dele ([_Fonte._ehCallback]) não correm ao avaliar e não
  /// se visitam; o corpo de um método ([raiz] é o corpo) visita-se.
  final AstNode raiz;
  final nomes = <String>{};

  @override
  void visitFunctionExpression(FunctionExpression node) {
    if (identical(node, raiz) || !_Fonte._ehCallback(node)) super.visitFunctionExpression(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    if (node.target == null || node.target is ThisExpression) nomes.add(node.methodName.name);
    super.visitMethodInvocation(node);
  }

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (node.name == 'setState' || node.name == '_updateTexts') nomes.add(node.name);
    super.visitSimpleIdentifier(node);
  }
}

/// Os nomes de partida de uma expressão: cada SimpleIdentifier que não é o nome de uma propriedade,
/// de um método com alvo, de um argumento com nome, de um construtor com ponto, de um tipo nem de um
/// campo de registo; com `local` verdadeiro quando é declarado dentro da própria expressão (um
/// parâmetro de uma função literal, uma variável de um `for`/padrão) num âmbito que o contém.
class _RaizesDaExpressao extends RecursiveAstVisitor<void> {
  _RaizesDaExpressao(this.raiz);

  final Expression raiz;
  final raizes = <(String, bool)>[];

  @override
  void visitSimpleIdentifier(SimpleIdentifier node) {
    if (_ehRaiz(node)) raizes.add((node.name, _localEm(node)));
    super.visitSimpleIdentifier(node);
  }

  static bool _ehRaiz(SimpleIdentifier n) {
    final p = n.parent;
    if (n.inDeclarationContext()) return false;
    return switch (p) {
      PropertyAccess(:final propertyName) when identical(propertyName, n) => false,
      PrefixedIdentifier(:final identifier) when identical(identifier, n) => false,
      MethodInvocation(:final methodName, :final target) when identical(methodName, n) && target != null => false,
      Label() => false,
      ConstructorName() => false,
      _ => true,
    };
  }

  /// Se [n] é declarado dentro de [raiz], num âmbito que o contém.
  bool _localEm(SimpleIdentifier n) {
    for (AstNode? a = n.parent; a != null; a = a.parent) {
      final declarados = switch (a) {
        FunctionExpression(:final parameters?) => {
            for (final p in parameters.parameters)
              if (p.name case final t?) t.lexeme,
          },
        ForElement(:final forLoopParts) => _doFor(forLoopParts),
        IfElement(:final caseClause?) => _doPadrao(caseClause.guardedPattern.pattern),
        SwitchExpressionCase(:final guardedPattern) => _doPadrao(guardedPattern.pattern),
        _ => const <String>{},
      };
      if (declarados.contains(n.name)) return true;
      if (identical(a, raiz)) break;
    }
    return false;
  }

  static Set<String> _doFor(ForLoopParts p) => switch (p) {
        ForEachPartsWithDeclaration(:final loopVariable) => {loopVariable.name.lexeme},
        ForEachPartsWithPattern(:final pattern) => _doPadrao(pattern),
        ForPartsWithDeclarations(:final variables) => {for (final v in variables.variables) v.name.lexeme},
        _ => const <String>{},
      };

  static Set<String> _doPadrao(DartPattern p) {
    final out = <String>{};
    p.accept(_NomesDeclarados(out));
    return out;
  }
}

/// Avisa de cada `await` de uma expressão.
/// As atribuições e os `++`/`--` de uma expressão, com o alvo de cada um.
class _Atribuicoes extends RecursiveAstVisitor<void> {
  _Atribuicoes(this.achou);

  final void Function(AstNode no, Expression alvo) achou;

  static bool _incremento(Token op) => op.type == TokenType.PLUS_PLUS || op.type == TokenType.MINUS_MINUS;

  @override
  void visitAssignmentExpression(AssignmentExpression node) {
    achou(node, node.leftHandSide);
    super.visitAssignmentExpression(node);
  }

  @override
  void visitPrefixExpression(PrefixExpression node) {
    if (_incremento(node.operator)) achou(node, node.operand);
    super.visitPrefixExpression(node);
  }

  @override
  void visitPostfixExpression(PostfixExpression node) {
    if (_incremento(node.operator)) achou(node, node.operand);
    super.visitPostfixExpression(node);
  }
}

class _Awaits extends RecursiveAstVisitor<void> {
  _Awaits(this.achou);

  final void Function(AwaitExpression) achou;

  @override
  void visitAwaitExpression(AwaitExpression node) {
    achou(node);
    super.visitAwaitExpression(node);
  }
}
