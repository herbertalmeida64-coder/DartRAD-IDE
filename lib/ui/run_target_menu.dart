// O alvo do F9 na interface: a lista ao lado do Executar (Clássico), as entradas do menu Executar e
// o menu dos telemóveis no Moderno. A lista dos dispositivos pede-se ao Flutter quando se abre.
import 'package:flutter/material.dart';

import '../core/run_target.dart';
import '../ide/controller.dart';
import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// O ícone de um tipo de dispositivo.
IconData runDeviceIcon(RunDevice d) => switch (d.kind) {
  'windows' => Icons.desktop_windows_outlined,
  'web' => Icons.language,
  'android' => Icons.phone_android,
  'ios' => Icons.phone_iphone,
  'linux' || 'macos' => Icons.computer,
  _ => Icons.devices_other,
};

/// O nome a mostrar ("Pixel 7 (emulador)").
String runDeviceLabel(RunDevice d) => d.emulator ? trf('{0} (emulador)', [d.name]) : d.name;

/// As entradas de menu para escolher o alvo, com ✓ no atual, e "Procurar dispositivos". [only]
/// filtra (no Moderno, só os telemóveis).
List<Widget> runTargetMenuItems(StudioController ctl, {bool Function(RunDevice d)? only}) {
  final has = ctl.project != null;
  final current = ctl.runTarget;
  final list = [
    for (final d in ctl.runDevices)
      if (only == null || only(d)) d,
  ];
  return [
    for (final d in list)
      MenuItemButton(
        key: ValueKey('run-target-${d.id}'),
        onPressed: has ? () => ctl.setRunDevice(d.id) : null,
        leadingIcon: Icon(runDeviceIcon(d), size: IdeDims.icon),
        trailingIcon: d == current ? Icon(Icons.check, size: IdeDims.icon) : null,
        child: Text(runDeviceLabel(d)),
      ),
    if (list.isEmpty)
      MenuItemButton(
        onPressed: null,
        child: Text(ctl.devicesLoading ? tr('A procurar…') : tr('Nenhum telemóvel ou emulador ligado')),
      ),
    const Divider(height: 9),
    MenuItemButton(
      key: const ValueKey('run-target-refresh'),
      onPressed: ctl.devicesLoading ? null : ctl.refreshDevices,
      leadingIcon: Icon(Icons.refresh, size: IdeDims.icon),
      child: Text(ctl.devicesLoading ? tr('A procurar…') : tr('Procurar dispositivos')),
    ),
  ];
}

/// A lista do alvo ao lado do Executar (Clássico): ícone e nome do alvo; ao abrir, procura os
/// dispositivos.
class RunTargetButton extends StatelessWidget {
  const RunTargetButton({super.key, required this.ctl});
  final StudioController ctl;

  @override
  Widget build(BuildContext context) {
    final c = IdeColors.of(context);
    final t = ctl.runTarget;
    // Numa janela estreita, só o ícone (o nome fica na dica): a paleta precisa do espaço.
    final compact = MediaQuery.sizeOf(context).width < 1200;
    return MenuAnchor(
      onOpen: () {
        if (ctl.runDevices.length <= kFixedDevices.length) ctl.refreshDevices();
      },
      menuChildren: runTargetMenuItems(ctl),
      builder: (context, menu, _) => Tooltip(
        message: compact ? '${tr('Onde o F9 corre a app')}: ${runDeviceLabel(t)}' : tr('Onde o F9 corre a app'),
        child: InkWell(
          key: const ValueKey('run-target'),
          onTap: ctl.project == null ? null : () => menu.isOpen ? menu.close() : menu.open(),
          borderRadius: BorderRadius.circular(IdeDims.radius),
          child: Container(
            height: IdeDims.toolButton,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              border: Border.all(color: c.border),
              borderRadius: BorderRadius.circular(IdeDims.radius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(runDeviceIcon(t), size: IdeDims.icon, color: ctl.project == null ? c.textFaint : c.icon),
                if (!compact) ...[
                  const SizedBox(width: 4),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      runDeviceLabel(t),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: IdeDims.font, color: ctl.project == null ? c.textFaint : c.text),
                    ),
                  ),
                ],
                Icon(Icons.arrow_drop_down, size: IdeDims.icon, color: c.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
