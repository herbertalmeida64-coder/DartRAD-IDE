// O relatório de entrega por projeto (m4-importador-1-1-3: duas apps reais).
//
//   dart run tool/entrega_projetos.dart --portao <pasta do completo> [--fidelidade <pasta>]
//                                       [--projeto a,b] [--saida ficheiro.md]
//
// Junta, para cada projeto pedido, o que o portão completo mediu (portao.json: a conversão, os
// ecrãs que compilam e abrem, os que não abrem e os não testáveis, com o motivo) e o que a
// fidelidade mediu (fidelidade.json: os ecrãs medidos, os que passam, a nota e os piores). Só lê:
// não corre o portão nem a fidelidade. A fidelidade diz com que código foi medida (o commit), que
// pode ser mais antigo do que o do portão.
import 'dart:convert';
import 'dart:io';

/// Os projetos por omissão (a história 1-1-3).
const defaultDeliveryProjects = ['studio_vieira', 'pvcraft_autos_app'];

/// Quantos piores ecrãs medidos entram por projeto.
const worstScreens = 5;

/// O que se entrega de [slug]: as medidas do portão ([gate], o portao.json) e as da fidelidade
/// ([fidelity], o fidelidade.json, ou null).
Map<String, Object?> deliveryOf(String slug, Map<String, Object?> gate, Map<String, Object?>? fidelity) {
  final projects = (gate['projetos'] as Map?)?.cast<String, Object?>() ?? const {};
  final detail = ((gate['detalhe'] as Map?)?[slug] as Map?)?.cast<String, Object?>() ?? const {};
  Map<String, Object?>? fid;
  for (final pr in (fidelity?['projetos'] as List? ?? const []).cast<Map<String, Object?>>()) {
    if (pr['projeto'] == slug) fid = pr;
  }
  return {
    'projeto': slug,
    'portao': (projects[slug] as Map?)?.cast<String, Object?>(),
    'naoAbremMotivo': (detail['naoAbrem'] as Map?)?.cast<String, Object?>() ?? const <String, Object?>{},
    'fidelidade': fid,
    'codigoFidelidade': ((fidelity?['codigo'] as Map?)?['commit'])?.toString(),
  };
}

String _cell(Object? v) => '${v ?? '—'}'.replaceAll(RegExp(r'\s*\n\s*'), ' ').replaceAll(r'\', r'\\').replaceAll('|', r'\|');

void _row(StringBuffer b, String label, Object? value) => b.writeln('| $label | ${_cell(value)} |');

void _conversion(StringBuffer b, Map<String, Object?> g) {
  b
    ..writeln('### Conversão')
    ..writeln()
    ..writeln('| medida | valor |')
    ..writeln('|---|---|');
  _row(b, 'ecrãs importados', g['ecras']);
  _row(b, 'compilam', g['compilam']);
  _row(b, 'componentes nativos', g['convertidos']);
  _row(b, 'nós em hosts', g['nosEmHosts']);
  _row(b, 'cobertura (componentes nativos)', g['cobertura'] == null ? null : '${g['cobertura']} %');
  _row(b, 'hosts opacos / estruturados', '${g['hostsOpacos'] ?? '—'} / ${g['hostsEstruturados'] ?? '—'}');
  _row(b, 'notas «a rever»', g['aRever']);
  _row(b, 'dynamic', g['dynamic']);
  _row(b, 'erros / avisos no código gerado', '${g['erros'] ?? '—'} / ${g['avisos'] ?? '—'}');
  b.writeln();
  final broken = (g['naoCompilam'] as List? ?? const []);
  if (broken.isNotEmpty) {
    b.writeln('Não compilam:');
    for (final f in broken) {
      b.writeln('- ${_cell(f)}');
    }
    b.writeln();
  }
}

void _opening(StringBuffer b, Map<String, Object?> g, Map<String, Object?> why) {
  b
    ..writeln('### Abertura')
    ..writeln()
    ..writeln('| medida | valor |')
    ..writeln('|---|---|');
  _row(b, 'abrem', '${g['abrem'] ?? '—'} de ${g['formularios'] ?? '—'}');
  _row(b, 'não abrem', g['falhamAbrir']);
  _row(b, 'não testáveis', g['naoTestavel']);
  _row(b, 'testes de comportamento (falham)', '${g['comportamento'] ?? '—'} (${g['comportamentoFalham'] ?? 0})');
  b.writeln();
  final notOpen = (g['naoAbrem'] as List? ?? const []);
  if (notOpen.isNotEmpty) {
    b.writeln('Não abrem:');
    for (final f in notOpen) {
      b.writeln('- ${_cell(f)}: ${_cell(why['$f'] ?? 'sem motivo no portão')}');
    }
    b.writeln();
  }
  final untestable = (g['naoTestaveis'] as Map?)?.cast<String, Object?>() ?? const {};
  if (untestable.isNotEmpty) {
    b.writeln('Não testáveis:');
    for (final e in untestable.entries) {
      b.writeln('- ${_cell(e.key)}: ${_cell(e.value)}');
    }
    b.writeln();
  }
}

void _fidelity(StringBuffer b, Map<String, Object?>? fid, String? commit) {
  b
    ..writeln('### Fidelidade')
    ..writeln();
  final t = (fid?['total'] as Map?)?.cast<String, Object?>();
  if (fid == null || t == null) {
    b
      ..writeln('Sem medida de fidelidade para este projeto (correr `dart run tool/fidelidade.dart --projeto …`).')
      ..writeln();
    return;
  }
  b
    ..writeln('Fidelidade medida com o código ${commit ?? '(sem commit)'} (o portão pode ser de outro commit).')
    ..writeln()
    ..writeln('| medida | valor |')
    ..writeln('|---|---|');
  _row(b, 'ecrãs medidos', '${t['medidos'] ?? '—'} de ${t['formularios'] ?? '—'}');
  _row(b, 'passam', t['passam']);
  _row(b, 'nota (0 a 100)', t['nota']);
  final notes = (t['notas'] as Map?)?.cast<String, Object?>();
  if (notes != null) {
    _row(b, 'blocos / texto / posição / cor', [for (final k in ['blocos', 'texto', 'posicao', 'cor']) notes[k] ?? '—'].join(' / '));
  }
  _row(b, 'não medidos (sem original, sem teste)', '${t['naoMedidos'] ?? '—'} (${t['semOriginal'] ?? '—'}, ${t['semTeste'] ?? '—'})');
  _row(b, 'defeitos', t['defeitos']);
  b.writeln();
  final measured = [
    for (final e in (fid['ecras'] as List? ?? const []).cast<Map<String, Object?>>())
      if (e['estado'] == 'medido') e,
  ]..sort((a, c) => ((c['defeitos'] as num?) ?? 0).compareTo((a['defeitos'] as num?) ?? 0));
  if (measured.isEmpty) return;
  b
    ..writeln('Os piores ecrãs medidos (pelos defeitos):')
    ..writeln()
    ..writeln('| formulário | nota | defeitos |')
    ..writeln('|---|---|---|');
  for (final e in measured.take(worstScreens)) {
    b.writeln('| ${_cell(e['form'])} | ${_cell(e['nota'])} | ${_cell(e['defeitos'])} |');
  }
  b.writeln();
}

/// O relatório (markdown) de [deliveries] (ver [deliveryOf]); [gateLabel] e [fidelityLabel] dizem de
/// onde vieram as medidas.
String renderDelivery(List<Map<String, Object?>> deliveries, {String? gateLabel, String? fidelityLabel}) {
  final b = StringBuffer()
    ..writeln('# Entrega das conversões')
    ..writeln();
  if (gateLabel != null) b.writeln('- Portão: $gateLabel');
  if (fidelityLabel != null) b.writeln('- Fidelidade: $fidelityLabel');
  if (gateLabel != null || fidelityLabel != null) b.writeln();
  for (final d in deliveries) {
    b
      ..writeln('## ${d['projeto']}')
      ..writeln();
    final g = (d['portao'] as Map?)?.cast<String, Object?>();
    if (g == null) {
      b
        ..writeln('O portão não tem este projeto (nome errado, ou fora da corrida).')
        ..writeln();
    } else {
      _conversion(b, g);
      _opening(b, g, (d['naoAbremMotivo'] as Map?)?.cast<String, Object?>() ?? const {});
    }
    _fidelity(b, (d['fidelidade'] as Map?)?.cast<String, Object?>(), d['codigoFidelidade'] as String?);
  }
  return b.toString();
}

Map<String, Object?> _readJson(String path) => (jsonDecode(File(path).readAsStringSync()) as Map).cast<String, Object?>();

void main(List<String> args) {
  // (um JSON com outra forma acaba numa mensagem, não numa pilha; LOW 1 da revisão)
  try {
    _run(args);
  } on Object catch (e) {
    stderr.writeln('entrega_projetos: não se fez o relatório ($e)');
    exit(2);
  }
}

/// Só o nome da pasta, para o relatório: um caminho do perfil do utilizador não vai para o Docs (LOW 2).
String _folderName(String path) => path.replaceAll(RegExp(r'[\\/]+$'), '').split(RegExp(r'[\\/]')).last;

void _run(List<String> args) {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final gateDir = opt('--portao');
  if (gateDir == null) {
    stderr.writeln(
      'uso: dart run tool/entrega_projetos.dart --portao <pasta> [--fidelidade <pasta>] [--projeto a,b] [--saida ficheiro.md]',
    );
    exit(2);
  }
  final gateFile = File('$gateDir${Platform.pathSeparator}portao.json');
  if (!gateFile.existsSync()) {
    stderr.writeln('não há portao.json em $gateDir');
    exit(2);
  }
  final fidDir = opt('--fidelidade');
  final fidFile = fidDir == null ? null : File('$fidDir${Platform.pathSeparator}fidelidade.json');
  if (fidFile != null && !fidFile.existsSync()) {
    stderr.writeln('não há fidelidade.json em $fidDir');
    exit(2);
  }
  final gate = _readJson(gateFile.path);
  final fidelity = fidFile == null ? null : _readJson(fidFile.path);
  final slugs =
      opt('--projeto')?.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList() ?? defaultDeliveryProjects;
  final md = renderDelivery(
    [for (final s in slugs) deliveryOf(s, gate, fidelity)],
    gateLabel: _folderName(gateDir),
    fidelityLabel: fidDir == null ? null : _folderName(fidDir),
  );
  final out = opt('--saida');
  if (out == null) {
    stdout.write(md);
  } else {
    File(out)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(md);
    stdout.writeln('Relatório: $out');
  }
}
