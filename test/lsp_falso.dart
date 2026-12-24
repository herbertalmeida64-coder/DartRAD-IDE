// Um SERVIDOR DE LINGUAGEM FALSO, em memória, para os testes do transporte e do cliente: imita
// um `Process` e responde ao que o cliente pede como o `dart language-server` responderia.
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/jsonrpc_transporte.dart';

class FakeLspProcess implements Process {
  FakeLspProcess({
    this.ignoreExit = false,
    this.renameEdit,
    this.definitionResult,
    this.hoverResult,
    this.completionResult,
    this.completionDelay = Duration.zero,
    this.resolveResult,
    this.signatureResult,
    this.referencesResult,
    this.prepareRenameResult,
    this.renameResult,
    this.codeActionResult,
    this.commandEdit,
  }) {
    _toServer.stream.listen((bytes) {
      for (final m in _decoder.add(bytes)) {
        received.add(m);
        _handle(m);
      }
    });
  }

  /// Não sai com o `exit` (para testar o kill).
  final bool ignoreExit;

  /// O WorkspaceEdit com que responde ao willRenameFiles.
  final Map<String, Object?>? renameEdit;

  /// As respostas a textDocument/definition e textDocument/hover.
  final Object? definitionResult;
  final Object? hoverResult;

  /// A resposta a textDocument/completion, que só sai ao fim de [completionDelay].
  final Object? completionResult;
  final Duration completionDelay;

  /// As respostas a completionItem/resolve, signatureHelp e references.
  final Object? resolveResult;
  final Object? signatureResult;
  final Object? referencesResult;

  /// As respostas a textDocument/prepareRename e textDocument/rename.
  final Object? prepareRenameResult;
  final Object? renameResult;

  /// A resposta ao textDocument/codeAction (Ctrl+.).
  final Object? codeActionResult;

  /// O WorkspaceEdit que o servidor manda por workspace/applyEdit enquanto corre um executeCommand.
  final Object? commandEdit;

  /// As respostas do cliente aos workspace/applyEdit que o servidor mandou.
  final applyEditResults = <Object?>[];
  final _pendingExec = <int, Object?>{};
  var _serverReq = 9000;

  /// O servidor pede ao cliente que aplique [edit] (fora de um comando, o cliente deve recusar).
  void sendApplyEdit(Object? edit) {
    _toClient.add(encodeFrame({
      'jsonrpc': '2.0',
      'id': _serverReq++,
      'method': 'workspace/applyEdit',
      'params': {'edit': edit},
    }));
  }

  final received = <Map<String, Object?>>[];
  var killed = false;
  final _toServer = StreamController<List<int>>();
  final _toClient = StreamController<List<int>>();
  final _decoder = FrameDecoder();
  final _exit = Completer<int>();
  static var _nextPid = 4000;
  final _pid = _nextPid++;

  bool get exited => _exit.isCompleted;

  List<String> get methods => [
    for (final m in received)
      if (m['method'] != null) '${m['method']}',
  ];

  void _reply(Object? id, Object? result) => _toClient.add(encodeFrame({'jsonrpc': '2.0', 'id': id, 'result': result}));

  /// Envia uma notificação ao cliente.
  void notifyClient(String method, Object? params) =>
      _toClient.add(encodeFrame({'jsonrpc': '2.0', 'method': method, 'params': params}));

  void _handle(Map<String, Object?> m) {
    // A resposta do cliente a um pedido do servidor (o applyEdit).
    if (m['method'] == null && m.containsKey('result')) {
      applyEditResults.add(m['result']);
      final exec = _pendingExec.remove((m['id'] as num?)?.toInt());
      if (exec != null) _reply(exec, null);
      return;
    }
    switch (m['method']) {
      case 'textDocument/codeAction':
        _reply(m['id'], codeActionResult);
      case 'workspace/executeCommand':
        final id = _serverReq;
        _pendingExec[id] = m['id'];
        sendApplyEdit(commandEdit);
      case 'initialize':
        _reply(m['id'], {'capabilities': <String, Object?>{}});
      case 'shutdown':
        _reply(m['id'], null);
      case 'exit':
        if (!ignoreExit) crash(0);
      case 'workspace/willRenameFiles':
        _reply(m['id'], renameEdit);
      case 'textDocument/definition':
        _reply(m['id'], definitionResult);
      case 'textDocument/hover':
        _reply(m['id'], hoverResult);
      case 'textDocument/completion':
        final id = m['id'];
        Future<void>.delayed(completionDelay, () {
          if (!_toClient.isClosed) _reply(id, completionResult);
        });
      case 'completionItem/resolve':
        _reply(m['id'], resolveResult ?? m['params']);
      case 'textDocument/signatureHelp':
        _reply(m['id'], signatureResult);
      case 'textDocument/references':
        _reply(m['id'], referencesResult);
      case 'textDocument/prepareRename':
        _reply(m['id'], prepareRenameResult);
      case 'textDocument/rename':
        _reply(m['id'], renameResult);
    }
  }

  /// O processo sai (uma queda, se o cliente não pediu).
  void crash([int code = 255]) {
    if (_exit.isCompleted) return;
    _exit.complete(code);
    unawaited(_toClient.close());
  }

  @override
  late final IOSink stdin = IOSink(_toServer);

  @override
  Stream<List<int>> get stdout => _toClient.stream;

  @override
  Stream<List<int>> get stderr => const Stream.empty();

  @override
  Future<int> get exitCode => _exit.future;

  @override
  int get pid => _pid;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    killed = true;
    crash(-9);
    return true;
  }
}
