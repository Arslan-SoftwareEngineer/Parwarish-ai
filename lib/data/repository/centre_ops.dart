import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../models.dart';
import '../store.dart';
import 'core.dart';

/// The therapy centre and its verification.
mixin CentreOps on RepoCore {
  Stream<Doc?> watchCentre(String cid) => store.watchDoc('centres/$cid');
  Stream<Doc?> watchMyVerification() => store.watchDoc('verifications/$uid');
  Stream<List<Doc>> approvedCentres() => store.watch('centres', where: {'status': 'approved'});

  Future<void> submitVerification({required String centreName, required String city, required String council, required String regNo, String? certificate}) async {
    final me = await requireRole({'therapist'});
    check(Validators.required(centreName, 'Centre name'));
    check(Validators.required(city, 'City'));
    checkLength(centreName, 80, 'Centre name');
    checkLength(city, 40, 'City');
    check(Validators.registrationNo(regNo));
    if (!councils.contains(council)) throw const AppError('Choose AHPC or PMDC.');
    if ((certificate?.length ?? 0) > 900000) throw const AppError('The certificate photo is too large. Take it again.');
    final old = await store.get('centres/$uid');
    if (old?['status'] == 'approved') throw const AppError('Your centre is already verified.');
    if (old?['status'] == 'pending') throw const AppError('Your details are already being checked.');
    await store.commit([
      Write.set('verifications/$uid', {'therapistName': me['name'], 'email': me['email'], 'centreName': centreName.trim(), 'council': council, 'regNo': regNo.trim().toUpperCase(), 'certificate': certificate ?? '', 'status': 'pending', 'submittedAt': stamp}),
      Write.set('centres/$uid', {'name': centreName.trim(), 'city': city.trim(), 'therapistName': me['name'], 'status': 'pending', 'reason': ''}),
    ]);
  }

  /// The centre the signed-in therapist or staff member works in.
  Future<String> myCentreId() async {
    final me = await requireRole({'therapist', 'staff'});
    final staff = me['role'] == 'staff';
    final cid = staff ? me['centreId'] as String : uid;
    if (staff && (await store.get('centres/$cid/staff/$uid'))?['active'] != true) throw const AppError('Your staff access has been turned off.');
    if ((await store.get('centres/$cid'))?['status'] != 'approved') throw AppError(staff ? 'Your centre is not active at the moment.' : 'Your centre is not verified yet.');
    return cid;
  }

  /// For actions only the therapist who owns the centre may take.
  Future<String> ownCentre() async {
    await requireRole({'therapist'});
    return myCentreId();
  }
}
