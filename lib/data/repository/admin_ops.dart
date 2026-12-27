import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../store.dart';
import 'core.dart';
import 'notice_ops.dart';

/// Verification decisions, account status and the activity log.
mixin AdminOps on RepoCore, NoticeOps {
  Stream<List<Doc>> allUsers() => store.watch('users');
  Stream<List<Doc>> verifications() => store.watch('verifications');
  Stream<List<Doc>> allChildren() => store.watch('children');
  Stream<List<Doc>> auditLog() => store.watchLatest('audit', 'at', 200);

  Future<void> decideVerification(String centreId, {required bool approve, String reason = ''}) async {
    final me = await requireRole({'admin'});
    if (!approve) {
      check(Validators.required(reason, 'A reason'));
      checkLength(reason, 300, 'The reason');
    }
    final before = await store.get('verifications/$centreId');
    if (before == null) throw const AppError('These details no longer exist.');
    final suspend = !approve && before['status'] == 'approved';
    final data = {'status': approve ? 'approved' : 'rejected', 'reason': approve ? '' : reason.trim()};
    await store.commit([
      Write.set('centres/$centreId', data, merge: true),
      Write.set('verifications/$centreId', data, merge: true),
      audit(me, approve ? 'centre_approved' : (suspend ? 'centre_suspended' : 'centre_rejected'), centreId, before['centreName'] ?? ''),
    ]);
    await notify(centreId, approve ? 'Centre verified' : (suspend ? 'Centre suspended' : 'Details not approved'), approve ? 'You can now enrol children and invite staff.' : reason.trim());
  }

  Future<void> setUserStatus(String userId, bool active) async {
    final me = await requireRole({'admin'});
    if (userId == uid) throw const AppError('You cannot disable your own account.');
    final user = await store.get('users/$userId');
    if (user?['role'] == 'admin') throw const AppError('Another administrator cannot be disabled here.');
    await store.commit([
      Write.set('users/$userId', {'status': active ? 'active' : 'disabled'}, merge: true),
      audit(me, active ? 'account_enabled' : 'account_disabled', userId, user?['email'] ?? ''),
    ]);
  }
}
