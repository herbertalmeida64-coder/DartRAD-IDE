// O PAINEL DEPURAÇÃO (m5-ide-1-2-1, fatia 1): por cima das Mensagens enquanto há uma sessão. O
// estado, os botões (continuar, passos, parar), a pilha de chamadas e as variáveis locais. As
// variáveis são dados: só texto (já cortado pelo cliente), nunca se avaliam nem vão para as
// Mensagens; os filhos pedem-se um nível de cada vez.
import 'package:flutter/material.dart';

import '../core/dap_cliente.dart';
import '../ide/controller.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

class DebugView extends StatefulWidget {
  const DebugView({super.key, required this.ctl});
  final StudioController ctl;

  @override
  State<DebugView> createState() => _DebugViewState();
}

class _DebugViewState extends State<DebugView> {
  /// Os filhos já pedidos, por referência da variável.
  /// Valem só para uma paragem (o adaptador volta a usar as referências): limpam-se quando a pilha muda.
  final _children = <int, List<DebugVariable>>{};
  Object? _childrenOf;

  @override
  Widget build(BuildContext context) {
    final dbg = widget.ctl.debugger;
    if (dbg == null || !dbg.active) {
      _children.clear();
      return const SizedBox.shrink();
    }
    if (!identical(_childrenOf, dbg.frames)) {
      _childrenOf = dbg.frames;
      _children.clear();
    }
    final c = IdeColors.of(context);
    final mono = TextStyle(fontFamily: IdeDims.monoFont, fontSize: IdeDims.font, color: c.text);
    final paused = dbg.state == DebugState.paused;
    Widget button(String key, IconData icon, String tip, VoidCallback? onTap) =>
        DebugButton(id: key, icon: icon, tip: tip, onTap: onTap);
    final state = switch (dbg.state) {
      DebugState.starting => tr('A arrancar…'),
      DebugState.running => tr('A correr'),
      DebugState.paused => tr('Parada'),
      DebugState.off => '',
    };
    final rows = <Widget>[for (final v in dbg.locals) ..._variable(v, 0, mono, c)];
    return Container(
      key: const ValueKey('debug-view'),
      color: c.surfaceAlt,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SizedBox(width: 6),
              Icon(Icons.bug_report_outlined, size: 14, color: c.textMuted),
              const SizedBox(width: 4),
              Text('${tr('Depuração')}: $state', style: mono),
              const Spacer(),
              button(
                'debug-continue',
                Icons.play_arrow,
                tr('Continuar (Shift+F9)'),
                paused ? widget.ctl.debugResume : null,
              ),
              button(
                'debug-step-over',
                Icons.redo,
                tr('Passo por cima (F8)'),
                paused ? widget.ctl.debugStepOver : null,
              ),
              button('debug-step-in', Icons.south_east, tr('Entrar (F7)'), paused ? widget.ctl.debugStepIn : null),
              button(
                'debug-step-out',
                Icons.north_west,
                tr('Sair (Shift+F8)'),
                paused ? widget.ctl.debugStepOut : null,
              ),
              button('debug-stop', Icons.stop, tr('Parar (Ctrl+F2)'), widget.ctl.debugStop),
              const SizedBox(width: 6),
            ],
          ),
          // A pilha e as variáveis encolhem (o painel das Mensagens pode ter só ~120 px: 08/12, "BOTTOM
          // OVERFLOWED BY 93 PIXELS"); os botões ficam sempre à vista.
          if (paused)
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 160),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: ListView(
                        key: const ValueKey('debug-stack'),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        children: [
                          for (final f in dbg.frames)
                            Text(
                              '${f.name}  ${f.path == null ? '' : '${widget.ctl.relPath(f.path!)}:${f.line}'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: mono,
                            ),
                        ],
                      ),
                    ),
                    Container(width: 1, color: c.line),
                    Expanded(
                      child: ListView(
                        key: const ValueKey('debug-variables'),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        children: rows,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Divider(height: 1, color: c.border),
        ],
      ),
    );
  }

  /// Uma variável (e os filhos já abertos), recuada [depth] níveis.
  List<Widget> _variable(DebugVariable v, int depth, TextStyle mono, IdeColors c) {
    final open = _children[v.reference];
    return [
      InkWell(
        onTap: v.reference <= 0
            ? null
            : () async {
                if (open != null) {
                  setState(() => _children.remove(v.reference));
                  return;
                }
                final kids = await widget.ctl.debugger?.childrenOf(v) ?? const <DebugVariable>[];
                if (mounted) setState(() => _children[v.reference] = kids);
              },
        child: Padding(
          padding: EdgeInsets.only(left: 12.0 * depth),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: v.reference > 0 ? (open == null ? '▸ ' : '▾ ') : '  '),
                TextSpan(
                  text: v.name,
                  style: mono.copyWith(fontWeight: FontWeight.w600),
                ),
                TextSpan(text: ' = ${v.value}'),
                if (v.type.isNotEmpty)
                  TextSpan(
                    text: '  ${v.type}',
                    style: mono.copyWith(color: c.textMuted),
                  ),
              ],
            ),
            style: mono,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      if (open != null && depth < 6)
        for (final k in open) ..._variable(k, depth + 1, mono, c),
    ];
  }
}

/// Um botão do painel do depurador: pelo menos 32 × 32 px (alvo de clique) e com o nome para o leitor de
/// ecrã (o texto da dica).
class DebugButton extends StatelessWidget {
  const DebugButton({super.key, required this.id, required this.icon, required this.tip, this.onTap});
  final String id;
  final IconData icon;
  final String tip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: tip,
      excludeSemantics: true,
      child: Tooltip(
        message: tip,
        child: InkWell(
          key: ValueKey(id),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            child: Center(child: Icon(icon, size: 16, color: onTap == null ? c.textMuted : c.text)),
          ),
        ),
      ),
    );
  }
}
