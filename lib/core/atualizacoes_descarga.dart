// A descarga do setup de uma atualização (m6-plataformas-1-3-2, parte 2b). Só é chamada depois de o
// utilizador aceitar no diálogo; o ficheiro só se corre depois de conferirSetup (atualizacoes.dart).
import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../l10n/marcas.dart';
import 'atualizacoes.dart';

/// A descarga não se fez; [motivo] diz porquê.
class DescargaFalhada implements Exception {
  const DescargaFalhada(this.motivo, [this.args = const []]);

  /// O motivo em português, com marcas {0}… para os valores de [args] (o ecrã passa-o por trf).
  final String motivo;
  final List<Object?> args;
  @override
  String toString() => preencheMarcas(motivo, args);
}

const _maxSaltos = 5;
const _tempoLigacao = Duration(seconds: 30);
const _tempoSemDados = Duration(seconds: 60);

/// Descarrega [url] para uma pasta temporária nova (só desta conta), com o nome [nome], sem passar de
/// [tamanho] bytes. Cada redireccionamento é conferido com [permitido] (por omissão [urlPermitido]).
/// [progresso] recebe os bytes já recebidos. Em qualquer falha apaga a pasta e lança [DescargaFalhada].
Future<File> descarregarSetup(
  Uri url,
  String nome,
  int tamanho,
  void Function(int recebidos) progresso, {
  bool Function(Uri) permitido = urlPermitido,
}) async {
  if (!permitido(url)) throw DescargaFalhada('endereço não permitido: {0}', [url]);
  final pasta = await Directory.systemTemp.createTemp('dartrad_atualizacao_');
  final destino = File(p.join(pasta.path, p.basename(nome)));
  final cliente = HttpClient()..connectionTimeout = _tempoLigacao;
  try {
    var atual = url;
    for (var saltos = 0;; saltos++) {
      final pedido = await cliente.getUrl(atual);
      pedido.followRedirects = false;
      final resposta = await pedido.close();
      if (resposta.isRedirect) {
        await resposta.drain<void>();
        final local = resposta.headers.value(HttpHeaders.locationHeader);
        if (local == null || saltos >= _maxSaltos) throw const DescargaFalhada('redireccionamentos a mais');
        atual = atual.resolve(local);
        if (!permitido(atual)) throw DescargaFalhada('redireccionado para um endereço não permitido: {0}', [atual]);
        continue;
      }
      if (resposta.statusCode != HttpStatus.ok) {
        await resposta.drain<void>();
        throw DescargaFalhada('o servidor respondeu HTTP {0}', [resposta.statusCode]);
      }
      await _gravar(resposta, destino, tamanho, progresso);
      return destino;
    }
  } on DescargaFalhada {
    _apagar(pasta);
    rethrow;
  } on IOException catch (e) {
    _apagar(pasta);
    throw DescargaFalhada('a ligação falhou: {0}', [e]);
  } on TimeoutException {
    _apagar(pasta);
    throw const DescargaFalhada('a ligação ficou parada');
  } finally {
    cliente.close(force: true);
  }
}

Future<void> _gravar(Stream<List<int>> dados, File destino, int tamanho, void Function(int) progresso) async {
  final sink = destino.openWrite();
  var recebidos = 0;
  try {
    await for (final bocado in dados.timeout(_tempoSemDados)) {
      recebidos += bocado.length;
      if (recebidos > tamanho) throw const DescargaFalhada('o ficheiro é maior do que o anunciado');
      sink.add(bocado);
      progresso(recebidos);
    }
  } finally {
    await sink.close();
  }
}

void _apagar(Directory pasta) {
  try {
    if (pasta.existsSync()) pasta.deleteSync(recursive: true);
  } on FileSystemException {
    // Fica na pasta temporária do Windows, que se limpa sozinha; não esconde o erro da descarga.
  }
}
