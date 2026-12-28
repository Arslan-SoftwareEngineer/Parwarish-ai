import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:parwarish_ai/core/constants/goal_catalog.dart';
import 'package:parwarish_ai/data/auth_gateway.dart';
import 'package:parwarish_ai/data/models.dart';
import 'package:parwarish_ai/data/repository.dart';
import 'rest_store.dart';

/// Runs the app's own operations against firestore.rules on the emulator. Any
/// write the app makes that the rules would refuse fails here first.
///   firebase emulators:exec --only firestore --project demo-parwarish "flutter test test/rules_flow_test.dart"
void main() {
  final host = Platform.environment['FIRESTORE_EMULATOR_HOST'];
  final refused = throwsA(isA<AppError>());

  test('every role completes its work under the real rules', skip: host == null ? 'needs the Firestore emulator' : false, () async {
    HttpOverrides.global = null; // Flutter tests answer every request themselves otherwise.
    final auth = MemoryAuthGateway();
    final store = RestStore(auth, host!);
    final repo = Repository(store, auth);
    final run = DateTime.now().millisecondsSinceEpoch;
    String mail(String who) => '$who$run@x.pk';
    Future<void> as(String who) async => auth.signIn(mail(who), 'Pass1234');
    Future<String> join(String who, String role) async {
      auth.add(mail(who), 'Pass1234', '$who$run');
      await as(who);
      await repo.createProfile(role: role, name: 'Test Person', phone: '0300-1234567');
      return repo.uid;
    }

    // The admin is made in the console, so seed it past the rules.
    await store.set('users/admin$run', {'role': 'admin', 'name': 'Admin', 'email': mail('admin'), 'status': 'active', 'phone': ''});
    auth.add(mail('admin'), 'Pass1234', 'admin$run');

    final doc = await join('doc', 'therapist');
    Future<void> submit() => repo.submitVerification(centreName: 'Centre', city: 'Rawalpindi', council: 'AHPC', regNo: 'ab-1234');
    await submit();
    await as('admin');
    await repo.decideVerification(doc, approve: false, reason: 'Number not found');
    await as('doc');
    expect((await repo.notes().first).single['title'], 'Details not approved');
    await submit();
    await as('admin');
    await repo.decideVerification(doc, approve: true);

    await as('doc');
    await repo.updateProfile(phone: '03009876543');
    await repo.inviteStaff(name: 'Helper One', email: mail('aide'), phone: '03111234567', title: 'Speech therapist');
    await repo.inviteStaff(name: 'Helper Two', email: mail('other'), phone: '03111234567', title: 'Aide');
    final aide = await join('aide', 'parent');
    expect(await repo.acceptStaffInvite(), isTrue);
    await join('other', 'parent');
    await repo.declineStaffInvite();

    final mum = await join('mum', 'parent');
    await repo.updateProfile(name: 'Ayesha Khan', phone: '03001234567');
    final dob = DateTime(DateTime.now().year - 6, 2, 3);
    await repo.sendRequest(centreId: doc, childName: 'Ali', dob: dob, notes: 'Loves trains');
    await repo.sendRequest(centreId: doc, childName: 'Zoya', dob: dob);
    await repo.sendRequest(centreId: doc, childName: 'Omar', dob: dob);
    final mine = {for (final r in await repo.myRequests().first) r['childName']: r['id'] as String};
    await repo.cancelRequest(mine['Omar']!);

    await as('doc');
    final ali = await repo.approveRequest(mine['Ali']!, level: 'Moderate', staffIds: [aide]);
    await repo.rejectRequest(mine['Zoya']!, 'No space this month');
    await repo.updateChild(ali, name: 'Ali Khan', level: 'Mild');
    final sara = await repo.addChildWithParent(childName: 'Sara', dob: dob, level: 'Moderate to Severe', parentName: 'Her Mother', parentPhone: '03331234567', parentEmail: 'typo@x.pk');
    await repo.setParentEmail(sara, mail('mum'));
    await repo.saveActivity(title: 'Blow bubbles', instructions: 'Blow slowly.');
    final custom = Activity.fromCentre((await repo.activities(doc).first).single);
    final goals = [for (final id in ['g_08_01', 'g_10_01']) Activity.fromGoal(GoalCatalog.goalById(id)!)];
    expect(await repo.assign(ali, [Activity.games().first, custom, ...goals], start: DateTime.now(), slot: 'morning', days: 30), (120, 0));
    await repo.saveShift(staffId: aide, staffName: 'Helper One', childId: ali, childName: 'Ali Khan', weekday: 1, start: 540, end: 600);
    final shift = (await repo.shifts(doc).first).single;
    await repo.saveShift(id: shift['id'], staffId: aide, staffName: 'Helper One', childId: ali, childName: 'Ali Khan', weekday: 2, start: 540, end: 600, note: 'Room 2');

    await as('aide');
    expect((await repo.centreChildren(doc, staffOnly: true).first).single['name'], 'Ali Khan');
    expect((await repo.notes().first).map((n) => n['title']), contains('New child assigned'));
    expect(await repo.assign(ali, [Activity.games()[1]], start: DateTime.now(), slot: 'evening'), (1, 0));
    await repo.saveReview(ali, summary: 'Settled quickly', publish: false);
    await expectLater(repo.careChild(sara), refused);

    await as('doc');
    await repo.saveReview(ali, summary: 'A good day', home: 'Wash hands together', publish: true);

    await as('mum');
    expect((await repo.notes().first).map((n) => n['title']), containsAll(['Request approved', 'Request not approved', 'New activities', 'New report']));
    await repo.markRead([for (final n in await repo.notes().first) n['id'] as String]);
    expect((await repo.childrenForMyEmail().first).single['id'], sara);
    await as('other');
    expect(await repo.childrenForMyEmail().first, isEmpty);
    await expectLater(repo.joinChild(sara), refused, reason: 'set up for another email address');
    await as('mum');
    await repo.joinChild(sara);
    expect((await repo.myChildren().first).length, 2);
    await repo.setBuddy(ali, 'lion');
    await repo.registerVisit(ali);
    await repo.registerVisit(ali);
    expect((await store.get('children/$ali'))!['bestStreak'], 1);
    await repo.ensureDefaults(sara);
    expect((await repo.tasks(sara).first).length, 3);
    final task = (await repo.tasks(ali).first).firstWhere((t) => t['date'] == repo.today);
    await repo.completeTask(ali, task['id'], seconds: 99999, struggles: 3);
    await repo.completeTask(ali, task['id'], seconds: 20);
    expect((await store.get('children/$ali/tasks/${task['id']}'))!['durationSec'], 3620);
    expect((await repo.reviews(ali, publishedOnly: true).first).single['summary'], 'A good day');
    await repo.resetBuddy(ali);
    await repo.alertParent('Security alert', 'Wrong PIN');
    await repo.clearNotes();

    await as('doc');
    await repo.setStaffActive(aide, false);
    expect(await repo.shifts(doc).first, isEmpty);
    await repo.removeChild(ali);
    expect(await store.get('children/$ali'), isNull);

    await as('mum');
    expect((await repo.notes().first).single['title'], 'Profile removed');
    expect((await repo.myChildren().first).single['name'], 'Sara');

    await as('admin');
    await repo.setUserStatus(mum, false);
    await repo.setUserStatus(mum, true);
    await repo.decideVerification(doc, approve: false, reason: 'Licence expired');
    final log = [for (final e in await repo.auditLog().first) if ('${e['by']}'.endsWith('$run')) e['action']];
    expect(log, containsAll(['centre_approved', 'centre_rejected', 'centre_suspended', 'account_disabled', 'account_enabled', 'staff_off', 'child_added', 'child_removed', 'request_approved']));
    await as('doc');
    await expectLater(repo.updateChild(sara, level: 'Mild'), refused, reason: 'suspended');
  });
}
