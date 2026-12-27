import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../models.dart';
import '../store.dart';
import 'centre_ops.dart';
import 'child_ops.dart';
import 'core.dart';
import 'notice_ops.dart';

/// Parents asking a centre to enrol their child.
mixin RequestOps on RepoCore, NoticeOps, CentreOps, ChildOps {
  static const maxPending = 5;

  Stream<List<Doc>> myRequests() => store.watch('requests', where: {'parentUid': uid});
  Stream<List<Doc>> centreRequests(String cid) => store.watch('requests', where: {'centreId': cid});

  Future<void> sendRequest({required String centreId, required String childName, required DateTime? dob, String notes = ''}) async {
    final me = await requireRole({'parent'});
    check(Validators.name(childName));
    check(Validators.childBirthDate(dob, now()));
    checkLength(notes, 500, 'The note');
    final centre = await store.get('centres/$centreId');
    if (centre?['status'] != 'approved') throw const AppError('This centre is not accepting requests.');
    final pending = (await store.list('requests', where: {'parentUid': uid})).where((r) => r['status'] == 'pending');
    if (pending.any((r) => r['centreId'] == centreId && sameText(r['childName'], childName))) {
      throw const AppError('You already have a pending request for this child at this centre.');
    }
    if (pending.length >= maxPending) throw const AppError('You have $maxPending requests waiting. Cancel one before sending another.');
    if ((await store.list('children', where: {'parentUid': uid})).any((c) => c['centreId'] == centreId && sameText(c['name'], childName))) {
      throw const AppError('This child is already enrolled at this centre.');
    }
    await store.set('requests/${store.newId()}', {'parentUid': uid, 'parentName': me['name'], 'parentEmail': me['email'], 'parentPhone': me['phone'], 'centreId': centreId, 'centreName': centre!['name'], 'childName': childName.trim(), 'dob': dayKey(dob!), 'notes': notes.trim(), 'status': 'pending', 'reason': '', 'createdAt': stamp});
  }

  Future<void> cancelRequest(String id) async {
    final r = await store.get('requests/$id');
    if (r?['parentUid'] != uid || r?['status'] != 'pending') throw const AppError('This request can no longer be cancelled.');
    await store.set('requests/$id', {'status': 'cancelled'}, merge: true);
  }

  Future<Doc> _pending(String id, String cid) async {
    final r = await store.get('requests/$id');
    if (r == null || r['centreId'] != cid) throw const AppError('Request not found.');
    if (r['status'] != 'pending') throw const AppError('This request was already handled.');
    return r;
  }

  /// Creates the child and closes the request in one save, so a lost
  /// connection can never leave one without the other.
  Future<String> approveRequest(String id, {required String level, List<String> staffIds = const []}) async {
    final cid = await ownCentre();
    final r = await _pending(id, cid);
    final (childId, _, writes) = await newChild(cid, name: r['childName'], dob: parseDay(r['dob']), level: level, parentUid: r['parentUid'], parentName: r['parentName'], parentPhone: r['parentPhone'] ?? '', parentEmail: r['parentEmail'] ?? '', requestId: id, staffIds: staffIds);
    await store.commit([
      ...writes,
      Write.set('requests/$id', {'status': 'approved', 'childId': childId}, merge: true),
      audit((await profile())!, 'request_approved', childId, r['childName']),
    ]);
    await notify(r['parentUid'], 'Request approved', '${r['childName']} is now enrolled. Open the dashboard to begin.', childId: childId);
    await tellStaff(staffIds, r['childName']);
    return childId;
  }

  Future<void> rejectRequest(String id, String reason) async {
    final cid = await ownCentre();
    final r = await _pending(id, cid);
    check(Validators.required(reason, 'A reason'));
    checkLength(reason, 300, 'The reason');
    await store.set('requests/$id', {'status': 'rejected', 'reason': reason.trim()}, merge: true);
    await notify(r['parentUid'], 'Request not approved', reason.trim(), requestId: id);
  }
}
