// A verificação na Web: serve build/web num endereço local e tira uma captura de cada
// formulário com o Edge sem janela (headless), conduzido pelo protocolo de depuração que o
// próprio Edge traz (Chrome DevTools Protocol). Não precisa de msedgedriver nem de nada
// descarregado. O Edge arranca com a rede trancada (só 127.0.0.1): um pedido para fora —
// por exemplo a fonte Roboto que o Flutter Web vai buscar à Google — falha e fica na lista.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'comum.dart';

/// Tamanho de um telemóvel médio (o mesmo do AVD Medium Phone, em pixels lógicos).
const larguraTelemovel = 412, alturaTelemovel = 915;

/// O msedge.exe, nos sítios onde o instalador o põe; null se não houver.
String? caminhoEdge() {
  final env = Platform.environment;
  for (final base in [env['ProgramFiles(x86)'], env['ProgramFiles'], env['LOCALAPPDATA']]) {
    if (base == null) continue;
    final f = File(p.join(base, 'Microsoft', 'Edge', 'Application', 'msedge.exe'));
    if (f.existsSync()) return f.path;
  }
  return null;
}

const _tipos = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript',
  '.mjs': 'text/javascript',
  '.wasm': 'application/wasm',
  '.json': 'application/json',
  '.css': 'text/css',
  '.png': 'image/png',
  '.ico': 'image/x-icon',
  '.svg': 'image/svg+xml',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.bin': 'application/octet-stream',
  '.frag': 'application/octet-stream',
};

/// Serve [pasta] em 127.0.0.1 (porta livre). Só ficheiros dentro dela.
Future<HttpServer> servirPasta(String pasta) async {
  final raiz = p.normalize(p.absolute(pasta));
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen((req) async {
    try {
      var rel = Uri.decodeComponent(req.uri.path);
      if (rel.isEmpty || rel == '/') rel = '/index.html';
      final f = File(p.normalize(p.join(raiz, rel.substring(1))));
      if (!p.isWithin(raiz, f.path) || !FileSystemEntity.isFileSync(f.path)) {
        req.response.statusCode = HttpStatus.notFound;
      } else {
        req.response.headers.set('Content-Type', _tipos[p.extension(f.path)] ?? 'application/octet-stream');
        await req.response.addStream(f.openRead());
      }
    } on ArgumentError {
      req.response.statusCode = HttpStatus.badRequest; // um % mal formado no endereço
    } on FileSystemException {
      req.response.statusCode = HttpStatus.notFound;
    }
    await req.response.close();
  });
  return server;
}

/// Uma ligação ao protocolo de depuração de uma página do Edge.
class _Cdp {
  _Cdp(this._ws) {
    _ws.listen((m) {
      final j = jsonDecode(m as String) as Map<String, Object?>;
      final id = j['id'];
      if (id is int) {
        _pendentes.remove(id)?.complete(j);
      } else {
        _eventos.add(j);
      }
    }, onDone: () {
      for (final c in _pendentes.values) {
        c.completeError(StateError('o Edge fechou a ligação'));
      }
    });
  }

  final WebSocket _ws;
  var _id = 0;
  final _pendentes = <int, Completer<Map<String, Object?>>>{};
  final _eventos = StreamController<Map<String, Object?>>.broadcast();
  Stream<Map<String, Object?>> get eventos => _eventos.stream;

  Future<Map<String, Object?>> enviar(String metodo, [Map<String, Object?> params = const {}]) {
    final id = ++_id;
    final c = Completer<Map<String, Object?>>();
    _pendentes[id] = c;
    _ws.add(jsonEncode({'id': id, 'method': metodo, 'params': params}));
    return c.future.timeout(const Duration(seconds: 30)).then((r) {
      final erro = r['error'];
      if (erro != null) throw StateError('$metodo: $erro');
      return r;
    });
  }

  Future<void> fechar() => _ws.close();
}

/// O texto de uma mensagem da consola (Runtime.consoleAPICalled).
String _textoConsola(Map<String, Object?> params) => [
      for (final a in (params['args'] as List? ?? const []).cast<Map>()) '${a['value'] ?? a['description'] ?? ''}',
    ].join(' ');

/// Arranca o Edge headless com a porta de depuração e devolve o processo e o endereço da
/// ligação à 1.ª página. A pasta de perfil é temporária (nada do perfil do utilizador).
Future<(Process, String)> _arrancarEdge(String edge, Directory perfil) async {
  final proc = await Process.start(edge, [
    '--headless=new',
    '--remote-debugging-port=0',
    '--user-data-dir=${perfil.path}',
    '--no-first-run',
    '--no-default-browser-check',
    '--disable-extensions',
    '--disable-sync',
    '--disable-background-networking',
    '--disable-component-update',
    '--hide-scrollbars',
    // A rede trancada: tudo o que não é 127.0.0.1 vai para um proxy numa porta fechada
    // (apanha também IPs escritos à mão e passa por cima do proxy do sistema); o resolver
    // de nomes trancado é a segunda tranca.
    '--proxy-server=http://127.0.0.1:9',
    '--proxy-bypass-list=127.0.0.1',
    '--host-resolver-rules=MAP * ~NOTFOUND , EXCLUDE 127.0.0.1',
    'about:blank',
  ]);
  unawaited(proc.stdout.drain<void>());
  unawaited(proc.stderr.drain<void>());
  // O Edge escreve a porta escolhida em DevToolsActivePort, na pasta do perfil.
  final porta = File(p.join(perfil.path, 'DevToolsActivePort'));
  final limite = DateTime.now().add(const Duration(seconds: 30));
  int? n;
  // O ficheiro pode ser apanhado a meio de ser escrito: espera-se por um número inteiro.
  while ((n = _portaEscrita(porta)) == null) {
    if (DateTime.now().isAfter(limite)) {
      await matarArvore(proc.pid);
      throw StateError('o Edge não abriu a porta de depuração em 30 s');
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final req = await cliente.getUrl(Uri.parse('http://127.0.0.1:$n/json/list'));
    final res = await req.close().timeout(const Duration(seconds: 10));
    final lista = jsonDecode(await res.transform(utf8.decoder).join()) as List;
    final pagina = lista.cast<Map>().firstWhere((t) => t['type'] == 'page',
        orElse: () => throw StateError('o Edge não tem nenhuma página aberta'));
    return (proc, pagina['webSocketDebuggerUrl'] as String);
  } on Object {
    await matarArvore(proc.pid);
    rethrow;
  } finally {
    cliente.close();
  }
}

int? _portaEscrita(File f) {
  if (!f.existsSync()) return null;
  final linhas = f.readAsLinesSync();
  return linhas.isEmpty ? null : int.tryParse(linhas.first.trim());
}

/// Abre cada formulário de [formularios] no build web servido em [base] e guarda a captura
/// em `saida/<formulário>.png`. [pedidosFora] recebe os endereços de fora que a app pediu.
Future<List<Captura>> capturarWeb({
  required String edge,
  required Uri base,
  required List<String> formularios,
  required String saida,
  required Set<String> pedidosFora,
  Duration limitePorFormulario = const Duration(seconds: 60),
  void Function(String)? registo,
}) async {
  Directory(saida).createSync(recursive: true);
  final perfil = Directory.systemTemp.createTempSync('dartrad_edge_');
  final (proc, ws) = await _arrancarEdge(edge, perfil);
  final WebSocket socket;
  try {
    socket = await WebSocket.connect(ws).timeout(const Duration(seconds: 10));
  } on Object {
    await matarArvore(proc.pid);
    rethrow;
  }
  final cdp = _Cdp(socket);
  final resultados = <Captura>[];
  try {
    await cdp.enviar('Runtime.enable');
    await cdp.enviar('Network.enable');
    await cdp.enviar('Page.enable');
    await cdp.enviar('Emulation.setDeviceMetricsOverride', {
      'width': larguraTelemovel,
      'height': alturaTelemovel,
      'deviceScaleFactor': 1,
      'mobile': true,
    });
    cdp.eventos.where((e) => e['method'] == 'Network.requestWillBeSent').listen((e) {
      final pedido = (e['params'] as Map?)?['request'] as Map?;
      final url = Uri.tryParse(pedido?['url'] as String? ?? '');
      if (url != null && url.host.isNotEmpty && url.host != '127.0.0.1') pedidosFora.add('${url.host}${url.path}');
    });
    for (final f in formularios) {
      try {
        resultados.add(await _capturarUm(cdp, base, f, saida, limitePorFormulario, registo));
      } on Object catch (e) {
        // Um formulário que corre mal não leva os outros: fica com o erro no relatório.
        resultados.add(Captura(f)..erros.add('falhou: $e'));
      }
    }
  } finally {
    try {
      await cdp.enviar('Browser.close').timeout(const Duration(seconds: 5));
    } on Object {
      // fecha-se à força a seguir
    }
    await cdp.fechar();
    await matarArvore(proc.pid);
    try {
      perfil.deleteSync(recursive: true);
    } on FileSystemException {
      // o Edge ainda segura ficheiros: fica no temporário do sistema
    }
  }
  return resultados;
}

Future<Captura> _capturarUm(
  _Cdp cdp,
  Uri base,
  String formulario,
  String saida,
  Duration limite,
  void Function(String)? registo,
) async {
  final r = Captura(formulario);
  final consola = StringBuffer();
  final pronto = Completer<void>();
  final sub = cdp.eventos.listen((e) {
    final params = (e['params'] as Map?)?.cast<String, Object?>() ?? const {};
    if (e['method'] == 'Runtime.consoleAPICalled') {
      final t = _textoConsola(params);
      consola.writeln(t);
      if (t.contains(marcadorPronto) && !pronto.isCompleted) pronto.complete();
      if (linhaDeErro(t) || params['type'] == 'error') r.erros.add(t);
    } else if (e['method'] == 'Runtime.exceptionThrown') {
      final d = params['exceptionDetails'] as Map?;
      r.erros.add('${(d?['exception'] as Map?)?['description'] ?? d?['text'] ?? 'exceção'}');
    }
  });
  try {
    // A query muda de formulário para formulário: obriga a recarregar a página (só o # não).
    final url = base.replace(path: '/', query: 'f=$formulario', fragment: '/$formulario');
    registo?.call('web: $formulario ($url)');
    await cdp.enviar('Page.navigate', {'url': '$url'});
    try {
      await pronto.future.timeout(limite);
    } on TimeoutException {
      // marcarPronto diz que não chegou; tira-se a captura do que houver
    }
    r.marcarPronto(consola.toString(), limite);
    final shot = await cdp.enviar('Page.captureScreenshot', {'format': 'png'});
    final data = (shot['result'] as Map?)?['data'] as String?;
    final png = data == null ? null : base64Decode(data);
    if (png != null && ehPng(png)) {
      r.ficheiro = (File(p.join(saida, '$formulario.png'))..writeAsBytesSync(png)).path;
    } else {
      r.erros.add('o Edge não devolveu a captura');
    }
  } finally {
    await sub.cancel();
  }
  return r;
}
