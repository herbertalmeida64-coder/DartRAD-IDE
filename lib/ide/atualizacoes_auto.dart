// A procura automática de atualizações ao arrancar o IDE (1.0.2), sem Flutter. Só decide se se procura
// e o que sai da procura: com a definição desligada, sem chave pública, ou há menos de um dia desde a
// última procura, não se vai ao site; se não houver versão nova, ou se algo falhar, não se diz nada.
// A interface (ui/atualizacoes_menu.dart) só mostra um aviso discreto quando devolve um manifesto.
import '../core/atualizacoes.dart';
import 'procurar_atualizacoes.dart';

/// O intervalo mínimo entre duas procuras automáticas.
const kIntervaloProcuraAutomatica = Duration(days: 1);

/// Se já passou tempo bastante desde [ultima] para procurar em [agora]. Uma data futura (o relógio
/// recuou) não bloqueia: conta como se não houvesse procura.
bool passouUmDia(DateTime? ultima, DateTime agora) {
  if (ultima == null) return true;
  if (ultima.isAfter(agora)) return true;
  return agora.difference(ultima) >= kIntervaloProcuraAutomatica;
}

/// A variável que desliga a procura automática (os guiões e as verificações automáticas do próprio
/// projeto a põem a 1, para um IDE de teste não fazer um pedido real ao site).
const kVariavelSemProcuraAutomatica = 'DARTRAD_SEM_ATUALIZACOES';

/// Se este arranque pode procurar sozinho: não no modo de captura (--screenshot), não num guião
/// (--dartrad-drive) e não com [kVariavelSemProcuraAutomatica] preenchida.
bool procuraAutomaticaPermitida({required bool captura, required bool guiao, required Map<String, String> env}) =>
    !captura && !guiao && (env[kVariavelSemProcuraAutomatica] ?? '').isEmpty;

/// A procura automática: devolve o manifesto conferido de uma versão nova, ou null (desligada, sem chave,
/// já procurou hoje, em dia, ou qualquer falha). A hora da procura grava-se antes de ir ao site: uma falha
/// também conta, para o IDE não bater no site a cada arranque.
Future<Manifesto?> procuraAutomatica({
  required bool ligada,
  required EstadoAtualizacoes estado,
  required DateTime agora,
  required List<int> chave,
  required Future<ResultadoProcura> Function(VersaoApp? maiorAceite) procurar,
}) async {
  if (!ligada || chave.length != 32) return null;
  if (!passouUmDia(estado.ultimaProcura, agora)) return null;
  // Sem gravar a hora (atualizacoes.json só de leitura, disco cheio) não se procura: senão haveria um
  // pedido ao site em cada arranque.
  if (!estado.registarProcura(agora)) return null;
  try {
    final r = await procurar(estado.maiorAceite);
    return r is HaVersaoNova ? r.manifesto : null;
  } on Object {
    // Calada: nada de erros nem avisos numa procura que o utilizador não pediu.
    return null;
  }
}
