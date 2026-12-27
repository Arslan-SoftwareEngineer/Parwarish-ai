import 'dart:math';
import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../models.dart';
import '../store.dart';
import 'centre_ops.dart';
import 'core.dart';
import 'notice_ops.dart';

/// Children, their link codes, the secret friend and the daily streak.
mixin ChildOps on RepoCore, NoticeOps, CentreOps {
  static const codeDays = 14;

  Stream<List<Doc>> myChildren() => store.watch('children', where: {'parentUid': uid});
  Stream<Doc?> watchChild(String id) => store.watchDoc('children/$id');
  Stream<List<Doc>> centreChildren(String cid, {required bool staffOnly}) => staffOnly
      ? store.watch('children', where: {'centreId': cid}, contains: 'staffIds', containsValue: uid)
      : store.watch('children', where: {'centreId': cid});

  String _code() {
    // No letters or digits that look alike.
    const abc = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(8, (_) => abc[r.nextInt(abc.length)]).join();
  }

  int get _codeExpiry => now().add(const Duration(days: codeDays)).millisecondsSinceEpoch;

  /// The writes that create a child, so callers can add their own to the save.
  Future<(String, String, List<Write>)> newChild(String cid, {required String name, required DateTime? dob, required String level, String parentUid = '', String parentName = '', String parentPhone = '', String parentEmail = '', String requestId = '', List<String> staffIds = const []}) async {
    check(Validators.name(name));
    check(Validators.childBirthDate(dob, now()));
    if (!supportLevels.contains(level)) throw const AppError('Choose a support level.');
    final id = store.newId();
    final centre = await store.get('centres/$cid');
    final code = parentUid.isEmpty ? _code() : '';
    final expires = code.isEmpty ? 0 : _codeExpiry;
    return (
      id,
      code,
      [
        Write.set('children/$id', {'centreId': cid, 'centreName': centre?['name'] ?? '', 'name': name.trim(), 'dob': dayKey(dob!), 'level': level, 'parentUid': parentUid, 'parentName': parentName.trim(), 'parentPhone': parentPhone.trim(), 'parentEmail': parentEmail.trim().toLowerCase(), 'requestId': requestId, 'inviteCode': code, 'inviteExpires': expires, 'staffIds': staffIds, 'buddy': '', 'streak': 0, 'bestStreak': 0, 'lastDay': '', 'createdAt': stamp}),
        if (code.isNotEmpty) Write.set('childInvites/$code', {'childId': id, 'expires': expires}),
      ],
    );
  }

  /// Therapist enrols a family that has not used the app yet; the parent links
  /// the profile later with the returned code.
  Future<String> addChildWithParent({required String childName, required DateTime? dob, required String level, required String parentName, required String parentPhone, String parentEmail = '', List<String> staffIds = const []}) async {
    final cid = await ownCentre();
    check(Validators.name(parentName));
    check(Validators.phone(parentPhone));
    if (parentEmail.trim().isNotEmpty) check(Validators.email(parentEmail));
    final existing = await store.list('children', where: {'centreId': cid});
    if (existing.any((c) => sameText(c['name'], childName) && c['parentPhone'] == parentPhone.trim())) {
      throw const AppError('This child is already enrolled.');
    }
    final (id, code, writes) = await newChild(cid, name: childName, dob: dob, level: level, parentName: parentName, parentPhone: parentPhone, parentEmail: parentEmail, staffIds: staffIds);
    await store.commit([...writes, audit((await profile())!, 'child_added', id, childName.trim())]);
    await tellStaff(staffIds, childName.trim());
    return code;
  }

  /// Replaces a lost or expired link code. The old one stops working at once.
  Future<String> renewCode(String childId) async {
    await ownCentre();
    final child = await careChild(childId);
    if (child['parentUid'] != '') throw const AppError('A parent is already linked to this child.');
    final code = _code(), expires = _codeExpiry;
    await store.commit([
      Write.set('children/$childId', {'inviteCode': code, 'inviteExpires': expires}, merge: true),
      Write.set('childInvites/$code', {'childId': childId, 'expires': expires}),
      if ((child['inviteCode'] ?? '') != '') Write.delete('childInvites/${child['inviteCode']}'),
    ]);
    return code;
  }

  Future<void> claimChild(String code) async {
    await requireRole({'parent'});
    final c = code.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (!RegExp(r'^[A-Z0-9]{8}$').hasMatch(c)) throw const AppError('The code has 8 letters and numbers.');
    final invite = await store.get('childInvites/$c');
    if (invite == null) throw const AppError('That code is not valid or was already used.');
    if (((invite['expires'] ?? 0) as num) < now().millisecondsSinceEpoch) throw const AppError('That code has expired. Ask your centre for a new one.');
    await store.commit([
      Write.set('children/${invite['childId']}', {'parentUid': uid, 'claimCode': c}, merge: true),
      Write.delete('childInvites/$c'),
    ]);
  }

  /// The child, if the signed-in therapist or staff member looks after them.
  Future<Doc> careChild(String childId) async {
    final cid = await myCentreId();
    final child = await store.get('children/$childId');
    final me = await profile();
    if (child == null || child['centreId'] != cid || (me!['role'] == 'staff' && !(child['staffIds'] as List).contains(uid))) {
      throw const AppError('This child is not assigned to you.');
    }
    return child;
  }

  Future<void> updateChild(String childId, {String? name, DateTime? dob, String? level, List<String>? staffIds}) async {
    await ownCentre();
    final child = await careChild(childId);
    if (name != null) check(Validators.name(name));
    if (dob != null) check(Validators.childBirthDate(dob, now()));
    if (level != null && !supportLevels.contains(level)) throw const AppError('Choose a support level.');
    await store.set('children/$childId', {'name': ?name?.trim(), if (dob != null) 'dob': dayKey(dob), 'level': ?level, 'staffIds': ?staffIds}, merge: true);
    final before = (child['staffIds'] as List).toSet();
    await tellStaff([for (final s in staffIds ?? const <String>[]) if (!before.contains(s)) s], name?.trim() ?? child['name']);
  }

  Future<void> tellStaff(List<String> staffIds, String childName) async {
    for (final s in staffIds) {
      await notify(s, 'New child assigned', '$childName was added to your list.');
    }
  }

  /// Deletes the profile with its tasks, reviews, sessions and unused code.
  Future<void> removeChild(String childId) async {
    final cid = await ownCentre();
    final child = await careChild(childId);
    await notify(child['parentUid'], 'Profile removed', '${child['name']} is no longer enrolled at ${child['centreName']}.', childId: childId);
    await commitAll([
      for (final sub in ['tasks', 'reviews'])
        for (final d in await store.list('children/$childId/$sub')) Write.delete('children/$childId/$sub/${d['id']}'),
      for (final s in await store.list('centres/$cid/shifts', where: {'childId': childId})) Write.delete('centres/$cid/shifts/${s['id']}'),
    ]);
    await store.commit([
      if ((child['inviteCode'] ?? '') != '' && child['parentUid'] == '') Write.delete('childInvites/${child['inviteCode']}'),
      Write.delete('children/$childId'),
      audit((await profile())!, 'child_removed', childId, child['name']),
    ]);
  }

  Future<void> setBuddy(String childId, String buddy) async {
    if (!buddies.contains(buddy)) throw const AppError('Choose a buddy.');
    await store.set('children/$childId', {'buddy': buddy}, merge: true);
  }

  /// For a child who forgot their secret friend: they pick again next time.
  Future<void> resetBuddy(String childId) => store.set('children/$childId', {'buddy': ''}, merge: true);

  Future<void> registerVisit(String childId) async {
    final c = await store.get('children/$childId');
    if (c == null) return;
    final last = (c['lastDay'] ?? '') as String;
    // One change per day at most, however often the app is opened.
    if (last.compareTo(today) >= 0) return;
    final streak = nextStreak((c['streak'] ?? 0) as int, last, now());
    await store.set('children/$childId', {'streak': streak, 'bestStreak': max(streak, bestStreak(c)), 'lastDay': today}, merge: true);
  }
}

bool sameText(Object? a, String b) => '$a'.trim().toLowerCase() == b.trim().toLowerCase();
