import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../data/repository/review_ops.dart';
import '../../reports/report_pdf.dart';
import '../../reports/report_tile.dart';
import '../../ui/kit.dart';

/// Writes the daily report. What the child did is filled in from the tasks;
/// the therapist adds what they saw. The parent gets it as a PDF.
class ReportTab extends StatefulWidget {
  const ReportTab({super.key, required this.childId, required this.isStaff, required this.onUnsaved});
  final String childId;
  final bool isStaff;
  final ValueChanged<bool> onUnsaved;
  @override
  State<ReportTab> createState() => _ReportTabState();
}

class _ReportTabState extends State<ReportTab> with AutomaticKeepAliveClientMixin {
  DateTime? _day;
  bool _dirty = false;

  @override
  bool get wantKeepAlive => true;

  void _changed(bool dirty) {
    _dirty = dirty;
    widget.onUnsaved(dirty);
  }

  Future<void> _go(DateTime day) async {
    if (_dirty && !await confirm(context, title: 'Leave this report?', message: 'What you typed for this day is not saved.', action: 'Leave', danger: true)) return;
    if (!mounted) return;
    _changed(false);
    setState(() => _day = day);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final repo = AppScope.of(context);
    final now = repo.now();
    final day = _day ?? now;
    final key = dayKey(day);
    return Live<List<Doc>>(() => repo.tasks(widget.childId), (context, tasks) => Live<List<Doc>>(() => repo.reviews(widget.childId, publishedOnly: false), (context, all) {
          final list = [...all]..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
          final old = list.where((r) => r['date'] == key).firstOrNull;
          final sent = old?['published'] == true;
          return PageBody(maxWidth: PageBody.wide, children: [
            Panel(
              padding: const EdgeInsets.all(6),
              child: Row(children: [
                IconButton(tooltip: 'Day before', onPressed: () => _go(DateTime(day.year, day.month, day.day - 1)), icon: const Icon(Icons.chevron_left_rounded)),
                Expanded(
                  child: TextButton.icon(
                    icon: const Icon(Icons.calendar_month_rounded, size: 19),
                    label: Text('Report for ${relativeDay(key, now)}'),
                    onPressed: () async {
                      final d = await showDatePicker(context: context, initialDate: day, firstDate: DateTime(now.year - 2), lastDate: now);
                      if (d != null) await _go(d);
                    },
                  ),
                ),
                if (old != null) Pill(sent ? 'Sent' : 'Draft by ${old['author']}', tone: sent ? Tone.good : Tone.wait),
                IconButton(tooltip: 'Day after', onPressed: key == dayKey(now) ? null : () => _go(DateTime(day.year, day.month, day.day + 1)), icon: const Icon(Icons.chevron_right_rounded)),
              ]),
            ),
            _ReportForm(key: ValueKey(key), childId: widget.childId, isStaff: widget.isStaff, day: key, old: old, tasks: tasksOn(tasks, key), onChanged: _changed),
            Section('All reports (${list.length})', subtitle: 'The parent sees the sent ones as PDFs'),
            if (list.isEmpty) const Notice('Reports you save or send appear here.', icon: Icons.history_rounded),
            for (final r in list) ReportTile(childId: widget.childId, report: r),
          ]);
        }));
  }
}

class _ReportForm extends StatefulWidget {
  const _ReportForm({super.key, required this.childId, required this.isStaff, required this.day, required this.old, required this.tasks, required this.onChanged});
  final String childId, day;
  final bool isStaff;
  final Doc? old;
  final List<Doc> tasks;
  final ValueChanged<bool> onChanged;
  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  static const _words = [('summary', 'Summary (required)', 3), ('strengths', 'What went well', 2), ('concerns', 'Areas to work on', 2), ('home', 'Try at home', 2), ('next', 'Plan for next time', 2)];
  final _text = <String, TextEditingController>{};
  final _notes = <String, TextEditingController>{};
  final _help = <String, String>{}, _seen = <String, String>{};
  late String _saved;

  @override
  void initState() {
    super.initState();
    final old = widget.old;
    for (final (key, _, _) in _words) {
      _text[key] = _field('${old?[key] ?? ''}');
    }
    for (final o in observations) {
      _seen[o.$1] = '${old?[o.$1] ?? ''}';
    }
    for (final a in (old?['activities'] as List?) ?? const []) {
      _help['${a['task']}'] = '${a['help'] ?? ''}';
      _notes['${a['task']}'] = _field('${a['note'] ?? ''}');
    }
    _saved = _state;
  }

  TextEditingController _field(String text) => TextEditingController(text: text)..addListener(_check);

  /// A task may be assigned while the form is open, so its note is made late.
  TextEditingController _note(String id) => _notes.putIfAbsent(id, () => _field(''));

  /// Everything on the form in one line, to notice unsaved changes.
  String get _state => [
        for (final c in _text.values) c.text,
        for (final v in _seen.values) v,
        for (final id in {..._help.keys, ..._notes.keys}.toList()..sort())
          if ((_help[id] ?? '') != '' || (_notes[id]?.text ?? '') != '') '$id ${_help[id] ?? ''} ${_notes[id]?.text ?? ''}',
      ].join('\u0000');

  void _check() => widget.onChanged(_state != _saved);

  @override
  void dispose() {
    for (final c in [..._text.values, ..._notes.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, (String, String)> get _activityNotes => {for (final t in widget.tasks) '${t['id']}': (_help[t['id']] ?? '', _notes[t['id']]?.text ?? '')};

  Future<void> _save(bool publish) async {
    final repo = AppScope.of(context);
    if (_text['summary']!.text.trim().isEmpty) return toast('Write a summary first', Toast.warning);
    if (publish && !await confirm(context, title: 'Send to parent?', message: 'The parent gets the report for ${niceDay(widget.day)} as a PDF.', action: 'Send', icon: Icons.send_rounded)) return;
    final now = _state;
    if (await attempt(
        () => repo.saveReview(widget.childId, date: widget.day, summary: _text['summary']!.text, strengths: _text['strengths']!.text, concerns: _text['concerns']!.text, home: _text['home']!.text, next: _text['next']!.text, activityNotes: _activityNotes, observed: _seen, publish: publish),
        success: publish ? 'Report sent to the parent' : 'Draft saved')) {
      _saved = now;
      if (mounted) _check();
    }
  }

  /// Shows the PDF as it would look now, without saving anything.
  Future<void> _preview() async {
    final repo = AppScope.of(context);
    await attempt(() async {
      final child = (await repo.watchChild(widget.childId).first)!;
      final me = await repo.profile();
      final notes = _activityNotes;
      final report = {
        for (final e in _text.entries) e.key: e.value.text,
        ..._seen,
        'date': widget.day,
        'author': me?['name'] ?? '',
        'published': false,
        'activities': [for (final t in widget.tasks) reportActivity(t, help: notes[t['id']]!.$1, note: notes[t['id']]!.$2)],
      };
      await showPdf(await buildReportPdf(child: child, report: report), reportFileName(child, report));
    });
  }

  Widget _activity(Doc t) {
    final id = '${t['id']}';
    final done = t['status'] == 'done';
    final tries = ((t['struggles'] ?? 0) as num).toInt();
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${t['title']}', style: Theme.of(context).textTheme.titleMedium),
              Text([slotName('${t['slot']}'), gameOf(t) != null ? 'Game' : 'Practice', if (done) minutes(((t['durationSec'] ?? 0) as num).toInt()), if (done) '$tries extra ${tries == 1 ? 'try' : 'tries'}'].join(' · '), style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          const SizedBox(width: 8),
          Pill(done ? 'Completed' : 'Not done', tone: done ? Tone.good : Tone.wait),
        ]),
        const SizedBox(height: 14),
        if (done) ChoiceRow<String>(label: 'Help needed', options: [for (final h in helpLevels) (h.$1, h.$2)], value: _help[id] ?? '', onChanged: (v) => _pick(_help, id, v)),
        Field(_note(id), done ? 'What did you see?' : 'Why was it not done?', lines: 2, maxLength: ReviewOps.maxNote, capital: TextCapitalization.sentences),
      ]),
    );
  }

  /// Tapping the chosen answer again clears it.
  void _pick(Map<String, String> answers, String key, String value) {
    setState(() => answers[key] = answers[key] == value ? '' : value);
    _check();
  }

  @override
  Widget build(BuildContext context) {
    final sent = widget.old?['published'] == true;
    return TwoColumns(left: [
      Section('Activities (${widget.tasks.length})', subtitle: 'Results are filled in. Add what you saw.'),
      if (widget.tasks.isEmpty) const Notice('Nothing was assigned for this day. You can still write a report.', icon: Icons.event_available_rounded),
      for (final t in widget.tasks) _activity(t),
    ], right: [
      const Section('How the day went'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (key, name, _, answers) in observations) ChoiceRow<String>(label: name, options: [for (final a in answers) (a.$1, a.$2)], value: _seen[key]!, onChanged: (v) => _pick(_seen, key, v)),
        ]),
      ),
      const Section('Your words to the parent'),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final (key, label, lines) in _words) Field(_text[key]!, label, lines: lines, maxLength: ReviewOps.maxLength, capital: TextCapitalization.sentences),
          BusyButton(outlined: true, label: 'Preview PDF', icon: Icons.picture_as_pdf_outlined, onPressed: _preview),
          const SizedBox(height: 10),
          if (widget.isStaff && sent)
            const Notice('Your therapist has sent this report.', icon: Icons.check_circle_outline_rounded, tone: Tone.good)
          else ...[
            if (!sent) ...[BusyButton(outlined: true, label: 'Save draft', onPressed: () => _save(false)), const SizedBox(height: 10)],
            if (!widget.isStaff) BusyButton(label: sent ? 'Send changes' : 'Send to parent', icon: Icons.send_rounded, onPressed: () => _save(true)),
            if (widget.isStaff) const Notice('Your therapist reads the draft and sends it to the parent.'),
          ],
        ]),
      ),
    ]);
  }
}
