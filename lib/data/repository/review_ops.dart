import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../store.dart';
import 'centre_ops.dart';
import 'child_ops.dart';
import 'core.dart';
import 'notice_ops.dart';

/// The daily review: drafted by staff, published by the therapist.
mixin ReviewOps on RepoCore, NoticeOps, CentreOps, ChildOps {
  static const maxLength = 1000;

  Stream<List<Doc>> reviews(String childId, {required bool publishedOnly}) =>
      store.watch('children/$childId/reviews', where: publishedOnly ? {'published': true} : const {});

  Future<void> saveReview(String childId, {required String summary, String strengths = '', String concerns = '', String home = '', required bool publish}) async {
    final child = await careChild(childId);
    final me = (await profile())!;
    if (publish && me['role'] != 'therapist') throw const AppError('Only the therapist can publish. Save it as a draft.');
    check(Validators.required(summary, 'Summary'));
    for (final (text, field) in [(summary, 'Summary'), (strengths, 'Strengths'), (concerns, 'Areas to work on'), (home, 'Home practice')]) {
      checkLength(text, maxLength, field);
    }
    final existing = await store.get('children/$childId/reviews/$today');
    if (!publish && existing?['published'] == true) throw const AppError('Today’s review is already published. Publish again to replace it.');
    await store.set('children/$childId/reviews/$today', {'date': today, 'summary': summary.trim(), 'strengths': strengths.trim(), 'concerns': concerns.trim(), 'home': home.trim(), 'author': me['name'], 'published': publish, 'updatedAt': stamp});
    if (publish) await notify(child['parentUid'], 'New review', 'Today’s review for ${child['name']} is ready.', childId: childId);
  }
}
