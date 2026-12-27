import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../store.dart';
import 'centre_ops.dart';
import 'child_ops.dart';
import 'core.dart';
import 'notice_ops.dart';

/// Staff, the centre's own activities and the weekly schedule.
mixin TeamOps on RepoCore, NoticeOps, CentreOps, ChildOps {
  Stream<List<Doc>> staff(String cid) => store.watch('centres/$cid/staff');
  Stream<Doc?> watchStaffMember(String cid, String id) => store.watchDoc('centres/$cid/staff/$id');
  Stream<List<Doc>> staffInvites(String cid) => store.watch('staffInvites', where: {'centreId': cid});

  Future<void> inviteStaff({required String name, required String email, required String phone, required String title}) async {
    final cid = await ownCentre();
    check(Validators.name(name));
    check(Validators.email(email));
    check(Validators.phone(phone));
    check(Validators.required(title, 'Job title'));
    checkLength(title, 60, 'Job title');
    final key = email.trim().toLowerCase();
    if (key == auth.current!.email) throw const AppError('This is your own email.');
    if (await store.get('staffInvites/$key') != null || (await store.list('centres/$cid/staff')).any((s) => s['email'] == key)) {
      throw const AppError('This person is already on your team or invited.');
    }
    await store.set('staffInvites/$key', {'centreId': cid, 'name': name.trim(), 'phone': phone.trim(), 'title': title.trim(), 'email': key});
  }

  Future<void> cancelInvite(String email) async {
    await ownCentre();
    await store.delete('staffInvites/$email');
  }

  /// Access is switched off first, so it holds even if the tidy-up is cut short.
  Future<void> setStaffActive(String staffId, bool active) async {
    final cid = await ownCentre();
    final member = await store.get('centres/$cid/staff/$staffId');
    if (member == null) throw const AppError('This person is not on your team.');
    await store.commit([
      Write.set('centres/$cid/staff/$staffId', {'active': active}, merge: true),
      audit((await profile())!, active ? 'staff_on' : 'staff_off', staffId, member['name'] ?? ''),
    ]);
    if (active) return;
    await commitAll([
      for (final c in await store.list('children', where: {'centreId': cid}, contains: 'staffIds', containsValue: staffId))
        Write.set('children/${c['id']}', {'staffIds': [...(c['staffIds'] as List)]..remove(staffId)}, merge: true),
      for (final s in await store.list('centres/$cid/shifts', where: {'staffId': staffId})) Write.delete('centres/$cid/shifts/${s['id']}'),
    ]);
  }

  Stream<List<Doc>> activities(String cid) => store.watch('centres/$cid/activities');

  Future<void> saveActivity({String? id, required String title, required String instructions, String titleUr = '', String instructionsUr = ''}) async {
    final cid = await ownCentre();
    check(Validators.required(title, 'Title'));
    check(Validators.required(instructions, 'Instructions'));
    for (final (text, max, field) in [(title, 80, 'Title'), (titleUr, 80, 'Urdu title'), (instructions, 500, 'Instructions'), (instructionsUr, 500, 'Urdu instructions')]) {
      checkLength(text, max, field);
    }
    if ((await store.list('centres/$cid/activities')).any((a) => a['id'] != id && sameText(a['title'], title))) {
      throw const AppError('Your centre already has an activity with this title.');
    }
    await store.set('centres/$cid/activities/${id ?? store.newId()}', {'title': title.trim(), 'instructions': instructions.trim(), 'titleUr': titleUr.trim(), 'instructionsUr': instructionsUr.trim()});
  }

  Future<void> deleteActivity(String id) async {
    final cid = await ownCentre();
    await store.delete('centres/$cid/activities/$id');
  }

  Stream<List<Doc>> shifts(String cid) => store.watch('centres/$cid/shifts');

  /// A weekly session. Neither the staff member nor the child may be double
  /// booked. Pass [id] to change an existing session.
  Future<void> saveShift({String? id, required String staffId, required String staffName, String childId = '', String childName = '', required int weekday, required int start, required int end, String note = ''}) async {
    final cid = await ownCentre();
    if (staffId.isEmpty) throw const AppError('Choose a staff member.');
    if (weekday < 1 || weekday > 7) throw const AppError('Choose a day.');
    if (end <= start) throw const AppError('The end time must be after the start time.');
    if (end - start < 10) throw const AppError('A session should be at least 10 minutes.');
    if (end - start > 8 * 60) throw const AppError('A session cannot be longer than 8 hours.');
    checkLength(note, 200, 'The note');
    for (final s in await store.list('centres/$cid/shifts', where: {'weekday': weekday})) {
      final overlaps = start < (s['end'] as int) && end > (s['start'] as int);
      if (!overlaps || s['id'] == id) continue;
      if (s['staffId'] == staffId) throw AppError('$staffName is already booked at that time.');
      if (childId.isNotEmpty && s['childId'] == childId) throw AppError('$childName already has a session at that time.');
    }
    await store.set('centres/$cid/shifts/${id ?? store.newId()}', {'staffId': staffId, 'staffName': staffName, 'childId': childId, 'childName': childName, 'weekday': weekday, 'start': start, 'end': end, 'note': note.trim()});
  }

  Future<void> deleteShift(String id) async {
    final cid = await ownCentre();
    await store.delete('centres/$cid/shifts/$id');
  }
}
