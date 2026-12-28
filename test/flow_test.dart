import 'package:flutter_test/flutter_test.dart';
import 'package:parwarish_ai/data/auth_gateway.dart';
import 'package:parwarish_ai/data/models.dart';
import 'package:parwarish_ai/data/repository.dart';
import 'package:parwarish_ai/data/store.dart';

Matcher denied([String? part]) => throwsA(isA<AppError>().having((e) => e.message, 'message', part == null ? isNotEmpty : contains(part)));

void main() {
  late MemoryStore store;
  late MemoryAuthGateway auth;
  late Repository repo;
  late String therapist, parent, other, staff;
  var now = DateTime(2026, 5, 4, 9);

  Future<String> account(String email, String role) async {
    await auth.signUp(email, 'Pass1234');
    await repo.createProfile(role: role, name: 'Test Person', phone: '03001234567');
    return repo.uid;
  }

  Future<void> as(String email) async => auth.signIn(email, 'Pass1234');

  setUp(() async {
    now = DateTime(2026, 5, 4, 9);
    store = MemoryStore();
    auth = MemoryAuthGateway();
    repo = Repository(store, auth, clock: () => now);
    auth.add('admin@x.pk', 'Pass1234', 'admin');
    await store.set('users/admin', {'role': 'admin', 'status': 'active'});
    therapist = await account('t@x.pk', 'therapist');
    await repo.submitVerification(centreName: 'Centre', city: 'Pindi', council: 'AHPC', regNo: 'AB-1234');
    await as('admin@x.pk');
    await repo.decideVerification(therapist, approve: true);
    await as('t@x.pk');
    await repo.inviteStaff(name: 'Helper One', email: 's@x.pk', phone: '03111234567', title: 'OT');
    staff = await account('s@x.pk', 'parent');
    expect(await repo.acceptStaffInvite(), isTrue);
    parent = await account('p@x.pk', 'parent');
    other = await account('q@x.pk', 'parent');
  });

  Future<String> enrol({List<String> staffIds = const []}) async {
    await as('p@x.pk');
    await repo.sendRequest(centreId: therapist, childName: 'Ali', dob: DateTime(2020, 1, 1));
    final id = (await store.list('requests')).last['id'];
    await as('t@x.pk');
    return repo.approveRequest(id, level: 'Moderate', staffIds: staffIds);
  }

  final game = Activity.games().firstWhere((a) => a.ref == 'wash_hands');

  test('request, approve, assign, practise, review', () async {
    final child = await enrol();
    expect((await store.get('children/$child'))!['parentUid'], parent);
    expect(await repo.assign(child, [game], start: now, slot: 'morning'), (1, 0));
    await as('p@x.pk');
    final task = (await repo.tasks(child).first).single;
    await repo.completeTask(child, task['id'], seconds: 40, struggles: 2);
    final p = Progress(await repo.tasks(child).first);
    expect((p.done, p.total, p.seconds, p.struggles), (1, 1, 40, 2));
    await as('t@x.pk');
    await repo.saveReview(child, summary: 'Good day', publish: false);
    expect(await repo.reviews(child, publishedOnly: true).first, isEmpty);
    await repo.saveReview(child, summary: 'Great day', publish: true);
    expect((await repo.reviews(child, publishedOnly: true).first).single['summary'], 'Great day');
    await as('p@x.pk');
    expect((await repo.notes().first).length, 3);
  });

  test('assigning twice never duplicates, past dates refused', () async {
    final child = await enrol();
    expect(await repo.assign(child, [game], start: now, slot: 'morning', days: 7), (7, 0));
    expect(await repo.assign(child, [game], start: now, slot: 'morning', days: 7), (0, 7));
    await expectLater(repo.assign(child, [game], start: DateTime(2026, 5, 3), slot: 'morning'), denied('past'));
    await expectLater(repo.assign(child, [], start: now, slot: 'morning'), denied());
    await expectLater(repo.assign(child, [game], start: now, slot: 'night'), denied());
    await expectLater(repo.assign(child, [game], start: now, slot: 'morning', days: 31), denied());
  });

  test('completed tasks cannot be removed; unknown task refused', () async {
    final child = await enrol();
    await repo.assign(child, [game], start: now, slot: 'evening');
    final id = (await repo.tasks(child).first).single['id'];
    await repo.completeTask(child, id, seconds: 5);
    await expectLater(repo.removeTask(child, id), denied('record'));
    await expectLater(repo.completeTask(child, 'nope', seconds: 1), denied());
  });

  test('BR-04 default set only when nothing is assigned', () async {
    final child = await enrol();
    await repo.ensureDefaults(child);
    await repo.ensureDefaults(child);
    expect((await repo.tasks(child).first).length, 3);
  });

  test('a new child starts empty and one day counts once', () async {
    final child = await enrol();
    await as('p@x.pk');
    Future<Map<String, dynamic>> read() async => (await store.get('children/$child'))!;
    expect((await read())['streak'], 0);
    expect(await repo.tasks(child).first, isEmpty);
    for (var i = 0; i < 5; i++) {
      await repo.registerVisit(child);
    }
    expect((await read())['streak'], 1);
    now = DateTime(2026, 5, 5, 0, 5);
    await repo.registerVisit(child);
    await repo.registerVisit(child);
    expect((await read())['streak'], 2);
    now = DateTime(2026, 5, 1);
    await repo.registerVisit(child);
    expect(((await read())['streak'], (await read())['lastDay']), (2, '2026-05-05'));
    now = DateTime(2026, 5, 9);
    await repo.registerVisit(child);
    expect((await read())['streak'], 1);
  });

  test('parents cannot use therapist actions (BR-01)', () async {
    final child = await enrol();
    await as('q@x.pk');
    await expectLater(repo.assign(child, [game], start: now, slot: 'morning'), denied());
    await expectLater(repo.saveReview(child, summary: 'x', publish: true), denied());
    await expectLater(repo.removeChild(child), denied());
    await expectLater(repo.decideVerification(therapist, approve: true), denied());
    await expectLater(repo.setUserStatus(parent, false), denied());
    expect(await repo.myChildren().first, isEmpty, reason: 'BR-02');
    expect(other, isNotEmpty);
  });

  test('staff have limited access', () async {
    final mine = await enrol(staffIds: [staff]);
    await as('s@x.pk');
    expect(await repo.assign(mine, [game], start: now, slot: 'morning'), (1, 0));
    await repo.saveReview(mine, summary: 'draft', publish: false);
    await expectLater(repo.saveReview(mine, summary: 'x', publish: true), denied('therapist'));
    await expectLater(repo.removeChild(mine), denied());
    await expectLater(repo.inviteStaff(name: 'Ab', email: 'a@b.pk', phone: '03001234567', title: 'x'), denied());
    await as('t@x.pk');
    await repo.updateChild(mine, staffIds: []);
    await as('s@x.pk');
    await expectLater(repo.assign(mine, [game], start: now, slot: 'evening'), denied('not assigned'));
  });

  test('turning off staff removes their children and sessions', () async {
    final child = await enrol(staffIds: [staff]);
    await repo.saveShift(staffId: staff, staffName: 'H', childId: child, childName: 'Ali', weekday: 1, start: 540, end: 600);
    await repo.setStaffActive(staff, false);
    expect((await store.get('children/$child'))!['staffIds'], isEmpty);
    expect(await repo.shifts(therapist).first, isEmpty);
    await as('s@x.pk');
    await expectLater(repo.myCentreId(), denied('turned off'));
  });

  test('schedule refuses clashes and bad times', () async {
    final child = await enrol();
    Future<void> add(String who, int a, int b, {String kid = ''}) => repo.saveShift(staffId: who, staffName: who, childId: kid, childName: 'Ali', weekday: 2, start: a, end: b);
    await add('s1', 540, 600, kid: child);
    await add('s1', 600, 660);
    await expectLater(add('s1', 570, 630), denied('already booked'));
    await expectLater(add('s2', 570, 630, kid: child), denied('already has a session'));
    await expectLater(add('s2', 700, 700), denied('end time'));
  });

  test('requests: duplicates, double handling, cancel, reject', () async {
    await as('p@x.pk');
    Future<void> send() => repo.sendRequest(centreId: therapist, childName: 'Ali', dob: DateTime(2020, 1, 1));
    await send();
    await expectLater(send(), denied('pending'));
    final id = (await store.list('requests')).single['id'];
    await as('q@x.pk');
    await expectLater(repo.cancelRequest(id), denied());
    await as('t@x.pk');
    await expectLater(repo.rejectRequest(id, '  '), denied('reason'));
    await repo.rejectRequest(id, 'No space');
    await expectLater(repo.approveRequest(id, level: 'Mild'), denied('already handled'));
  });

  test('a child set up by the therapist joins the parent with that email', () async {
    await as('t@x.pk');
    Future<String> add([String email = 'P@x.pk ']) => repo.addChildWithParent(childName: 'Sara', dob: DateTime(2021, 1, 1), level: 'Moderate to Severe', parentName: 'Mum', parentPhone: '03331234567', parentEmail: email);
    await expectLater(add(''), denied('mail'));
    final id = await add();
    await expectLater(add(), denied('already enrolled'));
    await as('q@x.pk');
    expect(await repo.childrenForMyEmail().first, isEmpty);
    await as('p@x.pk');
    expect((await repo.childrenForMyEmail().first).single['id'], id);
    await repo.joinChild(id);
    expect((await repo.myChildren().first).single['name'], 'Sara');
    expect(await repo.childrenForMyEmail().first, isEmpty);
    await as('t@x.pk');
    await expectLater(repo.setParentEmail(id, 'q@x.pk'), denied('already linked'));
  });

  test('unverified centre and disabled account are blocked', () async {
    await account('new@x.pk', 'therapist');
    await expectLater(repo.myCentreId(), denied('not verified'));
    await as('admin@x.pk');
    await repo.setUserStatus(therapist, false);
    await as('t@x.pk');
    await expectLater(repo.myCentreId(), denied('permission'));
    await as('admin@x.pk');
    await expectLater(repo.setUserStatus('admin', false), denied('own account'));
  });

  test('wrong password and duplicate account are refused', () async {
    await expectLater(auth.signIn('p@x.pk', 'bad'), denied('incorrect'));
    await expectLater(auth.signIn('nobody@x.pk', 'bad'), denied('incorrect'));
    await expectLater(auth.signUp('P@X.pk', 'Pass1234'), denied('already exists'));
  });

  test('approval is all or nothing', () async {
    await as('p@x.pk');
    await repo.sendRequest(centreId: therapist, childName: 'Ali', dob: DateTime(2020, 1, 1));
    final id = (await store.list('requests')).single['id'];
    await as('t@x.pk');
    store.failNext = true;
    await expectLater(repo.approveRequest(id, level: 'Mild'), denied('Could not save'));
    expect(await store.list('children'), isEmpty);
    expect((await store.get('requests/$id'))!['status'], 'pending');
    await repo.approveRequest(id, level: 'Mild');
    expect((await store.list('children')).length, 1);
  });

  test('a wrong parent email can be corrected before anyone joins', () async {
    await as('t@x.pk');
    final id = await repo.addChildWithParent(childName: 'Sara', dob: DateTime(2021, 1, 1), level: 'Mild', parentName: 'Mum', parentPhone: '03331234567', parentEmail: 'typo@x.pk');
    await expectLater(repo.setParentEmail(id, 'nonsense'), denied('valid email'));
    await repo.setParentEmail(id, ' P@X.pk');
    await as('p@x.pk');
    expect((await repo.childrenForMyEmail().first).single['name'], 'Sara');
  });

  test('a report copies what the child did and keeps it', () async {
    final child = await enrol();
    await repo.assign(child, [game, Activity.games().firstWhere((a) => a.ref == 'pop_bubbles')], start: now, slot: 'morning');
    await as('p@x.pk');
    final id = (await repo.tasks(child).first).firstWhere((t) => t['ref'] == 'wash_hands')['id'] as String;
    await repo.completeTask(child, id, seconds: 90, struggles: 2);
    await as('t@x.pk');
    Future<void> save({String? date, String help = 'little', String mood = 'calm', bool publish = true}) =>
        repo.saveReview(child, date: date, summary: 'Good day', next: 'Shorter steps', activityNotes: {id: (help, ' Needed a cue for soap. ')}, observed: {'mood': mood}, publish: publish);
    await expectLater(save(help: 'tons'), denied('help'));
    await expectLater(save(mood: 'angry'), denied('Mood'));
    await expectLater(save(date: '2026-05-05'), denied('not come yet'));
    await save(publish: false);
    await as('p@x.pk');
    expect(await repo.reviews(child, publishedOnly: true).first, isEmpty);
    await as('t@x.pk');
    await save();
    now = now.add(const Duration(days: 1));
    await as('p@x.pk');
    await repo.completeTask(child, id, seconds: 500, struggles: 9);
    final report = (await repo.reviews(child, publishedOnly: true).first).single;
    final rows = (report['activities'] as List).cast<Map<String, dynamic>>();
    expect(rows.length, 2);
    final wash = rows.firstWhere((a) => a['task'] == id);
    expect((wash['done'], wash['seconds'], wash['tries'], wash['help'], wash['note']), (true, 90, 2, 'little', 'Needed a cue for soap.'));
    expect(rows.firstWhere((a) => a['task'] != id)['done'], isFalse);
    expect(rows.first.keys, isNot(contains('goalTitle')), reason: 'families do not see the clinical goal');
    expect((report['mood'], report['attention'], report['next']), ('calm', '', 'Shorter steps'));
    expect((await repo.notes().first).map((n) => n['title']), contains('New report'));
    await as('t@x.pk');
    await repo.saveReview(child, date: '2026-05-04', summary: 'Corrected', publish: true);
    expect((await repo.reviews(child, publishedOnly: true).first).single['summary'], 'Corrected', reason: 'one report a day');
  });

  test('a parent cannot send endless or repeated requests', () async {
    await enrol();
    await as('p@x.pk');
    Future<void> send(String name) => repo.sendRequest(centreId: therapist, childName: name, dob: DateTime(2020, 1, 1));
    await expectLater(send('ali '), denied('already enrolled'));
    for (final n in ['Bilal', 'Sana', 'Omar', 'Hina', 'Zain']) {
      await send(n);
    }
    await expectLater(send('Noor'), denied('waiting'));
  });

  test('removing a child clears their sessions and tells the parent', () async {
    final child = await enrol(staffIds: [staff]);
    await repo.assign(child, [game], start: now, slot: 'morning', days: 30);
    await repo.saveShift(staffId: staff, staffName: 'H', childId: child, childName: 'Ali', weekday: 1, start: 540, end: 600);
    await repo.removeChild(child);
    expect(await store.list('children/$child/tasks'), isEmpty);
    expect(await repo.shifts(therapist).first, isEmpty);
    await as('p@x.pk');
    expect((await repo.notes().first).map((n) => n['title']), contains('Profile removed'));
  });

  test('a suspended centre stops the therapist and the staff', () async {
    final child = await enrol(staffIds: [staff]);
    await as('admin@x.pk');
    await repo.decideVerification(therapist, approve: false, reason: 'Expired');
    for (final who in ['t@x.pk', 's@x.pk']) {
      await as(who);
      await expectLater(repo.assign(child, [game], start: now, slot: 'morning'), denied());
    }
    await as('admin@x.pk');
    expect((await repo.auditLog().first).map((e) => e['action']), containsAll(['centre_suspended', 'request_approved']));
  });

  test('invitations: own email, a parent with children, decline', () async {
    await as('t@x.pk');
    Future<void> invite(String email) => repo.inviteStaff(name: 'New Aide', email: email, phone: '03001234567', title: 'Aide');
    await expectLater(invite('T@x.pk'), denied('your own'));
    await enrol();
    await invite('p@x.pk');
    await invite('q@x.pk');
    await as('p@x.pk');
    await expectLater(repo.acceptStaffInvite(), denied('already follows a child'));
    await as('q@x.pk');
    await repo.declineStaffInvite();
    expect(await repo.acceptStaffInvite(), isFalse);
  });

  test('profile and password changes follow the rules', () async {
    await as('t@x.pk');
    await expectLater(repo.updateProfile(name: 'Someone Else', phone: '03001234567'), denied('verified'));
    await repo.updateProfile(phone: '03007654321');
    await as('p@x.pk');
    await repo.updateProfile(name: 'Ayesha Khan', phone: '03007654321');
    expect((await repo.profile())!['name'], 'Ayesha Khan');
    await expectLater(repo.changePassword('wrong', 'River7stone'), denied('incorrect'));
    await expectLater(repo.changePassword('Pass1234', 'short'), denied('8 characters'));
    await repo.changePassword('Pass1234', 'River7stone');
    await expectLater(auth.signIn('p@x.pk', 'Pass1234'), denied());
    await auth.signIn('p@x.pk', 'River7stone');
  });

  test('sessions can be edited without clashing with themselves', () async {
    final child = await enrol();
    Future<void> save(int a, int b, {String? id}) => repo.saveShift(id: id, staffId: 's1', staffName: 'S', childId: child, childName: 'Ali', weekday: 3, start: a, end: b);
    await save(540, 600);
    final id = (await repo.shifts(therapist).first).single['id'];
    await save(550, 610, id: id);
    expect((await repo.shifts(therapist).first).single['start'], 550);
    await expectLater(save(560, 620), denied('already booked'));
    await expectLater(save(700, 705), denied('10 minutes'));
  });

  test('assigning is limited and practice time is capped', () async {
    final child = await enrol();
    await expectLater(repo.assign(child, Activity.games(), start: now, slot: 'morning', days: 30), denied('more than 200'));
    await repo.assign(child, [game], start: now, slot: 'morning');
    final id = (await repo.tasks(child).first).single['id'];
    await repo.completeTask(child, id, seconds: 90000, struggles: 5000);
    final t = (await repo.tasks(child).first).single;
    expect((t['durationSec'], t['struggles']), (3600, 200));
  });
}
