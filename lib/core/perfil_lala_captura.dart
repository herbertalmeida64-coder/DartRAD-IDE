// A guarda do perfil do LaLa nas capturas (11/12, Líder e Segurança): o LaLa que responde numa captura do site
// corre com um perfil de demonstração, nunca o do utilizador (que traz a memória dele; em 11/12 uma resposta
// trouxe o nome do utilizador). Vale para a ponte (tool/ponte_captura.dart) e para o modo de captura do IDE
// (--ask, --dialog lala e --dialog descricao), que lê o token da ponte do mesmo OPENJARVIS_HOME.
import 'dart:io';

import 'package:path/path.dart' as p;

/// O que pode estar num perfil de demonstração: o config.toml (copiado à mão) e o que a ponte escreve ao
/// arrancar. Qualquer outra coisa (MEMORY.md, USER.md, SOUL.md, CONHECIMENTO.md, historico, rag, lembretes.json…)
/// pode trazer o que o LaLa sabe do utilizador.
const perfilDemoPermitido = {
  'config.toml',
  'ponte_token.txt',
  'audit.db',
  'telemetry.db',
  'telemetry.db-shm',
  'telemetry.db-wal',
  'traces.db',
  'traces.db-shm',
  'traces.db-wal',
  'skills',
};

bool _dentro(String raiz, String caminho) {
  final r = p.windows.normalize(raiz).toLowerCase(), c = p.windows.normalize(caminho).toLowerCase();
  return p.windows.equals(r, c) || p.windows.isWithin(r, c);
}

/// Porque é que o OPENJARVIS_HOME de [env] não serve para uma captura com o LaLa; null se serve.
String? motivoPerfilLalaRecusado(Map<String, String> env) {
  final home = env['OPENJARVIS_HOME']?.trim() ?? '';
  if (home.isEmpty) {
    return 'OPENJARVIS_HOME não está definido: a ponte usaria o perfil do utilizador (com a memória dele).';
  }
  if (!p.windows.isAbsolute(home)) return 'OPENJARVIS_HOME tem de ser um caminho absoluto ($home).';
  final perfil = env['USERPROFILE'] ?? '';
  if (perfil.isNotEmpty && _dentro(perfil, home)) {
    return 'OPENJARVIS_HOME está dentro do perfil do utilizador ($home).';
  }
  final nomes = {
    env['USERNAME'] ?? '',
    if (perfil.isNotEmpty) p.windows.basename(perfil),
  }.where((n) => n.trim().length >= 2).map((n) => n.toLowerCase());
  for (final n in nomes) {
    if (home.toLowerCase().contains(n)) return 'o caminho do OPENJARVIS_HOME tem o nome do utilizador ($home).';
  }
  if (!p.windows.basename(home).startsWith('Demo-')) {
    return 'a pasta do OPENJARVIS_HOME tem de ser uma LaLa\\Demo-… nova ($home).';
  }
  final dir = Directory(home);
  if (!dir.existsSync()) return 'a pasta do OPENJARVIS_HOME não existe ($home).';
  final aMais = [
    for (final e in dir.listSync(followLinks: false))
      if (!perfilDemoPermitido.contains(p.basename(e.path))) p.basename(e.path),
  ]..sort();
  if (aMais.isNotEmpty) {
    return 'a pasta do OPENJARVIS_HOME tem ${aMais.join(', ')}: só pode ter o config.toml (e o que a ponte cria).';
  }
  return null;
}
