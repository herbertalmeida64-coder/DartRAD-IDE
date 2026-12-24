// Prova com o Flutter real (candidata 1.0.0+14, pasta atual): o pub get, o doctor, o flutter
// devices, o build e o run continuam a funcionar com o ambiente novo do lançador
// (NoDefaultCurrentDirectoryInExePath), e uma pasta de projeto "de fora" com where, taskkill,
// powershell, cmd, git, hostname e dart falsos não deixa marcas.
//
//   dart run tool/provar_pasta_atual.dart <pasta-de-um-projeto-DartRAD> [--sem-run]
//
// Copia o projeto (sem build/, .dart_tool/) para uma pasta temporária com espaço e acento, põe lá
// os falsos (.bat que escrevem uma marca), faz dela a pasta atual e corre
// tudo pelo FlutterTool do IDE. O pub get é --offline: nada se descarrega.
// Código de saída: 0 tudo bem e zero marcas; 1 algum passo falhou ou houve marcas.
import 'dart:async';
import 'dart:io';

import 'package:dartrad_studio/core/flutter_tool.dart';
import 'package:path/path.dart' as p;

const _falsos = ['where', 'taskkill', 'powershell', 'cmd', 'git', 'hostname', 'dart'];
const _naoCopiar = {'build', '.dart_tool', '.gradle', 'ephemeral', 'guioes', 'capturas_plataformas'};

Future<void> main(List<String> args) async {
  final pos = args.where((a) => !a.startsWith('--')).toList();
  if (pos.length != 1 || !Directory(pos.single).existsSync()) {
    stderr.writeln('Uso: dart run tool/provar_pasta_atual.dart <pasta-de-um-projeto-DartRAD> [--sem-run]');
    exit(64);
  }
  final base = Directory.systemTemp.createTempSync('pasta_atual_');
  final dir = p.join(base.path, 'Projeto de Fora Olá');
  _copiar(Directory(pos.single), dir);
  final marcas = File(p.join(base.path, 'marcas.txt'));
  // Só .bat que deixam marca: um .exe falso (no PATHEXT vem antes do .bat) esconderia a marca, e o
  // cmd e as ferramentas do Flutter (package:process) também acham os .bat.
  for (final f in _falsos) {
    File(p.join(dir, '$f.bat')).writeAsStringSync('@echo off\r\necho $f>> "${marcas.path}"\r\n');
  }
  Directory.current = dir;
  stdout.writeln('Pasta atual e do projeto: $dir');

  final tool = FlutterTool(FlutterTool.detect(null));
  stdout.writeln('Flutter: ${tool.flutterCmd}');
  final resultados = <String, String>{};
  Future<void> passo(String nome, List<String> a, Duration limite) async {
    final sw = Stopwatch()..start();
    final linhas = <String>[];
    final code = await tool.exec(a, dir, (l, _) => linhas.add(l)).timeout(limite, onTimeout: () => -1);
    resultados[nome] = 'código $code em ${sw.elapsed.inSeconds} s';
    stdout.writeln('$nome: ${resultados[nome]}');
    if (code != 0) stdout.writeln(linhas.skip(linhas.length > 30 ? linhas.length - 30 : 0).join('\n'));
  }

  await passo('pub get --offline', ['pub', 'get', '--offline'], const Duration(minutes: 3));
  await passo('doctor', ['doctor'], const Duration(minutes: 3));
  final sw = Stopwatch()..start();
  final devices = await tool.devices().timeout(const Duration(minutes: 2), onTimeout: () => const []);
  resultados['devices'] = '${devices.map((d) => d.id).join(', ')} em ${sw.elapsed.inSeconds} s';
  stdout.writeln('devices: ${resultados['devices']}');
  await passo('build windows --debug', ['build', 'windows', '--debug', '--no-pub'], const Duration(minutes: 12));
  if (!args.contains('--sem-run')) {
    resultados['run'] = await _run(tool, dir);
    stdout.writeln('run -d windows: ${resultados['run']}');
  }
  final herdada = Platform.environment['NoDefaultCurrentDirectoryInExePath'];
  stdout.writeln('NoDefaultCurrentDirectoryInExePath no ambiente desta prova: ${herdada ?? '(não)'}');

  final deixadas = marcas.existsSync() ? marcas.readAsStringSync().trim() : '';
  stdout.writeln('Marcas dos falsos: ${deixadas.isEmpty ? 'nenhuma' : deixadas.replaceAll(RegExp(r'\s+'), ', ')}');
  final ok = deixadas.isEmpty &&
      resultados.entries.where((e) => e.key != 'devices').every((e) => e.value.startsWith('código 0')) &&
      devices.isNotEmpty;
  stdout.writeln(ok ? 'PASSOU' : 'FALHOU');
  Directory.current = Directory.systemTemp;
  try {
    base.deleteSync(recursive: true);
  } on FileSystemException {
    stdout.writeln('Ficou em ${base.path} (algum ficheiro ainda preso).');
  }
  exit(ok ? 0 : 1);
}

/// flutter run -d windows até a app arrancar, e depois o Parar do IDE.
Future<String> _run(FlutterTool tool, String dir) async {
  final sw = Stopwatch()..start();
  final pronto = Completer<void>();
  final fim = Completer<int>();
  await tool.startRun(dir, 'windows', (l, _) {
    if (l.contains('Flutter run key commands') && !pronto.isCompleted) pronto.complete();
  }, fim.complete);
  try {
    await Future.any([pronto.future, fim.future]).timeout(const Duration(minutes: 8));
  } on TimeoutException {
    await tool.stop();
    return 'código -1 (não arrancou em 8 min)';
  }
  if (fim.isCompleted) return 'código ${await fim.future} (terminou antes de arrancar)';
  final arrancou = sw.elapsed.inSeconds;
  await tool.stop();
  final code = await fim.future.timeout(const Duration(seconds: 30), onTimeout: () => -1);
  // O run parado pelo q termina com 0.
  return 'código $code (arrancou em $arrancou s; parado)';
}

void _copiar(Directory de, String para) {
  Directory(para).createSync(recursive: true);
  for (final e in de.listSync(followLinks: false)) {
    final nome = p.basename(e.path);
    if (e is Directory && !_naoCopiar.contains(nome)) _copiar(e, p.join(para, nome));
    if (e is File) e.copySync(p.join(para, nome));
  }
}
