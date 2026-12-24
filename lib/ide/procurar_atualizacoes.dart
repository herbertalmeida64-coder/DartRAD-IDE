// Ajuda ▸ Procurar atualizações… (m6-plataformas-1-3-2, ligação no IDE): obtém o envelope do site,
// confere-o com a chave pública (atualizacoes.dart) e diz o que há. Sem Flutter: a interface está em
// ui/atualizacoes_menu.dart. A maior versão já aceite guarda-se em %APPDATA%\DartRAD\atualizacoes.json
// (à parte do settings.json), para não aceitar de novo um manifesto antigo.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/atualizacoes.dart';
import '../core/project_io.dart' show dartradDataDir;

/// Onde o site publica o envelope do canal estável.
final kUrlManifesto = Uri.parse('https://vbcsoftsuite.com/atualizacoes/$kCanal.json');

/// A chave pública Ed25519 (32 bytes) das atualizações; a privada fica com o titular, fora dos repositórios.
/// Em base64: 1+8xMTWRk3P6crT4RXn7Ol9NWxaICbfIovXkmEbbyK4=. Sem 32 bytes (nos testes, uma chave vazia
/// injetada) a procura não vai ao site: o menu diz que as atualizações não estão ligadas e a automática
/// fica calada.
const List<int> kChavePublicaAtualizacoes = [
  215, 239, 49, 49, 53, 145, 147, 115, 250, 114, 180, 248, 69, 121, 251, 58, //
  95, 77, 91, 22, 136, 9, 183, 200, 162, 245, 228, 152, 70, 219, 200, 174,
];

/// As chaves públicas de reserva (K1…), aceites além de [kChavePublicaAtualizacoes] (m6-plataformas-1-3-5).
/// A K1 foi gerada pelo Líder, offline; aqui só está a pública. Em base64:
/// 0O9hF8i/noNp8q0aQwu7eQ9pwNMD2YMx7zEWOszqGE8=. A lista completa é [K0, ...reservas].
const List<List<int>> kChavesReservaAtualizacoes = [
  [
    208, 239, 97, 23, 200, 191, 158, 131, 105, 242, 173, 26, 67, 11, 187, 121, //
    15, 105, 192, 211, 3, 217, 131, 49, 239, 49, 22, 58, 204, 234, 24, 79,
  ],
];

const _maxEnvelope = 64 * 1024;
const _tempo = Duration(seconds: 30);

/// O que a procura encontrou.
sealed class ResultadoProcura {
  const ResultadoProcura();
}

/// Esta versão do IDE não tem chave pública: as atualizações não estão ligadas.
final class SemChave extends ResultadoProcura {
  const SemChave();
}

/// A versão do site não é mais nova do que a instalada.
final class EmDia extends ResultadoProcura {
  const EmDia();
}

/// Há uma versão nova, num manifesto que conferiu.
final class HaVersaoNova extends ResultadoProcura {
  const HaVersaoNova(this.manifesto);
  final Manifesto manifesto;
}

/// Não se conseguiu procurar, ou o manifesto não conferiu; [motivo] diz porquê.
final class ProcuraFalhou extends ResultadoProcura {
  const ProcuraFalhou(this.motivo, [this.args = const []]);

  /// O motivo em português, com marcas {0}… para os valores de [args] (o ecrã passa-o por trf).
  final String motivo;
  final List<Object?> args;
}

/// Vai buscar o texto de [url]: só endereços de [urlPermitido], sem seguir redireccionamentos, até
/// 64 KB. Lança [HttpException] ou [IOException] se não der.
Future<String> obterEnvelope(Uri url) async {
  if (!urlPermitido(url)) throw HttpException('endereço não permitido', uri: url);
  final cliente = HttpClient()..connectionTimeout = _tempo;
  try {
    final pedido = await cliente.getUrl(url).timeout(_tempo);
    pedido.followRedirects = false;
    final resposta = await pedido.close().timeout(_tempo);
    if (resposta.statusCode != HttpStatus.ok) {
      await resposta.drain<void>();
      throw HttpException('o servidor respondeu HTTP ${resposta.statusCode}', uri: url);
    }
    final bytes = <int>[];
    await for (final bocado in resposta.timeout(_tempo)) {
      bytes.addAll(bocado);
      if (bytes.length > _maxEnvelope) throw HttpException('resposta grande demais', uri: url);
    }
    return utf8.decode(bytes);
  } on TimeoutException {
    throw HttpException('o site não respondeu a tempo', uri: url);
  } on FormatException {
    throw HttpException('a resposta não é texto UTF-8', uri: url);
  } finally {
    cliente.close(force: true);
  }
}

/// Procura uma versão mais nova do que [instalada]. [obter] vai ao site (nos testes, outro).
Future<ResultadoProcura> procurarAtualizacao({
  required VersaoApp instalada,
  required DateTime agora,
  VersaoApp? maiorAceite,
  List<int> chave = kChavePublicaAtualizacoes,
  List<List<int>> reservas = kChavesReservaAtualizacoes,
  Future<String> Function(Uri url) obter = obterEnvelope,
}) async {
  if (chave.length != 32) return const SemChave();
  final String envelope;
  try {
    envelope = await obter(kUrlManifesto);
  } on HttpException catch (e) {
    return ProcuraFalhou(e.message);
  } on IOException catch (e) {
    return ProcuraFalhou('sem ligação ao site ({0})', [e]);
  }
  try {
    final m = await verificarManifestoComChaves(envelope, [chave, ...reservas], agora: agora, instalada: instalada, maiorAceite: maiorAceite);
    return HaVersaoNova(m);
  } on ManifestoSemNovidade {
    // O site ainda tem a versão instalada (ou uma anterior): não é uma falha, está-se em dia.
    return const EmDia();
  } on ManifestoInvalido catch (e) {
    return ProcuraFalhou(e.motivo, e.args);
  }
}

/// O que se guarda entre sessões: a maior versão já aceite (para [verificarManifesto]) e quando foi a
/// última procura automática (uma por dia).
class EstadoAtualizacoes {
  EstadoAtualizacoes._(this._ficheiro, this.maiorAceite, this.ultimaProcura);

  final File _ficheiro;
  VersaoApp? maiorAceite;

  /// Em UTC; null se nunca houve procura automática.
  DateTime? ultimaProcura;

  static File get ficheiroPorOmissao => File(p.join(dartradDataDir(), 'atualizacoes.json'));

  /// Lê [de] (por omissão o de %APPDATA%). Um ficheiro estragado conta como vazio.
  static EstadoAtualizacoes ler({File? de}) {
    final f = de ?? ficheiroPorOmissao;
    VersaoApp? maior;
    DateTime? ultima;
    try {
      if (f.existsSync()) {
        final j = jsonDecode(f.readAsStringSync());
        if (j is Map) {
          if (j['maiorAceite'] is String) {
            try {
              maior = VersaoApp.ler(j['maiorAceite'] as String);
            } on FormatException {
              maior = null;
            }
          }
          if (j['ultimaProcura'] is String) ultima = DateTime.tryParse(j['ultimaProcura'] as String)?.toUtc();
        }
      }
    } on FormatException {
      maior = null;
      ultima = null;
    } on FileSystemException {
      maior = null;
      ultima = null;
    }
    return EstadoAtualizacoes._(f, maior, ultima);
  }

  bool _gravar() {
    try {
      _ficheiro.parent.createSync(recursive: true);
      _ficheiro.writeAsStringSync(jsonEncode({
        if (maiorAceite != null) 'maiorAceite': '$maiorAceite',
        if (ultimaProcura != null) 'ultimaProcura': ultimaProcura!.toIso8601String(),
      }));
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// Guarda [v] se for maior do que a que já lá está. Devolve false se não se conseguiu gravar.
  bool aceitar(VersaoApp v) {
    final atual = maiorAceite;
    if (atual != null && !(v > atual)) return true;
    maiorAceite = v;
    return _gravar();
  }

  /// Guarda a hora da última procura automática. Devolve false se não se conseguiu gravar.
  bool registarProcura(DateTime quando) {
    ultimaProcura = quando.toUtc();
    return _gravar();
  }
}
