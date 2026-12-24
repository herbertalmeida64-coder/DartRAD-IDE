import 'dart:convert';

import 'package:dartrad_studio/core/codegen.dart';
import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/model.dart';
import 'package:dartrad_studio/core/project_io.dart';
import 'package:dartrad_studio/ide/controller.dart';
import 'package:dartrad_studio/runtime/dartrad.dart';
import 'package:dartrad_studio/runtime/dartrad_rest.dart';
import 'package:dartrad_studio/ui/studio_page.dart';
import 'package:dartrad_studio/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

TMemTable _people() => TMemTable()
  ..name = 'MemTable1'
  ..jsonData = '[{"id": 1, "nome": "Ana", "valor": 10}, {"id": 2, "nome": "Rui", "valor": 5}]';

StudioController _ctl() {
  final ctl = StudioController(settings: StudioSettings(), runtimeSource: '');
  final proj = RadProject(dir: '.', name: 'Teste', forms: ['Form1'], mainForm: 'Form1');
  ctl.loadInMemory(proj, [(root: newFormModel('Form1'), code: initialUserUnit('Form1'))]);
  return ctl;
}

void main() {
  tearDown(() => radHttpClient = http.Client.new);

  group('TDataSet / TMemTable', () {
    test('abre o JsonData e navega como no Delphi', () async {
      final t = _people();
      var scrolls = 0;
      t.onAfterScroll = (_) => scrolls++;
      await t.open();
      expect(t.state, TDataSetState.dsBrowse);
      expect(t.recordCount, 2);
      expect(t.recNo, 1);
      expect(t.bof, isTrue);
      expect(t['nome'], 'Ana');
      t.next();
      expect(t.fieldText('nome'), 'Rui');
      expect(t.eof, isTrue);
      t.next(); // já no último: fica
      expect(t.recNo, 2);
      t.first();
      expect(t.fieldNames, ['id', 'nome', 'valor']);
      expect(scrolls, 3); // open, next, first
    });

    test('editar, cancelar, gravar, inserir e apagar', () async {
      final t = _people();
      await t.open();
      t['nome'] = 'Ana Maria';
      expect(t.state, TDataSetState.dsEdit);
      t.cancel();
      expect(t['nome'], 'Ana');

      var posts = 0;
      t.onAfterPost = (_) => posts++;
      t['nome'] = 'Ana Maria';
      await t.post();
      expect(t.rows.first['nome'], 'Ana Maria');
      expect(t.state, TDataSetState.dsBrowse);

      t.insert({'id': 3, 'nome': 'Eva'});
      expect(t.state, TDataSetState.dsInsert);
      expect(t['nome'], 'Eva');
      await t.post();
      expect(t.recordCount, 3);
      expect(t.recNo, 3);
      expect(posts, 2);

      await t.delete();
      expect(t.recordCount, 2);
      expect(t['nome'], 'Rui');
    });

    test('mudar de registo a meio de uma edição desiste dela', () async {
      final t = _people();
      await t.open();
      t['nome'] = 'X';
      t.next();
      expect(t.rows.first['nome'], 'Ana');
      expect(t.state, TDataSetState.dsBrowse);
    });

    test('JsonData inválido: OnError com lastError, ou exceção sem ele', () async {
      final t = TMemTable()..jsonData = '{"nao": "lista"}';
      await expectLater(t.open(), throwsA(isA<FormatException>()));
      Object? seen;
      t.onError = (s) => seen = (s as TDataSet).lastError;
      await t.open();
      expect(seen, isA<FormatException>());
      expect(t.recordCount, 0);
    });

    test('TDataSource, TDBText, TDBEdit e TDBListView seguem o registo atual', () async {
      final t = _people();
      await t.open();
      final ds = TDataSource()..dataSet = t;
      final text = TDBText()..dataField = 'nome';
      expect(text.caption, '[nome]'); // sem dados: o nome do campo
      text.dataSource = ds;
      final edit = TDBEdit()
        ..dataSource = ds
        ..dataField = 'nome';
      final list = TDBListView()
        ..dataSource = ds
        ..titleField = 'nome'
        ..trailingField = 'valor';

      expect(text.caption, 'Ana');
      expect(edit.text, 'Ana');
      expect([for (final i in list.effectiveItems) i.title], ['Ana', 'Rui']);
      expect(list.effectiveItems.last.trailing, '5');

      list.itemTapped(1); // tocar na lista muda o registo atual
      expect(t.recNo, 2);
      expect(text.caption, 'Rui');
      expect(edit.text, 'Rui');

      edit.text = 'Rui Pedro'; // escrever no DBEdit edita o registo
      expect(t.state, TDataSetState.dsEdit);
      expect(text.caption, 'Rui Pedro');
      await t.post();
      expect(list.effectiveItems.last.title, 'Rui Pedro');
    });
  });

  group('REST', () {
    test('TRESTRequest: Resource com {id}, query, cabeçalhos e registos num TMemTable', () async {
      late http.Request seen;
      radHttpClient = () => MockClient((r) async {
        seen = r;
        return http.Response(
          jsonEncode({
            'data': {
              'items': [
                {'id': 1, 'titulo': 'Um'},
                {'id': 2, 'titulo': 'Dois'},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      final client = TRESTClient()
        ..baseUrl = 'https://api.exemplo.pt/v1/'
        ..headers.assign(['Accept: application/json']);
      final mem = TMemTable();
      final req = TRESTRequest()
        ..client = client
        ..resource = 'livros/{id}/capitulos'
        ..rootElement = 'data.items'
        ..dataSet = mem;
      req.params.assign(['id=7', 'pagina=2']);
      var done = 0;
      req.onAfterExecute = (_) => done++;
      await req.execute();

      expect(seen.method, 'GET');
      expect(seen.url.toString(), 'https://api.exemplo.pt/v1/livros/7/capitulos?pagina=2');
      expect(seen.headers['Accept'], 'application/json');
      expect(req.statusCode, 200);
      expect(done, 1);
      expect(mem.recordCount, 2);
      expect(mem['titulo'], 'Um');
    });

    test('TRESTRequest: POST com corpo JSON; erro 4xx lança ou vai para OnError', () async {
      late http.Request seen;
      radHttpClient = () => MockClient((r) async {
        seen = r;
        return http.Response('{"erro": "proibido"}', 403);
      });
      final req = TRESTRequest()
        ..client = (TRESTClient()..baseUrl = 'https://x.pt')
        ..method = TRESTMethod.rmPOST
        ..resource = 'avisos'
        ..body = '{"titulo": "Olá"}';
      await expectLater(req.execute(), throwsA(isA<Exception>()));
      expect(seen.method, 'POST');
      expect(seen.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(seen.body), {'titulo': 'Olá'});
      expect(req.statusCode, 403);

      var errors = 0;
      req.onError = (_) => errors++;
      await req.execute();
      expect(errors, 1);

      req
        ..onError = null
        ..raiseOnError = false;
      await req.execute(); // sem erro: o programa vê o statusCode
      expect(req.statusCode, 403);
      expect((req.json as Map)['erro'], 'proibido');
    });

    test('TSupabaseTable: ler com filtros, inserir, mudar e apagar pela chave', () async {
      final calls = <http.Request>[];
      radHttpClient = () => MockClient((r) async {
        calls.add(r);
        switch (r.method) {
          case 'GET':
            return http.Response(
              jsonEncode([
                {'id': 1, 'titulo': 'Culto'},
                {'id': 2, 'titulo': 'Estudo'},
              ]),
              200,
            );
          case 'POST':
            return http.Response(
              jsonEncode([
                {...jsonDecode(r.body) as Map, 'id': 3},
              ]),
              201,
            );
          case 'PATCH':
            return http.Response(
              jsonEncode([
                {'id': 1, 'titulo': jsonDecode(r.body)['titulo']},
              ]),
              200,
            );
          default:
            return http.Response('', 204);
        }
      });
      final conn = TSupabaseConnection()
        ..url = 'https://abc.supabase.co/'
        ..anonKey = 'chave-anon';
      final t = TSupabaseTable()
        ..connection = conn
        ..tableName = 'avisos'
        ..select = 'id,titulo'
        ..filter = 'estado=eq.publicado&ano=gte.2020'
        ..orderBy = 'id.asc'
        ..limit = 50;
      await t.open();
      final get = calls.single;
      expect(get.url.path, '/rest/v1/avisos');
      expect(get.url.queryParameters, {
        'select': 'id,titulo',
        'estado': 'eq.publicado',
        'ano': 'gte.2020',
        'order': 'id.asc',
        'limit': '50',
      });
      expect(get.headers['apikey'], 'chave-anon');
      expect(get.headers['Authorization'], 'Bearer chave-anon');
      expect(t.recordCount, 2);

      t.insert({'titulo': 'Novo'});
      await t.post();
      expect(calls.last.method, 'POST');
      expect(calls.last.headers['Prefer'], 'return=representation');
      expect(t['id'], 3); // o id vem do servidor

      t.first();
      t['titulo'] = 'Culto de domingo';
      await t.post();
      final patch = calls.last;
      expect(patch.method, 'PATCH');
      expect(patch.url.queryParameters, {'id': 'eq.1'});
      expect(jsonDecode(patch.body), {'titulo': 'Culto de domingo'}); // só o que mudou
      expect(t['titulo'], 'Culto de domingo');

      conn.accessToken = 'jwt-do-utilizador';
      await t.delete();
      expect(calls.last.method, 'DELETE');
      expect(calls.last.url.queryParameters, {'id': 'eq.1'});
      expect(calls.last.headers['Authorization'], 'Bearer jwt-do-utilizador');
      expect(t.recordCount, 2);
    });

    test('TSupabaseTable sem Connection: o erro diz o que falta', () async {
      final t = TSupabaseTable()
        ..name = 'Avisos'
        ..tableName = 'avisos';
      await expectLater(t.open(), throwsA(isA<StateError>()));
    });
  });

  group('ligações entre componentes', () {
    test('compIsA: o TMemTable e o TSupabaseTable servem como TDataSet', () {
      expect(compIsA('TMemTable', 'TDataSet'), isTrue);
      expect(compIsA('TSupabaseTable', 'TDataSet'), isTrue);
      expect(compIsA('TDataSource', 'TDataSet'), isFalse);
      expect(compIsA('TDataSource', 'TDataSource'), isTrue);
    });

    test('o código gerado liga depois de criar todos, e salta nomes que não existem', () {
      final form = newFormModel('Form1');
      form.children.addAll([
        CompModel(type: 'TDBEdit', name: 'DbEdit1', props: {'DataSource': 'DataSource1', 'DataField': 'nome'}),
        CompModel(type: 'TDataSource', name: 'DataSource1', props: {'DataSet': 'MemTable1'}),
        CompModel(type: 'TMemTable', name: 'MemTable1'),
        CompModel(type: 'TDBText', name: 'DbText1', props: {'DataSource': 'Apagado'}),
      ]);
      for (final c in form.children) {
        c.parent = form;
      }
      final code = generateFormBase(form);
      expect(code, isNot(contains('..dataSource')));
      final link = code.indexOf('dbEdit1.dataSource = dataSource1;');
      expect(link, greaterThan(code.indexOf('memTable1 = TMemTable()')));
      expect(code, contains('dataSource1.dataSet = memTable1;'));
      expect(code, isNot(contains('apagado')));
    });

    testWidgets('designer: os componentes Data põem-se, e renomear/apagar acompanha as ligações', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final ctl = _ctl();
      await tester.pumpWidget(
        MaterialApp(
          theme: ideTheme(),
          home: StudioPage(ctl: ctl),
        ),
      );
      await tester.pumpAndSettle();
      final root = ctl.active!.root;
      var y = 0.0;
      for (final m in radComponents.where((m) => m.page == 'Data')) {
        expect(ctl.addComponent(m.type, root, Offset(8, y += 40)), isNotNull, reason: m.type);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);

      final src = root.find('DataSource1')!;
      final edit = root.find('DbEdit1')!;
      edit.props['DataSource'] = 'DataSource1';
      src.props['DataSet'] = 'MemTable1';
      expect(ctl.rename(src, 'dsPessoas'), isNull);
      expect(edit.props['DataSource'], 'dsPessoas');

      ctl.select(root.find('MemTable1'));
      ctl.deleteSelected();
      expect(src.props.containsKey('DataSet'), isFalse);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
