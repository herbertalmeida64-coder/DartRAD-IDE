// A consulta paginada do TSupabaseTable (m4-importador-1-1-39): Offset e as páginas por Limit.
import 'dart:convert';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad_rest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Uma tabela com [total] registos no servidor, que responde ao limit e ao offset do pedido.
TSupabaseTable _tabela(List<http.Request> pedidos, {int total = 5, int limit = 2}) {
  radHttpClient = () => MockClient((r) async {
        pedidos.add(r);
        final off = int.tryParse(r.url.queryParameters['offset'] ?? '') ?? 0;
        final lim = int.tryParse(r.url.queryParameters['limit'] ?? '') ?? total;
        return http.Response(
          jsonEncode([
            for (var i = off; i < total && i < off + lim; i++) {'id': i + 1},
          ]),
          200,
        );
      });
  return TSupabaseTable()
    ..connection = (TSupabaseConnection()
      ..url = 'https://abc.supabase.co'
      ..anonKey = 'chave')
    ..tableName = 'avisos'
    ..limit = limit;
}

void main() {
  tearDown(() => radHttpClient = http.Client.new);

  test('sem Offset o pedido é o de sempre', () async {
    final pedidos = <http.Request>[];
    final t = _tabela(pedidos);
    await t.open();
    expect(pedidos.single.url.queryParameters.containsKey('offset'), isFalse);
    expect(pedidos.single.url.queryParameters['limit'], '2');
    expect(t.page, 1);
  });

  test('Offset e Limit vão no pedido', () async {
    final pedidos = <http.Request>[];
    final t = _tabela(pedidos)..offset = 4;
    await t.open();
    expect(pedidos.single.url.queryParameters['offset'], '4');
    expect(t.recordCount, 1);
    expect(t['id'], 5);
  });

  test('as páginas andam por Limit, sem passar do fim nem do princípio', () async {
    final pedidos = <http.Request>[];
    final t = _tabela(pedidos);
    await t.open();
    expect((t.page, t.hasNextPage, t.recordCount), (1, true, 2));
    await t.nextPage();
    expect((t.offset, t.page, t.hasNextPage, t['id']), (2, 2, true, 3));
    await t.nextPage();
    expect((t.offset, t.page, t.hasNextPage, t.recordCount), (4, 3, false, 1));
    final antes = pedidos.length;
    await t.nextPage(); // não há mais: nada a pedir
    expect((t.offset, pedidos.length), (4, antes));
    await t.prevPage();
    expect((t.offset, t['id']), (2, 3));
    await t.firstPage();
    expect((t.offset, t.page, t['id']), (0, 1, 1));
    final aqui = pedidos.length;
    await t.prevPage(); // já na primeira
    expect((t.offset, pedidos.length), (0, aqui));
  });

  test('uma página vazia não tem página seguinte; sem Limit as páginas não andam', () async {
    final pedidos = <http.Request>[];
    final vazia = _tabela(pedidos, total: 0);
    await vazia.open();
    expect(vazia.hasNextPage, isFalse);
    final semLimite = _tabela(pedidos, limit: 0);
    await semLimite.open();
    await semLimite.nextPage();
    expect((semLimite.offset, semLimite.hasNextPage, semLimite.page), (0, false, 1));
  });

  test('um Offset negativo conta como 0', () async {
    final pedidos = <http.Request>[];
    final t = _tabela(pedidos)..offset = -3;
    await t.open();
    expect(pedidos.single.url.queryParameters.containsKey('offset'), isFalse);
  });

  test('se a leitura falha, o Offset volta onde estava', () async {
    final pedidos = <http.Request>[];
    final t = _tabela(pedidos);
    await t.open();
    radHttpClient = () => MockClient((r) async => http.Response('erro', 500));
    var erros = 0;
    t.onError = (_) => erros++;
    await t.nextPage();
    expect((t.offset, erros), (0, 1));
  });

  test('o inspetor tem o Offset, com ajuda em pt e en', () {
    expect(radMeta['TSupabaseTable']!.props.map((p) => p.key), contains('Offset'));
    expect(propHelp('TSupabaseTable', 'Offset'), isNotNull);
    expect(propHelp('TSupabaseTable', 'Offset', lang: 'en'), isNotNull);
  });
}
