// m5-ide-1-1-1: o aviso ao abrir quando não há Flutter SDK (o IDE da Store não o leva; o setup do site
// também pode ficar sem ele). A mesma caixa do «Falta o dart.exe», com a escolha do flutter.bat e o
// guia de instalação em todas as builds. Não volta depois de um flutter.bat que exista.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../l10n/ide_l10n.dart';
import 'theme.dart';

/// A ligação mostrada e aberta é sempre a mesma, independentemente do caminho do SDK.
final flutterSiteUri = Uri.parse('https://docs.flutter.dev/install');

/// O aviso a mostrar ao abrir quando [flutterCmd] (o que o FlutterTool.detect devolveu) não é um
/// flutter.bat que exista; null se existe. O detect devolve só «flutter.bat», sem pasta, quando não
/// achou nenhum.
String? missingFlutterWarning(String flutterCmd) {
  if (flutterCmd.isNotEmpty && p.isAbsolute(flutterCmd) && File(flutterCmd).existsSync()) return null;
  return tr('O DartRAD IDE precisa do Flutter SDK para criar, executar e compilar apps. '
      'Se já o instalaste, escolhe o flutter.bat na pasta bin do Flutter. Se ainda não o tens, segue o guia de instalação.');
}

/// Ao abrir: sem Flutter, uma linha nas Mensagens ([log]) e a caixa `missing-flutter`. «Escolher
/// o flutter.bat…» fecha a caixa e corre [choose]. A ligação abre o guia sem fechar a caixa.
/// Devolve se avisou.
Future<bool> warnMissingFlutter(
  BuildContext context, {
  required String flutterCmd,
  required void Function(String) log,
  required Future<void> Function() choose,
  required Future<void> Function(Uri) openSite,
}) async {
  final w = missingFlutterWarning(flutterCmd);
  if (w == null) return false;
  log(w);
  if (!context.mounted) return true;
  await showIdeDialog<void>(
    context,
    (c) => AlertDialog(
      key: const ValueKey('missing-flutter'),
      title: Text(tr('Falta o Flutter SDK')),
      scrollable: true,
      content: SizedBox(
        width: 520,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(w),
            TextButton(
              key: const ValueKey('missing-flutter-site'),
              onPressed: () => unawaited(openSite(flutterSiteUri)),
              child: Text(flutterSiteUri.toString(), style: const TextStyle(decoration: TextDecoration.underline)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('missing-flutter-choose'),
          onPressed: () {
            Navigator.pop(c);
            unawaited(choose());
          },
          child: Text(tr('Escolher o flutter.bat…')),
        ),
        TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('OK'))),
      ],
    ),
  );
  return true;
}
