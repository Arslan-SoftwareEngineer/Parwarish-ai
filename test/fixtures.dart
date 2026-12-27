import 'package:parwarish_ai/data/auth_gateway.dart';
import 'package:parwarish_ai/data/models.dart';
import 'package:parwarish_ai/data/repository.dart';
import 'package:parwarish_ai/data/store.dart';

const demoPassword = 'Demo1234';

/// Test-only accounts held in memory. Never part of the app.
Future<Repository> demoRepository() async {
  final store = MemoryStore();
  final auth = MemoryAuthGateway();
  final repo = Repository(store, auth);
  auth.add('admin@demo.pk', demoPassword, 'admin');
  await store.set('users/admin', {'role': 'admin', 'name': 'Developer Admin', 'email': 'admin@demo.pk', 'status': 'active'});

  Future<void> account(String email, String role, String name) async {
    await auth.signUp(email, demoPassword);
    await repo.createProfile(role: role, name: name, phone: '03001234567');
  }

  await account('therapist@demo.pk', 'therapist', 'Dr. Sana Malik');
  final centre = repo.uid;
  await repo.submitVerification(centreName: 'Roshni Therapy Centre', city: 'Rawalpindi', council: 'AHPC', regNo: 'AHPC-DEMO-01');
  await auth.signIn('admin@demo.pk', demoPassword);
  await repo.decideVerification(centre, approve: true);

  await auth.signIn('therapist@demo.pk', demoPassword);
  await repo.inviteStaff(name: 'Hira Khan', email: 'staff@demo.pk', phone: '03111234567', title: 'Speech therapist');
  await account('staff@demo.pk', 'parent', 'Hira Khan');
  await repo.acceptStaffInvite();
  final staff = repo.uid;

  await account('parent@demo.pk', 'parent', 'Ayesha Ahmed');
  final year = repo.now().year;
  await repo.sendRequest(centreId: centre, childName: 'Ali Ahmed', dob: DateTime(year - 6, 3, 12), notes: 'Needs help with daily routine.');
  await repo.sendRequest(centreId: centre, childName: 'Zoya Ahmed', dob: DateTime(year - 4, 1, 5));

  await auth.signIn('therapist@demo.pk', demoPassword);
  final pending = await store.list('requests');
  final ali = await repo.approveRequest(pending.first['id'], level: 'Moderate', staffIds: [staff]);
  await repo.assign(ali, Activity.games().where((a) => ['wash_hands', 'brush_teeth', 'pop_bubbles'].contains(a.ref)).toList(), start: repo.now(), slot: 'morning');
  await repo.saveShift(staffId: staff, staffName: 'Hira Khan', childId: ali, childName: 'Ali Ahmed', weekday: repo.now().weekday, start: 600, end: 660);
  await repo.saveReview(ali, summary: 'Ali followed two-step instructions today.', strengths: 'Attention and matching.', home: 'Practise washing hands before lunch.', publish: true);
  await auth.signOut();
  return repo;
}
