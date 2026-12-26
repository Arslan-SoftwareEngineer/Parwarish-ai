import 'package:flutter/material.dart';
import '../../core/constants/clinical_domains.dart';
import '../../core/constants/goal_catalog.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';
import '../parent/child_report.dart';
import 'manage.dart';

/// Analytics, Activities, Games and Review for one child.
class ChildDetailScreen extends StatelessWidget {
  const ChildDetailScreen({super.key, required this.childId, required this.cid, required this.isStaff});
  final String childId, cid;
  final bool isStaff;

  Future<void> _edit(BuildContext context, Doc child) async {
    final repo = AppScope.of(context);
    var level = child['level'] as String;
    final staff = {...(child['staffIds'] as List).cast<String>()};
    final screen = Navigator.of(context);
    await sheet(context, (c, set) => [
          Section('Edit ${child['name']}'),
          levelPicker(level, (l) => set(() => level = l)),
          const Text('Assigned staff'),
          staffPicker(repo, cid, staff, set),
          BusyButton(
            label: 'Save changes',
            onPressed: () async {
              if (await attempt(() => repo.updateChild(childId, level: level, staffIds: staff.toList()), success: 'Profile updated') && c.mounted) Navigator.pop(c);
            },
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            icon: const Icon(Icons.delete_forever),
            label: const Text('Remove from centre'),
            onPressed: () async {
              if (!await confirm(c, title: 'Remove ${child['name']}?', message: 'This permanently deletes the profile, tasks and reviews.', action: 'Delete', danger: true)) return;
              if (await attempt(() => repo.removeChild(childId), success: 'Child removed') && c.mounted) {
                Navigator.pop(c);
                screen.pop();
              }
            },
          ),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<Doc?>(() => repo.watchChild(childId), (context, child) {
      if (child == null) return Scaffold(appBar: AppBar(), body: const EmptyState(Icons.person_off, 'This profile no longer exists'));
      return DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: Text('${child['name']} · ${child['level']}'),
            actions: [if (!isStaff) IconButton(tooltip: 'Edit profile', icon: const Icon(Icons.edit), onPressed: () => _edit(context, child))],
            bottom: const TabBar(isScrollable: true, tabAlignment: TabAlignment.center, tabs: [Tab(text: 'Analytics'), Tab(text: 'Activities'), Tab(text: 'Games'), Tab(text: 'Review')]),
          ),
          body: TabBarView(children: [
            AnalyticsView(childId: childId),
            _Assign(childId: childId, cid: cid, games: false),
            _Assign(childId: childId, cid: cid, games: true),
            _ReviewTab(childId: childId, isStaff: isStaff),
          ]),
        ),
      );
    });
  }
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
  int _domain = 0; // 0 = centre's own activities

  @override
  bool get wantKeepAlive => true;

  Future<void> _assign() async {
    final repo = AppScope.of(context);
    var slot = 'morning';
    var days = 1;
    var start = repo.now();
    await sheet(context, (c, set) => [
          Section('Assign ${_picked.length} selected'),
          Text(_picked.values.map((a) => a.title).join(', ')),
          const SizedBox(height: 12),
          SegmentedButton<String>(segments: [for (final s in slots) ButtonSegment(value: s, label: Text(s))], selected: {slot}, onSelectionChanged: (v) => set(() => slot = v.first)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text('Starting ${dayKey(start)}'),
            onPressed: () async {
              final d = await showDatePicker(context: c, initialDate: start, firstDate: repo.now(), lastDate: repo.now().add(const Duration(days: 90)));
              if (d != null) set(() => start = d);
            },
          ),
          DropdownButtonFormField<int>(initialValue: days, decoration: const InputDecoration(labelText: 'Repeat for'), items: const [DropdownMenuItem(value: 1, child: Text('1 day')), DropdownMenuItem(value: 7, child: Text('7 days')), DropdownMenuItem(value: 14, child: Text('14 days')), DropdownMenuItem(value: 30, child: Text('30 days'))], onChanged: (v) => days = v!),
          const SizedBox(height: 16),
          BusyButton(
            label: 'Assign',
            onPressed: () async {
              var result = (0, 0);
              final ok = await attempt(() async => result = await repo.assign(widget.childId, _picked.values.toList(), start: start, slot: slot, days: days));
              if (!ok) return;
              final (added, skipped) = result;
              toast(added == 0 ? 'Already assigned. Nothing new was added.' : '$added tasks assigned${skipped > 0 ? ', $skipped already there' : ''}', added == 0 ? Toast.warning : Toast.success);
              if (c.mounted) Navigator.pop(c);
              if (mounted) setState(_picked.clear);
            },
          ),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final repo = AppScope.of(context);
    return Live<List<Doc>>(() => repo.activities(widget.cid), (context, mine) => Live<List<Doc>>(() => repo.tasks(widget.childId), (context, tasks) {
          final custom = [for (final a in mine) Activity(ref: a['id'], type: 'custom', title: a['title'], titleUr: a['titleUr'] == '' ? a['title'] : a['titleUr'], prompt: a['instructions'], promptUr: a['instructionsUr'] == '' ? a['instructions'] : a['instructionsUr'])];
          final options = (widget.games ? Activity.games() : (_domain == 0 ? custom : [for (final g in GoalCatalog.goalsForDomain(_domain)) Activity.fromGoal(g)])).where((a) => a.title.toLowerCase().contains(_query.toLowerCase())).toList()
            // Selected items move to the top.
            ..sort((a, b) => (_picked.containsKey(b.ref) ? 1 : 0) - (_picked.containsKey(a.ref) ? 1 : 0));
          final current = tasks.where((t) => '${t['date']}'.compareTo(repo.today) >= 0 && (t['type'] == 'game') == widget.games).toList()..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
          return Scaffold(
            floatingActionButton: _picked.isEmpty ? null : FloatingActionButton.extended(onPressed: _assign, icon: const Icon(Icons.send), label: Text('Assign ${_picked.length}')),
            body: PageBody(maxWidth: 960, children: [
              ExpansionTile(
                title: Text('Assigned now (${current.length})'),
                children: [
                  for (final t in current)
                    TaskTile(t,
                        trailing: t['status'] == 'done'
                            ? null
                            : IconButton(
                                tooltip: 'Remove task',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  if (await confirm(context, title: 'Remove task?', message: '${t['title']} on ${t['date']}', danger: true)) await attempt(() => repo.removeTask(widget.childId, t['id']), success: 'Task removed');
                                },
                              )),
                ],
              ),
              if (!widget.games) ...[
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: _domain,
                  decoration: const InputDecoration(labelText: 'Skill area'),
                  items: [const DropdownMenuItem(value: 0, child: Text('My centre’s activities')), for (final i in ClinicalTaxonomy.domains.map((d) => d.id)) DropdownMenuItem(value: i, child: Text(domainName(i), overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setState(() => _domain = v!),
                ),
                const SizedBox(height: 8),
              ],
              TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search'), onChanged: (v) => setState(() => _query = v)),
              if (options.isEmpty) const EmptyState(Icons.search_off, 'Nothing to show here'),
              for (final a in options)
                CheckboxListTile(
                  value: _picked.containsKey(a.ref),
                  title: Text(a.title),
                  subtitle: Text(a.prompt),
                  secondary: Icon(a.type == 'game' ? Icons.sports_esports_outlined : Icons.menu_book_outlined),
                  onChanged: (v) => setState(() => v! ? _picked[a.ref] = a : _picked.remove(a.ref)),
                ),
              const SizedBox(height: 72),
            ]),
          );
        }));
  }
}

String domainName(int id) => ClinicalTaxonomy.domains.where((d) => d.id == id).firstOrNull?.name ?? 'Area $id';

class _ReviewTab extends StatefulWidget {
  const _ReviewTab({required this.childId, required this.isStaff});
  final String childId;
  final bool isStaff;
  @override
  State<_ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends State<_ReviewTab> with AutomaticKeepAliveClientMixin {
  final _summary = TextEditingController(), _strengths = TextEditingController(), _concerns = TextEditingController(), _home = TextEditingController();
  bool _filled = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    for (final c in [_summary, _strengths, _concerns, _home]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save(bool publish) async {
    final repo = AppScope.of(context);
    if (publish && !await confirm(context, title: 'Publish to parent?', message: 'The parent will be able to read today’s review.', action: 'Publish')) return;
    await attempt(() => repo.saveReview(widget.childId, summary: _summary.text, strengths: _strengths.text, concerns: _concerns.text, home: _home.text, publish: publish), success: publish ? 'Review published' : 'Draft saved');
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final repo = AppScope.of(context);
    return Live<List<Doc>>(() => repo.reviews(widget.childId, publishedOnly: false), (context, all) {
      final list = [...all]..sort((a, b) => '${b['date']}'.compareTo('${a['date']}'));
      final today = list.where((r) => r['date'] == repo.today).firstOrNull;
      if (!_filled && today != null) {
        _summary.text = today['summary'];
        _strengths.text = today['strengths'];
        _concerns.text = today['concerns'];
        _home.text = today['home'];
      }
      _filled = true;
      return PageBody(maxWidth: 720, children: [
        const Section('Today’s review'),
        Field(_summary, 'Summary (required)', lines: 3),
        Field(_strengths, 'Strengths', lines: 2),
        Field(_concerns, 'Areas to work on', lines: 2),
        Field(_home, 'Home practice tips', lines: 2),
        BusyButton(tonal: true, label: 'Save draft', onPressed: () => _save(false)),
        if (!widget.isStaff) ...[const SizedBox(height: 8), BusyButton(label: 'Publish to parent', icon: Icons.send, onPressed: () => _save(true))],
        const Section('History'),
        for (final r in list) ReviewCard(r),
      ]);
    });
  }
}
