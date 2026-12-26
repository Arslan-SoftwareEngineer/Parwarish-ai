import 'dart:math';
import '../core/validators.dart';
import 'auth_gateway.dart';
import 'models.dart';
import 'store.dart';

export 'store.dart' show Doc;

/// Every business operation in the app. Screens never write to the store
/// directly. firestore.rules enforces the same permissions on the server.
class Repository {
  Repository(this.store, this.auth, {DateTime Function()? clock}) : now = clock ?? DateTime.now;
  final DataStore store;
  final AuthGateway auth;
  final DateTime Function() now;

  String get uid => auth.current?.uid ?? (throw const AppError('Please sign in again.'));
  String get _stamp => now().toIso8601String();
  String get today => dayKey(now());

  Future<Doc?> profile() => store.get('users/$uid');
  Stream<Doc?> watchProfile(String id) => store.watchDoc('users/$id');

  Future<Doc> _me(Set<String> roles) async {
    final me = await profile();
    if (me == null || me['status'] == 'disabled' || !roles.contains(me['role'])) {
      throw const AppError('You do not have permission to do this.');
    }
    return me;
  }

  void _check(String? error) {
    if (error != null) throw AppError(error);
  }

  // ---------------------------------------------------------------- accounts

  Future<void> createProfile({required String role, required String name, required String phone}) async {
    _check(Validators.name(name));
    _check(Validators.phone(phone));
    if (!{'parent', 'therapist'}.contains(role)) throw const AppError('Choose an account type.');
    if (await profile() != null) return;
    await store.set('users/$uid', {'role': role, 'name': name.trim(), 'phone': phone.trim(), 'email': auth.current!.email, 'status': 'active', 'createdAt': _stamp});
  }

  /// Staff join by signing up with the email their therapist invited.
  Future<bool> acceptStaffInvite() async {
    final user = auth.current!;
    if (!user.verified) throw const AppError('Verify your email first, then try again.');
    final invite = await store.get('staffInvites/${user.email}');
    if (invite == null) return false;
    final cid = invite['centreId'] as String;
    await store.set('users/$uid', {'role': 'staff', 'name': invite['name'], 'phone': invite['phone'] ?? '', 'email': user.email, 'centreId': cid, 'status': 'active', 'createdAt': _stamp});
    await store.set('centres/$cid/staff/$uid', {'name': invite['name'], 'title': invite['title'], 'email': user.email, 'phone': invite['phone'] ?? '', 'active': true});
    await store.delete('staffInvites/${user.email}');
    return true;
  }

  // ------------------------------------------------------ therapist & admin

  Future<void> submitVerification({required String centreName, required String city, required String council, required String regNo, String? certificate}) async {
    final me = await _me({'therapist'});
    _check(Validators.required(centreName, 'Centre name'));
    _check(Validators.required(city, 'City'));
    _check(Validators.registrationNo(regNo));
    if (!councils.contains(council)) throw const AppError('Choose AHPC or PMDC.');
    if ((certificate?.length ?? 0) > 900000) throw const AppError('The certificate photo is too large. Take it again.');
    final old = await store.get('centres/$uid');
    if (old?['status'] == 'approved') throw const AppError('Your centre is already verified.');
    await store.set('verifications/$uid', {'therapistName': me['name'], 'email': me['email'], 'centreName': centreName.trim(), 'council': council, 'regNo': regNo.trim(), 'certificate': certificate ?? '', 'status': 'pending', 'submittedAt': _stamp});
    await store.set('centres/$uid', {'name': centreName.trim(), 'city': city.trim(), 'therapistName': me['name'], 'status': 'pending', 'reason': ''});
  }

  Future<void> decideVerification(String centreId, {required bool approve, String reason = ''}) async {
    await _me({'admin'});
    if (!approve) _check(Validators.required(reason, 'A reason'));
    final data = {'status': approve ? 'approved' : 'rejected', 'reason': reason.trim()};
    await store.set('centres/$centreId', data, merge: true);
    await store.set('verifications/$centreId', data, merge: true);
  }

  Future<void> setUserStatus(String userId, bool active) async {
    await _me({'admin'});
    if (userId == uid) throw const AppError('You cannot disable your own account.');
    await store.set('users/$userId', {'status': active ? 'active' : 'disabled'}, merge: true);
  }

  /// The centre the signed-in therapist or staff member works in.
  Future<String> myCentreId() async {
    final me = await _me({'therapist', 'staff'});
    if (me['role'] == 'staff') {
      final s = await store.get('centres/${me['centreId']}/staff/$uid');
      if (s?['active'] != true) throw const AppError('Your staff access has been turned off.');
      return me['centreId'] as String;
    }
    final c = await store.get('centres/$uid');
    if (c?['status'] != 'approved') throw const AppError('Your centre is not verified yet.');
    return uid;
  }

  Future<String> _ownCentre() async {
    await _me({'therapist'});
    return myCentreId();
  }

  // ----------------------------------------------------------- parent requests

  Stream<List<Doc>> approvedCentres() => store.watch('centres', where: {'status': 'approved'});
  Stream<List<Doc>> myRequests() => store.watch('requests', where: {'parentUid': uid});
  Stream<List<Doc>> centreRequests(String cid) => store.watch('requests', where: {'centreId': cid});

  Future<void> sendRequest({required String centreId, required String childName, required DateTime? dob, String notes = ''}) async {
    final me = await _me({'parent'});
    _check(Validators.name(childName));
    _check(Validators.childBirthDate(dob, now()));
    if (notes.length > 500) throw const AppError('Keep notes under 500 characters.');
    final centre = await store.get('centres/$centreId');
    if (centre?['status'] != 'approved') throw const AppError('This centre is not accepting requests.');
    final mine = await store.list('requests', where: {'parentUid': uid});
    if (mine.any((r) => r['status'] == 'pending' && r['centreId'] == centreId && (r['childName'] as String).toLowerCase() == childName.trim().toLowerCase())) {
      throw const AppError('You already have a pending request for this child at this centre.');
    }
    await store.set('requests/${store.newId()}', {'parentUid': uid, 'parentName': me['name'], 'parentEmail': me['email'], 'parentPhone': me['phone'], 'centreId': centreId, 'centreName': centre!['name'], 'childName': childName.trim(), 'dob': dayKey(dob!), 'notes': notes.trim(), 'status': 'pending', 'reason': '', 'createdAt': _stamp});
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

  Future<String> approveRequest(String id, {required String level, List<String> staffIds = const []}) async {
    final cid = await _ownCentre();
    final r = await _pending(id, cid);
    final childId = await _createChild(cid, name: r['childName'], dob: parseDay(r['dob']), level: level, parentUid: r['parentUid'], parentName: r['parentName'], parentPhone: r['parentPhone'] ?? '', staffIds: staffIds);
    await store.set('requests/$id', {'status': 'approved', 'childId': childId}, merge: true);
    await _notify(r['parentUid'], 'Request approved', '${r['childName']} is now enrolled. Open the dashboard to begin.');
    return childId;
  }

  Future<void> rejectRequest(String id, String reason) async {
    final cid = await _ownCentre();
    final r = await _pending(id, cid);
    _check(Validators.required(reason, 'A reason'));
    await store.set('requests/$id', {'status': 'rejected', 'reason': reason.trim()}, merge: true);
    await _notify(r['parentUid'], 'Request not approved', reason.trim());
  }

  // ----------------------------------------------------------------- children

  String _code() {
    const abc = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(8, (_) => abc[r.nextInt(abc.length)]).join();
  }

  Future<String> _createChild(String cid, {required String name, required DateTime? dob, required String level, String parentUid = '', String parentName = '', String parentPhone = '', String parentEmail = '', List<String> staffIds = const []}) async {
    _check(Validators.name(name));
    _check(Validators.childBirthDate(dob, now()));
    if (!supportLevels.contains(level)) throw const AppError('Choose a support level.');
    final id = store.newId();
    final centre = await store.get('centres/$cid');
    final code = parentUid.isEmpty ? _code() : '';
    await store.set('children/$id', {'centreId': cid, 'centreName': centre?['name'] ?? '', 'name': name.trim(), 'dob': dayKey(dob!), 'level': level, 'parentUid': parentUid, 'parentName': parentName.trim(), 'parentPhone': parentPhone.trim(), 'parentEmail': parentEmail.trim().toLowerCase(), 'inviteCode': code, 'staffIds': staffIds, 'buddy': '', 'streak': 0, 'lastDay': '', 'createdAt': _stamp});
    if (code.isNotEmpty) await store.set('childInvites/$code', {'childId': id});
    return id;
  }

  /// Therapist enrols a family that has not used the app yet; the parent links
  /// the profile later with the returned code.
  Future<String> addChildWithParent({required String childName, required DateTime? dob, required String level, required String parentName, required String parentPhone, String parentEmail = '', List<String> staffIds = const []}) async {
    final cid = await _ownCentre();
    _check(Validators.name(parentName));
    _check(Validators.phone(parentPhone));
    if (parentEmail.trim().isNotEmpty) _check(Validators.email(parentEmail));
    final existing = await store.list('children', where: {'centreId': cid});
    if (existing.any((c) => (c['name'] as String).toLowerCase() == childName.trim().toLowerCase() && c['parentPhone'] == parentPhone.trim())) {
      throw const AppError('This child is already enrolled.');
    }
    final id = await _createChild(cid, name: childName, dob: dob, level: level, parentName: parentName, parentPhone: parentPhone, parentEmail: parentEmail, staffIds: staffIds);
    return (await store.get('children/$id'))!['inviteCode'] as String;
  }

  Future<void> claimChild(String code) async {
    await _me({'parent'});
    final c = code.trim().toUpperCase();
    if (c.length != 8) throw const AppError('The code has 8 letters and numbers.');
    final invite = await store.get('childInvites/$c');
    if (invite == null) throw const AppError('That code is not valid or was already used.');
    await store.set('children/${invite['childId']}', {'parentUid': uid, 'claimCode': c}, merge: true);
    await store.delete('childInvites/$c');
  }

  Stream<List<Doc>> myChildren() => store.watch('children', where: {'parentUid': uid});
  Stream<Doc?> watchChild(String id) => store.watchDoc('children/$id');
  Stream<List<Doc>> centreChildren(String cid, {required bool staffOnly}) => staffOnly
      ? store.watch('children', where: {'centreId': cid}, contains: 'staffIds', containsValue: uid)
      : store.watch('children', where: {'centreId': cid});

  Future<Doc> _careChild(String childId) async {
    final cid = await myCentreId();
    final child = await store.get('children/$childId');
    final me = await profile();
    if (child == null || child['centreId'] != cid || (me!['role'] == 'staff' && !(child['staffIds'] as List).contains(uid))) {
      throw const AppError('This child is not assigned to you.');
    }
    return child;
  }

  Future<void> updateChild(String childId, {String? level, List<String>? staffIds}) async {
    await _ownCentre();
    await _careChild(childId);
    if (level != null && !supportLevels.contains(level)) throw const AppError('Choose a support level.');
    await store.set('children/$childId', {'level': ?level, 'staffIds': ?staffIds}, merge: true);
  }

  Future<void> removeChild(String childId) async {
    await _ownCentre();
    final child = await _careChild(childId);
    for (final sub in ['tasks', 'reviews']) {
      for (final d in await store.list('children/$childId/$sub')) {
        await store.delete('children/$childId/$sub/${d['id']}');
      }
    }
    if ((child['inviteCode'] ?? '') != '' && child['parentUid'] == '') await store.delete('childInvites/${child['inviteCode']}');
    await store.delete('children/$childId');
  }

  Future<void> setBuddy(String childId, String buddy) async {
    if (!buddies.contains(buddy)) throw const AppError('Choose a buddy.');
    await store.set('children/$childId', {'buddy': buddy}, merge: true);
  }

  Future<void> registerVisit(String childId) async {
    final c = await store.get('children/$childId');
    if (c == null) return;
    final last = (c['lastDay'] ?? '') as String;
    // One change per day at most, however often the app is opened.
    if (last.compareTo(today) >= 0) return;
    await store.set('children/$childId', {'streak': nextStreak((c['streak'] ?? 0) as int, last, now()), 'lastDay': today}, merge: true);
  }

  // -------------------------------------------------------------------- tasks

  Stream<List<Doc>> tasks(String childId) => store.watch('children/$childId/tasks');

  /// Assigns activities for [days] consecutive days. The id is derived from
  /// day, slot and activity, so the same thing can never be assigned twice.
  /// Returns (added, alreadyThere).
  Future<(int, int)> assign(String childId, List<Activity> activities, {required DateTime start, required String slot, int days = 1}) async {
    final child = await _careChild(childId);
    if (activities.isEmpty) throw const AppError('Select at least one activity.');
    if (!slots.contains(slot)) throw const AppError('Choose a time of day.');
    if (days < 1 || days > 30) throw const AppError('Assign between 1 and 30 days at a time.');
    if (dayKey(start).compareTo(today) < 0) throw const AppError('You cannot assign tasks in the past.');
    final existing = {for (final t in await store.list('children/$childId/tasks')) t['id']};
    var added = 0, skipped = 0;
    for (var i = 0; i < days; i++) {
      final date = dayKey(DateTime(start.year, start.month, start.day + i));
      for (final a in activities) {
        final id = '${date}_${slot}_${a.ref}'.replaceAll('/', '-');
        if (existing.contains(id)) {
          skipped++;
          continue;
        }
        await store.set('children/$childId/tasks/$id', _task(a, date, slot, uid));
        added++;
      }
    }
    if (added > 0 && child['parentUid'] != '') {
      await _notify(child['parentUid'], 'New activities', '$added new activities for ${child['name']}.');
    }
    return (added, skipped);
  }

  Doc _task(Activity a, String date, String slot, String by) => {'ref': a.ref, 'type': a.type, 'goalId': a.goalId, 'title': a.title, 'titleUr': a.titleUr, 'prompt': a.prompt, 'promptUr': a.promptUr, 'interaction': a.interaction, 'video': a.video, 'date': date, 'slot': slot, 'status': 'assigned', 'assignedBy': by, 'durationSec': 0, 'struggles': 0};

  Future<void> removeTask(String childId, String taskId) async {
    await _careChild(childId);
    final t = await store.get('children/$childId/tasks/$taskId');
    if (t?['status'] == 'done') throw const AppError('Completed tasks are kept for the record.');
    await store.delete('children/$childId/tasks/$taskId');
  }

  /// BR-04: create today's default set if nothing is assigned.
  Future<void> ensureDefaults(String childId) async {
    final child = await store.get('children/$childId');
    if (child == null) return;
    final todays = await store.list('children/$childId/tasks', where: {'date': today});
    if (todays.isNotEmpty) return;
    final games = Activity.games();
    var i = 0;
    for (final ref in defaultGamesFor(child['level'])) {
      final a = games.where((g) => g.ref == ref).firstOrNull;
      if (a == null) continue;
      final slot = slots[i++ % 3];
      await store.set('children/$childId/tasks/${today}_${slot}_$ref', _task(a, today, slot, 'default'));
    }
  }

  Future<void> completeTask(String childId, String taskId, {required int seconds, int struggles = 0}) async {
    final t = await store.get('children/$childId/tasks/$taskId');
    if (t == null) throw const AppError('This activity is no longer assigned.');
    // Replays add practice time but keep the first completion time.
    await store.set('children/$childId/tasks/$taskId', {'status': 'done', 'completedAt': t['completedAt'] ?? _stamp, 'durationSec': ((t['durationSec'] ?? 0) as int) + max(0, seconds), 'struggles': ((t['struggles'] ?? 0) as int) + max(0, struggles)}, merge: true);
  }

  // ------------------------------------------------------------------ reviews

  Stream<List<Doc>> reviews(String childId, {required bool publishedOnly}) =>
      store.watch('children/$childId/reviews', where: publishedOnly ? {'published': true} : const {});

  Future<void> saveReview(String childId, {required String summary, String strengths = '', String concerns = '', String home = '', required bool publish}) async {
    final child = await _careChild(childId);
    final me = (await profile())!;
    if (publish && me['role'] != 'therapist') throw const AppError('Only the therapist can publish. Save it as a draft.');
    _check(Validators.required(summary, 'Summary'));
    final existing = await store.get('children/$childId/reviews/$today');
    if (!publish && existing?['published'] == true) throw const AppError('Today’s review is already published. Publish again to replace it.');
    await store.set('children/$childId/reviews/$today', {'date': today, 'summary': summary.trim(), 'strengths': strengths.trim(), 'concerns': concerns.trim(), 'home': home.trim(), 'author': me['name'], 'published': publish, 'updatedAt': _stamp});
    if (publish && child['parentUid'] != '') await _notify(child['parentUid'], 'New review', 'Today’s review for ${child['name']} is ready.');
  }

  // -------------------------------------------------- staff, activities, shifts

  Stream<List<Doc>> staff(String cid) => store.watch('centres/$cid/staff');
  Stream<List<Doc>> staffInvites(String cid) => store.watch('staffInvites', where: {'centreId': cid});

  Future<void> inviteStaff({required String name, required String email, required String phone, required String title}) async {
    final cid = await _ownCentre();
    _check(Validators.name(name));
    _check(Validators.email(email));
    _check(Validators.phone(phone));
    _check(Validators.required(title, 'Job title'));
    final key = email.trim().toLowerCase();
    if (await store.get('staffInvites/$key') != null || (await store.list('centres/$cid/staff')).any((s) => s['email'] == key)) {
      throw const AppError('This person is already on your team or invited.');
    }
    await store.set('staffInvites/$key', {'centreId': cid, 'name': name.trim(), 'phone': phone.trim(), 'title': title.trim(), 'email': key});
  }

  Future<void> cancelInvite(String email) async {
    await _ownCentre();
    await store.delete('staffInvites/$email');
  }

  Future<void> setStaffActive(String staffId, bool active) async {
    final cid = await _ownCentre();
    await store.set('centres/$cid/staff/$staffId', {'active': active}, merge: true);
    if (!active) {
      for (final c in await store.list('children', where: {'centreId': cid}, contains: 'staffIds', containsValue: staffId)) {
        await store.set('children/${c['id']}', {'staffIds': [...(c['staffIds'] as List)]..remove(staffId)}, merge: true);
      }
      for (final s in await store.list('centres/$cid/shifts', where: {'staffId': staffId})) {
        await store.delete('centres/$cid/shifts/${s['id']}');
      }
    }
  }

  Stream<List<Doc>> activities(String cid) => store.watch('centres/$cid/activities');

  Future<void> saveActivity({String? id, required String title, required String instructions, String titleUr = '', String instructionsUr = ''}) async {
    final cid = await _ownCentre();
    _check(Validators.required(title, 'Title'));
    _check(Validators.required(instructions, 'Instructions'));
    await store.set('centres/$cid/activities/${id ?? store.newId()}', {'title': title.trim(), 'instructions': instructions.trim(), 'titleUr': titleUr.trim(), 'instructionsUr': instructionsUr.trim()});
  }

  Future<void> deleteActivity(String id) async {
    final cid = await _ownCentre();
    await store.delete('centres/$cid/activities/$id');
  }

  Stream<List<Doc>> shifts(String cid) => store.watch('centres/$cid/shifts');

  /// A weekly session. Neither the staff member nor the child may be double booked.
  Future<void> addShift({required String staffId, required String staffName, String childId = '', String childName = '', required int weekday, required int start, required int end, String note = ''}) async {
    final cid = await _ownCentre();
    if (staffId.isEmpty) throw const AppError('Choose a staff member.');
    if (weekday < 1 || weekday > 7) throw const AppError('Choose a day.');
    if (end <= start) throw const AppError('The end time must be after the start time.');
    if (end - start > 8 * 60) throw const AppError('A session cannot be longer than 8 hours.');
    for (final s in await store.list('centres/$cid/shifts', where: {'weekday': weekday})) {
      final overlaps = start < (s['end'] as int) && end > (s['start'] as int);
      if (!overlaps) continue;
      if (s['staffId'] == staffId) throw AppError('$staffName is already booked at that time.');
      if (childId.isNotEmpty && s['childId'] == childId) throw AppError('$childName already has a session at that time.');
    }
    await store.set('centres/$cid/shifts/${store.newId()}', {'staffId': staffId, 'staffName': staffName, 'childId': childId, 'childName': childName, 'weekday': weekday, 'start': start, 'end': end, 'note': note.trim()});
  }

  Future<void> deleteShift(String id) async {
    final cid = await _ownCentre();
    await store.delete('centres/$cid/shifts/$id');
  }

  // ------------------------------------------------------------ notifications

  Stream<List<Doc>> notes() => store.watch('users/$uid/notes');
  Future<void> _notify(String userId, String title, String body) =>
      store.set('users/$userId/notes/${store.newId()}', {'title': title, 'body': body, 'read': false, 'at': _stamp});
  Future<void> alertParent(String title, String body) => _notify(uid, title, body);
  Future<void> markRead(String id) => store.set('users/$uid/notes/$id', {'read': true}, merge: true);
  Future<void> clearNotes() async {
    for (final n in await store.list('users/$uid/notes')) {
      await store.delete('users/$uid/notes/${n['id']}');
    }
  }

  // -------------------------------------------------------------------- admin

  Stream<List<Doc>> allUsers() => store.watch('users');
  Stream<List<Doc>> verifications() => store.watch('verifications');
  Stream<List<Doc>> allChildren() => store.watch('children');
}
