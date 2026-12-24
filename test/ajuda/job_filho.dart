// Ajuda do job_kill_test (não é um teste): faz de IDE. Arranca um processo longo, mete-o no job que
// mata tudo quando o "IDE" fecha, escreve o pid e sai.
import 'dart:io';

import 'package:dartrad_studio/core/job_kill.dart';

Future<void> main() async {
  final p = await Process.start('ping', ['-n', '120', '127.0.0.1']);
  stdout.writeln('${p.pid} ${killWithIde(p.pid)}');
  await stdout.flush();
  exit(0);
}
