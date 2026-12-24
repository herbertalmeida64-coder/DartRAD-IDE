// O código gerado do projeto medido (m4-importador-1-1-22). Projetos com freezed ou
// json_serializable escrevem `part 'x.g.dart';` / `part 'x.freezed.dart';`, e esses ficheiros só
// existem depois de `build_runner build`. Sem eles a análise rebenta e os ecrãs ficam "não
// testáveis". Na cópia de medição, o portão corre o build_runner quando o projeto o declara e os
// gerados faltam; a falha fica escrita no relatório; os gerados nunca se convertem.
// (Escrito por nós a partir da documentação do freezed e do json_serializable, no MAPA.)
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// Os sufixos dos ficheiros que um gerador escreve (build_runner e companhia): nunca são ecrãs.
const generatedSuffixes = ['.g.dart', '.freezed.dart', '.gr.dart', '.config.dart', '.mocks.dart'];

/// O tempo máximo do build_runner numa cópia de medição.
const buildRunnerLimit = Duration(minutes: 5);

/// O comando, depois de `flutter pub run`. Sem `--delete-conflicting-outputs`: com ele, bastava
/// faltar um gerado para todos os que vieram da origem se apagarem e regenerarem (com as versões
/// de um pub get novo), e a medição deixava de ser a do projeto. Com um conflito, falha e diz-se.
const buildRunnerArgs = ['build_runner', 'build'];

/// O código que o runTool do banco devolve quando o limite passa (e mata a árvore).
const _timedOutCode = -1;

/// Quantas linhas do fim da saída ficam no motivo de uma falha.
const _reasonLines = 12;

/// Se [file] (um nome ou um caminho) é um ficheiro gerado.
bool isGeneratedDart(String file) {
  final name = p.basename(file);
  return generatedSuffixes.any((s) => name.endsWith(s) && name.length > s.length);
}

/// Os ficheiros (File) de [dir], por todos os níveis, SEM seguir ligações nem junções: um ficheiro de fora, apontado
/// por uma junção lá dentro, não conta (m5-ide-1-2-19). Todas as leituras recursivas do banco e do portão passam por aqui.
List<File> filesUnder(Directory dir) => dir.listSync(recursive: true, followLinks: false).whereType<File>().toList();

/// As partes geradas que os ficheiros de [libDir] pedem (`part 'x.g.dart';`) e que não existem.
List<String> generatedPartsMissing(String libDir) {
  final dir = Directory(libDir);
  if (!dir.existsSync()) return const [];
  final part = RegExp(r'''^\s*part\s+['"]([^'"]+)['"]\s*;''', multiLine: true);
  final root = p.normalize(p.absolute(libDir));
  final out = <String>[];
  for (final f in filesUnder(dir)) {
    if (!f.path.endsWith('.dart') || isGeneratedDart(f.path)) continue;
    final String text;
    try {
      // (bytes que não são UTF-8, comuns em pacotes antigos: lê-se na mesma)
      text = f.readAsStringSync(encoding: const Utf8Codec(allowMalformed: true));
    } on FileSystemException {
      continue; // (um ficheiro que não se lê não pede partes que se possam ver)
    }
    for (final m in part.allMatches(text)) {
      final uri = m[1]!;
      if (uri.contains(':')) continue; // (package: e dart: não são ficheiros desta pasta)
      final target = p.normalize(p.absolute(p.join(p.dirname(f.path), uri)));
      // (só dentro de lib/: um `part '../../x.g.dart'` não leva a olhar para fora da cópia)
      if (!p.isWithin(root, target)) continue;
      final generated = isGeneratedDart(target) || isGeneratedPartOf(f.path, target);
      if (generated && !File(target).existsSync()) out.add(target);
    }
  }
  return out;
}

/// Se o pubspec ([text]) declara o build_runner: uma chave de topo das dependencies ou das
/// dev_dependencies. Nos dependency_overrides só muda a versão de um pacote que outro traga, e uma
/// chave com o mesmo nome dentro da descrição de outro pacote não é a dependência. Um pubspec que
/// não se lê: false.
bool declaresBuildRunner(String text) {
  final Object? doc;
  try {
    doc = loadYaml(text);
  } on YamlException {
    return false;
  }
  if (doc is! Map) return false;
  for (final section in const ['dependencies', 'dev_dependencies']) {
    final deps = doc[section];
    if (deps is Map && deps.containsKey('build_runner')) return true;
  }
  return false;
}

/// Se [part] é, pela convenção dos geradores do build_runner, o ficheiro gerado de [owner]: o nome
/// de [owner] sem o `.dart`, um ponto, o nome do gerador e `.dart` (`carro.dart` →
/// `carro.mapper.dart`). Apanha os geradores fora de [generatedSuffixes].
bool isGeneratedPartOf(String owner, String part) {
  final stem = p.basenameWithoutExtension(owner);
  final name = p.basename(part);
  final infix = name.startsWith('$stem.') && name.endsWith('.dart')
      ? name.substring(stem.length + 1, name.length - '.dart'.length)
      : '';
  return RegExp(r'^[A-Za-z_]\w*$').hasMatch(infix);
}

/// O que fazer com o build_runner numa cópia.
enum BuildRunnerState { corre, naoPrecisa, naoPode }

/// O plano para a cópia em [dir]: corre (faltam gerados e o pubspec declara o build_runner), não
/// precisa (não falta nenhum) ou não pode (faltam, mas não há build_runner: com o porquê).
({BuildRunnerState state, List<String> missing, String? reason}) buildRunnerPlan(String dir) {
  final missing = generatedPartsMissing(p.join(dir, 'lib'));
  if (missing.isEmpty) return (state: BuildRunnerState.naoPrecisa, missing: missing, reason: null);
  final pubspec = File(p.join(dir, 'pubspec.yaml'));
  final text = pubspec.existsSync() ? pubspec.readAsStringSync(encoding: const Utf8Codec(allowMalformed: true)) : '';
  if (declaresBuildRunner(text)) return (state: BuildRunnerState.corre, missing: missing, reason: null);
  return (
    state: BuildRunnerState.naoPode,
    missing: missing,
    reason: 'faltam ${missing.length} ficheiros gerados, mas o pubspec não declara o build_runner',
  );
}

/// O resultado de uma corrida do build_runner, para o relatório: corrido, corrido mas ainda faltam
/// gerados ([stillMissing], contados depois), falhou (com o fim da saída como motivo) ou tempo (o
/// limite matou-o: o runTool devolve -1).
Map<String, Object?> buildRunnerOutcome({
  required int exitCode,
  required int seconds,
  required String output,
  int stillMissing = 0,
}) {
  if (exitCode == 0 && stillMissing == 0) return {'estado': 'corrido', 'segundos': seconds};
  if (exitCode == 0) {
    return {
      'estado': 'corridoIncompleto',
      'segundos': seconds,
      'motivo': 'o build_runner acabou bem, mas ainda faltam $stillMissing ficheiros gerados',
    };
  }
  final lines = output.trim().split(RegExp(r'\r?\n'));
  final tail = lines.length > _reasonLines ? lines.sublist(lines.length - _reasonLines) : lines;
  return {
    'estado': exitCode == _timedOutCode ? 'tempo' : 'falhou',
    'segundos': seconds,
    'motivo': exitCode == _timedOutCode ? 'passou o limite de ${buildRunnerLimit.inMinutes} min' : tail.join('\n'),
  };
}

// ---- A confiança: o build_runner corre os construtores do projeto (código dele, nesta máquina) ----

/// (a lista de confiança é a da execução do portão: readExecutionTrust e trustedForExecution, em
/// portao_seguro.dart, e tool/banco/confianca_execucao.txt)

/// O registo de um projeto de fora da lista com gerados em falta: não corre, e fica não testável
/// pelo motivo certo.
Map<String, Object?> buildRunnerUntrusted({required int missing}) => {
  'estado': 'naoConfiado',
  'faltavam': missing,
  'motivo': 'não testável: código gerado em falta (terceiros)',
};

/// O registo quando o build_runner nem se tentou porque o pub get falhou e faltavam [missing]
/// ficheiros gerados (nunca calado).
Map<String, Object?> buildRunnerSkipped({required int missing}) =>
    {'estado': 'naoCorreu', 'faltavam': missing, 'motivo': 'o pub get falhou'};
