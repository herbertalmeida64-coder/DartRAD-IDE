// Ajuda ▸ Procurar atualizações… (m6-plataformas-1-3-2): procura (ide/procurar_atualizacoes.dart), diz
// o resultado e, havendo versão nova, mostra o aviso do Setup (atualizacoes_dialog.dart). Com o setup
// descarregado e conferido: guarda a versão aceite, grava tudo (saveAllOrExplain), corre o setup à
// parte e fecha o IDE, para o setup poder substituir os ficheiros.
import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitType;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/atualizacoes.dart';
import '../core/loja.dart';
import '../core/windows_tools.dart';
import '../ide/controller.dart';
import '../ide/atualizacoes_auto.dart';
import '../ide/procurar_atualizacoes.dart';
import '../l10n/ide_l10n.dart';
import 'atualizacoes_dialog.dart';
import 'dialogs.dart';
import 'theme.dart';

/// A versão deste IDE como o manifesto a compara (a do pubspec: versão + build).
final kIdeInstalada = VersaoApp.ler('$kIdeVersion+$kIdeBuild');

/// Procura com o que se guardou (a maior versão já aceite).
typedef Procurador = Future<ResultadoProcura> Function(VersaoApp? maiorAceite);

/// Mostra o aviso da versão nova e devolve o setup conferido (ou null).
typedef AvisoAtualizacao = Future<SetupVerificado?> Function(BuildContext context, Manifesto m, VersaoApp instalada);

/// Corre o setup e fecha o IDE.
typedef CorrerSetup = Future<void> Function(SetupVerificado setup);

/// Confere o ficheiro com o manifesto (tamanho e SHA-256), lido do disco.
typedef ConferirSetup = Future<(SetupVerificado?, String?)> Function(File ficheiro, Manifesto m);

/// O [conferirSetup] do núcleo, chamado outra vez mesmo antes de correr: entre o aviso e o fim da
/// gravação o utilizador pode demorar, e o ficheiro em %TEMP% pode ter sido trocado.
Future<(SetupVerificado?, String?)> conferirSetupAntesDeCorrer(File ficheiro, Manifesto m) =>
    conferirSetup(ficheiro, m);

Future<ResultadoProcura> _procurarNoSite(VersaoApp? maiorAceite) =>
    procurarAtualizacao(instalada: kIdeInstalada, agora: DateTime.now().toUtc(), maiorAceite: maiorAceite);

Future<SetupVerificado?> _avisar(BuildContext context, Manifesto m, VersaoApp instalada) =>
    showAtualizacaoDialog(context, m, instalada);

Future<void> _correrEFechar(SetupVerificado setup) async {
  await startProcess(setup.ficheiro.path, const [], mode: ProcessStartMode.detached);
  // Já se gravou tudo: o pedido de saída (o _onExit do main.dart) não volta a perguntar, e para a app
  // em execução e o servidor do assistente antes de o IDE fechar.
  await ServicesBinding.instance.exitApplication(AppExitType.cancelable);
}

/// O item do menu Ajuda. Os parâmetros com omissão são para os testes.
Future<void> procurarAtualizacoesNoMenu(
  BuildContext context,
  StudioController ctl, {
  Procurador procurar = _procurarNoSite,
  EstadoAtualizacoes? estado,
  AvisoAtualizacao avisar = _avisar,
  CorrerSetup correr = _correrEFechar,
  ConferirSetup conferir = conferirSetupAntesDeCorrer,
}) async {
  // A build da Store não procura atualizações próprias (lib/core/loja.dart).
  if (!kAtualizacoesProprias) return;
  final est = estado ?? EstadoAtualizacoes.ler();
  final resultado = await procurar(est.maiorAceite);
  if (!context.mounted) return;
  switch (resultado) {
    case SemChave():
      await _mensagem(context, tr('As atualizações automáticas ainda não estão ligadas nesta versão. As versões '
          'novas estão em vbcsoftsuite.com.'));
    case EmDia():
      await _mensagem(context, trf('Tens a versão mais recente ({0}).', [kIdeVersion]));
    case ProcuraFalhou(:final motivo, :final args):
      // (um motivo sem valores pode vir já preenchido de uma HttpException: o trLinha casa-o pelo modelo)
      final texto = args.isEmpty ? trLinha(motivo) : trf(motivo, args);
      await _mensagem(context, trf('Não foi possível procurar atualizações: {0}', [texto]), erro: true);
    case HaVersaoNova(:final manifesto):
      await tratarVersaoNova(context, ctl, manifesto,
          estado: est, avisar: avisar, correr: correr, conferir: conferir);
  }
}

/// O que se faz com uma versão nova que conferiu (a procura do menu e o aviso da procura automática
/// acabam aqui): mostra o aviso do Setup e, só se o utilizador aceitar, descarrega, confere e corre.
Future<void> tratarVersaoNova(
  BuildContext context,
  StudioController ctl,
  Manifesto manifesto, {
  EstadoAtualizacoes? estado,
  AvisoAtualizacao avisar = _avisar,
  CorrerSetup correr = _correrEFechar,
  ConferirSetup conferir = conferirSetupAntesDeCorrer,
}) async {
  final est = estado ?? EstadoAtualizacoes.ler();
  final setup = await avisar(context, manifesto, kIdeInstalada);
  if (setup == null || !context.mounted) return;
  if (!est.aceitar(manifesto.versao)) {
    ctl.log(tr('Não foi possível guardar a versão aceite em atualizacoes.json.'), MsgKind.warning);
  }
  // Como ao sair: grava o que houver por gravar; se não se gravar tudo, não se sai nem se corre.
  if (ctl.anyDirty && !await saveAllOrExplain(context, ctl)) return;
  // Outra vez, mesmo antes de correr: o que corre é o que se confere agora, não o de há pouco.
  final (verificado, motivo) = await conferir(setup.ficheiro, setup.manifesto);
  if (verificado == null) {
    if (context.mounted) {
      await _mensagem(context, trf('O setup não foi corrido: {0}', [motivo ?? '']), erro: true);
    }
    return;
  }
  try {
    await correr(verificado);
  } on ProcessException catch (e) {
    if (context.mounted) {
      await _mensagem(context, trf('Não foi possível correr o setup: {0}', [e.message]), erro: true);
    }
  }
}

/// A procura automática ao arrancar o IDE (se a definição estiver ligada e passou um dia desde a última):
/// em segundo plano, calada se não houver nada, se falhar ou sem chave pública. Havendo versão nova, só
/// um aviso discreto (barra em baixo) com «Ver», que abre o aviso do Setup; nada se descarrega sem o
/// utilizador aceitar. Os parâmetros com omissão são para os testes.
Future<void> procurarAtualizacoesAoArrancar(
  BuildContext context,
  StudioController ctl, {
  EstadoAtualizacoes? estado,
  DateTime Function() agora = _agoraUtc,
  Procurador procurar = _procurarNoSite,
  List<int> chave = kChavePublicaAtualizacoes,
  AvisoAtualizacao avisar = _avisar,
  CorrerSetup correr = _correrEFechar,
  ConferirSetup conferir = conferirSetupAntesDeCorrer,
}) async {
  // A build da Store não procura atualizações próprias (lib/core/loja.dart).
  if (!kAtualizacoesProprias) return;
  final est = estado ?? EstadoAtualizacoes.ler();
  final m = await procuraAutomatica(
    ligada: ctl.settings.atualizacoesAutomaticas,
    estado: est,
    agora: agora(),
    chave: chave,
    procurar: procurar,
  );
  if (m == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.showSnackBar(SnackBar(
    key: const ValueKey('atualizacoes-aviso-discreto'),
    duration: const Duration(seconds: 15),
    content: Text(trf('Há uma versão nova do DartRAD IDE: {0}.', ['${m.versao}'])),
    action: SnackBarAction(
      label: tr('Ver'),
      onPressed: () {
        if (!context.mounted) return;
        unawaited(tratarVersaoNova(context, ctl, m, estado: est, avisar: avisar, correr: correr, conferir: conferir));
      },
    ),
  ));
}

DateTime _agoraUtc() => DateTime.now().toUtc();

Future<void> _mensagem(BuildContext context, String texto, {bool erro = false}) => showIdeDialog<void>(
      context,
      (c) => AlertDialog(
        key: const ValueKey('atualizacoes-resultado'),
        icon: Icon(erro ? Icons.error_outline : Icons.system_update_alt, size: 28, color: IdeColors.of(c).accent),
        title: Text(tr('Procurar atualizações')),
        content: SizedBox(width: 360, child: Text(texto)),
        actions: [FilledButton(autofocus: true, onPressed: () => Navigator.pop(c), child: Text(tr('OK')))],
      ),
    );
