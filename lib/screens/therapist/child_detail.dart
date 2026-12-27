import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/clinical_domains.dart';
import '../../core/constants/goal_catalog.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';
import '../parent/child_report.dart';
import 'manage.dart';

/// Analytics, Activities, Games and Review for one child.
class ChildDetailScreen extends StatefulWidget {
  const ChildDetailScreen({super.key, required this.childId, required this.cid, required this.isStaff});
  final String childId, cid;
  final bool isStaff;
  @override
  State<ChildDetailScreen> createState() => _ChildDetailState();
}

class _ChildDetailState extends State<ChildDetailScreen> {
  /// Set by the review tab while it holds typing that is not saved.
  bool _unsaved = false;

  Future<void> _edit(Doc child) async {
    final repo = AppScope.of(context);
    final form = GlobalKey<FormState>();
    final name = TextEditingController(text: child['name']);
    var level = child['level'] as String;
    DateTime dob = parseDay(child['dob']);
    final staff = {...(child['staffIds'] as List).cast<String>()};
    final screen = Navigator.of(context);
    await sheet(
      context,
      title: 'Edit profile',
      (c, set) => [
        Form(key: form, child: Field(name, 'Child’s name', icon: Icons.child_care_rounded, validator: Validators.name)),
        BirthDateField(value: dob, now: repo.now(), error: Validators.childBirthDate(dob, repo.now()), onChanged: (d) => set(() => dob = d)),
        levelPicker(level, (l) => set(() => level = l)),
        staffPicker(repo, widget.cid, staff, set),
        BusyButton(
          label: 'Save changes',
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            if (await attempt(() => repo.updateChild(widget.childId, name: name.text, dob: dob, level: level, staffIds: staff.toList()), success: 'Profile updated') && c.mounted) Navigator.pop(c);
          },
        ),
        const Divider(),
        BusyButton(
          icon: Icons.delete_forever_outlined,
          outlined: true,
          label: 'Remove from centre',
          onPressed: () async {
            if (!await confirm(c, title: 'Remove ${child['name']}?', message: 'This permanently deletes the profile, tasks, reviews and sessions. It cannot be undone.', action: 'Delete', danger: true, typeToConfirm: child['name'])) return;
            if (await attempt(() => repo.removeChild(widget.childId), success: 'Child removed') && c.mounted) {
              _unsaved = false;
              Navigator.pop(c);
              screen.popUntil((r) => r.isFirst);
            }
          },
        ),
      ],
    );
  }

  Widget _linkCard(Doc child) {
    final repo = AppScope.of(context);
    final code = '${child['inviteCode'] ?? ''}';
    final left = DateTime.fromMillisecondsSinceEpoch(((child['inviteExpires'] ?? 0) as num).toInt()).difference(repo.now());
    final expired = code.isEmpty || left.isNegative;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: PageBody.wide),
          child: Notice(
            expired ? 'The link code has expired. Make a new one for ${child['parentName']}.' : 'Give this code to ${child['parentName']}. It works once, for ${left.inDays < 1 ? 'less than a day' : '${left.inDays} more day${left.inDays == 1 ? '' : 's'}'}.',
            title: expired ? 'No parent linked' : 'Parent code: $code',
            icon: Icons.link_off_rounded,
            tone: Tone.wait,
            action: Wrap(spacing: 8, runSpacing: 8, children: [
              if (!expired) OutlinedButton.icon(onPressed: () => copyCode(code), icon: const Icon(Icons.copy_rounded, size: 18), label: const Text('Copy')),
              TextButton(
                  onPressed: () async {
                    if (expired || await confirm(context, title: 'Make a new code?', message: 'The old code stops working.', action: 'New code')) await attempt(() => repo.renewCode(widget.childId), success: 'New code ready');
                  },
                  child: const Text('New code')),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return UnsavedGuard(
      dirty: () => _unsaved,
      child: Live<Doc?>(() => repo.watchChild(widget.childId), (context, child) {
        if (child == null) return Scaffold(appBar: AppBar(), body: const EmptyState(Icons.person_off_outlined, 'This profile no longer exists'));
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              toolbarHeight: 72,
              title: Row(children: [
                PersonAvatar(child['name'], size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(child['name'], maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text('Age ${Validators.ageInYears(parseDay(child['dob']), repo.now())} · ${child['level']} support', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
              ]),
              actions: [if (!widget.isStaff) IconButton(tooltip: 'Edit profile', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(child)), const SizedBox(width: 8)],
              bottom: const PreferredSize(
                preferredSize: Size.fromHeight(58),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: TabBar(isScrollable: true, tabAlignment: TabAlignment.center, tabs: [Tab(text: 'Analytics'), Tab(text: 'Activities'), Tab(text: 'Games'), Tab(text: 'Review')]),
                ),
              ),
            ),
            body: Column(children: [
              if (!widget.isStaff && child['parentUid'] == '') _linkCard(child),
              Expanded(
                child: TabBarView(children: [
                  AnalyticsView(childId: widget.childId, clinical: true),
                  _Assign(childId: widget.childId, cid: widget.cid, games: false),
                  _Assign(childId: widget.childId, cid: widget.cid, games: true),
                  _ReviewTab(childId: widget.childId, isStaff: widget.isStaff, onUnsaved: (v) => _unsaved = v),
                ]),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

Future<void> copyCode(String code) async {
  await Clipboard.setData(ClipboardData(text: code));
  toast('Code copied');
}

class _Assign extends StatefulWidget {
  const _Assign({required this.childId, required this.cid, required this.games});
  final String childId, cid;
  final bool games;
  @override
  State<_Assign> createState() => _AssignState();
}

class _AssignState extends State<_Assign> with AutomaticKeepAliveClientMixin {
  final Map<String, Activity> _picked = {};
  String _query = '';
  int _domain = 1; // 0 = centre's own activities

  @override
  bool get wantKeepAlive => true;

  String _name(Activity a) => a.goalTitle.orElse(a.title);

  Future<void> _assign() async {
    final repo = AppScope.of(context);
    var slot = 'morning';
    var days = 1;
    var start = repo.now();
    await sheet(
      context,
      title: 'Assign ${_picked.length} ${_picked.length == 1 ? 'activity' : 'activities'}',
      (c, set) => [
        Wrap(spacing: 8, runSpacing: 8, children: [for (final a in _picked.values) Pill(_name(a))]),
        const SizedBox(height: 18),
        ChoiceRow<String>(label: 'Time of day', options: [for (final s in slots) (s, slotName(s))], value: slot, onChanged: (v) => set(() => slot = v)),
        ChoiceRow<int>(label: 'Repeat', options: const [(1, 'One day'), (7, '7 days'), (14, '14 days'), (30, '30 days')], value: days, onChanged: (v) => set(() => days = v)),
        OutlinedButton.icon(
          icon: const Icon(Icons.event_rounded),
          label: Text('Starts ${relativeDay(dayKey(start), repo.now())}'),
          onPressed: () async {
            final d = await showDatePicker(context: c, initialDate: start, firstDate: repo.now(), lastDate: repo.now().add(const Duration(days: 90)));
            if (d != null) set(() => start = d);
          },
        ),
        BusyButton(
          label: days == 1 ? 'Assign' : 'Assign for $days days',
          icon: Icons.send_rounded,
          onPressed: () async {
            var result = (0, 0);
            if (!await attempt(() async => result = await repo.assign(widget.childId, _picked.values.toList(), start: start, slot: slot, days: days))) return;
            final (added, skipped) = result;
            toast(added == 0 ? 'Already assigned. Nothing new was added.' : '$added task${added == 1 ? '' : 's'} assigned${skipped > 0 ? ', $skipped already there' : ''}', added == 0 ? Toast.warning : Toast.success);
            if (c.mounted) Navigator.pop(c);
            if (mounted) setState(_picked.clear);
          },
        ),
      ],
    );
  }

  Widget _option(BuildContext context, Activity a) {
    final cs = Theme.of(context).colorScheme;
    final on = _picked.containsKey(a.ref);
    return Panel(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      border: on ? cs.primary : null,
      color: on ? cs.primaryContainer : null,
      onTap: () => setState(() => on ? _picked.remove(a.ref) : _picked[a.ref] = a),
      child: Row(children: [
        IconTile(a.game != null ? Icons.sports_esports_outlined : Icons.volunteer_activism_outlined, size: 40),
        const SizedBox(width: 13),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_name(a), style: Theme.of(context).textTheme.titleSmall),
            Text(a.goalId == null ? a.prompt : (a.game != null ? 'Opens the game “${a.title}”' : 'Practised with a parent: “${a.title}”'), style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        ExcludeSemantics(child: Checkbox(value: on, onChanged: (v) => setState(() => v! ? _picked[a.ref] = a : _picked.remove(a.ref)))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final repo = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _picked.isEmpty ? null : FloatingActionButton.extended(heroTag: null, onPressed: _assign, icon: const Icon(Icons.send_rounded), label: Text('Assign ${_picked.length}')),
      body: Live<List<Doc>>(() => repo.activities(widget.cid), (context, mine) => Live<List<Doc>>(() => repo.tasks(widget.childId), (context, tasks) {
            final q = _query.toLowerCase();
            // Searching looks through every skill area, not only the open one.
            final pool = widget.games
                ? Activity.games()
                : [
                    if (_domain == 0 || q.isNotEmpty) for (final a in mine) Activity.fromCentre(a),
                    if (q.isNotEmpty) for (final g in GoalCatalog.all) Activity.fromGoal(g) else if (_domain != 0) for (final g in GoalCatalog.goalsForDomain(_domain)) Activity.fromGoal(g),
                  ];
            final options = [..._picked.values, for (final a in pool) if (!_picked.containsKey(a.ref) && (q.isEmpty || _name(a).toLowerCase().contains(q) || a.title.toLowerCase().contains(q))) a];
            final current = tasks.where((t) => '${t['date']}'.compareTo(repo.today) >= 0 && isGameTask(t) == widget.games).toList()..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
            return PageBody(maxWidth: PageBody.wide, fab: true, children: [
              Panel(
                padding: EdgeInsets.zero,
                child: Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    leading: const Icon(Icons.event_note_rounded),
                    title: Text('Assigned now (${current.length})'),
                    childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    children: [
                      if (current.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('Nothing assigned from today on. The app suggests three simple games when a day is empty.')),
                      for (final t in current.take(60))
                        TaskTile(t,
                            clinical: true,
                            trailing: t['status'] == 'done'
                                ? const Pill('Done', icon: Icons.check_rounded, tone: Tone.good)
                                : IconButton(
                                    tooltip: 'Remove task',
                                    icon: const Icon(Icons.delete_outline_rounded),
                                    onPressed: () async {
                                      if (await confirm(context, title: 'Remove task?', message: '${t['title']}, ${relativeDay(t['date'], repo.now())}', action: 'Remove', danger: true)) await attempt(() => repo.removeTask(widget.childId, t['id']), success: 'Task removed');
                                    },
                                  )),
                    ],
                  ),
                ),
              ),
              SearchField(label: widget.games ? 'Search games' : 'Search all goals', onChanged: (v) => setState(() => _query = v)),
              if (!widget.games && q.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 10),
                  child: DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _domain,
                    decoration: const InputDecoration(labelText: 'Skill area', prefixIcon: Icon(Icons.category_outlined)),
                    items: [DropdownMenuItem(value: 0, child: Text('My centre’s activities (${mine.length})')), for (final d in ClinicalTaxonomy.domains) DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => setState(() => _domain = v!),
                  ),
                ),
              if (options.isEmpty) EmptyState(Icons.search_off_rounded, q.isEmpty ? 'No activities here yet' : 'Nothing matches', message: q.isEmpty ? 'Create your own under Activities.' : 'Try another word.'),
              for (final a in options.take(80)) _option(context, a),
              if (options.length > 80) const Notice('Showing the first 80. Search with more letters to narrow it down.'),
            ]);
          })),
    );
  }
}

class _ReviewTab extends StatefulWidget {
  const _ReviewTab({required this.childId, required this.isStaff, required this.onUnsaved});
  final String childId;
  final bool isStaff;
  final ValueChanged<bool> onUnsaved;
  @override
  State<_ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends State<_ReviewTab> with AutomaticKeepAliveClientMixin {
  final _fields = {for (final k in ['summary', 'strengths', 'concerns', 'home']) k: TextEditingController()};
  Map<String, String> _saved = {};
  bool _filled = false;

  @override
  bool get wantKeepAlive => true;

  Map<String, String> get _now => {for (final e in _fields.entries) e.key: e.value.text};

  @override
  void initState() {
    super.initState();
    for (final c in _fields.values) {
      c.addListener(() => widget.onUnsaved(_fields.entries.any((e) => e.value.text != (_saved[e.key] ?? ''))));
    }
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool publish) async {
    final repo = AppScope.of(context);
    if (_fields['summary']!.text.trim().isEmpty) return toast('Write a summary first', Toast.warning);
    if (publish && !await confirm(context, title: 'Publish to parent?', message: 'The parent will be able to read today’s review.', action: 'Publish', icon: Icons.send_rounded)) return;
    final text = _now;
    if (await attempt(() => repo.saveReview(widget.childId, summary: text['summary']!, strengths: text['strengths']!, concerns: text['concerns']!, home: text['home']!, publish: publish), success: publish ? 'Review published' : 'Draft saved')) {
      _saved = text;
      widget.onUnsaved(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final repo = AppScope.of(context);
    return Live<List<Doc>>(() => repo.reviews(widget.childId, publishedOnly: false), (context, all) {
      final list = [...all]..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
      final today = list.where((r) => r['date'] == repo.today).firstOrNull;
      if (!_filled) {
        _filled = true;
        _saved = {for (final k in _fields.keys) k: '${today?[k] ?? ''}'};
        // After this frame, because filling a field notifies its listeners.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          for (final e in _fields.entries) {
            e.value.text = _saved[e.key]!;
          }
        });
      }
      final live = today?['published'] == true;
      return PageBody(maxWidth: PageBody.wide, children: [
        TwoColumns(left: [
          Section('Today’s review', subtitle: niceDay(repo.today), trailing: today == null ? null : Pill(live ? 'Published' : 'Draft by ${today['author']}', tone: live ? Tone.good : Tone.wait)),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Field(_fields['summary']!, 'Summary (required)', lines: 3, maxLength: 1000),
              Field(_fields['strengths']!, 'Strengths', lines: 2, maxLength: 1000),
              Field(_fields['concerns']!, 'Areas to work on', lines: 2, maxLength: 1000),
              Field(_fields['home']!, 'Home practice tips', lines: 2, maxLength: 1000),
              if (widget.isStaff && live)
                const Notice('Your therapist has published today’s review.', icon: Icons.check_circle_outline_rounded, tone: Tone.good)
              else ...[
                if (!live) BusyButton(outlined: true, label: 'Save draft', onPressed: () => _save(false)),
                if (!widget.isStaff) BusyButton(label: live ? 'Publish changes' : 'Publish to parent', icon: Icons.send_rounded, onPressed: () => _save(true)),
                if (widget.isStaff) const Notice('Your therapist reads the draft and publishes it to the parent.'),
              ],
            ]),
          ),
        ], right: [
          const Section('History'),
          if (list.isEmpty) const Notice('Past reviews appear here.', icon: Icons.history_rounded),
          for (final r in list.take(30)) ReviewCard(r),
        ]),
      ]);
    });
  }
}
