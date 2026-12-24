// P3 da 1.3 (atualizações): os motivos das recusas vêm com marcas e valores e saem na língua do IDE.
import 'dart:io';

import 'package:dartrad_studio/core/atualizacoes.dart';
import 'package:dartrad_studio/core/atualizacoes_descarga.dart';
import 'package:dartrad_studio/ide/procurar_atualizacoes.dart';
import 'package:dartrad_studio/l10n/ide_l10n.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => ideLanguage.value = 'pt');

  test('o motivo com valores vem com marcas; o toString fica preenchido', () {
    final e = ManifestoInvalido('versão mal escrita: "{0}"', ['x.y']);
    expect(e.motivo, 'versão mal escrita: "{0}"');
    expect(e.args, ['x.y']);
    expect(e.toString(), 'Manifesto de atualização inválido: versão mal escrita: "x.y"');
  });

  test('sem rede a procura falha com marca e valor, e sai em inglês', () async {
    final r = await procurarAtualizacao(
      instalada: VersaoApp.ler('1.0.0'),
      agora: DateTime.utc(2026, 12, 18),
      chave: List.filled(32, 1),
      obter: (_) async => throw const SocketException('recusada'),
    );
    expect(r, isA<ProcuraFalhou>());
    final f = r as ProcuraFalhou;
    expect(f.motivo, 'sem ligação ao site ({0})');
    ideLanguage.value = 'en';
    expect(trf(f.motivo, f.args), startsWith('no connection to the site (SocketException'));
  });

  test('o HTTP da procura, já preenchido, sai em inglês pelo modelo', () {
    ideLanguage.value = 'en';
    expect(trLinha('o servidor respondeu HTTP 404'), 'the server answered HTTP 404');
    expect(trLinha('resposta grande demais'), 'answer too large');
  });

  test('a descarga parada sai em inglês', () {
    ideLanguage.value = 'en';
    const e = DescargaFalhada('a ligação ficou parada');
    expect(trf(e.motivo, e.args), 'the connection stalled');
  });

  test('os motivos das atualizações têm todos inglês', () {
    expect(
        missingTranslations('en', const [
          'não há chave pública de atualizações',
          'a assinatura não confere com a chave do DartRAD IDE',
          'emitido no futuro: confere o relógio do computador',
          'fora do prazo: o site deve ter um manifesto mais recente (ou confere o relógio)',
          'versão {0} abaixo da {1}, já aceite: manifesto antigo repetido',
          'o manifesto não é um objeto JSON',
          'não é um manifesto de atualização',
          'versão mal escrita: "{0}"',
          'SHA-256 inválido',
          'datas inválidas (UTC, com validoAte depois de emitidoEm)',
          'nota inválida: "{0}"',
          'o ficheiro descarregado não existe',
          'o tamanho não confere com o do manifesto',
          'o SHA-256 não confere',
          'endereço não permitido: {0}',
          'redireccionado para um endereço não permitido: {0}',
          'a ligação falhou: {0}',
          'a ligação ficou parada',
          'o ficheiro é maior do que o anunciado',
          'endereço não permitido',
          'o site não respondeu a tempo',
          'a resposta não é texto UTF-8',
          'sem ligação ao site ({0})',
        ]),
        isEmpty);
  });
}
