// Arranca a ponte do LaLa para as capturas do site, só com um perfil de demonstração (11/12, ordem do Líder):
//   dart run tool/ponte_captura.dart [--jarvis <pasta do Jarvis>]
// com OPENJARVIS_HOME numa pasta nova LaLa\Demo-… (fora do perfil do utilizador, sem o nome dele no caminho e
// só com o config.toml) e com a porta 8765 livre. O perfil verdadeiro traz a memória do utilizador: em 11/12 uma resposta
// trouxe o nome dele. Sem isso, recusa e não arranca nada. Escreve o PID da ponte (para a parar no fim).
// O IDE da captura corre com o MESMO OPENJARVIS_HOME (lê de lá o token da ponte).
import 'dart:io';

import 'package:dartrad_studio/core/perfil_lala_captura.dart';
import 'package:path/path.dart' as p;

/// A porta da ponte do LaLa.
const portaPonte = 8765;

/// Se já há alguma coisa a escutar na porta da ponte (podia ser uma ponte com o perfil verdadeiro: o IDE falaria
/// com ela).
Future<bool> portaPonteOcupada() async {
  try {
    final s = await Socket.connect(InternetAddress.loopbackIPv4, portaPonte, timeout: const Duration(seconds: 1));
    s.destroy();
    return true;
  } on SocketException {
    return false;
  }
}

/// Confere o perfil e a porta e, se servirem, arranca a ponte ([arrancar] devolve o PID). 0 se arrancou; 2 se
/// recusou.
Future<int> arrancarPonteCaptura(
  Map<String, String> env, {
  required Future<int> Function(Map<String, String> env) arrancar,
  Future<bool> Function() portaOcupada = portaPonteOcupada,
  void Function(String linha) escrever = print,
}) async {
  final motivo = motivoPerfilLalaRecusado(env);
  if (motivo != null) {
    escrever('RECUSADO: $motivo');
    return 2;
  }
  if (await portaOcupada()) {
    escrever('RECUSADO: a porta $portaPonte já está ocupada (outra ponte do LaLa?). Para-a antes, pelo PID.');
    return 2;
  }
  final pid = await arrancar(env);
  escrever('ponte arrancada, PID $pid, OPENJARVIS_HOME=${env['OPENJARVIS_HOME']}');
  return 0;
}

Future<void> main(List<String> args) async {
  final i = args.indexOf('--jarvis');
  final jarvis = i >= 0 && i + 1 < args.length ? args[i + 1] : r'C:\Projetos\Jarvis';
  exitCode = await arrancarPonteCaptura(
    Platform.environment,
    arrancar: (env) async {
      final proc = await Process.start(
        p.join(jarvis, 'OpenJarvis', '.venv', 'Scripts', 'python.exe'),
        [p.join(jarvis, 'ponte', 'jarvis_ponte.py')],
        environment: env,
        mode: ProcessStartMode.detached,
      );
      return proc.pid;
    },
  );
}
