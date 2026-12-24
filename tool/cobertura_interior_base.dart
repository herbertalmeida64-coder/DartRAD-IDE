// Os números da «cobertura com interior» guardados no repositório (m4-importador-1-1-46, DECISÃO do Líder
// de 13/12). O teste do banco lia-os de uma saída do portão em disco (saidas-portao\base-881bd2b-completo),
// que a limpeza apagou; passam a estar em tool/portao_cobertura_interior.json, que o portão completo
// atualiza com --atualizar-base. Uma descida fecha o portão como os outros números piores; uma fonte
// incompleta também.
import 'dart:convert';
import 'dart:io';

/// O ficheiro dos números, em tool/.
const interiorBaseFile = 'portao_cobertura_interior.json';

/// Os projetos que a fonte tem de ter (os do relatório reports/cobertura-interior-hosts.md).
const interiorProjects = ['pvcraft_autos_app', 'compass_app_app', 'tenda'];

/// Uma descida menor do que isto não conta (os números têm uma casa decimal).
const interiorTolerance = 0.05;

double? _pct(Object? v) => v is num ? (v * 1000).round() / 10 : null;

/// Os números (em %, com uma casa) do resumo [summary] do banco (buildSummary): por cada um de
/// [interiorProjects], a cobertura com interior e a do banco. Sem total: o do resumo é o de todos os projetos
/// do banco, não o dos 3 hosts do relatório (o portão do lote 43 comparava 70,4 com 23,7).
Map<String, Object?> interiorNumbers(Map<String, Object?> summary, {String? source}) {
  final projects = <String, Object?>{};
  for (final t in (summary['tabela'] as List? ?? const []).cast<Map<String, Object?>>()) {
    final withInterior = _pct(t['coberturaComInterior']);
    final name = t['nome'];
    if (withInterior == null || name is! String || !interiorProjects.contains(name)) continue;
    projects[name] = {'comInterior': withInterior, 'porNos': ?_pct(t['coberturaPorNos'])};
  }
  return {'fonte': ?source, 'projetos': {for (final k in projects.keys.toList()..sort()) k: projects[k]}};
}

/// O que falta em [saved] para ser uma fonte completa: a cobertura com interior de cada um de [required].
/// Vazio = completa.
List<String> interiorSourceGaps(Map<String, Object?> saved, {List<String> required = interiorProjects}) {
  final gaps = <String>[];
  final projects = saved['projetos'];
  for (final name in required) {
    final p = projects is Map ? projects[name] : null;
    if (p is! Map || p['comInterior'] is! num) gaps.add('falta a cobertura com interior de $name');
  }
  return gaps;
}

/// As descidas de [now] face a [saved], em cada projeto que os dois têm (só a cobertura com interior). Um
/// «total» que venha não conta.
List<String> interiorDrops(Map<String, Object?> saved, Map<String, Object?> now) {
  final drops = <String>[];
  String fmt(num x) => x.toStringAsFixed(1).replaceAll('.', ',');
  void check(String where, Object? before, Object? after) {
    if (before is num && after is num && after < before - interiorTolerance) {
      drops.add('$where: cobertura com interior: ${fmt(before)} % → ${fmt(after)} %');
    }
  }

  final was = saved['projetos'], current = now['projetos'];
  if (was is Map && current is Map) {
    for (final name in was.keys) {
      // (um valor que não é um mapa conta como sem número: não lança; LOW 1 da revisão)
      final b = was[name], n = current[name];
      check('$name', b is Map ? b['comInterior'] : null, n is Map ? n['comInterior'] : null);
    }
  }
  return drops;
}

/// Os números guardados em [file], ou null se o ficheiro não existir. Lança se não for um objeto JSON.
Map<String, Object?>? readInteriorBase(File file) {
  if (!file.existsSync()) return null;
  final j = jsonDecode(file.readAsStringSync());
  if (j is! Map) throw const FormatException('$interiorBaseFile não é um objeto JSON');
  return j.cast<String, Object?>();
}

/// O texto do ficheiro com os números [numbers].
String interiorBaseText(Map<String, Object?> numbers) => '${const JsonEncoder.withIndent('  ').convert({
  'nota': 'A cobertura com interior do banco (tool/portao.dart, completo). Só se altera com --atualizar-base.',
  ...numbers,
})}\n';
