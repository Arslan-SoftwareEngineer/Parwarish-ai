import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../games/games_registry.dart';

/// One child's day: assigned, done and what the therapist said.
class ChildReportScreen extends StatefulWidget {
  const ChildReportScreen({super.key, required this.childId, required this.name});
  final String childId, name;
  @override
  State<ChildReportScreen> createState() => _ChildReportState();
}

class _ChildReportState extends State<ChildReportScreen> {
  DateTime? _day;

  void _move(DateTime day, int by) => setState(() => _day = DateTime(day.year, day.month, day.day + by));

  Future<void> _resetFriend() async {
    final repo = AppScope.of(context);
    if (!await confirm(context, title: tr('Pick a new secret friend?', 'نیا خفیہ دوست چنیں؟'), message: tr('${widget.name} will choose again the next time Child Space opens.', 'اگلی بار ${widget.name} دوبارہ دوست چنے گا۔'), action: tr('Reset', 'دوبارہ'))) return;
    await attempt(() => repo.resetBuddy(widget.childId), success: tr('Secret friend cleared', 'خفیہ دوست ہٹا دیا گیا'));
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final day = _day ?? repo.now();
    final key = dayKey(day);
    final isToday = key == repo.today;
    return Scaffold(
      appBar: AppBar(title: Text(widget.name), actions: [
        PopupMenuButton<int>(tooltip: tr('More', 'مزید'), onSelected: (_) => _resetFriend(), itemBuilder: (_) => [PopupMenuItem(value: 1, child: Text(tr('Reset secret friend', 'خفیہ دوست دوبارہ چنیں')))]),
        const SizedBox(width: 8),
      ]),
      body: Live<List<Doc>>(() => repo.tasks(widget.childId), (context, all) {
        final tasks = all.where((t) => t['date'] == key).toList()..sort((a, b) => slots.indexOf(a['slot']).compareTo(slots.indexOf(b['slot'])));
        final p = Progress(tasks);
        return PageBody(maxWidth: PageBody.wide, children: [
          Panel(
            padding: const EdgeInsets.all(6),
            child: Row(children: [
              IconButton(tooltip: tr('Day before', 'پچھلا دن'), onPressed: () => _move(day, -1), icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: TextButton.icon(
                  icon: const Icon(Icons.calendar_month_rounded, size: 19),
                  label: Text(relativeDay(key, repo.now())),
                  onPressed: () async {
                    final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime(repo.now().year - 2), lastDate: repo.now());
                    if (d != null) setState(() => _day = d);
                  },
                ),
              ),
              IconButton(tooltip: tr('Day after', 'اگلا دن'), onPressed: isToday ? null : () => _move(day, 1), icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          ),
          StatRow([
            (Icons.assignment_outlined, '${p.total}', tr('Assigned', 'دیے گئے')),
            (Icons.task_alt_rounded, '${p.done}', tr('Done', 'مکمل')),
            (Icons.timer_outlined, minutes(p.seconds), tr('Practice time', 'مشق کا وقت')),
            (Icons.volunteer_activism_outlined, '${p.struggles}', tr('Extra tries', 'اضافی کوششیں')),
          ]),
          if (tasks.isEmpty) EmptyState(Icons.event_available_rounded, tr('Nothing assigned for this day', 'اس دن کوئی کام نہیں')),
          for (final group in [(false, isToday ? tr('Still to do', 'باقی') : tr('Not done', 'نہیں ہوا')), (true, tr('Completed', 'مکمل'))])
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
  const TaskTile(this.task, {super.key, this.trailing, this.clinical = false});
  final Doc task;
  final Widget? trailing;

  /// Shows the therapist's goal under the family's title.
  final bool clinical;
  @override
  Widget build(BuildContext context) {
    final done = task['status'] == 'done';
    final goal = '${task['goalTitle'] ?? ''}';
    final now = AppScope.of(context).now();
    return PanelRow(
      leading: IconTile(done ? Icons.check_rounded : (gameOf(task) != null ? Icons.sports_esports_outlined : Icons.volunteer_activism_outlined), size: 42, color: done ? Brand.leaf : Brand.violet),
      title: taskTitle(task),
      subtitle: [
        if (clinical && goal.isNotEmpty) goal,
        '${relativeDay(task['date'], now)} · ${slotName(task['slot'])}${done ? ' · ${minutes(task['durationSec'])}' : ''}${task['assignedBy'] == 'default' ? ' · ${tr('suggested', 'تجویز کردہ')}' : ''}',
      ].join('\n'),
      trailing: trailing,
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
      if (list.isEmpty && !embedded) {
        return EmptyState(Icons.rate_review_outlined, tr('No reviews yet', 'ابھی کوئی رائے نہیں'), message: tr('Your therapist’s reviews appear here after they are published.', 'معالج کی رائے شائع ہونے کے بعد یہاں نظر آئے گی۔'));
      }
      final cards = [
        if (list.isEmpty) Notice(tr('No review has been shared for this day.', 'اس دن کی کوئی رائے نہیں دی گئی۔'), icon: Icons.rate_review_outlined),
        for (final r in list) ReviewCard(r),
      ];
      return embedded ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: cards) : PageBody(children: cards);
    });
  }
}

class ReviewCard extends StatelessWidget {
  const ReviewCard(this.review, {super.key});
  final Doc review;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(relativeDay(review['date'], AppScope.of(context).now()), style: t.titleMedium)),
          if (review['published'] != true) const Pill('Draft', tone: Tone.wait, icon: Icons.edit_note_rounded),
        ]),
        Text('${review['author']}', style: t.bodySmall),
        const SizedBox(height: 10),
        Text('${review['summary']}', style: t.bodyLarge),
        for (final (k, label, icon) in [('strengths', tr('Strengths', 'خوبیاں'), Icons.auto_awesome_rounded), ('concerns', tr('Areas to work on', 'توجہ طلب باتیں'), Icons.flag_outlined), ('home', tr('Try at home', 'گھر پر کریں'), Icons.home_outlined)])
          if ((review[k] ?? '') != '')
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconTile(icon, size: 34),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: t.labelLarge), Text('${review[k]}')])),
              ]),
            ),
      ]),
    );
  }
}

/// Totals, a seven-day chart, skill areas and history.
class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key, required this.childId, this.clinical = false});
  final String childId;
  final bool clinical;
  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> {
  /// Days covered by the report; 0 means everything.
  int _days = 7;

  String _area(Doc t) {
    final game = gameOf(t);
    final info = game == null ? null : GamesRegistry.getGameById(game)?.skillCategoryInfo;
    return info == null ? tr('Practice together', 'مل کر مشق') : (widget.clinical ? info.titleEn : tr(info.childLabelEn, info.childLabelUr));
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(id: widget.childId, () => repo.tasks(widget.childId), (context, all) {
      final now = repo.now();
      final from = _days == 0 ? '' : dayKey(DateTime(now.year, now.month, now.day - _days + 1));
      final past = all.where((t) => '${t['date']}'.compareTo(repo.today) <= 0 && '${t['date']}'.compareTo(from) >= 0).toList();
      final p = Progress(past);
      final done = past.where((t) => t['status'] == 'done').toList()..sort((a, b) => '${b['completedAt']}'.compareTo('${a['completedAt']}'));
      final areas = <String, int>{}, tries = <String, int>{};
      for (final t in done) {
        areas.update(_area(t), (v) => v + 1, ifAbsent: () => 1);
        final n = ((t['struggles'] ?? 0) as num).toInt();
        if (n > 0) tries.update(taskTitle(t), (v) => v + n, ifAbsent: () => n);
      }
      final topAreas = areas.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final hardest = tries.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      if (all.isEmpty) return EmptyState(Icons.insights_rounded, tr('No activity yet', 'ابھی کوئی سرگرمی نہیں'), message: tr('Progress appears here after the first activity.', 'پہلی سرگرمی کے بعد پیش رفت یہاں نظر آئے گی۔'));
      return PageBody(maxWidth: PageBody.wide, children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [ButtonSegment(value: 7, label: Text(tr('Week', 'ہفتہ'))), ButtonSegment(value: 30, label: Text(tr('Month', 'مہینہ'))), ButtonSegment(value: 0, label: Text(tr('All', 'سب')))],
            selected: {_days},
            onSelectionChanged: (s) => setState(() => _days = s.first),
          ),
        ),
        const SizedBox(height: 6),
        StatRow([
          (Icons.task_alt_rounded, '${p.done}', tr('Completed', 'مکمل')),
          (Icons.donut_large_rounded, '${(p.ratio * 100).round()}%', tr('Of assigned tasks', 'دیے گئے کاموں میں سے')),
          (Icons.timer_outlined, minutes(p.seconds), tr('Practice time', 'مشق کا وقت')),
          (Icons.volunteer_activism_outlined, '${p.struggles}', tr('Extra tries', 'اضافی کوششیں')),
        ]),
        TwoColumns(left: [
          Section(tr('Last 7 days', 'پچھلے سات دن'), subtitle: tr('Done out of assigned', 'دیے گئے میں سے مکمل')),
          _WeekChart(all: all, now: now),
        ], right: [
          Section(tr('Skill areas', 'مہارتیں'), subtitle: tr('Activities completed', 'مکمل سرگرمیاں')),
          Panel(
            child: topAreas.isEmpty
                ? Text(tr('Nothing completed in this period.', 'اس عرصے میں کچھ مکمل نہیں ہوا۔'))
                : Column(children: [
                    for (final (i, e) in topAreas.take(6).indexed)
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Row(children: [Expanded(child: Text(e.key)), const SizedBox(width: 8), Text('${e.value}', style: Theme.of(context).textTheme.labelLarge)]),
                          const SizedBox(height: 6),
                          ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: e.value / topAreas.first.value, minHeight: 9)),
                        ]),
                      ),
                  ]),
          ),
        ]),
        if (hardest.isNotEmpty) ...[
          Section(tr('Where more help was needed', 'جہاں زیادہ مدد چاہیے تھی'), subtitle: tr('Extra tries during the activity', 'سرگرمی کے دوران اضافی کوششیں')),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final e in hardest.take(5)) Pill('${e.key}: ${e.value}', tone: Tone.wait)]),
        ],
        if (done.isNotEmpty) Section(tr('Recent activity', 'حالیہ سرگرمی')),
        for (final t in done.take(20)) TaskTile(t, clinical: widget.clinical),
      ]);
    });
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.all, required this.now});
  final List<Doc> all;
  final DateTime now;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final days = [
      for (var i = 6; i >= 0; i--)
        (DateTime(now.year, now.month, now.day - i), Progress(all.where((t) => t['date'] == dayKey(DateTime(now.year, now.month, now.day - i))).toList())),
    ];
    final top = days.fold(1, (m, d) => d.$2.total > m ? d.$2.total : m);
    const height = 120.0;
    return Panel(
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final (d, x) in days)
          Expanded(
            child: Semantics(
              label: '${niceDay(dayKey(d))}: ${x.done} / ${x.total}',
              excludeSemantics: true,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(child: Text(x.total == 0 ? '–' : '${x.done}/${x.total}', style: t.bodySmall)),
                const SizedBox(height: 6),
                // The pale bar is what was assigned, the solid part what was done.
                Container(
                  width: 24,
                  height: x.total == 0 ? 6 : height * x.total / top,
                  alignment: Alignment.bottomCenter,
                  decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                  child: FractionallySizedBox(heightFactor: x.ratio, child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(cs.primary, cs.secondary, .55)!, cs.primary]), borderRadius: BorderRadius.circular(8)))),
                ),
                const SizedBox(height: 8),
                FittedBox(child: Text(weekdayShort(d.weekday), style: t.labelSmall?.copyWith(fontWeight: dayKey(d) == dayKey(now) ? FontWeight.w800 : FontWeight.w500))),
              ]),
            ),
          ),
      ]),
    );
  }
}
