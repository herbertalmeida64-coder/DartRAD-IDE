// Uma cache do analisador só para um teste com o servidor de linguagem VERDADEIRO: o servidor não escreve
// na cache verdadeira (<LOCALAPPDATA>\.dartServer, a que o isolamento do APPDATA mantém para o banco ser
// rápido). Nota da Segurança, 09/12: o plugin falso do confianca_real_test deixava lá o .plugin_manager.
import 'dart:io';

import 'package:dartrad_studio/core/lsp_cliente.dart' show ProcessStarter;
import 'package:dartrad_studio/core/windows_tools.dart' show startProcess;
import 'package:flutter_test/flutter_test.dart';

/// Uma pasta temporária para a cache do analisador, apagada no fim do teste.
Directory temporaryAnalyzerCache() {
  final dir = Directory.systemTemp.createTempSync('dartrad_dartserver_');
  addTearDown(() {
    try {
      dir.deleteSync(recursive: true);
    } on FileSystemException {
      // o servidor ainda a segurar um ficheiro: fica no TEMP
    }
  });
  return dir;
}

/// Lança os processos com a ANALYZER_STATE_LOCATION_OVERRIDE em [cacheDir] (o resto do ambiente herda-se).
ProcessStarter starterWithAnalyzerCache(String cacheDir) =>
    (executable, arguments, {workingDirectory}) => startProcess(
      executable,
      arguments,
      workingDirectory: workingDirectory,
      environment: {'ANALYZER_STATE_LOCATION_OVERRIDE': cacheDir},
    );
