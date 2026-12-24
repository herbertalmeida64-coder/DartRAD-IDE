// O TSupabaseStorage (m4-importador-1-1-40): o envio de ficheiros ao Storage do Supabase, com o caminho, o
// tipo e o tamanho conferidos antes de qualquer pedido, e sem substituir objetos.
import 'dart:io';

import 'package:dartrad_studio/core/meta.dart';
import 'package:dartrad_studio/core/prop_help.dart';
import 'package:dartrad_studio/runtime/dartrad_rest.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

TSupabaseStorage _storage(List<http.Request> pedidos, {int status = 200}) {
  radHttpClient = () => MockClient((r) async {
        pedidos.add(r);
        return http.Response(status == 200 ? '{"Key":"ok"}' : 'sem permissão', status);
      });
  return TSupabaseStorage()
    ..name = 'Envio'
    ..connection = (TSupabaseConnection()
      ..url = 'https://abc.supabase.co/'
      ..anonKey = 'chave-anon')
    ..bucket = 'anexos';
}

void main() {
  tearDown(() => radHttpClient = http.Client.new);

  test('envia os bytes para o bucket e o caminho, sem substituir o que existe', () async {
    final pedidos = <http.Request>[];
    final s = _storage(pedidos);
    var feito = 0;
    s.onComplete = (_) => feito++;
    final onde = await s.uploadBytes([1, 2, 3], 'notas/12/capa final.png');
    expect(onde, 'notas/12/capa final.png');
    expect(s.objectPath, onde);
    expect(feito, 1);
    final r = pedidos.single;
    expect(r.method, 'POST');
    expect(r.url.toString(), 'https://abc.supabase.co/storage/v1/object/anexos/notas/12/capa%20final.png');
    expect(r.headers['apikey'], 'chave-anon');
    expect(r.headers['Authorization'], 'Bearer chave-anon');
    expect(r.headers['Content-Type'], 'image/png');
    expect(r.headers['x-upsert'], 'false');
    expect(r.bodyBytes, [1, 2, 3]);
  });

  test('caminhos que não servem não geram pedido', () async {
    final pedidos = <http.Request>[];
    final s = _storage(pedidos);
    for (final mau in ['', '/abs.png', 'a/../b.png', '../fora.png', 'a//b.png', 'a/b/', r'a\b.png', 'a/.png', 'x?y.png', 'a' * 301]) {
      await expectLater(s.uploadBytes([1], mau), throwsA(isA<ArgumentError>()), reason: mau);
    }
    expect(pedidos, isEmpty);
  });

  test('o bucket e a ligação têm de existir e servir', () async {
    final pedidos = <http.Request>[];
    final s = _storage(pedidos)..bucket = '../outro';
    await expectLater(s.uploadBytes([1], 'a.png'), throwsA(isA<StateError>()));
    s
      ..bucket = 'anexos'
      ..connection = null;
    await expectLater(s.uploadBytes([1], 'a.png'), throwsA(isA<StateError>()));
    expect(pedidos, isEmpty);
  });

  test('o tipo tem de estar em AllowedMimeTypes (com image/* para todas as imagens)', () async {
    final pedidos = <http.Request>[];
    final s = _storage(pedidos);
    s.allowedMimeTypes.assign(['application/pdf', 'image/*']);
    expect(await s.uploadBytes([1], 'a.pdf'), 'a.pdf');
    expect(await s.uploadBytes([1], 'b.JPG'), 'b.JPG');
    await expectLater(s.uploadBytes([1], 'c.txt'), throwsA(isA<ArgumentError>()));
    // Um tipo dado a mão também se confere.
    await expectLater(s.uploadBytes([1], 'd.pdf', contentType: 'text/html'), throwsA(isA<ArgumentError>()));
    expect(pedidos, hasLength(2));
  });

  test('o tamanho vê-se antes: MaxBytes recusa, 0 aceita', () async {
    final pedidos = <http.Request>[];
    final s = _storage(pedidos)..maxBytes = 3;
    await expectLater(s.uploadBytes([1, 2, 3, 4], 'a.png'), throwsA(isA<ArgumentError>()));
    expect(await s.uploadBytes([1, 2, 3], 'a.png'), 'a.png');
    s.maxBytes = 0;
    expect(await s.uploadBytes(List.filled(100, 1), 'b.png'), 'b.png');
    expect(pedidos, hasLength(2));
  });

  test('uploadFile lê o ficheiro e recusa um grande sem o ler', () async {
    final dir = Directory.systemTemp.createTempSync('rad_storage');
    addTearDown(() => dir.deleteSync(recursive: true));
    final pequeno = File('${dir.path}/foto.png')..writeAsBytesSync([9, 8, 7]);
    final grande = File('${dir.path}/enorme.png')..writeAsBytesSync(List.filled(50, 1));
    final pedidos = <http.Request>[];
    final s = _storage(pedidos)..maxBytes = 10;
    expect(await s.uploadFile(pequeno.path, 'fotos/foto.png'), 'fotos/foto.png');
    expect(pedidos.single.bodyBytes, [9, 8, 7]);
    await expectLater(s.uploadFile(grande.path, 'fotos/enorme.png'), throwsA(isA<ArgumentError>()));
    expect(pedidos, hasLength(1));
  });

  test('uma falha do servidor vai para o OnError; sem ele, para quem chamou', () async {
    final pedidos = <http.Request>[];
    final s = _storage(pedidos, status: 403);
    await expectLater(s.uploadBytes([1], 'a.png'), throwsA(isA<Exception>()));
    expect(s.lastError, isNotNull);
    expect(s.objectPath, '');
    var erros = 0;
    s.onError = (_) => erros++;
    expect(await s.uploadBytes([1], 'a.png'), isNull);
    expect(erros, 1);
    expect('${s.lastError}', contains('403'));
    expect(s.busy, isFalse);
  });

  test('o inspetor tem o componente, as propriedades e a ajuda em pt e en', () {
    final m = radMeta['TSupabaseStorage']!;
    expect(m.unit, 'rest');
    expect(m.props.map((p) => p.key), containsAll(['Connection', 'Bucket', 'AllowedMimeTypes', 'MaxBytes']));
    expect(m.events, ['OnComplete', 'OnError']);
    for (final lang in ['pt', 'en']) {
      for (final k in ['Bucket', 'AllowedMimeTypes', 'MaxBytes']) {
        expect(propHelp('TSupabaseStorage', k, lang: lang), isNotNull, reason: '$k $lang');
      }
      for (final e in m.events) {
        expect(eventHelp('TSupabaseStorage', e, lang: lang), isNotNull, reason: '$e $lang');
      }
    }
  });
}
