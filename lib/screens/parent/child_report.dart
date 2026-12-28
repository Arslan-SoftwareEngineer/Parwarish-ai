import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../reports/report_tile.dart';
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
          Section(tr('Therapist’s report', 'معالج کی رپورٹ')),
          ReportList(childId: widget.childId, day: key),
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

/// The therapist's reports as PDFs, newest first, or the one for a single day.
class ReportList extends StatelessWidget {
  const ReportList({super.key, required this.childId, this.day});
  final String childId;
  final String? day;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(id: '$childId$day', () => repo.reviews(childId, publishedOnly: true), (context, all) {
      final list = all.where((r) => day == null || r['date'] == day).toList()..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
      final cards = [for (final r in list) ReportTile(childId: childId, report: r)];
      if (day != null) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (list.isEmpty) Notice(tr('No report has been sent for this day.', 'اس دن کی کوئی رپورٹ نہیں بھیجی گئی۔'), icon: Icons.picture_as_pdf_outlined),
          ...cards,
        ]);
      }
      if (list.isEmpty) {
        return EmptyState(Icons.picture_as_pdf_outlined, tr('No reports yet', 'ابھی کوئی رپورٹ نہیں'), message: tr('Your therapist’s reports are kept here as PDFs.', 'معالج کی رپورٹیں یہاں پی ڈی ایف کی صورت میں محفوظ رہتی ہیں۔'));
      }
      return PageBody(children: [Section(tr('Reports from your therapist (${list.length})', 'معالج کی رپورٹیں (${list.length})')), ...cards]);
    });
  }
}

/// Totals, a chart, skill areas and history for a week, a month or everything.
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

  /// How many periods ago. Until the reader picks one, it is the latest period
  /// where something was completed, so the page never opens on an empty week.
  int? _back;

  String _area(Doc t) {
    final game = gameOf(t);
    final info = game == null ? null : GamesRegistry.getGameById(game)?.skillCategoryInfo;
    return info == null ? tr('Practice together', 'مل کر مشق') : (widget.clinical ? info.titleEn : tr(info.childLabelEn, info.childLabelUr));
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(id: widget.childId, () => repo.tasks(widget.childId), (context, all) {
      if (all.isEmpty) return EmptyState(Icons.insights_rounded, tr('No activity yet', 'ابھی کوئی سرگرمی نہیں'), message: tr('Progress appears here after the first activity.', 'پہلی سرگرمی کے بعد پیش رفت یہاں نظر آئے گی۔'));
      final now = repo.now();
      final back = _back ?? periodsSinceActivity(all, now, _days);
      final period = Period.ago(now, _days, back);
      final past = period.of(all);
      final p = Progress(past);
      final done = past.where((t) => t['status'] == 'done').toList()..sort((a, b) => '${b['completedAt']}'.compareTo('${a['completedAt']}'));
      final games = done.where((t) => gameOf(t) != null).length;
      final earlier = _days > 0 && all.any((t) => '${t['date']}'.compareTo(period.from) < 0);
      final areas = <String, int>{}, tries = <String, int>{};
      for (final t in done) {
        areas.update(_area(t), (v) => v + 1, ifAbsent: () => 1);
        final n = ((t['struggles'] ?? 0) as num).toInt();
        if (n > 0) tries.update(taskTitle(t), (v) => v + n, ifAbsent: () => n);
      }
      final topAreas = areas.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final hardest = tries.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      return PageBody(maxWidth: PageBody.wide, children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [ButtonSegment(value: 7, label: Text(tr('Week', 'ہفتہ'))), ButtonSegment(value: 30, label: Text(tr('Month', 'مہینہ'))), ButtonSegment(value: 0, label: Text(tr('All', 'سب')))],
            selected: {_days},
            onSelectionChanged: (s) => setState(() {
              _days = s.first;
              _back = null;
            }),
          ),
        ),
        if (_days > 0)
          Panel(
            padding: const EdgeInsets.all(6),
            child: Row(children: [
              IconButton(tooltip: tr('Earlier', 'پہلے'), onPressed: earlier ? () => setState(() => _back = back + 1) : null, icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(child: Text(tr('${shortDay(period.from)} to ${niceDay(period.to)}', '${shortDay(period.from)} سے ${niceDay(period.to)}'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium)),
              IconButton(tooltip: tr('Later', 'بعد میں'), onPressed: back > 0 ? () => setState(() => _back = back - 1) : null, icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          )
        else
          const SizedBox(height: 6),
        StatRow([
          (Icons.sports_esports_rounded, '$games', tr('Games completed', 'مکمل کھیل')),
          (Icons.task_alt_rounded, '${p.done}/${p.total}', tr('All tasks done', 'مکمل کام')),
          (Icons.timer_outlined, minutes(p.seconds), tr('Practice time', 'مشق کا وقت')),
          (Icons.volunteer_activism_outlined, '${p.struggles}', tr('Extra tries', 'اضافی کوششیں')),
        ]),
        TwoColumns(left: [
          Section(tr('Tasks done', 'مکمل کام'), subtitle: '${tr('Done out of assigned', 'دیے گئے میں سے مکمل')}, ${switch (_days) { 7 => tr('day by day', 'روزانہ'), 30 => tr('5 days per bar', 'ہر پٹی پانچ دن'), _ => tr('month by month', 'ماہانہ') }}'),
          _ProgressChart(tasks: past, bars: period.bars(now), monthly: _days == 0),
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
        if (done.isNotEmpty) Section(tr('Completed activities', 'مکمل سرگرمیاں')),
        for (final t in done.take(20)) TaskTile(t, clinical: widget.clinical),
      ]);
    });
  }
}

/// The pale bar is what was assigned, the solid part what was done.
class _ProgressChart extends StatelessWidget {
  const _ProgressChart({required this.tasks, required this.bars, required this.monthly});
  final List<Doc> tasks;
  final List<Period> bars;
  final bool monthly;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final counted = [for (final b in bars) (b, Progress(b.of(tasks)))];
    final top = counted.fold(1, (m, d) => d.$2.total > m ? d.$2.total : m);
    const height = 120.0;
    return Panel(
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (final (b, x) in counted)
          Expanded(
            child: Semantics(
              label: '${b.from == b.to ? niceDay(b.from) : '${shortDay(b.from)} – ${niceDay(b.to)}'}: ${x.done} / ${x.total}',
              excludeSemantics: true,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(child: Text(x.total == 0 ? '–' : '${x.done}/${x.total}', style: t.bodySmall)),
                const SizedBox(height: 6),
                Container(
                  width: 24,
                  height: x.total == 0 ? 6 : height * x.total / top,
                  alignment: Alignment.bottomCenter,
                  decoration: BoxDecoration(color: cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                  child: FractionallySizedBox(heightFactor: x.ratio, child: Container(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color.lerp(cs.primary, cs.secondary, .55)!, cs.primary]), borderRadius: BorderRadius.circular(8)))),
                ),
                const SizedBox(height: 8),
                FittedBox(child: Text(b.from == b.to ? weekdayShort(parseDay(b.from).weekday) : (monthly ? monthName(parseDay(b.from).month) : shortDay(b.from)), style: t.labelSmall)),
                if (b.from == b.to) FittedBox(child: Text(shortDay(b.from), style: t.labelSmall?.copyWith(color: cs.onSurfaceVariant))),
              ]),
            ),
          ),
      ]),
    );
  }
}
