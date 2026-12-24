// m5-ide-1-3-70: o IDE avisa ao arrancar (e ao voltar ao primeiro plano) quando faltam ou estão incompletas as
// ferramentas de C++ do Visual Studio, e uma só vez quando passam a estar prontas. Lê a mesma deteção do
// «Preparar o ambiente…» (só leitura), fora da linha da interface. O aviso é uma linha de texto simples: nada do que
// vem do sistema (caminhos, nomes de componentes em falta) entra nela, e não há botão que instale ou corra algo.
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/material.dart';

import '../core/ambiente.dart';
import '../core/environment_check.dart' show WindowsEnvironmentFiles;
import '../l10n/ide_l10n.dart';
import 'theme.dart';

enum CppNotice { none, missing, incomplete, ready }

/// A deteção do computador numa isolate própria: a interface não espera por ficheiros nem pelo registo. Fora do
/// Windows não há nada a ler e devolve uma lista vazia.
Future<List<ItemAmbiente>> readEnvironmentInBackground() =>
    Platform.isWindows ? Isolate.run(() => AmbienteDetecao.verificar(const WindowsEnvironmentFiles())) : Future.value(const []);

/// Guarda o estado do C++ entre leituras e decide o aviso: em falta ou incompleto avisa; se estava assim e passa a
/// pronto, anuncia «prontas» uma vez ([dismiss] fecha-o); se esteve pronto desde a primeira leitura, nunca diz nada.
class CppToolsWatcher extends ChangeNotifier {
  CppToolsWatcher(this._read);

  final Future<List<ItemAmbiente>> Function() _read;

  CppNotice _notice = CppNotice.none;
  bool _wasNotReady = false;
  Future<void>? _running;
  bool _disposed = false;

  CppNotice get notice => _notice;

  /// Lê a deteção. Uma leitura em curso serve quem a pede ao mesmo tempo; uma leitura que falha não avisa de nada.
  Future<void> refresh() => _running ??= _refresh().whenComplete(() => _running = null);

  Future<void> _refresh() async {
    final List<ItemAmbiente> items;
    try {
      items = await _read();
    } catch (_) {
      return;
    }
    final cpp = items.where((i) => i.tool == DevTool.cpp).firstOrNull;
    final next = switch (cpp?.estado) {
      EstadoAmbiente.ok || EstadoAmbiente.antigo => _wasNotReady ? CppNotice.ready : CppNotice.none,
      EstadoAmbiente.incompleto => CppNotice.incomplete,
      _ => CppNotice.missing,
    };
    if (next == CppNotice.missing || next == CppNotice.incomplete) _wasNotReady = true;
    if (next == CppNotice.ready) _wasNotReady = false;
    // O «prontas» fica à vista até se fechar: uma leitura seguinte, ainda pronta, não o tira nem o repete.
    _set(_notice == CppNotice.ready && next == CppNotice.none ? CppNotice.ready : next);
  }

  /// Fecha o aviso «prontas» (ou qualquer outro) até a próxima mudança.
  void dismiss() => _set(CppNotice.none);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _set(CppNotice value) {
    // Uma leitura que acaba depois de a janela fechar não mexe em nada.
    if (_disposed || value == _notice) return;
    _notice = value;
    notifyListeners();
  }
}

/// Abaixo desta largura a ligação passa para uma segunda linha.
const double _narrowBelow = 480;

/// A linha do aviso, por baixo da barra de menus. Não ocupa nada sem aviso.
class CppToolsNotice extends StatelessWidget {
  const CppToolsNotice({super.key, required this.watcher, required this.onOpen});

  final CppToolsWatcher watcher;

  /// Abre Ferramentas ▸ Preparar o ambiente….
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: watcher,
        builder: (context, _) {
          final notice = watcher.notice;
          if (notice == CppNotice.none) return const SizedBox.shrink();
          final col = IdeColors.of(context);
          final ready = notice == CppNotice.ready;
          final text = switch (notice) {
            CppNotice.missing => tr('Faltam as ferramentas de C++ para compilar para Windows.'),
            CppNotice.incomplete => tr('As ferramentas de C++ estão incompletas.'),
            _ => tr('As ferramentas de C++ estão prontas'),
          };
          return Container(
            key: const ValueKey('aviso-cpp'),
            padding: const EdgeInsets.symmetric(horizontal: IdeDims.gap8),
            decoration: BoxDecoration(color: col.header, border: Border(bottom: BorderSide(color: col.border))),
            child: LayoutBuilder(builder: (context, box) {
              final narrow = box.maxWidth < _narrowBelow;
              final icon = Icon(ready ? Icons.check_circle_outline : Icons.warning_amber_outlined,
                  size: 16, color: ready ? Colors.green.shade700 : Colors.orange.shade800);
              final message = Text(text, style: TextStyle(fontSize: IdeDims.font, color: col.text));
              final link = TextButton(onPressed: onOpen, child: Text(tr('Preparar o ambiente…')));
              final close = IconButton(
                key: const ValueKey('aviso-cpp-fechar'),
                tooltip: tr('Fechar'),
                iconSize: 16,
                visualDensity: VisualDensity.compact,
                onPressed: watcher.dismiss,
                icon: const Icon(Icons.close),
              );
              if (narrow) {
                // Em ecrãs pequenos a ligação passa para uma segunda linha, inteira e legível; o X fica na primeira.
                return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(padding: const EdgeInsets.only(top: IdeDims.gap8), child: icon),
                  const SizedBox(width: IdeDims.gap8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Padding(padding: const EdgeInsets.only(top: IdeDims.gap8), child: message),
                      if (!ready) Align(alignment: Alignment.centerLeft, child: link),
                    ]),
                  ),
                  close,
                ]);
              }
              return Row(children: [
                icon,
                const SizedBox(width: IdeDims.gap8),
                // O texto cede (elipse) para a ligação e o X ficarem sempre à vista.
                Expanded(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: message.style)),
                if (!ready) link,
                close,
              ]);
            }),
          );
        },
      );
}
