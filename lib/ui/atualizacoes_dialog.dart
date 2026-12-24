// Há uma versão nova (m6-plataformas-1-3-2, parte 2b): o aviso com as novidades; a descarga só começa
// quando o utilizador clica em "Aceitar e descarregar"; o setup descarregado é conferido (tamanho e
// SHA-256 do manifesto assinado) e só então sai do diálogo, como SetupVerificado, para ser corrido.
// Quem chama: o ponto de entrada no menu (Ajuda), a pôr pelo Produto.
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/atualizacoes.dart';
import '../core/atualizacoes_descarga.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// Descarrega o setup do manifesto e devolve o ficheiro gravado; [progresso] recebe os bytes recebidos.
typedef Descarregador = Future<File> Function(Manifesto m, void Function(int recebidos) progresso);

Future<File> _descarregarDoSite(Manifesto m, void Function(int) progresso) =>
    descarregarSetup(m.url, m.nomeFicheiro, m.tamanho, progresso);

/// Mostra o aviso de [m] (mais novo do que [instalada]). Devolve o setup conferido, ou null se o
/// utilizador não aceitar ou a descarga não conferir.
Future<SetupVerificado?> showAtualizacaoDialog(
  BuildContext context,
  Manifesto m,
  VersaoApp instalada, {
  Descarregador descarregar = _descarregarDoSite,
}) =>
    showIdeDialog<SetupVerificado>(context, (c) => AtualizacaoDialog(manifesto: m, instalada: instalada, descarregar: descarregar));

enum _Fase { aviso, aDescarregar, aConferir, erro }

class AtualizacaoDialog extends StatefulWidget {
  const AtualizacaoDialog({super.key, required this.manifesto, required this.instalada, required this.descarregar});
  final Manifesto manifesto;
  final VersaoApp instalada;
  final Descarregador descarregar;

  @override
  State<AtualizacaoDialog> createState() => _AtualizacaoDialogState();
}

class _AtualizacaoDialogState extends State<AtualizacaoDialog> {
  var _fase = _Fase.aviso;
  var _recebidos = 0;
  var _motivo = '';

  Manifesto get _m => widget.manifesto;
  String _mb(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);

  Future<void> _aceitar() async {
    setState(() => _fase = _Fase.aDescarregar);
    File? ficheiro;
    try {
      ficheiro = await widget.descarregar(_m, (n) {
        if (mounted) setState(() => _recebidos = n);
      });
      if (!mounted) return;
      setState(() => _fase = _Fase.aConferir);
      final (ok, motivo) = await conferirSetup(ficheiro, _m);
      if (!mounted) return;
      if (ok != null) {
        Navigator.pop(context, ok);
        return;
      }
      _falhou(tr(motivo ?? ''), ficheiro);
    } on DescargaFalhada catch (e) {
      _falhou(trf(e.motivo, e.args), ficheiro);
    } on IOException catch (e) {
      _falhou('$e', ficheiro);
    }
  }

  /// Mostra o motivo e apaga o que se descarregou: um setup que não conferiu nunca fica para trás.
  void _falhou(String motivo, File? ficheiro) {
    try {
      if (ficheiro != null && ficheiro.existsSync()) ficheiro.deleteSync();
    } on FileSystemException {
      // O motivo da recusa é o que importa mostrar; o ficheiro fica na pasta temporária.
    }
    if (mounted) {
      setState(() {
        _fase = _Fase.erro;
        _motivo = motivo;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final erro = _fase == _Fase.erro;
    return AlertDialog(
      icon: Icon(erro ? Icons.error_outline : Icons.system_update_alt, size: 28),
      title: Text(erro ? tr('A atualização não foi feita') : tr('Há uma versão nova do DartRAD IDE')),
      content: SizedBox(width: 460, child: _conteudo(erro)),
      actions: _botoes(erro),
    );
  }

  Widget _conteudo(bool erro) {
    if (erro) return SelectableText(trf('Motivo: {0}', [_motivo]));
    final notas = _m.notas(ideLanguage.value);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(trf('Versão instalada: {0}. Versão nova: {1}.', [widget.instalada, _m.versao])),
        if (notas.isNotEmpty) ...[
          const SizedBox(height: IdeDims.gap12),
          Text(tr('Novidades'), style: const TextStyle(fontWeight: FontWeight.bold)),
          // Texto simples: sem formatação nem ligações, mesmo vindo de um manifesto assinado.
          Text(notas),
        ],
        const SizedBox(height: IdeDims.gap12),
        switch (_fase) {
          _Fase.aviso => IdeNote(trf(
              'A descarga ({0} MB) só começa se aceitares. Antes de correr, o setup é conferido com o manifesto assinado (tamanho e SHA-256).',
              [_mb(_m.tamanho)],
            )),
          _Fase.aDescarregar => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              LinearProgressIndicator(value: _m.tamanho == 0 ? null : _recebidos / _m.tamanho),
              const SizedBox(height: 6),
              Text(trf('A descarregar… {0} de {1} MB', [_mb(_recebidos), _mb(_m.tamanho)])),
            ]),
          _Fase.aConferir => Text(tr('A conferir o setup…')),
          _Fase.erro => const SizedBox.shrink(),
        },
      ],
    );
  }

  List<Widget> _botoes(bool erro) {
    if (erro) return [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Fechar')))];
    if (_fase != _Fase.aviso) return const [];
    return [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Agora não'))),
      FilledButton.icon(
        onPressed: _aceitar,
        icon: const Icon(Icons.download, size: 18),
        label: Text(tr('Aceitar e descarregar')),
      ),
    ];
  }
}
