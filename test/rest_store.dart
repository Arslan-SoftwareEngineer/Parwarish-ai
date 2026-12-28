import 'dart:convert';
import 'dart:io';
import 'package:parwarish_ai/data/auth_gateway.dart';
import 'package:parwarish_ai/data/store.dart';

/// Talks to the Firestore emulator as the signed-in test user, so the app's
/// own repository can be run against the real security rules.
class RestStore extends DataStore {
  RestStore(this.auth, this.host);
  final MemoryAuthGateway auth;
  final String host;
  static const _project = 'demo-parwarish';
  static const _root = 'projects/$_project/databases/(default)/documents';
  final _http = HttpClient();
  int _n = 0;

  /// The emulator accepts unsigned sign-in tokens.
  String get _token {
    final u = auth.current;
    if (u == null) return 'owner';
    String part(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return '${part({'alg': 'none', 'typ': 'JWT'})}.${part({'sub': u.uid, 'user_id': u.uid, 'email': u.email, 'email_verified': u.verified, 'aud': _project, 'iss': 'https://securetoken.google.com/$_project', 'iat': now, 'exp': now + 3600, 'firebase': {'sign_in_provider': 'password'}})}.';
  }

  Future<dynamic> _call(String method, String path, [Object? body]) async {
    final r = await _http.openUrl(method, Uri.parse('http://$host/v1/$path'));
    r.headers.set('Authorization', 'Bearer $_token');
    if (body != null) {
      r.headers.contentType = ContentType.json;
      r.add(utf8.encode(jsonEncode(body)));
    }
    final res = await r.close();
    final text = await res.transform(utf8.decoder).join();
    if (res.statusCode == 404) return null;
    if (res.statusCode == 403) throw Refused('$method $path $text');
    if (res.statusCode != 200) throw StateError('$method $path: ${res.statusCode} $text');
    return jsonDecode(text);
  }

  Map<String, dynamic> _enc(Object? v) => switch (v) {
        null => {'nullValue': null},
        bool() => {'booleanValue': v},
        int() => {'integerValue': '$v'},
        List() => {'arrayValue': {'values': [for (final x in v) _enc(x)]}},
        Map() => {'mapValue': {'fields': {for (final e in v.entries) '${e.key}': _enc(e.value)}}},
        _ => {'stringValue': '$v'},
      };

  Object? _dec(Map<String, dynamic> v) {
    final e = v.entries.first;
    return switch (e.key) { 'integerValue' => int.parse(e.value), 'nullValue' => null, 'arrayValue' => [for (final x in (e.value['values'] ?? []) as List) _dec(x)], 'mapValue' => {for (final f in ((e.value['fields'] ?? {}) as Map<String, dynamic>).entries) f.key: _dec(f.value)}, _ => e.value };
  }

  Doc _doc(Map<String, dynamic> d) => {for (final e in ((d['fields'] ?? {}) as Map<String, dynamic>).entries) e.key: _dec(e.value), 'id': (d['name'] as String).split('/').last};

  @override
  String newId() => 'r${++_n}x${DateTime.now().microsecondsSinceEpoch}';

  @override
  Future<Doc?> get(String path) async {
    final d = await _call('GET', '$_root/$path');
    return d == null ? null : _doc(d);
  }

  @override
  Future<void> commit(List<Write> writes) => _call('POST', '$_root:commit', {
        'writes': [
          for (final w in writes)
            if (w.data == null)
              {'delete': '$_root/${w.path}'}
            else
              {
                'update': {'name': '$_root/${w.path}', 'fields': {for (final e in w.data!.entries) if (e.value is! ServerTime && e.key != 'id') e.key: _enc(e.value)}},
                if (w.merge) 'updateMask': {'fieldPaths': [for (final k in w.data!.keys) if (k != 'id') k]},
                if (w.data!.values.any((v) => v is ServerTime)) 'updateTransforms': [for (final e in w.data!.entries) if (e.value is ServerTime) {'fieldPath': e.key, 'setToServerValue': 'REQUEST_TIME'}],
              },
        ],
      });

  Future<List<Doc>> _query(String collection, {Map<String, Object?> where = const {}, String? contains, Object? value, String? latest, int? limit}) async {
    final cut = collection.lastIndexOf('/');
    final filters = [
      for (final w in where.entries) {'fieldFilter': {'field': {'fieldPath': w.key}, 'op': 'EQUAL', 'value': _enc(w.value)}},
      if (contains != null) {'fieldFilter': {'field': {'fieldPath': contains}, 'op': 'ARRAY_CONTAINS', 'value': _enc(value)}},
    ];
    final rows = await _call('POST', '$_root${cut < 0 ? '' : '/${collection.substring(0, cut)}'}:runQuery', {
      'structuredQuery': {
        'from': [{'collectionId': collection.substring(cut + 1)}],
        if (filters.length == 1) 'where': filters.single,
        if (filters.length > 1) 'where': {'compositeFilter': {'op': 'AND', 'filters': filters}},
        if (latest != null) 'orderBy': [{'field': {'fieldPath': latest}, 'direction': 'DESCENDING'}],
        'limit': ?limit,
      },
    });
    return [for (final r in rows as List) if (r['document'] != null) _doc(r['document'])];
  }

  @override
  Future<List<Doc>> list(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) => _query(collection, where: where, contains: contains, value: containsValue);
  @override
  Stream<List<Doc>> watch(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) => Stream.fromFuture(list(collection, where: where, contains: contains, containsValue: containsValue));
  @override
  Stream<List<Doc>> watchLatest(String collection, String field, int limit) => Stream.fromFuture(_query(collection, latest: field, limit: limit));
  @override
  Stream<Doc?> watchDoc(String path) => Stream.fromFuture(get(path));
}
