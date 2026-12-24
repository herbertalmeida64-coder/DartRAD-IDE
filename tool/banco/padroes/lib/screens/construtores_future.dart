// Os FutureBuilder que ainda ficavam inteiros num TWidgetHost: casos reduzidos das três formas
// que aparecem no acervo. Antes de o importador os converter, cada um tem os seus testes de
// comportamento em test/comportamento/construtores_future_test.dart (correm no portão):
//   - refaz quando o Future resolve (bem ou mal) e quando o ecrã troca de Future;
//   - não refaz (não pede outra vez) quando nada muda.
// Os testes passam com o FutureBuilder num host (é o widget original) e têm de continuar a
// passar depois de convertido. Não é uma app: é só material de teste.
import 'dart:async';

import 'package:flutter/material.dart';

class VerseException implements Exception {
  const VerseException(this.message);
  final String message;

  @override
  String toString() => 'VerseException($message)';
}

/// Um serviço que os testes comandam: cada pedido fica à espera até o teste o acabar (bem ou
/// mal). [calls] conta os pedidos: é por aí que os testes veem se o ecrã pediu outra vez.
class VerseService {
  final _pending = <Completer<String>>[];
  int calls = 0;

  Future<String> verse(String reference) {
    calls++;
    final completer = Completer<String>();
    _pending.add(completer);
    return completer.future;
  }

  /// Acaba o pedido mais antigo que ainda espera.
  void complete(String text) => _pending.removeAt(0).complete(text);
  void fail(Object error) => _pending.removeAt(0).completeError(error);
}

// 1 ------------------------------------------------------------------------------------------
// projeto real, OriginalWordsPage: o ramo do erro tem uma variável (`final err = snap.error;`) e
// o "tentar de novo" troca o Future num setState (`_future = _load()`): o FutureBuilder recomeça
// porque o Future é outro.

class VersePageScreen extends StatefulWidget {
  const VersePageScreen({super.key, this.service, this.reference = 'João 3:16'});

  /// (os testes dão o seu; sem ele o ecrã cria um)
  final VerseService? service;
  final String reference;

  @override
  State<VersePageScreen> createState() => _VersePageScreenState();
}

class _VersePageScreenState extends State<VersePageScreen> {
  late final VerseService _service = widget.service ?? VerseService();
  late Future<String> _future = _load();
  int _taps = 0;

  Future<String> _load() => _service.verse(widget.reference);

  String _describe(VerseException error) => error.message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Versículo')),
      body: Column(
        children: [
          FutureBuilder<String>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Center(child: Text('A carregar o versículo'));
              }
              if (snap.hasError) {
                final err = snap.error;
                return Column(
                  children: [
                    // (como o BibleErrorView(error: err is BibleException ? err : BibleException(…)))
                    Text(_describe(err is VerseException ? err : VerseException('Erro: $err'))),
                    FilledButton(
                      onPressed: () => setState(() {
                        _future = _load();
                      }),
                      child: const Text('Tentar de novo'),
                    ),
                  ],
                );
              }
              final v = snap.data!;
              final words = v.split(' ').length;
              return Column(children: [Text(widget.reference), Text(v), Text('$words palavras')]);
            },
          ),
          TextButton(onPressed: () => setState(() => _taps++), child: Text('Toques: $_taps')),
        ],
      ),
    );
  }
}

// 2 ------------------------------------------------------------------------------------------
// projeto real, OriginalWordsPanel: o builder tem variáveis tiradas do snapshot antes do return
// e passa o snapshot INTEIRO a um método do ecrã, que é quem escolhe o que mostra.

class VersePanelScreen extends StatefulWidget {
  const VersePanelScreen({super.key, this.service, this.reference = 'Salmo 23'});
  final VerseService? service;
  final String reference;

  @override
  State<VersePanelScreen> createState() => _VersePanelScreenState();
}

class _VersePanelScreenState extends State<VersePanelScreen> {
  late final VerseService _service = widget.service ?? VerseService();
  late Future<String> _future = _load();

  Future<String> _load() => _service.verse(widget.reference);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _future,
      builder: (context, snap) {
        final v = snap.data;
        final size = v == null ? null : '${v.length} letras';
        return Column(
          children: [
            Text(size == null ? widget.reference : '${widget.reference} · $size'),
            _buildContent(context, snap),
          ],
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, AsyncSnapshot<String> snap) {
    if (snap.connectionState != ConnectionState.done) {
      return const Text('A carregar o painel');
    }
    if (snap.hasError) {
      final err = snap.error;
      return Column(
        children: [
          Text('Falhou: $err'),
          TextButton(
            onPressed: () => setState(() {
              _future = _load();
            }),
            child: const Text('Repetir'),
          ),
        ],
      );
    }
    final v = snap.data!;
    return Text('Texto: $v');
  }
}

// 3 ------------------------------------------------------------------------------------------
// platform_channels, PlatformImageDemo: o Future começa por não existir (null) e é um botão que
// o cria; o builder escolhe com uma cadeia de if / else if e distingue "ainda não se pediu"
// (ConnectionState.none) de "à espera" e de "acabou".

class PictureScreen extends StatefulWidget {
  const PictureScreen({super.key, this.service});
  final VerseService? service;

  @override
  State<PictureScreen> createState() => _PictureScreenState();
}

class _PictureScreenState extends State<PictureScreen> {
  late final VerseService _service = widget.service ?? VerseService();
  Future<String>? _picture;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          FutureBuilder<String>(
            future: _picture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.none) {
                return const Text('Sem imagem');
              } else if (snapshot.hasError) {
                return Text((snapshot.error as VerseException).message);
              } else if (snapshot.connectionState == ConnectionState.done) {
                return Text('Imagem: ${snapshot.data!}');
              }
              return const Text('A pedir a imagem');
            },
          ),
          FilledButton(
            onPressed: () {
              setState(() {
                _picture = _service.verse('imagem');
              });
            },
            child: const Text('Pedir imagem'),
          ),
        ],
      ),
    );
  }
}
