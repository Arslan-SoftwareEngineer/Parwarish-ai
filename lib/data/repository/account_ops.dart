import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../store.dart';
import 'core.dart';

/// Profiles, passwords and staff joining by invitation.
mixin AccountOps on RepoCore {
  Future<void> createProfile({required String role, required String name, required String phone}) async {
    check(Validators.name(name));
    check(Validators.phone(phone));
    if (!{'parent', 'therapist'}.contains(role)) throw const AppError('Choose an account type.');
    if (await profile() != null) return;
    await store.set('users/$uid', {'role': role, 'name': name.trim(), 'phone': phone.trim(), 'email': auth.current!.email, 'status': 'active', 'createdAt': stamp});
  }

  /// A therapist's name was checked against their registration, and a staff
  /// name was set by the centre, so only parents may change theirs.
  Future<void> updateProfile({String? name, required String phone}) async {
    final me = await requireRole({'parent', 'therapist', 'staff', 'admin'});
    check(Validators.phone(phone));
    final rename = name != null && name.trim() != me['name'];
    if (rename) {
      check(Validators.name(name));
      if (me['role'] != 'parent') throw const AppError('Your name was verified by the centre. Ask an administrator to change it.');
    }
    await store.set('users/$uid', {'phone': phone.trim(), if (rename) 'name': name.trim()}, merge: true);
  }

  Future<void> changePassword(String current, String next) async {
    check(Validators.newPassword(next, email: auth.current?.email));
    if (current == next) throw const AppError('Choose a password you have not used here before.');
    await auth.changePassword(current, next);
  }

  /// The invitation waiting for the signed-in email, if any.
  Stream<Doc?> watchMyInvite() => store.watchDoc('staffInvites/${auth.current!.email}');

  /// Staff join by signing up with the email their therapist invited. The
  /// profile, team record and used invitation are saved together.
  Future<bool> acceptStaffInvite() async {
    final user = auth.current!;
    if (!user.verified) throw const AppError('Verify your email first, then try again.');
    final invite = await store.get('staffInvites/${user.email}');
    if (invite == null) return false;
    final me = await requireRole({'parent'});
    if ((await store.list('children', where: {'parentUid': uid})).isNotEmpty) {
      throw const AppError('This account already follows a child. Ask the centre to invite a different email.');
    }
    final cid = invite['centreId'] as String;
    await store.commit([
      Write.set('users/$uid', {'role': 'staff', 'name': invite['name'], 'phone': invite['phone'] ?? me['phone'] ?? '', 'email': user.email, 'centreId': cid, 'status': 'active', 'createdAt': me['createdAt'] ?? stamp}),
      Write.set('centres/$cid/staff/$uid', {'name': invite['name'], 'title': invite['title'], 'email': user.email, 'phone': invite['phone'] ?? '', 'active': true}),
      Write.delete('staffInvites/${user.email}'),
    ]);
    return true;
  }

  Future<void> declineStaffInvite() => store.delete('staffInvites/${auth.current!.email}');
}
