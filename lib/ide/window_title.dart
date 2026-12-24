// Título da janela do IDE: "Projeto - DartRAD IDE", com `*` a seguir ao nome quando há
// alterações por gravar. Na barra de tarefas vê-se que projeto está aberto.
import 'package:flutter/foundation.dart';

import '../runtime/dartrad_window.dart';
import 'controller.dart';

const ideAppName = 'DartRAD IDE';

/// O título para o estado atual do IDE.
String ideWindowTitle(StudioController ctl) {
  final p = ctl.project;
  if (p == null) return ideAppName;
  return '${p.name}${ctl.anyDirty ? '*' : ''} - $ideAppName';
}

/// Mantém o título da janela a par do projeto aberto e das alterações por gravar. Ouve o
/// controlador e o código de cada formulário aberto (escrever no editor não avisa o
/// controlador). Só manda o título ao sistema quando muda.
class IdeWindowTitle {
  IdeWindowTitle(this.ctl, {void Function(String title)? apply}) : _apply = apply ?? radApplyWindowTitle {
    ctl.addListener(_sync);
    _sync();
  }

  final StudioController ctl;
  final void Function(String title) _apply;
  final Set<Listenable> _codes = {};
  String? _shown;

  void _sync() {
    final now = {for (final d in ctl.docs) d.code as Listenable};
    for (final c in _codes.difference(now)) {
      c.removeListener(_update);
    }
    for (final c in now.difference(_codes)) {
      c.addListener(_update);
    }
    _codes
      ..clear()
      ..addAll(now);
    _update();
  }

  void _update() {
    final t = ideWindowTitle(ctl);
    if (t == _shown) return;
    _shown = t;
    _apply(t);
  }

  void dispose() {
    ctl.removeListener(_sync);
    for (final c in _codes) {
      c.removeListener(_update);
    }
    _codes.clear();
  }
}
