// Guarda da P3 (1.3): as mensagens que o core manda para o ecrã têm inglês. Nos ficheiros vigiados,
// cada texto dado a um erro ou aviso que o ecrã traduz (RadError, ManifestoInvalido, DescargaFalhada,
// ProcuraFalhou, GitResult, o _notice do depurador) tem de ser um modelo com marcas {0}… (sem $) e
// estar nas tabelas en. Os erros do mapa de rotas (erros.add) vão já preenchidos: o modelo deles tem de
// estar em ideLinhasEnCore. Um texto que fica em português de propósito vai para _excecoes, com o motivo.
import 'dart:io';

import 'package:dartrad_studio/l10n/ide_en.dart';
import 'package:dartrad_studio/l10n/ide_en_linhas_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// Os ficheiros vigiados (os da P3). Acrescenta-se um quando as mensagens dele passam a ter inglês.
const _files = <String>[
  'lib/core/git_local.dart',
  'lib/core/dap_cliente.dart',
  'lib/core/atualizacoes.dart',
  'lib/core/atualizacoes_descarga.dart',
  'lib/ide/procurar_atualizacoes.dart',
  'lib/core/project_io.dart',
];

/// Textos que ficam em português de propósito (o início do texto → o motivo).
const _excecoes = <String, String>{
  'Falta o código da unidade': 'só nas ferramentas de linha de comandos (explica ao programador como criar o ProjectIO)',
};

final _mensagem = RegExp(
    r"""\b(RadError|ManifestoInvalido|DescargaFalhada|ProcuraFalhou|GitResult|_notice)\(\s*(?:(?:true|false),\s*)?'((?:[^'\\\n]|\\.)*)'""");
final _erroRota = RegExp(r"""erros\.add\('((?:[^'\\\n]|\\.)*)'\)""");
final _interpolacao = RegExp(r'\$\{[^}]*\}|\$[A-Za-z_][A-Za-z0-9_]*');

/// Um texto que começa por uma interpolação é a saída de outro programa (ex.: a do git), que passa
/// como veio; os outros com exceção estão em [_excecoes].
bool _excecao(String texto) => texto.startsWith(r'$') || _excecoes.keys.any(texto.startsWith);

/// Os problemas de [source] (de [file]): textos com $ ou sem inglês.
List<String> problemas(String file, String source) => [
      for (final m in _mensagem.allMatches(source))
        if (!_excecao(m[2]!))
          if (_interpolacao.hasMatch(m[2]!))
            '$file: «${m[2]}» tem \$ (usa marcas {0}… e os valores à parte)'
          else if (!ideStringsEn.containsKey(m[2]!))
            '$file: «${m[2]}» não tem inglês',
    ];

/// O modelo de um texto com interpolações: cada ${…} ou $nome passa a {0}, {1}…
String modeloDe(String texto) {
  var i = 0;
  return texto.replaceAllMapped(_interpolacao, (_) => '{${i++}}');
}

void main() {
  test('o modeloDe troca as interpolações por marcas, pela ordem', () {
    expect(modeloDe(r'a rota ${r.path} abre o ${r.form}, que não está no projeto'),
        'a rota {0} abre o {1}, que não está no projeto');
    expect(modeloDe(r'o caminho ${r.path} tem o parâmetro :$p mais de uma vez'),
        'o caminho {0} tem o parâmetro :{1} mais de uma vez');
  });

  test('a guarda apanha um texto com \$ e um sem inglês', () {
    expect(problemas('x', r"throw RadError('Abriu $x mal');"), hasLength(1));
    expect(problemas('x', "throw RadError('Um texto novo que ninguém traduziu');"), hasLength(1));
    expect(problemas('x', "throw RadError('Projeto não encontrado: {0}', [p]);"), isEmpty);
    expect(problemas('x', r"return GitResult(false, '${add?.stderr}');"), isEmpty);
  });

  test('as mensagens dos ficheiros vigiados têm todas inglês', () {
    final todos = [for (final f in _files) ...problemas(f, File(f).readAsStringSync())];
    expect(todos, isEmpty);
  });

  test('os erros do mapa de rotas têm todos modelo em inglês', () {
    final fonte = File('lib/core/route_map.dart').readAsStringSync();
    final faltam = [
      for (final m in _erroRota.allMatches(fonte))
        if (!ideLinhasEnCore.containsKey(modeloDe(m[1]!))) modeloDe(m[1]!),
    ];
    expect(_erroRota.allMatches(fonte), isNotEmpty);
    expect(faltam, isEmpty);
  });
}
