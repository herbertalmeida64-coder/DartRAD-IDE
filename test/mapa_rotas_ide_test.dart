// m7-importador-100-7, a parte do IDE: "O IDE mostra o mapa e abre o formulário de uma rota". O mapa é o
// rotas.json do projeto (lib/core/route_map.dart, do Produto), escrito pelo importador (rotas_import).
import 'dart:io';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/core/route_map.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/ui/mapa_rotas_dialog.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  late StudioController ctl;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mapa_rotas_');
    ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
    ctl.loadInMemory(RadProject(dir: dir.path, name: 'App', forms: ['Form1', 'Livro'], mainForm: 'Form1'), [
      (root: newFormModel('Form1'), code: initialUserUnit('Form1')),
      (root: newFormModel('Livro'), code: initialUserUnit('Livro')),
    ]);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  void routes(List<RadRoute> list) =>
      File(p.join(dir.path, routesFile)).writeAsStringSync(encodeRouteMap(list));

  test('sem rotas.json, o projeto não tem mapa', () {
    final m = ctl.routeMap();
    expect(m.routes, isEmpty);
    expect(m.exists, isFalse);
  });

  test('o mapa lê-se do rotas.json, com os problemas (um formulário que não existe)', () {
    routes(const [
      RadRoute(path: '/', form: 'Form1'),
      RadRoute(path: '/livros/:id', form: 'Livro', name: 'livro'),
      RadRoute(path: '/autor', form: 'Autor'),
    ]);
    final m = ctl.routeMap();
    expect(m.exists, isTrue);
    expect(m.routes.map((r) => r.path), ['/', '/livros/:id', '/autor']);
    expect(m.problems.join(' '), contains('Autor'));
  });

  // Revisão da Segurança ao d082d6f: um rotas.json enorme (de um projeto de fora) não se lê.
  test('um rotas.json acima de 1 MB recusa-se, com o aviso do ficheiro inválido', () {
    File(p.join(dir.path, routesFile)).writeAsStringSync(' ' * (1024 * 1024 + 1));
    final m = ctl.routeMap();
    expect(m.exists, isTrue);
    expect(m.routes, isEmpty);
    expect(m.problems.single, contains('1 MB'));
  });

  test('abrir a rota abre o formulário dela; um formulário que não há diz porquê', () {
    expect(ctl.openRouteForm(const RadRoute(path: '/livros/:id', form: 'Livro')), isTrue);
    expect(ctl.active!.name, 'Livro');
    expect(ctl.openRouteForm(const RadRoute(path: '/autor', form: 'Autor')), isFalse);
    expect(ctl.messages.last.text, contains('Autor'));
  });

  testWidgets('a janela do mapa mostra as rotas e um clique abre o formulário', (t) async {
    routes(const [
      RadRoute(path: '/', form: 'Form1'),
      RadRoute(path: '/livros/:id', form: 'Livro', name: 'livro'),
    ]);
    await t.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(onPressed: () => showRouteMapDialog(context, ctl), child: const Text('abrir')),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.text('/livros/:id'), findsOneWidget);
    expect(find.textContaining('id'), findsWidgets, reason: 'o parâmetro do caminho');
    await t.tap(find.text('/livros/:id'));
    await t.pumpAndSettle();
    expect(ctl.active!.name, 'Livro');
    expect(find.byKey(const ValueKey('route-map-dialog')), findsNothing, reason: 'fecha ao abrir o formulário');
  });

  testWidgets('sem mapa, a janela diz como se cria', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: ideTheme(),
        home: Builder(
          builder: (context) => TextButton(onPressed: () => showRouteMapDialog(context, ctl), child: const Text('abrir')),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    expect(find.textContaining(routesFile), findsWidgets);
  });
}
