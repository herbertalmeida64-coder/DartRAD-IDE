// O ganho provável dos TWidgetHost por grupo, para o resumo dos corpora (DECISÃO do Líder: a meta da
// m4-importador-1-1-4 passa a ser por nós). Soma o `ganhoProvavel` do `hostsPorRaiz` em seis grupos:
//  1. fila: o que a cadeia do Importador e o estado reativo atacam;
//  2. estado: as bibliotecas de estado (bloc, provider, get, mobx, riverpod…), fora do SDK do Flutter;
//  3. assincronos: FutureBuilder e StreamBuilder;
//  4. flutter: o resto cujo nome (antes do primeiro ponto) é uma classe pública do SDK do Flutter;
//  5. apps: o resto (widgets das apps ou de pacotes);
//  6. solto: as raízes que não são construtores (`<variável>`…).
// As classes do SDK tiram-se do SDK desta máquina (packages/flutter/lib/src), nunca à mão.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// Os grupos, pela ordem da tabela.
const gruposGanho = ['fila', 'estado', 'assincronos', 'flutter', 'apps', 'solto'];

/// O nome de cada grupo no resumo.md.
const nomesGruposGanho = {
  'fila': 'Fila do Importador (LayoutBuilder, Builder, Stack, AlertDialog, ValueListenableBuilder, '
      'AnimatedBuilder, ListenableBuilder, GridView.builder)',
  'estado': 'Bibliotecas de estado (Bloc, Provider, GetX, MobX, Riverpod…)',
  'assincronos': 'Assíncronos (FutureBuilder, StreamBuilder)',
  'flutter': 'Outros widgets do Flutter',
  'apps': 'Widgets das apps (ou de pacotes)',
  'solto': 'Código solto (variáveis, campos, expressões)',
};

const _fila = {
  'LayoutBuilder',
  'Builder',
  'Stack',
  'AlertDialog',
  'ValueListenableBuilder',
  'AnimatedBuilder',
  'ListenableBuilder',
  'GridView.builder',
};

const _assincronos = {'FutureBuilder', 'StreamBuilder'};

final _estado = RegExp(
  r'^(Bloc|MultiBloc|Store|Obx|GetBuilder|GetX|Consumer|Selector|Provider|MultiProvider|'
  r'ChangeNotifierProvider|ProxyProvider|Riverpod|Observer|ProviderScope|HookConsumer)',
);

final _classe = RegExp(r'^(?:abstract |sealed |base |final |interface )*class\s+([A-Z]\w*)', multiLine: true);

/// O grupo da raiz [chave] de um host, com as classes públicas do SDK do Flutter [sdk].
String grupoDaRaiz(String chave, Set<String> sdk) {
  final head = chave.split('.').first;
  if (chave.startsWith('<')) return 'solto';
  if (_fila.contains(chave)) return 'fila';
  if (_estado.hasMatch(chave) && !sdk.contains(head)) return 'estado';
  if (_assincronos.contains(chave)) return 'assincronos';
  if (sdk.contains(head)) return 'flutter';
  return 'apps';
}

/// A soma do `ganhoProvavel` das [raizes] (o `hostsPorRaiz` do resumo) por grupo, em pontos com uma
/// casa decimal, e o total.
Map<String, double> ganhoPorGrupo(Iterable<Map<String, Object?>> raizes, Set<String> sdk) {
  final soma = {for (final g in gruposGanho) g: 0.0};
  for (final r in raizes) {
    final g = grupoDaRaiz(r['chave']! as String, sdk);
    soma[g] = soma[g]! + ((r['ganhoProvavel'] as num?) ?? 0).toDouble();
  }
  double um(double v) => (v * 10).round() / 10;
  return {
    for (final g in gruposGanho) g: um(soma[g]!),
    'total': um(soma.values.fold(0.0, (a, b) => a + b)),
  };
}

/// As classes públicas de packages/flutter/lib/src do SDK do Flutter em [flutterRoot] (ou no desta
/// máquina, ver [flutterRootGuess]). Vazio se não o encontrar: o grupo "flutter" fica então nas apps (e o
/// resumo avisa). Nunca lança: uma pasta que não se lista ou um ficheiro que não se lê fica de fora, e
/// os links não se seguem.
Set<String> flutterSdkClasses([String? flutterRoot]) {
  final root = flutterRoot ?? flutterRootGuess();
  if (root == null) return const {};
  final src = Directory(p.join(root, 'packages', 'flutter', 'lib', 'src'));
  final List<FileSystemEntity> all;
  try {
    all = src.listSync(recursive: true, followLinks: false);
  } on FileSystemException {
    return const {};
  }
  final out = <String>{};
  for (final f in all.whereType<File>()) {
    if (!f.path.endsWith('.dart')) continue;
    try {
      final text = f.readAsStringSync(encoding: const Utf8Codec(allowMalformed: true));
      out.addAll(_classe.allMatches(text).map((m) => m[1]!));
    } on FileSystemException {
      continue;
    }
  }
  return out;
}

/// A pasta do SDK do Flutter desta máquina: a de FLUTTER_ROOT, ou uma pasta acima do executável que
/// corre (…\flutter\bin\cache\dart-sdk\bin\dart.exe) com packages/flutter.
String? flutterRootGuess() {
  bool isRoot(String d) => Directory(p.join(d, 'packages', 'flutter', 'lib', 'src')).existsSync();
  final fr = Platform.environment['FLUTTER_ROOT'];
  if (fr != null && isRoot(fr)) return fr;
  var dir = p.dirname(p.normalize(Platform.resolvedExecutable));
  for (var n = 0; n < 8; n++) {
    if (isRoot(dir)) return dir;
    final up = p.dirname(dir);
    if (up == dir) break;
    dir = up;
  }
  return null;
}
