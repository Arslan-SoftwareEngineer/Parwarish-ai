import 'dart:math';
import '../auth_gateway.dart';
import '../models.dart';
import '../store.dart';
import 'centre_ops.dart';
import 'child_ops.dart';
import 'core.dart';
import 'notice_ops.dart';

/// Assigning activities and recording what the child did.
mixin TaskOps on RepoCore, NoticeOps, CentreOps, ChildOps {
  static const maxAtOnce = 200;

  /// Longest time one sitting can add, in case a phone is left open.
  static const maxSitting = 60 * 60;

  Stream<List<Doc>> tasks(String childId) => store.watch('children/$childId/tasks');

  /// Assigns activities for [days] consecutive days. The id is derived from
  /// day, slot and activity, so the same thing can never be assigned twice.
  /// Returns (added, alreadyThere).
  Future<(int, int)> assign(String childId, List<Activity> activities, {required DateTime start, required String slot, int days = 1}) async {
    final child = await careChild(childId);
    if (activities.isEmpty) throw const AppError('Select at least one activity.');
    if (!slots.contains(slot)) throw const AppError('Choose a time of day.');
    if (days < 1 || days > 30) throw const AppError('Assign between 1 and 30 days at a time.');
    if (dayKey(start).compareTo(today) < 0) throw const AppError('You cannot assign tasks in the past.');
    if (activities.length * days > maxAtOnce) throw const AppError('That is more than $maxAtOnce tasks. Choose fewer activities or days.');
    final existing = {for (final t in await store.list('children/$childId/tasks')) t['id']};
    final writes = <Write>[];
    var skipped = 0;
    for (var i = 0; i < days; i++) {
      final date = dayKey(DateTime(start.year, start.month, start.day + i));
      for (final a in activities) {
        final id = '${date}_${slot}_${a.ref}'.replaceAll('/', '-');
        existing.contains(id) ? skipped++ : writes.add(Write.set('children/$childId/tasks/$id', _task(a, date, slot, uid)));
      }
    }
    await commitAll(writes);
    if (writes.isNotEmpty) await notify(child['parentUid'], 'New activities', '${writes.length} new activities for ${child['name']}.', childId: childId);
    return (writes.length, skipped);
  }

  Doc _task(Activity a, String date, String slot, String by) => {'ref': a.ref, 'type': a.type, 'game': a.game, 'goalId': a.goalId, 'goalTitle': a.goalTitle, 'title': a.title, 'titleUr': a.titleUr, 'prompt': a.prompt, 'promptUr': a.promptUr, 'tip': a.tip, 'tipUr': a.tipUr, 'interaction': a.interaction, 'video': a.video, 'date': date, 'slot': slot, 'status': 'assigned', 'assignedBy': by, 'durationSec': 0, 'struggles': 0};

  Future<void> removeTask(String childId, String taskId) async {
    await careChild(childId);
    final t = await store.get('children/$childId/tasks/$taskId');
    if (t?['status'] == 'done') throw const AppError('Completed tasks are kept for the record.');
    await store.delete('children/$childId/tasks/$taskId');
  }

  /// BR-04: create today's default set if nothing is assigned.
  Future<void> ensureDefaults(String childId) async {
    final child = await store.get('children/$childId');
    if (child == null) return;
    if ((await store.list('children/$childId/tasks', where: {'date': today})).isNotEmpty) return;
    final games = {for (final g in Activity.games()) g.ref: g};
    final chosen = [for (final ref in defaultGamesFor(child['level'])) ?games[ref]];
    try {
      await store.commit([
        for (final (i, a) in chosen.indexed) Write.set('children/$childId/tasks/${today}_${slots[i % 3]}_${a.ref}', _task(a, today, slots[i % 3], 'default')),
      ]);
    } on Refused {
      // A second phone created them a moment ago.
      if ((await store.list('children/$childId/tasks', where: {'date': today})).isEmpty) rethrow;
    }
  }

  Future<void> completeTask(String childId, String taskId, {required int seconds, int struggles = 0}) async {
    final t = await store.get('children/$childId/tasks/$taskId');
    if (t == null) throw const AppError('This activity is no longer assigned.');
    // Replays add practice time but keep the first completion time.
    await store.set('children/$childId/tasks/$taskId', {'status': 'done', 'completedAt': t['completedAt'] ?? stamp, 'durationSec': ((t['durationSec'] ?? 0) as int) + seconds.clamp(0, maxSitting), 'struggles': ((t['struggles'] ?? 0) as int) + max(0, min(struggles, 200))}, merge: true);
  }
}
