import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_gateway.dart';

/// A record read from the store: its id plus plain fields.
typedef Doc = Map<String, dynamic>;

/// Small document-store contract so the same business logic runs on Firestore
/// in production and in memory for tests.
abstract class DataStore {
  Future<Doc?> get(String path);
  Future<void> set(String path, Doc data, {bool merge = false});
  Future<void> delete(String path);
  String newId();
  Stream<List<Doc>> watch(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue});
  Future<List<Doc>> list(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) =>
      watch(collection, where: where, contains: contains, containsValue: containsValue).first;
  Stream<Doc?> watchDoc(String path);
}

class MemoryStore extends DataStore {
  final Map<String, Doc> _docs = {};
  final _changes = StreamController<void>.broadcast(sync: true);
  int _n = 0;

  Doc _copy(Doc d, String path) => {...d, 'id': path.split('/').last};

  @override
  String newId() => 'id${++_n}';

  @override
  Future<Doc?> get(String path) async => _docs[path] == null ? null : _copy(_docs[path]!, path);

  @override
  Future<void> set(String path, Doc data, {bool merge = false}) async {
    _docs[path] = {if (merge) ...?_docs[path], ...data}..remove('id');
    _changes.add(null);
  }

  @override
  Future<void> delete(String path) async {
    _docs.remove(path);
    _changes.add(null);
  }

  List<Doc> _query(String col, Map<String, Object?> where, String? contains, Object? value) => [
        for (final e in _docs.entries)
          if (e.key.startsWith('$col/') &&
              !e.key.substring(col.length + 1).contains('/') &&
              where.entries.every((w) => e.value[w.key] == w.value) &&
              (contains == null || ((e.value[contains] as List?)?.contains(value) ?? false)))
            _copy(e.value, e.key)
      ];

  Stream<T> _live<T>(T Function() read) {
    late StreamController<T> c;
    StreamSubscription<void>? sub;
    c = StreamController<T>(
      onListen: () {
        c.add(read());
        sub = _changes.stream.listen((_) => c.add(read()));
      },
      onCancel: () => sub?.cancel(),
    );
    return c.stream;
  }

  @override
  Stream<List<Doc>> watch(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) =>
      _live(() => _query(collection, where, contains, containsValue));

  @override
  Future<List<Doc>> list(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) async =>
      _query(collection, where, contains, containsValue);

  @override
  Stream<Doc?> watchDoc(String path) => _live(() => _docs[path] == null ? null : _copy(_docs[path]!, path));
}

class FirestoreStore extends DataStore {
  FirestoreStore([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  @override
  String newId() => _db.collection('ids').doc().id;

  Doc? _read(DocumentSnapshot<Map<String, dynamic>> s) => s.exists ? {...s.data()!, 'id': s.id} : null;

  /// Says which record the security rules refused, so the fault can be found.
  Object _explain(Object e, String what) => e is FirebaseException && e.code == 'permission-denied' ? Refused(what) : e;

  Future<T> _checked<T>(String what, Future<T> run) async {
    try {
      return await run;
    } catch (e, s) {
      Error.throwWithStackTrace(_explain(e, what), s);
    }
  }

  @override
  Future<Doc?> get(String path) async => _read(await _checked('read $path', _db.doc(path).get()));

  /// Offline writes are queued by Firestore and only complete once the server
  /// answers, so do not keep the UI waiting longer than a few seconds.
  Future<void> _queued(Future<void> write) =>
      write.timeout(const Duration(seconds: 6), onTimeout: () {});

  @override
  Future<void> set(String path, Doc data, {bool merge = false}) =>
      _checked('write $path', _queued(_db.doc(path).set({...data}..remove('id'), SetOptions(merge: merge))));

  @override
  Future<void> delete(String path) => _checked('delete $path', _queued(_db.doc(path).delete()));

  @override
  Stream<List<Doc>> watch(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) {
    Query<Map<String, dynamic>> q = _db.collection(collection);
    for (final w in where.entries) {
      q = q.where(w.key, isEqualTo: w.value);
    }
    if (contains != null) q = q.where(contains, arrayContains: containsValue);
    return q.snapshots().map((s) => [for (final d in s.docs) {...d.data(), 'id': d.id}]).handleError((Object e) => throw _explain(e, 'list $collection'));
  }

  @override
  Stream<Doc?> watchDoc(String path) => _db.doc(path).snapshots().map(_read).handleError((Object e) => throw _explain(e, 'read $path'));
}
