// O mapa de rotas do projeto como dado (m7-importador-100-7). Não se converte o router da app (o
// MaterialApp.router fica num host, de propósito): lê-se a tabela de rotas (as rotas nomeadas e as do
// go_router, com o ShellRoute achatado) para um mapa de caminho → formulário, que o
// Application.openRoute usa quando a app não tem um onRoute seu. O mapa vive em [routesFile], na
// pasta do projeto, e gera [routesUnitFile] (uma tabela TRouteMap); o main liga-a com
// `Application.routes = radRoutes;`. Quem escreve o mapa é o importador (e, depois, o IDE).
import 'dart:convert';

import 'meta.dart';
import 'model.dart';

/// O ficheiro do mapa, na pasta do projeto (ao lado do .radproj).
const routesFile = 'rotas.json';

/// A unidade gerada a partir do mapa, a partir da pasta do projeto.
const routesUnitFile = 'lib/rad/rotas.g.dart';

const _format = 'dartrad-routes/1';

/// Uma rota: o caminho à maneira do go_router ('/livros/:id'), o formulário que abre e o nome (o das
/// rotas nomeadas; '' = nenhum).
class RadRoute {
  const RadRoute({required this.path, required this.form, this.name = ''});
  final String path;
  final String form;
  final String name;

  /// Os parâmetros do caminho, pela ordem (os `:nome`).
  List<String> get params => [
    for (final s in path.split('/'))
      if (s.startsWith(':') && s.length > 1) s.substring(1),
  ];

  Map<String, Object?> toJson() => {'path': path, 'form': form, if (name.isNotEmpty) 'name': name};
}

/// Lê o [routesFile]. Lança [FormatException] (com o motivo) se não for um mapa de rotas.
List<RadRoute> decodeRouteMap(String text) {
  final Object? j;
  try {
    j = jsonDecode(text);
  } on FormatException catch (e) {
    throw FormatException('o $routesFile não é JSON: ${e.message}');
  }
  if (j is! Map || j['format'] != _format) {
    throw FormatException('o $routesFile não é um mapa de rotas ($_format)');
  }
  final list = j['routes'];
  if (list is! List) throw FormatException('o $routesFile não tem a lista "routes"');
  return [
    for (final (i, r) in list.indexed)
      if (r case {'path': final String path, 'form': final String form})
        RadRoute(path: path, form: form, name: _nome(r, i))
      else
        throw FormatException('a rota ${i + 1} do $routesFile não tem "path" e "form" em texto'),
  ];
}

/// O "name" da rota [i] (opcional; se vier, em texto).
String _nome(Map<Object?, Object?> r, int i) => switch (r['name']) {
  null => '',
  final String n => n,
  _ => throw FormatException('a rota ${i + 1} do $routesFile tem um "name" que não é texto'),
};

/// Escreve o [routesFile] (JSON com indentação, para se ler e comparar).
String encodeRouteMap(List<RadRoute> routes) => '${const JsonEncoder.withIndent('  ').convert({
  'format': _format,
  'routes': [for (final r in routes) r.toJson()],
})}\n';

/// Um `%` que não é seguido de dois algarismos hexadecimais (não se descodifica).
final _percentMau = RegExp('%(?![0-9A-Fa-f]{2})');

/// Os problemas do mapa [routes] num projeto com os formulários [forms] (vazio = está bom): um
/// caminho sem a barra do início ou que não se lê como caminho (`?`, `#`, `*`, `//`, um `%` mal
/// escrito, um `:` sem nome), um formulário que não é um nome válido ou não está no projeto, um
/// caminho ou um nome repetidos, um parâmetro repetido no mesmo caminho, e uma rota que nunca casa
/// (outra antes com a mesma forma, como '/a/:x' antes de '/a/:y': ganha a primeira, como no go_router).
List<String> validateRouteMap(List<RadRoute> routes, Set<String> forms) {
  final erros = <String>[];
  final caminhos = <String>{};
  final nomes = <String>{};
  final formas = <String, String>{};
  for (final r in routes) {
    // (o ecrã traduz estes textos pelo modelo: ver ide_en_linhas_core.dart)
    if (!r.path.startsWith('/')) erros.add('o caminho "${r.path}" não começa por /');
    if (RegExp(r'[?#*]').hasMatch(r.path)) {
      erros.add('o caminho ${r.path} tem ?, # ou * (não se lê como caminho de uma rota)');
    } else if (r.path != '/' && r.path.contains('//')) {
      erros.add('o caminho ${r.path} tem um segmento vazio (//)');
    } else if (_percentMau.hasMatch(r.path)) {
      erros.add('o caminho ${r.path} tem um % mal escrito');
    } else if (r.path.split('/').contains(':')) {
      erros.add('o caminho ${r.path} tem um parâmetro sem nome (:)');
    }
    if (!isSafeFormName(r.form)) {
      erros.add('o formulário "${r.form}" da rota ${r.path} não é um nome válido');
    } else if (!forms.contains(r.form)) {
      erros.add('a rota ${r.path} abre o ${r.form}, que não está no projeto');
    }
    if (!caminhos.add(r.path)) {
      erros.add('o caminho ${r.path} repete-se');
    } else {
      final forma = r.path.split('/').map((s) => s.startsWith(':') ? ':' : s).join('/');
      final antes = formas[forma];
      if (antes != null) {
        erros.add('o caminho ${r.path} nunca casa: o $antes vem antes com a mesma forma');
      } else {
        formas[forma] = r.path;
      }
    }
    if (r.name.isNotEmpty && !nomes.add(r.name)) erros.add('o nome "${r.name}" repete-se');
    final ps = r.params;
    for (final p in ps.toSet()) {
      if (ps.where((x) => x == p).length > 1) erros.add('o caminho ${r.path} tem o parâmetro :$p mais de uma vez');
    }
  }
  return erros;
}

/// O que a gravação do projeto faz com o mapa: [text] é o [routesFile] (null se o projeto não o tem).
/// Sem ele, nada (o main fica sem rotas); com ele, a [routesUnitFile] a escrever, ou os erros (e então
/// nenhuma unidade: um formulário que não existe partia a compilação da app). Assim a gravação só
/// precisa de: ler o ficheiro, escrever a `unit` se houver, e gerar o main com `routes: unit != null`.
({String? unit, List<String> errors}) routesForProject(String? text, Set<String> forms) {
  if (text == null) return (unit: null, errors: const <String>[]);
  final List<RadRoute> routes;
  try {
    routes = decodeRouteMap(text);
  } on FormatException catch (e) {
    return (unit: null, errors: [e.message]);
  }
  final erros = validateRouteMap(routes, forms);
  if (erros.isNotEmpty) return (unit: null, errors: erros);
  return (unit: generateRoutesUnit(routes), errors: const <String>[]);
}

/// O [routesUnitFile]: importa os formulários das rotas e monta a tabela `radRoutes`. Corre o
/// [validateRouteMap] antes (o [routesForProject] fá-lo): aqui, uma rota com um formulário que não é
/// um nome válido fica de fora.
String generateRoutesUnit(List<RadRoute> routes) {
  final valid = [
    for (final r in routes)
      if (isSafeFormName(r.form)) r,
  ];
  final forms = {for (final r in valid) r.form}.toList()..sort();
  final b = StringBuffer()
    ..writeln('// GERADO pelo DartRAD IDE a partir de $routesFile.')
    ..writeln('// NÃO EDITAR: é refeito sempre que o mapa de rotas muda.')
    ..writeln('// ignore_for_file: unused_import')
    ..writeln()
    ..writeln("import 'dartrad.dart';");
  for (final f in forms) {
    b.writeln("import '../forms/${unitName(f)}.dart';");
  }
  b
    ..writeln()
    ..writeln('/// O mapa de rotas do projeto: que formulário abre cada caminho (ver Application.routes).')
    ..writeln('final radRoutes = TRouteMap([');
  for (final r in valid) {
    final name = r.name.isEmpty ? '' : ', name: ${dartQuote(r.name)}';
    b.writeln('  TRoute(${dartQuote(r.path)}, (p) => ${formClassName(r.form)}()..routeParams = p$name),');
  }
  b.writeln(']);');
  return b.toString();
}
