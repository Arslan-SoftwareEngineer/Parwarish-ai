import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_gateway.dart';

/// A record read from the store: its id plus plain fields.
typedef Doc = Map<String, dynamic>;

/// Stands for the server's own clock, so a phone cannot choose the time.
class ServerTime {
  const ServerTime();
}

const serverTime = ServerTime();

/// One change inside an all-or-nothing save.
class Write {
  const Write.set(this.path, Doc this.data, {this.merge = false});
  const Write.delete(this.path)
      : data = null,
        merge = false;
  final String path;
  final Doc? data;
  final bool merge;
}

/// Small document-store contract so the same business logic runs on Firestore
/// in production and in memory for tests.
abstract class DataStore {
  Future<Doc?> get(String path);

  /// Saves every write or none of them.
  Future<void> commit(List<Write> writes);
  Future<void> set(String path, Doc data, {bool merge = false}) => commit([Write.set(path, data, merge: merge)]);
  Future<void> delete(String path) => commit([Write.delete(path)]);
  String newId();
  Stream<List<Doc>> watch(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue});
  Future<List<Doc>> list(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) =>
      watch(collection, where: where, contains: contains, containsValue: containsValue).first;

  /// The newest [limit] records by [field].
  Stream<List<Doc>> watchLatest(String collection, String field, int limit);
  Stream<Doc?> watchDoc(String path);
}

class MemoryStore extends DataStore {
  final Map<String, Doc> _docs = {};
  final _changes = StreamController<void>.broadcast(sync: true);
  int _n = 0;

  /// Makes the next save fail, to test that nothing is half written.
  bool failNext = false;

  Doc _copy(Doc d, String path) => {...d, 'id': path.split('/').last};

  @override
  String newId() => 'id${++_n}';

  @override
  Future<Doc?> get(String path) async => _docs[path] == null ? null : _copy(_docs[path]!, path);

  @override
  Future<void> commit(List<Write> writes) async {
    if (failNext) {
      failNext = false;
      throw const AppError('Could not save.');
    }
    for (final w in writes) {
      if (w.data == null) {
        _docs.remove(w.path);
      } else {
        final data = {for (final e in w.data!.entries) e.key: e.value is ServerTime ? DateTime.now().toUtc().toIso8601String() : e.value};
        _docs[w.path] = {if (w.merge) ...?_docs[w.path], ...data}..remove('id');
      }
    }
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
  Stream<List<Doc>> watchLatest(String collection, String field, int limit) => _live(() {
        final all = _query(collection, const {}, null, null)..sort((a, b) => '${b[field]}'.compareTo('${a[field]}'));
        return all.take(limit).toList();
      });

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

  /// Screens only ever see text, numbers, flags and lists.
  Doc _plain(Map<String, dynamic> data, String id) => {
        for (final e in data.entries) e.key: e.value is Timestamp ? (e.value as Timestamp).toDate().toUtc().toIso8601String() : e.value,
        'id': id,
      };

  Doc? _read(DocumentSnapshot<Map<String, dynamic>> s) => s.exists ? _plain(s.data()!, s.id) : null;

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
  @override
  Future<void> commit(List<Write> writes) {
    final batch = _db.batch();
    for (final w in writes) {
      if (w.data == null) {
        batch.delete(_db.doc(w.path));
      } else {
        final data = {for (final e in w.data!.entries) e.key: e.value is ServerTime ? FieldValue.serverTimestamp() : e.value}..remove('id');
        batch.set(_db.doc(w.path), data, SetOptions(merge: w.merge));
      }
    }
    return _checked('save ${writes.first.path}', batch.commit().timeout(const Duration(seconds: 6), onTimeout: () {}));
  }

  Stream<List<Doc>> _docs(Query<Map<String, dynamic>> q, String what) =>
      q.snapshots().map((s) => [for (final d in s.docs) _plain(d.data(), d.id)]).handleError((Object e) => throw _explain(e, 'list $what'));

  @override
  Stream<List<Doc>> watch(String collection, {Map<String, Object?> where = const {}, String? contains, Object? containsValue}) {
    Query<Map<String, dynamic>> q = _db.collection(collection);
    for (final w in where.entries) {
      q = q.where(w.key, isEqualTo: w.value);
    }
    if (contains != null) q = q.where(contains, arrayContains: containsValue);
    return _docs(q, collection);
  }

  @override
  Stream<List<Doc>> watchLatest(String collection, String field, int limit) =>
      _docs(_db.collection(collection).orderBy(field, descending: true).limit(limit), collection);

  @override
  Stream<Doc?> watchDoc(String path) => _db.doc(path).snapshots().map(_read).handleError((Object e) => throw _explain(e, 'read $path'));
}
