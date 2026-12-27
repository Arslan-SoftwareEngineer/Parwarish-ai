import '../auth_gateway.dart';
import '../models.dart';
import '../store.dart';

/// What every area of the repository shares: the signed-in user, the clock,
/// role checks, the audit trail and large saves.
abstract class RepoCore {
  RepoCore(this.store, this.auth, {DateTime Function()? clock}) : now = clock ?? DateTime.now;
  final DataStore store;
  final AuthGateway auth;
  final DateTime Function() now;

  /// Firestore accepts up to 500 changes in one save.
  static const _saveLimit = 200;

  String get uid => auth.current?.uid ?? (throw const AppError('Please sign in again.'));
  String get stamp => now().toIso8601String();
  String get today => dayKey(now());

  Future<Doc?> profile() => store.get('users/$uid');
  Stream<Doc?> watchProfile(String id) => store.watchDoc('users/$id');

  /// The caller's profile, refused unless it has one of [roles].
  Future<Doc> requireRole(Set<String> roles) async {
    final me = await profile();
    if (me == null || me['status'] == 'disabled' || !roles.contains(me['role'])) {
      throw const AppError('You do not have permission to do this.');
    }
    return me;
  }

  /// Turns a validator's message into an error.
  void check(String? error) {
    if (error != null) throw AppError(error);
  }

  void checkLength(String? text, int max, String field) {
    if ((text ?? '').length > max) throw AppError('$field is too long. Keep it under $max characters.');
  }

  /// A line in the activity log that only admins can read and nobody can edit.
  Write audit(Doc me, String action, String target, [String detail = '']) =>
      Write.set('audit/${store.newId()}', {'by': uid, 'byName': me['name'] ?? '', 'role': me['role'], 'action': action, 'target': target, 'detail': detail, 'at': serverTime});

  /// For saves too big for one batch. Each part is all-or-nothing.
  Future<void> commitAll(List<Write> writes) async {
    for (var i = 0; i < writes.length; i += _saveLimit) {
      await store.commit(writes.sublist(i, i + _saveLimit > writes.length ? writes.length : i + _saveLimit));
    }
  }
}
