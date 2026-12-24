// O relatório dos hosts por raiz (m4-importador-1-1-36, ORDEM do Líder de 10/12): para cada projeto do
// portão, uma tabela das raízes de TWidgetHost (o formulário, o host, o ficheiro:linha da origem, o
// widget da raiz e o motivo, o mesmo texto da nota «a rever») e um resumo por motivo (quantas raízes e
// quantos nós), e o mesmo resumo no total dos corpora. Só leitura: não muda a conversão nem as contas.
import 'package:dartrad_studio/core/flutter_import.dart';

import 'banco_importacao.dart' show hostsOfUnit;

/// O nome do ficheiro do relatório, ao lado do resumo.md na saída do portão.
const hostRootsFile = 'hosts_raiz.md';

/// As raízes dos hosts do ecrã [s] (de [rel], o ficheiro dele no projeto), para o resumo do banco:
/// `host`, `origem` (`rel:linha`, ou o widget de fora e a linha nele), `widget`, `motivo` e `nos` (os
/// widgets dentro do host na unidade gerada; 0 se o host não tiver builder lá). [hosts]: os do
/// `hostsOfUnit(s.code)`, quando já se têm (o banco: a unidade não se analisa duas vezes).
/// (os nós juntam-se pela classe e pelo nome do host; dois hosts com o mesmo nome na mesma classe, um
/// de um cartão em código e um do formulário, ficam com os nós do último: só o relatório)
List<Map<String, Object?>> hostRootRows(String rel, ImportedScreen s, {List<Map<String, Object?>>? hosts}) {
  if (s.hostRoots.isEmpty) return const [];
  // (pela classe e pelo nome: o host de uma moldura, `TFrameX.Host1`, e o do formulário, `Host1`, na
  // classe TForm<nome>; sem a classe, só pelo nome, como antes)
  final all = hosts ?? hostsOfUnit(s.code);
  final byClass = <String, int>{
    for (final h in all)
      if ((h['classe'], h['nome']) case (final String c, final String n)) '$c.$n': h['nos']! as int,
  };
  final byName = <String, int>{
    for (final h in all)
      if (h['nome'] case final String n) n: h['nos']! as int,
  };
  String lowerFirst(String x) => x.isEmpty ? x : '${x[0].toLowerCase()}${x.substring(1)}';
  int nodesOf(String host) {
    final dot = host.lastIndexOf('.');
    final cls = dot < 0 ? 'T${s.form.name}' : host.substring(0, dot);
    final name = lowerFirst(host.substring(dot + 1));
    return byClass['$cls.$name'] ?? byName[name] ?? 0;
  }
  return [
    for (final h in s.hostRoots)
      {
        'host': h.host,
        'origem': switch (h.origin) {
          null => rel,
          final o when RegExp(r'^\d+$').hasMatch(o) => '$rel:$o',
          final o => '$rel ($o)',
        },
        'widget': h.widget,
        'motivo': h.cause,
        'nos': nodesOf(h.host),
      },
  ];
}

/// O texto de uma célula da tabela: sem quebras de linha e com o `|` escapado.
/// (a barra invertida primeiro: um `\|` do texto ficava `\\|` e partia a célula; LOW 5 da revisão)
String _cell(Object? v) =>
    '${v ?? ''}'.replaceAll(RegExp(r'\s*\n\s*'), ' ').replaceAll(r'\', r'\\').replaceAll('|', r'\|');

/// As raízes de um resultado do banco ([r], com `ecras`), com o formulário de cada uma.
Iterable<(String, Map<String, Object?>)> _roots(Map<String, Object?> r) sync* {
  for (final s in (r['ecras'] as List? ?? const []).cast<Map<String, Object?>>()) {
    for (final h in (s['hostsRaiz'] as List? ?? const []).cast<Map<String, Object?>>()) {
      yield ('${s['form'] ?? ''}', h);
    }
  }
}

/// O resumo por motivo de [roots]: motivo → (raízes, nós), pelo número de raízes e depois pelo nome.
List<MapEntry<String, (int, int)>> _byCause(Iterable<Map<String, Object?>> roots) {
  final out = <String, (int, int)>{};
  for (final h in roots) {
    final k = _cell(h['motivo']);
    final (n, nodes) = out[k] ?? (0, 0);
    out[k] = (n + 1, nodes + ((h['nos'] as num?)?.toInt() ?? 0));
  }
  return out.entries.toList()..sort((a, b) {
    final c = b.value.$1.compareTo(a.value.$1);
    return c != 0 ? c : a.key.compareTo(b.key);
  });
}

void _summary(StringBuffer b, Iterable<Map<String, Object?>> roots) {
  b
    ..writeln('| motivo | raízes | nós |')
    ..writeln('|---|---|---|');
  for (final e in _byCause(roots)) {
    b.writeln('| ${e.key} | ${e.value.$1} | ${e.value.$2} |');
  }
  b.writeln();
}

/// O relatório (markdown) dos hosts por raiz dos projetos [results] do banco; [corpora] são os nomes
/// dos projetos que entram no total dos corpora (as apps de fora).
String renderHostRoots(List<Map<String, Object?>> results, {Set<String> corpora = const {}}) {
  final b = StringBuffer()
    ..writeln('# Hosts por raiz')
    ..writeln()
    ..writeln('O que ficou em TWidgetHost e porquê: por projeto, cada raiz (o formulário, o host, a origem no')
    ..writeln('original, o widget da raiz e o motivo) e o resumo por motivo (raízes e nós dentro delas).')
    ..writeln('Só os hosts opacos (o código original e os filhos gerados em código); os estruturados, com')
    ..writeln('componentes convertidos lá dentro, não entram.')
    ..writeln();
  final corporaRoots = <Map<String, Object?>>[];
  for (final r in results) {
    final roots = _roots(r).toList();
    if (roots.isEmpty) continue;
    final name = '${r['nome'] ?? '?'}';
    if (corpora.contains(name)) corporaRoots.addAll(roots.map((x) => x.$2));
    b
      ..writeln('## $name')
      ..writeln();
    _summary(b, roots.map((x) => x.$2));
    b
      ..writeln('| formulário | host | origem | widget | motivo | nós |')
      ..writeln('|---|---|---|---|---|---|');
    for (final (form, h) in roots) {
      b.writeln(
        '| ${_cell(form)} | ${_cell(h['host'])} | ${_cell(h['origem'])} | ${_cell(h['widget'])} | '
        '${_cell(h['motivo'])} | ${_cell(h['nos'])} |',
      );
    }
    b.writeln();
  }
  if (corpora.isNotEmpty) {
    b
      ..writeln('## Total dos corpora')
      ..writeln();
    _summary(b, corporaRoots);
  }
  return b.toString();
}
