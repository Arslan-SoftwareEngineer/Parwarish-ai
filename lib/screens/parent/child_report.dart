import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';

/// One child's day: assigned, done and what the therapist said.
class ChildReportScreen extends StatefulWidget {
  const ChildReportScreen({super.key, required this.childId, required this.name});
  final String childId, name;
  @override
  State<ChildReportScreen> createState() => _ChildReportState();
}

class _ChildReportState extends State<ChildReportScreen> {
  DateTime? _day;

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final day = _day ?? repo.now();
    final key = dayKey(day);
    return Scaffold(
      appBar: AppBar(title: Text(widget.name), actions: [
        IconButton(
          tooltip: 'Choose day',
          icon: const Icon(Icons.calendar_month),
          onPressed: () async {
            final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime(day.year - 1), lastDate: repo.now());
            if (d != null) setState(() => _day = d);
          },
        ),
      ]),
      body: Live<List<Doc>>(() => repo.tasks(widget.childId), (context, all) {
        final tasks = all.where((t) => t['date'] == key).toList();
        final p = Progress(tasks);
        return PageBody(children: [
          Section(key == repo.today ? tr('Today', 'آج') : key),
          StatRow([
            (Icons.assignment_outlined, '${p.total}', tr('Assigned', 'دیے گئے')),
            (Icons.task_alt, '${p.done}', tr('Done', 'مکمل')),
            (Icons.timer_outlined, minutes(p.seconds), tr('Practice time', 'مشق کا وقت')),
            (Icons.spa_outlined, '${p.struggles}', tr('Needed support', 'مدد درکار')),
          ]),
          if (tasks.isEmpty) EmptyState(Icons.event_busy, tr('Nothing assigned for this day', 'اس دن کوئی کام نہیں')),
          for (final group in [(false, tr('Still to do', 'باقی')), (true, tr('Completed', 'مکمل'))])
            if (tasks.any((t) => (t['status'] == 'done') == group.$1)) ...[
              Section(group.$2),
              for (final t in tasks.where((t) => (t['status'] == 'done') == group.$1)) TaskTile(t),
            ],
          Section(tr('Therapist’s remarks', 'معالج کی رائے')),
          ReviewList(childId: widget.childId, day: key, embedded: true),
        ]);
      }),
    );
  }
}

class TaskTile extends StatelessWidget {
  const TaskTile(this.task, {super.key, this.trailing});
  final Doc task;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final done = task['status'] == 'done';
    return Card(
      child: ListTile(
        leading: Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? const Color(0xFF5E9E7E) : null),
        title: Text(tr(task['title'], (task['titleUr'] ?? '') == '' ? task['title'] : task['titleUr'])),
        subtitle: Text('${task['date']} · ${task['slot']}${done ? ' · ${minutes(task['durationSec'])}' : ''}${task['assignedBy'] == 'default' ? ' · ${tr('suggested', 'تجویز کردہ')}' : ''}'),
        trailing: trailing,
      ),
    );
  }
}

class ReviewList extends StatelessWidget {
  const ReviewList({super.key, required this.childId, this.day, this.embedded = false});
  final String childId;
  final String? day;
  final bool embedded;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(id: '$childId$day', () => repo.reviews(childId, publishedOnly: true), (context, all) {
      final list = all.where((r) => day == null || r['date'] == day).toList()..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
      final cards = [
        if (list.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(tr('No review has been shared yet.', 'ابھی کوئی رائے نہیں دی گئی۔'), textAlign: TextAlign.center)),
        for (final r in list) ReviewCard(r),
      ];
      return embedded ? Column(children: cards) : PageBody(children: cards);
    });
  }
}

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.review, {super.key});
  final Doc review;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${review['date']} · ${review['author']}${review['published'] == true ? '' : ' · DRAFT'}', style: Theme.of(context).textTheme.labelLarge),
              for (final (k, label) in [('summary', tr('Summary', 'خلاصہ')), ('strengths', tr('Strengths', 'خوبیاں')), ('concerns', tr('Areas to work on', 'توجہ طلب باتیں')), ('home', tr('Try at home', 'گھر پر کریں'))])
                if ((review[k] ?? '') != '') Padding(padding: const EdgeInsets.only(top: 10), child: Text('$label\n${review[k]}')),
            ]),
          ),
        ),
      );
}

/// Totals, a seven-day chart, skill types and history.
class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key, required this.childId});
  final String childId;
  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> {
  /// Days covered by the report; 0 means everything.
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final childId = widget.childId;
    final repo = AppScope.of(context);
    return Live<List<Doc>>(id: childId, () => repo.tasks(childId), (context, all) {
      final now = repo.now();
      final from = _days == 0 ? '' : dayKey(DateTime(now.year, now.month, now.day - _days + 1));
      final past = all.where((t) => '${t['date']}'.compareTo(repo.today) <= 0 && '${t['date']}'.compareTo(from) >= 0).toList();
      final p = Progress(past);
      final week = [for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i)];
      final done = past.where((t) => t['status'] == 'done').toList()..sort((a, b) => '${b['completedAt']}'.compareTo('${a['completedAt']}'));
      final kinds = <String, int>{};
      for (final t in done) {
        kinds.update(t['interaction'] ?? 'touch', (v) => v + 1, ifAbsent: () => 1);
      }
      if (all.isEmpty) return EmptyState(Icons.insights, tr('No activity yet', 'ابھی کوئی سرگرمی نہیں'));
      return PageBody(children: [
        SegmentedButton<int>(
          segments: [ButtonSegment(value: 7, label: Text(tr('Week', 'ہفتہ'))), ButtonSegment(value: 30, label: Text(tr('Month', 'مہینہ'))), ButtonSegment(value: 0, label: Text(tr('All', 'سب')))],
          selected: {_days},
          onSelectionChanged: (s) => setState(() => _days = s.first),
        ),
        const SizedBox(height: 8),
        StatRow([
          (Icons.task_alt, '${p.done}', tr('Completed', 'مکمل')),
          (Icons.percent, '${(p.ratio * 100).round()}%', tr('Completion', 'تکمیل')),
          (Icons.timer_outlined, minutes(p.seconds), tr('Practice time', 'مشق کا وقت')),
          (Icons.spa_outlined, '${p.struggles}', tr('Needed support', 'مدد درکار')),
        ]),
        Section(tr('Last 7 days', 'پچھلے سات دن')),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final d in week)
                Expanded(child: Builder(builder: (context) {
                  final x = Progress(past.where((t) => t['date'] == dayKey(d)).toList());
                  return Semantics(
                    label: '${dayKey(d)}: ${x.done} of ${x.total} done',
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      FittedBox(child: Text('${x.done}/${x.total}', style: Theme.of(context).textTheme.bodySmall)),
                      const SizedBox(height: 4),
                      Container(height: 4 + 90 * x.ratio, width: 18, decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(6))),
                      const SizedBox(height: 4),
                      Text(['M', 'T', 'W', 'T', 'F', 'S', 'S'][d.weekday - 1]),
                    ]),
                  );
                })),
            ]),
          ),
        ),
        if (kinds.isNotEmpty) ...[
          Section(tr('How your child takes part', 'بچہ کیسے حصہ لیتا ہے')),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final e in kinds.entries) Chip(label: Text('${e.key}: ${e.value}'))]),
        ],
        Section(tr('Recent activity', 'حالیہ سرگرمی')),
        for (final t in done.take(20)) TaskTile(t),
      ]);
    });
  }
}
