// O mapa de rotas do projeto como dado (m7-importador-100-7, o lado do runtime e do codegen). Não se
// converte o router da app: o mapa diz que formulário abre cada caminho (rotas nomeadas e as do
// go_router, com os parâmetros `:id` e os da query), e o Application.openRoute usa-o quando a app não
// tem um onRoute seu. O mapa vive em rotas.json, na pasta do projeto, e gera lib/rad/rotas.g.dart.
import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/route_map.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um formulário que mostra os parâmetros da rota.
class _TFormLivro extends TForm {
  _TFormLivro() {
    titleBar = false;
    final info = add(TLabel()..width = 300);
    onShow = (_) => info.caption = 'livro ${routeParams['id']} ${routeParams['aba'] ?? ''}';
  }
}

TForm _vazio(String texto) => TForm()
  ..titleBar = false
  ..add(TLabel()
    ..caption = texto
    ..width = 300);

void main() {
  group('TRouteMap (runtime)', () {
    final mapa = TRouteMap([
      TRoute('/', (_) => _vazio('início'), name: 'inicio'),
      TRoute('/livros/novo', (_) => _vazio('novo'), name: 'novo'),
      TRoute('/livros/:id', (p) => _vazio('livro ${p['id']}'), name: 'livro'),
      TRoute('/autores/:autor/livros/:id', (p) => _vazio('${p['autor']}/${p['id']}')),
      TRoute('/sobre/a b', (_) => _vazio('sobre'), name: 'sobre'),
    ]);

    test('casa os parâmetros do caminho e os da query', () {
      final m = mapa.match('/livros/42?aba=novos')!;
      expect(m.route.name, 'livro');
      expect(m.params, {'id': '42', 'aba': 'novos'});
      expect(mapa.match('/autores/ana/livros/7')!.params, {'autor': 'ana', 'id': '7'});
    });

    test('como no go_router, ganha a primeira que casa, pela ordem do mapa', () {
      expect(mapa.match('/livros/novo')!.route.name, 'novo');
      final aoContrario = TRouteMap([
        TRoute('/livros/:id', (_) => _vazio('id'), name: 'livro'),
        TRoute('/livros/novo', (_) => _vazio('novo'), name: 'novo'),
      ]);
      expect(aoContrario.match('/livros/novo')!.route.name, 'livro');
    });

    test('um caminho de rota que não se lê nunca casa (não vira a raiz)', () {
      final m = TRouteMap([TRoute('http://[', (_) => _vazio('mau'), name: 'mau')]);
      expect(m.match('/'), isNull);
    });

    test('barras a mais no início contam como uma (não como um servidor)', () {
      expect(mapa.match('//livros/42')!.params['id'], '42');
    });

    test('os parâmetros do caminho não se trocam pelos da query, e o %2F fica no parâmetro', () {
      expect(mapa.match('/livros/42?id=9')!.params['id'], '42');
      expect(mapa.match('/livros/a%2Fb')!.params['id'], 'a/b');
    });

    test('os parâmetros que se devolvem não se mexem', () {
      expect(() => mapa.match('/livros/1')!.params['x'] = 'y', throwsUnsupportedError);
    });

    test('a barra no fim, o sem barra no início e os %XX contam como no endereço', () {
      expect(mapa.match('/livros/42/')!.params['id'], '42');
      expect(mapa.match('livros/42')!.params['id'], '42');
      expect(mapa.match('/livros/a%20b')!.params['id'], 'a b');
      expect(mapa.match('/')!.route.name, 'inicio');
    });

    test('sem rota: null (e um parâmetro não casa um segmento vazio)', () {
      expect(mapa.match('/revistas/1'), isNull);
      expect(mapa.match('/livros/1/capitulos'), isNull);
      expect(mapa.match('/livros//'), isNull);
    });

    test('pelo nome: o caminho com os parâmetros (como o goNamed)', () {
      expect(mapa.pathFor('livro', {'id': '9'}), '/livros/9');
      expect(mapa.pathFor('livro', {'id': 'a b'}), '/livros/a%20b');
      expect(mapa.pathFor('livro', {}), isNull, reason: 'falta o id');
      expect(mapa.pathFor('nenhuma', {}), isNull);
      expect(mapa.pathFor('sobre', {}), '/sobre/a%20b', reason: 'os segmentos fixos também vão codificados');
      expect(mapa.pathFor('livro', {'id': '9'}, query: {'aba': 'notas e mais'}), '/livros/9?aba=notas+e+mais');
    });

    test('o endereço direto na web: o caminho com a query, ou a rota do hash (#/livros/3)', () {
      expect(radDeepLink(Uri.parse('https://app.pt/livros/3?aba=notas')), '/livros/3?aba=notas');
      expect(radDeepLink(Uri.parse('https://app.pt/#/livros/3?aba=notas')), '/livros/3?aba=notas');
      expect(radDeepLink(Uri.parse('https://app.pt/')), isNull);
      expect(radDeepLink(Uri.parse('https://app.pt/#/')), isNull);
    });

    test('o TForm tem os parâmetros da rota (vazios por omissão)', () {
      expect(TForm().routeParams, isEmpty);
    });
  });

  group('Application.openRoute', () {
    tearDown(() {
      Application.routes = null;
      Application.onRoute = null;
    });

    testWidgets('sem onRoute da app: abre o formulário da rota, com os parâmetros', (tester) async {
      Application.routes = TRouteMap([TRoute('/livros/:id', (p) => _TFormLivro()..routeParams = p)]);
      await tester.pumpWidget(RadApp(title: 'T', form: _vazio('início')));
      await tester.pumpAndSettle();
      expect(Application.openRoute('/livros/12?aba=notas'), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('livro 12 notas'), findsOneWidget);
      expect(Application.openRoute('/nada'), isFalse);
    });

    test('sem a app no ecrã (antes do runApp): não abre e diz que não tratou', () {
      Application.routes = TRouteMap([TRoute('/livros/:id', (p) => _TFormLivro()..routeParams = p)]);
      expect(Application.openRoute('/livros/1'), isFalse);
    });

    testWidgets('com um onRoute da app: manda ele (o router da app continua a mandar)', (tester) async {
      final pedidos = <String>[];
      Application.routes = TRouteMap([TRoute('/livros/:id', (p) => _TFormLivro()..routeParams = p)]);
      Application.onRoute = pedidos.add;
      await tester.pumpWidget(RadApp(title: 'T', form: _vazio('início')));
      await tester.pumpAndSettle();
      expect(Application.openRoute('/livros/3'), isTrue);
      await tester.pumpAndSettle();
      expect(pedidos, ['/livros/3']);
      expect(find.textContaining('livro'), findsNothing);
    });
  });

  group('rotas.json (o dado do projeto)', () {
    const json = '{"format":"dartrad-routes/1","routes":['
        '{"path":"/","form":"FormHome"},'
        '{"path":"/livros/:id","form":"FormLivro","name":"livro"}'
        ']}';

    test('lê e escreve o mapa sem perder nada', () {
      final r = decodeRouteMap(json);
      expect(r.map((x) => (x.path, x.form, x.name)), [('/', 'FormHome', ''), ('/livros/:id', 'FormLivro', 'livro')]);
      expect(r[1].params, ['id']);
      expect(decodeRouteMap(encodeRouteMap(r)).map((x) => x.path), ['/', '/livros/:id']);
    });

    test('a validação: caminho com /, formulário do projeto, sem caminhos nem nomes repetidos', () {
      final r = [
        const RadRoute(path: 'livros', form: 'FormLivro'),
        const RadRoute(path: '/a', form: 'FormOutro'),
        const RadRoute(path: '/b/:id', form: 'FormLivro', name: 'x'),
        const RadRoute(path: '/b/:id', form: 'FormLivro', name: 'x'),
        const RadRoute(path: '/c/:id/:id', form: 'FormLivro'),
        const RadRoute(path: '/d', form: 'Form Mau'),
      ];
      final erros = validateRouteMap(r, {'FormLivro', 'FormHome'});
      expect(erros, hasLength(6));
      expect(erros.join('\n'), allOf(contains('livros'), contains('FormOutro'), contains('/b/:id'), contains('"x"'),
          contains(':id'), contains('Form Mau')));
      expect(validateRouteMap(decodeRouteMap(json), {'FormHome', 'FormLivro'}), isEmpty);
    });

    test('a validação apanha os caminhos que não se leem e as rotas que nunca casariam', () {
      final erros = validateRouteMap([
        const RadRoute(path: '/a/:x', form: 'FormLivro'),
        const RadRoute(path: '/a/:y', form: 'FormLivro'),
        const RadRoute(path: '/b?c', form: 'FormLivro'),
        const RadRoute(path: '/c#d', form: 'FormLivro'),
        const RadRoute(path: '/d//e', form: 'FormLivro'),
        const RadRoute(path: '/e/:', form: 'FormLivro'),
        const RadRoute(path: '/f/*', form: 'FormLivro'),
        const RadRoute(path: '/g/%zz', form: 'FormLivro'),
      ], {'FormLivro'});
      expect(erros, hasLength(7));
      expect(erros.first, contains('/a/:y'));
    });

    test('o mapa do projeto: sem rotas.json nada; com ele a unidade, ou os erros (e então sem unidade)', () {
      final nada = routesForProject(null, {'FormLivro'});
      expect(nada.unit, isNull);
      expect(nada.errors, isEmpty);
      final bom = routesForProject(json.replaceFirst('FormHome', 'FormLivro').replaceFirst('"/"', '"/x"'), {'FormLivro'});
      expect(bom.errors, isEmpty);
      expect(bom.unit, contains('final radRoutes'));
      final mau = routesForProject(json, {'FormLivro'});
      expect(mau.unit, isNull);
      expect(mau.errors.single, contains('FormHome'));
      final estragado = routesForProject('{', {'FormLivro'});
      expect(estragado.unit, isNull);
      expect(estragado.errors.single, contains('JSON'));
    });

    test('um nome que não é texto dá um erro, como o path e o form', () {
      expect(() => decodeRouteMap('{"format":"dartrad-routes/1","routes":[{"path":"/","form":"F","name":3}]}'),
          throwsA(isA<FormatException>()));
    });

    test('um ficheiro estragado dá um erro claro, não uma exceção crua', () {
      expect(() => decodeRouteMap('{"format":"outro"}'), throwsA(isA<FormatException>()));
      expect(() => decodeRouteMap('[1, 2]'), throwsA(isA<FormatException>()));
      expect(() => decodeRouteMap('{"format":"dartrad-routes/1","routes":[{"path":3}]}'), throwsA(isA<FormatException>()));
    });
  });

  group('codegen', () {
    final rotas = decodeRouteMap('{"format":"dartrad-routes/1","routes":['
        r'{"path":"/livros/:id","form":"FormLivro","name":"livro"},{"path":"/sobre $x","form":"FormSobre"}'
        ']}');

    test('a unidade das rotas importa os formulários e monta o TRouteMap', () {
      final src = generateRoutesUnit(rotas);
      expect(src, contains("import '../forms/form_livro.dart';"));
      expect(src, contains("import '../forms/form_sobre.dart';"));
      expect(src, contains("TRoute('/livros/:id', (p) => TFormLivro()..routeParams = p, name: 'livro')"));
      expect(src, contains(r"TRoute('/sobre \$x'"), reason: 'o caminho vai escapado');
      expect(src, contains('final radRoutes = TRouteMap(['));
    });

    test('o main liga o mapa só quando há rotas; sem elas fica igual ao de antes', () {
      final proj = RadProject(dir: '.', name: 'App', forms: ['FormLivro', 'FormSobre'], mainForm: 'FormLivro');
      final antes = generateMain(proj);
      expect(generateMain(proj, routes: false), antes);
      final com = generateMain(proj, routes: true);
      expect(com, contains("import 'rad/rotas.g.dart';"));
      expect(com, contains('Application.routes = radRoutes;'));
      expect(com.indexOf('Application.routes'), lessThan(com.indexOf('Application.run(')));
    });
  });
}
