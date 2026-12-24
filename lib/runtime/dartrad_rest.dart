// Copyright (c) 2026 VBC SoftSuite. Licensed under the MIT License (see LICENSE). DartRAD Runtime.
// SPDX-License-Identifier: MIT
// Licença MIT, também nas aplicações feitas com o DartRAD IDE (antes DartRAD Studio); ver LICENSE-RUNTIME.txt.
// =============================================================================
// Unidade opcional do DartRAD: REST e SUPABASE (TRESTClient, TRESTRequest,
// TSupabaseConnection, TSupabaseTable, TSupabaseStorage).
// Só entra nos projetos que usam um destes componentes: ao gravar, o DartRAD
// copia este ficheiro para lib/rad/ e acrescenta o pacote http ao pubspec.yaml.
// =============================================================================
import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'dartrad.dart';

/// Método de um pedido REST.
enum TRESTMethod { rmGET, rmPOST, rmPUT, rmPATCH, rmDELETE }

/// O cliente HTTP de todos os pedidos (os testes trocam-no por um falso).
http.Client Function() radHttpClient = http.Client.new;

/// `Nome: valor` por linha (Headers do inspetor) → mapa.
Map<String, String> _headerLines(TStrings s) => {
  for (final l in s.items)
    if (l.contains(':')) l.substring(0, l.indexOf(':')).trim(): l.substring(l.indexOf(':') + 1).trim(),
};

/// `nome=valor` por linha (Params do inspetor) → mapa.
Map<String, String> _paramLines(TStrings s) => {
  for (final l in s.items)
    if (l.contains('=')) l.substring(0, l.indexOf('=')).trim(): l.substring(l.indexOf('=') + 1).trim(),
};

/// O servidor de uma API REST (como o TRESTClient do Delphi): o endereço base e os
/// cabeçalhos comuns a todos os pedidos que o usam.
class TRESTClient extends TComponent {
  @override
  String get className => 'TRESTClient';

  /// Endereço base, por ex. `https://api.exemplo.pt/v1`.
  String get baseUrl => getProp('baseUrl', '');
  set baseUrl(String v) => putProp('baseUrl', v);

  /// Cabeçalhos de todos os pedidos, um por linha: `Authorization: Bearer …`.
  TStrings get headers => getStrings('headers');

  /// Segundos até desistir de um pedido.
  int get timeout => getInt('timeout', 30);
  set timeout(int v) => putProp('timeout', v);
}

/// Um pedido a uma API REST (como o TRESTRequest do Delphi). Liga-se a um [TRESTClient];
/// a resposta fica em [statusCode], [content] e [json] e, com [dataSet], os objetos da
/// resposta (ou os de [rootElement], por ex. `data.items`) passam a registos.
///
/// ```dart
/// restRequest1.params.assign(['q=lisboa']);
/// await restRequest1.execute();
/// labelEstado.caption = '${restRequest1.statusCode}';
/// ```
class TRESTRequest extends TComponent {
  @override
  String get className => 'TRESTRequest';

  /// O servidor (o endereço base e os cabeçalhos).
  TRESTClient? client;

  /// Onde pôr os registos da resposta (um TMemTable, por ex.).
  TDataSet? dataSet;

  TRESTMethod get method => getProp('method', TRESTMethod.rmGET);
  set method(TRESTMethod v) => putProp('method', v);

  /// O caminho depois do endereço base: `cidades/{id}`; o `{id}` vem de Params (`id=5`).
  String get resource => getProp('resource', '');
  set resource(String v) => putProp('resource', v);

  /// Parâmetros, um por linha (`nome=valor`): os que aparecem no Resource como `{nome}` vão
  /// para o caminho, os outros para a query (`?nome=valor`).
  TStrings get params => getStrings('params');

  /// Cabeçalhos só deste pedido, um por linha.
  TStrings get headers => getStrings('headers');

  /// Corpo do pedido (POST/PUT/PATCH), em geral JSON.
  String get body => getProp('body', '');
  set body(String v) => putProp('body', v);

  /// Caminho até à lista na resposta, com pontos: `data.items` ('' = a resposta toda).
  String get rootElement => getProp('rootElement', '');
  set rootElement(String v) => putProp('rootElement', v);

  /// Dar erro quando o servidor responde 4xx ou 5xx.
  bool get raiseOnError => getProp('raiseOnError', true);
  set raiseOnError(bool v) => putProp('raiseOnError', v);

  int statusCode = 0;
  String content = '';
  Object? json;
  Map<String, String> responseHeaders = const {};
  bool busy = false;
  Object? lastError;

  TNotifyEvent? onAfterExecute;

  /// Acontece quando o pedido falha ([lastError]); sem ele, o erro segue para quem chamou.
  TNotifyEvent? onError;

  /// O endereço completo deste pedido.
  Uri get url {
    final base = (client?.baseUrl ?? '').replaceFirst(RegExp(r'/+$'), '');
    var path = resource;
    final query = <String, String>{};
    for (final e in _paramLines(params).entries) {
      if (path.contains('{${e.key}}')) {
        path = path.replaceAll('{${e.key}}', Uri.encodeComponent(e.value));
      } else {
        query[e.key] = e.value;
      }
    }
    final joined = path.isEmpty ? base : (base.isEmpty ? path : '$base/${path.replaceFirst(RegExp(r'^/+'), '')}');
    final u = Uri.parse(joined);
    return query.isEmpty ? u : u.replace(queryParameters: {...u.queryParameters, ...query});
  }

  /// Faz o pedido e espera pela resposta.
  Future<void> execute() async {
    busy = true;
    lastError = null;
    changed();
    final c = radHttpClient();
    try {
      final h = {
        ...?(client == null ? null : _headerLines(client!.headers)),
        ..._headerLines(headers),
        if (body.isNotEmpty && method != TRESTMethod.rmGET) 'Content-Type': 'application/json',
      };
      final req = http.Request(method.name.substring(2), url)..headers.addAll(h);
      if (body.isNotEmpty && method != TRESTMethod.rmGET) req.body = body;
      final resp = await http.Response.fromStream(await c.send(req).timeout(Duration(seconds: client?.timeout ?? 30)));
      statusCode = resp.statusCode;
      content = utf8.decode(resp.bodyBytes, allowMalformed: true);
      responseHeaders = resp.headers;
      json = null;
      if (content.trim().isNotEmpty) {
        try {
          json = jsonDecode(content);
        } on FormatException {
          json = null; // não era JSON: fica só o content
        }
      }
      if (raiseOnError && statusCode >= 400) {
        throw Exception(
          'O servidor respondeu $statusCode: ${content.length > 200 ? content.substring(0, 200) : content}',
        );
      }
      final ds = dataSet;
      if (ds != null) ds.setRows(_records(json));
      onAfterExecute?.call(this);
    } catch (e) {
      lastError = e;
      if (onError == null) rethrow;
      onError!(this);
    } finally {
      c.close();
      busy = false;
      changed();
    }
  }

  /// Os registos que a resposta traz (seguindo o [rootElement]).
  List<TRecord> _records(Object? v) {
    for (final part in rootElement.split('.').where((s) => s.isNotEmpty)) {
      v = v is Map ? v[part] : null;
    }
    if (v is Map) v = [v];
    if (v is! List) return const [];
    return [
      for (final r in v)
        if (r is Map) r.map((k, x) => MapEntry('$k', x)) else {'value': r},
    ];
  }
}

/// A ligação a um projeto Supabase: o endereço (`https://xxxx.supabase.co`) e a chave
/// pública (anon). Para pedidos com sessão, põe o token do utilizador em [accessToken].
class TSupabaseConnection extends TComponent {
  @override
  String get className => 'TSupabaseConnection';

  String get url => getProp('url', '');
  set url(String v) => putProp('url', v);

  /// A chave pública ("anon") do projeto. Nunca ponhas aqui a service_role.
  String get anonKey => getProp('anonKey', '');
  set anonKey(String v) => putProp('anonKey', v);

  /// O token da sessão do utilizador (JWT), se a tabela exige login; null = anónimo.
  String? accessToken;

  /// Os cabeçalhos do PostgREST para esta ligação.
  @protected
  Map<String, String> get restHeaders => {
    'apikey': anonKey,
    'Authorization': 'Bearer ${accessToken ?? anonKey}',
    'Content-Type': 'application/json',
  };

  Uri tableUrl(String table, [Map<String, String> query = const {}]) {
    final base = url.replaceFirst(RegExp(r'/+$'), '');
    return Uri.parse('$base/rest/v1/$table').replace(queryParameters: query.isEmpty ? null : query);
  }
}

/// Uma tabela do Supabase como conjunto de dados: Open lê (com Select, Filter, OrderBy e
/// Limit), Post grava (insere ou muda) e Delete apaga, pelo PostgREST e pela chave
/// [primaryKey]. As regras de acesso (RLS) do Supabase continuam a mandar.
class TSupabaseTable extends TDataSet {
  @override
  String get className => 'TSupabaseTable';

  TSupabaseConnection? connection;

  String get tableName => getProp('tableName', '');
  set tableName(String v) => putProp('tableName', v);

  /// As colunas a ler (`*`, ou `id,titulo,autor(nome)`).
  String get select => getProp('select', '*');
  set select(String v) => putProp('select', v);

  /// Filtros do PostgREST, separados por `&`: `estado=eq.publicado&tipo=eq.aviso`.
  String get filter => getProp('filter', '');
  set filter(String v) => putProp('filter', v);

  /// Ordem: `criado_em.desc` ou `nome.asc,id.asc`.
  String get orderBy => getProp('orderBy', '');
  set orderBy(String v) => putProp('orderBy', v);

  /// Máximo de registos (0 = os que o servidor der).
  int get limit => getInt('limit', 0);
  set limit(int v) => putProp('limit', v);

  /// Quantos registos saltar antes de ler (0 = desde o princípio). Com [limit], é o princípio da página:
  /// [nextPage], [prevPage] e [firstPage] mudam-no por um [limit] e voltam a ler.
  int get offset => getInt('offset', 0);
  set offset(int v) => putProp('offset', v);

  int _lastCount = 0;

  /// A página atual, a partir de 1 (sempre 1 sem [limit]).
  int get page => limit > 0 ? math.max(0, offset) ~/ limit + 1 : 1;

  /// Se pode haver mais registos: a última leitura veio cheia (com [limit]).
  bool get hasNextPage => limit > 0 && _lastCount >= limit;

  /// Lê a página [to] (o Offset passa a ser dela); se a leitura falhar, o Offset volta onde estava.
  Future<void> _goTo(int to) async {
    final before = offset;
    offset = to;
    try {
      await open();
    } catch (_) {
      offset = before;
      rethrow;
    }
    if (lastError != null) offset = before;
  }

  /// A página seguinte, se a última leitura veio cheia.
  Future<void> nextPage() async {
    if (hasNextPage) await _goTo(math.max(0, offset) + limit);
  }

  /// A página anterior (nada, se já está na primeira).
  Future<void> prevPage() async {
    if (limit > 0 && offset > 0) await _goTo(math.max(0, offset - limit));
  }

  /// A primeira página.
  Future<void> firstPage() => _goTo(0);

  /// A coluna que identifica cada registo (para mudar e apagar).
  String get primaryKey => getProp('primaryKey', 'id');
  set primaryKey(String v) => putProp('primaryKey', v);

  TSupabaseConnection get _conn {
    final c = connection;
    if (c == null) throw StateError('$name: falta a Connection (um TSupabaseConnection).');
    if (tableName.isEmpty) throw StateError('$name: falta o TableName.');
    return c;
  }

  Future<Object?> _send(String method, Uri url, {Object? body, bool representation = false}) async {
    final c = radHttpClient();
    try {
      final req = http.Request(method, url)
        ..headers.addAll(_conn.restHeaders)
        ..headers.addAll({if (representation) 'Prefer': 'return=representation'});
      if (body != null) req.body = jsonEncode(body);
      final resp = await http.Response.fromStream(await c.send(req).timeout(const Duration(seconds: 30)));
      final text = utf8.decode(resp.bodyBytes, allowMalformed: true);
      if (resp.statusCode >= 400) {
        throw Exception('Supabase respondeu ${resp.statusCode}: ${text.length > 200 ? text.substring(0, 200) : text}');
      }
      return text.trim().isEmpty ? null : jsonDecode(text);
    } finally {
      c.close();
    }
  }

  Map<String, String> _byKey(TRecord row) {
    final id = row[primaryKey];
    if (id == null) throw StateError('$name: o registo não tem $primaryKey.');
    return {primaryKey: 'eq.$id'};
  }

  TRecord? _first(Object? v) =>
      v is List && v.isNotEmpty && v.first is Map ? (v.first as Map).map((k, x) => MapEntry('$k', x)) : null;

  @override
  Future<List<TRecord>> doLoad() async {
    final q = <String, String>{
      'select': select,
      for (final f in filter.split('&'))
        if (f.contains('=')) f.substring(0, f.indexOf('=')).trim(): f.substring(f.indexOf('=') + 1).trim(),
      if (orderBy.isNotEmpty) 'order': orderBy,
      if (limit > 0) 'limit': '$limit',
      if (offset > 0) 'offset': '$offset',
    };
    final v = await _send('GET', _conn.tableUrl(tableName, q));
    final rows = v is! List
        ? const <TRecord>[]
        : [
            for (final r in v)
              if (r is Map) r.map((k, x) => MapEntry('$k', x)),
          ];
    _lastCount = rows.length;
    return rows;
  }

  @override
  Future<TRecord?> doInsert(TRecord row) async =>
      _first(await _send('POST', _conn.tableUrl(tableName), body: row, representation: true)) ?? row;

  @override
  Future<TRecord?> doUpdate(TRecord before, TRecord after) async {
    final changes = {
      for (final e in after.entries)
        if (before[e.key] != e.value) e.key: e.value,
    };
    if (changes.isEmpty) return after;
    final v = await _send('PATCH', _conn.tableUrl(tableName, _byKey(before)), body: changes, representation: true);
    return _first(v) ?? after;
  }

  @override
  Future<void> doDelete(TRecord row) => _send('DELETE', _conn.tableUrl(tableName, _byKey(row)));
}

/// O envio de ficheiros ao Storage de um projeto Supabase (a API `storage/v1/object`). Um ficheiro só sai
/// depois de se conferir o caminho do objeto, o tipo ([allowedMimeTypes]) e o tamanho ([maxBytes], visto antes
/// de o ler). Nunca substitui um objeto que já exista. As regras do bucket (RLS do `storage.objects`) continuam
/// a mandar; para um bucket privado o caminho deve ser atribuído por quem manda no servidor.
///
/// ```dart
/// final onde = await supabaseStorage1.uploadFile(caminho, 'notas/${nota.id}/capa.png');
/// ```
class TSupabaseStorage extends TComponent {
  @override
  String get className => 'TSupabaseStorage';

  /// A ligação ao projeto (o endereço e a chave).
  TSupabaseConnection? connection;

  /// O bucket (letras, dígitos, `_`, `-` e `.`).
  String get bucket => getProp('bucket', '');
  set bucket(String v) => putProp('bucket', v);

  /// Os tipos aceites, um por linha (`image/png`, ou `image/*`). Vazio = qualquer tipo.
  TStrings get allowedMimeTypes => getStrings('allowedMimeTypes');

  /// O tamanho máximo de um ficheiro, em bytes (10 MB por omissão; 0 = o que o servidor aceitar).
  int get maxBytes => getInt('maxBytes', 10485760);
  set maxBytes(int v) => putProp('maxBytes', v);

  /// O caminho do último objeto enviado (só de leitura; vazio antes do 1.º envio).
  String objectPath = '';

  bool busy = false;
  Object? lastError;

  /// Acontece quando um envio acaba bem ([objectPath] diz onde ficou).
  TNotifyEvent? onComplete;

  /// Acontece quando um envio falha ([lastError]); sem ele, o erro segue para quem chamou.
  TNotifyEvent? onError;

  static final _bucketName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]{0,62}$');
  static final _segment = RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_. -]{0,98}$');
  static const _mimes = {
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'webp': 'image/webp',
    'svg': 'image/svg+xml',
    'pdf': 'application/pdf',
    'txt': 'text/plain',
    'md': 'text/markdown',
    'csv': 'text/csv',
    'json': 'application/json',
    'mp3': 'audio/mpeg',
    'wav': 'audio/wav',
    'mp4': 'video/mp4',
  };

  /// Porque é que [path] não serve como caminho de um objeto (null se serve): segmentos com letras, dígitos,
  /// `_`, `.`, `-` e espaço, sem `.` nem `..`, sem barra no princípio nem no fim e com pouco comprimento.
  static String? pathProblem(String path) {
    if (path.isEmpty) return 'o caminho do objeto está vazio';
    if (path.length > 300) return 'o caminho do objeto é comprido de mais';
    for (final seg in path.split('/')) {
      if (!_segment.hasMatch(seg)) return 'o caminho do objeto «$path» tem um nome que não serve («$seg»)';
    }
    return null;
  }

  /// O tipo pelo fim do nome (`application/octet-stream` se não o conhece).
  static String mimeOf(String name) => _mimes[name.split('.').last.toLowerCase()] ?? 'application/octet-stream';

  bool _mimeAllowed(String mime) {
    final allowed = [for (final m in allowedMimeTypes.items) if (m.trim().isNotEmpty) m.trim().toLowerCase()];
    if (allowed.isEmpty) return true;
    final m = mime.toLowerCase();
    return allowed.any((a) => a == m || (a.endsWith('/*') && m.startsWith(a.substring(0, a.length - 1))));
  }

  void _check(String path, String mime, int size) {
    final c = connection;
    if (c == null) throw StateError('$name: falta a Connection (um TSupabaseConnection).');
    if (!_bucketName.hasMatch(bucket)) throw StateError('$name: o Bucket «$bucket» não serve.');
    final problem = pathProblem(path);
    if (problem != null) throw ArgumentError('$name: $problem');
    if (!_mimeAllowed(mime)) throw ArgumentError('$name: o tipo $mime não está em AllowedMimeTypes');
    if (maxBytes > 0 && size > maxBytes) throw ArgumentError('$name: o ficheiro tem $size bytes e o máximo é $maxBytes');
  }

  Future<String?> _run(Future<String> Function() f) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      objectPath = await f();
      onComplete?.call(this);
      return objectPath;
    } catch (e) {
      lastError = e;
      if (onError == null) rethrow;
      onError!(this);
      return null;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Envia [bytes] para [path] (o caminho do objeto no bucket). Devolve o caminho, ou null se falhou e há
  /// [onError]. [contentType] omitido = pelo fim do nome.
  Future<String?> uploadBytes(List<int> bytes, String path, {String? contentType}) => _run(() async {
    final mime = contentType ?? mimeOf(path);
    _check(path, mime, bytes.length);
    return _post(bytes, path, mime);
  });

  /// Lê o ficheiro [filePath] e envia-o para [path]. O tamanho vê-se antes de o ler; não funciona na web.
  Future<String?> uploadFile(String filePath, String path) => _run(() async {
    if (kIsWeb) throw UnsupportedError('$name: na web usa uploadBytes');
    final file = io.File(filePath);
    final mime = mimeOf(filePath);
    _check(path, mime, await file.length());
    final bytes = await file.readAsBytes();
    // Um ficheiro que cresceu entre a medição e a leitura também não passa o limite.
    _check(path, mime, bytes.length);
    return _post(bytes, path, mime);
  });

  Future<String> _post(List<int> bytes, String path, String mime) async {
    final conn = connection!;
    final base = conn.url.replaceFirst(RegExp(r'/+$'), '');
    final url = Uri.parse('$base/storage/v1/object/$bucket/${path.split('/').map(Uri.encodeComponent).join('/')}');
    final c = radHttpClient();
    try {
      final req = http.Request('POST', url)
        ..headers.addAll(conn.restHeaders)
        ..headers['Content-Type'] = mime
        ..headers['x-upsert'] = 'false'
        ..bodyBytes = bytes;
      final resp = await http.Response.fromStream(await c.send(req).timeout(const Duration(seconds: 60)));
      if (resp.statusCode >= 400) {
        final text = utf8.decode(resp.bodyBytes, allowMalformed: true);
        throw Exception('O armazenamento respondeu ${resp.statusCode}: ${text.length > 200 ? text.substring(0, 200) : text}');
      }
      return path;
    } finally {
      c.close();
    }
  }
}
