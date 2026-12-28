import '../../core/validators.dart';
import '../auth_gateway.dart';
import '../models.dart';
import '../store.dart';
import 'centre_ops.dart';
import 'child_ops.dart';
import 'core.dart';
import 'notice_ops.dart';

/// The daily report: drafted by staff, sent to the parent by the therapist.
/// The app turns each one into a PDF when somebody opens it.
mixin ReviewOps on RepoCore, NoticeOps, CentreOps, ChildOps {
  static const maxLength = 1000;
  static const maxNote = 300;
  static const maxActivities = 40;

  Stream<List<Doc>> reviews(String childId, {required bool publishedOnly}) =>
      store.watch('children/$childId/reviews', where: publishedOnly ? {'published': true} : const {});

  /// Saves the report for [date], today unless given. [activityNotes] holds
  /// the help needed and a remark for each task id; what the child did is
  /// copied from the tasks themselves. [observed] answers [observations].
  Future<void> saveReview(String childId, {String? date, required String summary, String strengths = '', String concerns = '', String home = '', String next = '', Map<String, (String, String)> activityNotes = const {}, Map<String, String> observed = const {}, required bool publish}) async {
    final child = await careChild(childId);
    final me = (await profile())!;
    final day = date ?? today;
    if (publish && me['role'] != 'therapist') throw const AppError('Only the therapist can send a report. Save it as a draft.');
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day) || day.compareTo(today) > 0) throw const AppError('A report cannot be about a day that has not come yet.');
    check(Validators.required(summary, 'Summary'));
    for (final (text, field) in [(summary, 'Summary'), (strengths, 'Strengths'), (concerns, 'Areas to work on'), (home, 'Home practice'), (next, 'Plan for next time')]) {
      checkLength(text, maxLength, field);
    }
    for (final (key, name, _, answers) in observations) {
      final answer = observed[key] ?? '';
      if (answer != '' && !answers.any((a) => a.$1 == answer)) throw AppError('Choose one of the answers for $name.');
    }
    for (final (help, note) in activityNotes.values) {
      if (help != '' && !helpLevels.any((h) => h.$1 == help)) throw const AppError('Choose how much help was needed.');
      checkLength(note, maxNote, 'A note about an activity');
    }
    final existing = await store.get('children/$childId/reviews/$day');
    if (!publish && existing?['published'] == true) throw const AppError('This report was already sent. Send it again to replace it.');
    final tasks = tasksOn(await store.list('children/$childId/tasks', where: {'date': day}), day);
    await store.set('children/$childId/reviews/$day', {
      'date': day,
      'summary': summary.trim(),
      'strengths': strengths.trim(),
      'concerns': concerns.trim(),
      'home': home.trim(),
      'next': next.trim(),
      for (final o in observations) o.$1: observed[o.$1] ?? '',
      'activities': [for (final t in tasks.take(maxActivities)) reportActivity(t, help: activityNotes[t['id']]?.$1 ?? '', note: activityNotes[t['id']]?.$2 ?? '')],
      'author': me['name'],
      'published': publish,
      'updatedAt': stamp,
    });
    if (publish) await notify(child['parentUid'], 'New report', 'A new PDF report for ${child['name']} is in Reports.', childId: childId);
  }
}
