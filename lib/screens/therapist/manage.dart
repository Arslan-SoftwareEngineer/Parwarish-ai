import 'package:flutter/material.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';

const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

Widget levelPicker(String value, ValueChanged<String> onChanged) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SegmentedButton<String>(segments: [for (final l in supportLevels) ButtonSegment(value: l, label: Text(l))], selected: {value}, onSelectionChanged: (s) => onChanged(s.first)),
    );

/// Checkbox chips for choosing which staff look after a child.
Widget staffPicker(Repository repo, String cid, Set<String> chosen, StateSetter set) => Live<List<Doc>>(() => repo.staff(cid), (context, staff) {
      final active = staff.where((s) => s['active'] == true).toList();
      if (active.isEmpty) return const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('No active staff to assign yet.'));
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Wrap(spacing: 8, children: [
          for (final s in active) FilterChip(label: Text(s['name']), selected: chosen.contains(s['id']), onSelected: (v) => set(() => v ? chosen.add(s['id']) : chosen.remove(s['id']))),
        ]),
      );
    });

Future<void> addFamily(BuildContext context, String cid) async {
  final repo = AppScope.of(context);
  final form = GlobalKey<FormState>();
  final child = TextEditingController(), parent = TextEditingController(), phone = TextEditingController(), email = TextEditingController();
  DateTime? dob;
  var level = 'Moderate';
  final staff = <String>{};
  final code = await sheet<String>(context, (c, set) => [
        const Section('Add a child and parent'),
        Form(
          key: form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Field(child, 'Child’s name', validator: Validators.name),
            OutlinedButton.icon(
              icon: const Icon(Icons.cake_outlined),
              label: Text(dob == null ? 'Date of birth' : dayKey(dob!)),
              onPressed: () async {
                final now = repo.now();
                final d = await showDatePicker(context: c, initialDate: dob ?? DateTime(now.year - 5), firstDate: DateTime(now.year - 13), lastDate: now);
                if (d != null) set(() => dob = d);
              },
            ),
            const SizedBox(height: 12),
            levelPicker(level, (l) => set(() => level = l)),
            Field(parent, 'Parent’s name', validator: Validators.name),
            Field(phone, 'Parent’s mobile', validator: Validators.phone, keyboard: TextInputType.phone),
            Field(email, 'Parent’s email (optional)', keyboard: TextInputType.emailAddress, validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.email(v)),
            staffPicker(repo, cid, staff, set),
            BusyButton(
              label: 'Create profile',
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                String? made;
                if (await attempt(() async => made = await repo.addChildWithParent(childName: child.text, dob: dob, level: level, parentName: parent.text, parentPhone: phone.text, parentEmail: email.text, staffIds: staff.toList()), success: 'Child profile created') && c.mounted) {
                  Navigator.pop(c, made);
                }
              },
            ),
          ]),
        ),
      ]);
  if (code != null && context.mounted) {
    await showDialog(context: context, builder: (d) => AlertDialog(title: const Text('Parent link code'), content: SelectableText('Give this code to the parent. They sign up in the app and enter it once.\n\n$code'), actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Done'))]));
  }
}

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key, required this.cid});
  final String cid;

  Future<void> _approve(BuildContext context, Doc r) async {
    final repo = AppScope.of(context);
    var level = 'Moderate';
    final staff = <String>{};
    await sheet(context, (c, set) => [
          Section('Set up ${r['childName']}’s profile'),
          levelPicker(level, (l) => set(() => level = l)),
          const Text('Assign staff'),
          staffPicker(repo, cid, staff, set),
          BusyButton(
            label: 'Approve and create profile',
            onPressed: () async {
              if (await attempt(() => repo.approveRequest(r['id'], level: level, staffIds: staff.toList()), success: '${r['childName']} is now enrolled') && c.mounted) Navigator.pop(c);
            },
          ),
        ]);
  }

  Future<void> _reject(BuildContext context, Doc r) async {
    final repo = AppScope.of(context);
    final reason = TextEditingController();
    await sheet(context, (c, set) => [
          Section('Decline ${r['childName']}’s request'),
          Field(reason, 'Reason shown to the parent', lines: 2),
          BusyButton(
            label: 'Decline request',
            onPressed: () async {
              if (await attempt(() => repo.rejectRequest(r['id'], reason.text), success: 'Request declined') && c.mounted) Navigator.pop(c);
            },
          ),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(() => repo.centreRequests(cid), (context, all) {
      final list = all.where((r) => r['status'] != 'cancelled').toList()..sort((a, b) => a['status'] == b['status'] ? '${b['createdAt']}'.compareTo('${a['createdAt']}') : (a['status'] == 'pending' ? -1 : 1));
      if (list.isEmpty) return const EmptyState(Icons.inbox_outlined, 'No requests', message: 'Requests from parents appear here.');
      return PageBody(maxWidth: 960, children: [
        for (final r in list)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${r['childName']} · born ${r['dob']}', style: Theme.of(context).textTheme.titleMedium),
                Text('Parent: ${r['parentName']} · ${r['parentPhone']} · ${r['parentEmail']}'),
                if (r['notes'] != '') Text('Notes: ${r['notes']}'),
                const SizedBox(height: 8),
                if (r['status'] == 'pending')
                  Wrap(spacing: 8, children: [
                    FilledButton(onPressed: () => _approve(context, r), child: const Text('Approve')),
                    OutlinedButton(onPressed: () => _reject(context, r), child: const Text('Decline')),
                  ])
                else
                  Text(r['status'] == 'approved' ? 'Approved' : 'Declined: ${r['reason']}'),
              ]),
            ),
          ),
      ]);
    });
  }
}

class StaffPage extends StatelessWidget {
  const StaffPage({super.key, required this.cid});
  final String cid;

  Future<void> _invite(BuildContext context) async {
    final repo = AppScope.of(context);
    final form = GlobalKey<FormState>();
    final name = TextEditingController(), email = TextEditingController(), phone = TextEditingController(), title = TextEditingController();
    await sheet(context, (c, set) => [
          const Section('Invite a staff member'),
          Form(
            key: form,
            child: Column(children: [
              Field(name, 'Full name', validator: Validators.name),
              Field(email, 'Email', validator: Validators.email, keyboard: TextInputType.emailAddress),
              Field(phone, 'Mobile', validator: Validators.phone, keyboard: TextInputType.phone),
              Field(title, 'Job title', validator: (v) => Validators.required(v, 'Job title')),
              BusyButton(
                label: 'Send invitation',
                onPressed: () async {
                  if (!form.currentState!.validate()) return;
                  if (await attempt(() => repo.inviteStaff(name: name.text, email: email.text, phone: phone.text, title: title.text), success: 'Invited. Ask them to sign up as Staff with this email.') && c.mounted) Navigator.pop(c);
                },
              ),
            ]),
          ),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _invite(context), icon: const Icon(Icons.person_add), label: const Text('Invite staff')),
      body: Live<List<Doc>>(() => repo.staff(cid), (context, staff) => Live<List<Doc>>(() => repo.staffInvites(cid), (context, invites) => Live<List<Doc>>(() => repo.centreChildren(cid, staffOnly: false), (context, kids) {
            return PageBody(maxWidth: 960, children: [
              if (staff.isEmpty && invites.isEmpty) const EmptyState(Icons.badge_outlined, 'No staff yet', message: 'Invite your first team member.'),
              for (final s in staff)
                Card(
                  child: SwitchListTile(
                    value: s['active'] == true,
                    title: Text('${s['name']} · ${s['title']}'),
                    subtitle: Text('${s['email']}\nChildren: ${kids.where((k) => (k['staffIds'] as List).contains(s['id'])).map((k) => k['name']).join(', ').ifEmpty('none')}'),
                    onChanged: (v) async {
                      if (!v && !await confirm(context, title: 'Turn off access?', message: '${s['name']} will lose access, be removed from children and have their sessions deleted.', danger: true)) return;
                      await attempt(() => repo.setStaffActive(s['id'], v), success: v ? 'Access restored' : 'Access turned off');
                    },
                  ),
                ),
              if (invites.isNotEmpty) const Section('Waiting to join'),
              for (final i in invites)
                Card(
                  child: ListTile(
                    title: Text(i['name']),
                    subtitle: Text(i['email']),
                    trailing: IconButton(
                      tooltip: 'Cancel invitation',
                      icon: const Icon(Icons.close),
                      onPressed: () async {
                        if (await confirm(context, title: 'Cancel invitation?', message: i['email'], danger: true)) await attempt(() => repo.cancelInvite(i['email']), success: 'Invitation cancelled');
                      },
                    ),
                  ),
                ),
              const SizedBox(height: 72),
            ]);
          }))),
    );
  }
}

extension on String {
  String ifEmpty(String other) => isEmpty ? other : this;
}

class ActivitiesPage extends StatelessWidget {
  const ActivitiesPage({super.key, required this.cid});
  final String cid;

  Future<void> _edit(BuildContext context, [Doc? a]) async {
    final repo = AppScope.of(context);
    final title = TextEditingController(text: a?['title']), how = TextEditingController(text: a?['instructions']);
    final titleUr = TextEditingController(text: a?['titleUr']), howUr = TextEditingController(text: a?['instructionsUr']);
    await sheet(context, (c, set) => [
          Section(a == null ? 'New activity' : 'Edit activity'),
          Field(title, 'Title'),
          Field(how, 'Instructions spoken to the child', lines: 2),
          Field(titleUr, 'Urdu title (optional)'),
          Field(howUr, 'Urdu instructions (optional)', lines: 2),
          BusyButton(
            label: 'Save',
            onPressed: () async {
              if (await attempt(() => repo.saveActivity(id: a?['id'], title: title.text, instructions: how.text, titleUr: titleUr.text, instructionsUr: howUr.text), success: 'Activity saved') && c.mounted) Navigator.pop(c);
            },
          ),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context), icon: const Icon(Icons.add), label: const Text('New activity')),
      body: Live<List<Doc>>(() => repo.activities(cid), (context, mine) => PageBody(maxWidth: 960, children: [
            const Section('Your centre’s activities'),
            if (mine.isEmpty) const Padding(padding: EdgeInsets.all(12), child: Text('None yet. Create lessons tailored to your centre.')),
            for (final a in mine)
              Card(
                child: ListTile(
                  title: Text(a['title']),
                  subtitle: Text(a['instructions']),
                  onTap: () => _edit(context, a),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await confirm(context, title: 'Delete activity?', message: 'Tasks already assigned stay unchanged.', danger: true)) await attempt(() => repo.deleteActivity(a['id']), success: 'Activity deleted');
                    },
                  ),
                ),
              ),
            const Section('Built-in games'),
            for (final g in Activity.games()) Card(child: ListTile(leading: const Icon(Icons.sports_esports_outlined), title: Text(g.title), subtitle: Text(g.prompt))),
            const SizedBox(height: 72),
          ])),
    );
  }
}

class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key, required this.cid, required this.staffOnly});
  final String cid;
  final bool staffOnly;

  Future<void> _add(BuildContext context) async {
    final repo = AppScope.of(context);
    Doc? staff, child;
    var day = repo.now().weekday;
    var start = const TimeOfDay(hour: 9, minute: 0), end = const TimeOfDay(hour: 10, minute: 0);
    final note = TextEditingController();
    await sheet(context, (c, set) {
      Widget time(String label, TimeOfDay value, ValueChanged<TimeOfDay> pick) => Expanded(
            child: OutlinedButton(
              onPressed: () async {
                final t = await showTimePicker(context: c, initialTime: value);
                if (t != null) set(() => pick(t));
              },
              child: Text('$label ${value.format(c)}'),
            ),
          );
      return [
        const Section('Add a weekly session'),
        Live<List<Doc>>(() => repo.staff(cid), (context, list) => DropdownButtonFormField<String>(isExpanded: true, decoration: const InputDecoration(labelText: 'Staff member'), items: [for (final s in list.where((s) => s['active'] == true)) DropdownMenuItem(value: s['id'] as String, child: Text(s['name']))], onChanged: (v) => staff = list.firstWhere((s) => s['id'] == v))),
        const SizedBox(height: 12),
        Live<List<Doc>>(() => repo.centreChildren(cid, staffOnly: false), (context, list) => DropdownButtonFormField<String>(isExpanded: true, decoration: const InputDecoration(labelText: 'Child (leave empty for general duty)'), items: [for (final k in list) DropdownMenuItem(value: k['id'] as String, child: Text(k['name']))], onChanged: (v) => child = list.firstWhere((k) => k['id'] == v))),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(initialValue: day, decoration: const InputDecoration(labelText: 'Day'), items: [for (var i = 0; i < 7; i++) DropdownMenuItem(value: i + 1, child: Text(weekdays[i]))], onChanged: (v) => day = v!),
        const SizedBox(height: 12),
        Row(children: [time('From', start, (t) => start = t), const SizedBox(width: 8), time('To', end, (t) => end = t)]),
        const SizedBox(height: 12),
        Field(note, 'Note (optional)'),
        BusyButton(
          label: 'Add session',
          onPressed: () async {
            if (await attempt(() => repo.addShift(staffId: staff?['id'] ?? '', staffName: staff?['name'] ?? '', childId: child?['id'] ?? '', childName: child?['name'] ?? '', weekday: day, start: start.hour * 60 + start.minute, end: end.hour * 60 + end.minute, note: note.text), success: 'Session added') && c.mounted) Navigator.pop(c);
          },
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      floatingActionButton: staffOnly ? null : FloatingActionButton.extended(onPressed: () => _add(context), icon: const Icon(Icons.add), label: const Text('Add session')),
      body: Live<List<Doc>>(() => repo.shifts(cid), (context, all) {
        final list = all.where((s) => !staffOnly || s['staffId'] == repo.uid).toList()..sort((a, b) => (a['start'] as int).compareTo(b['start']));
        if (list.isEmpty) return const EmptyState(Icons.event_available, 'No sessions scheduled');
        return PageBody(maxWidth: 960, children: [
          for (var d = 1; d <= 7; d++)
            if (list.any((s) => s['weekday'] == d)) ...[
              Section(weekdays[d - 1]),
              for (final s in list.where((s) => s['weekday'] == d))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.schedule),
                    title: Text('${clock(s['start'])} – ${clock(s['end'])}'),
                    subtitle: Text('${s['staffName']}${s['childName'] == '' ? ' · general duty' : ' with ${s['childName']}'}${s['note'] == '' ? '' : '\n${s['note']}'}'),
                    trailing: staffOnly
                        ? null
                        : IconButton(
                            tooltip: 'Delete session',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              if (await confirm(context, title: 'Delete session?', message: '${s['staffName']}, ${weekdays[d - 1]} ${clock(s['start'])}', danger: true)) await attempt(() => repo.deleteShift(s['id']), success: 'Session deleted');
                            },
                          ),
                  ),
                ),
            ],
          const SizedBox(height: 72),
        ]);
      }),
    );
  }
}
