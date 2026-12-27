import 'package:flutter/material.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';
import 'child_detail.dart' show copyCode;

Widget levelPicker(String value, ValueChanged<String> onChanged) => ChoiceRow<String>(label: 'Support level', options: [for (final l in supportLevels) (l, l)], value: value, onChanged: onChanged);

/// Chips for choosing which staff look after a child.
Widget staffPicker(Repository repo, String cid, Set<String> chosen, StateSetter set) => Live<List<Doc>>(() => repo.staff(cid), (context, staff) {
      final active = staff.where((s) => s['active'] == true).toList();
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Assigned staff', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          if (active.isEmpty) Text('No active staff to assign yet.', style: Theme.of(context).textTheme.bodySmall),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final s in active) FilterChip(label: Text(s['name']), selected: chosen.contains(s['id']), onSelected: (v) => set(() => v ? chosen.add(s['id']) : chosen.remove(s['id']))),
          ]),
        ]),
      );
    });

Future<void> addFamily(BuildContext context, String cid) async {
  final repo = AppScope.of(context);
  final form = GlobalKey<FormState>();
  final child = TextEditingController(), parent = TextEditingController(), phone = TextEditingController(), email = TextEditingController();
  DateTime? dob;
  String? dobError;
  var level = 'Moderate';
  final staff = <String>{};
  final code = await sheet<String>(
    context,
    title: 'Add a child and parent',
    subtitle: 'For families who have not used the app yet. You get a code to give them.',
    (c, set) => [
      Form(
        key: form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Field(child, 'Child’s name', icon: Icons.child_care_rounded, validator: Validators.name, capital: TextCapitalization.words),
          BirthDateField(value: dob, now: repo.now(), error: dobError, onChanged: (d) => set(() {
                dob = d;
                dobError = Validators.childBirthDate(d, repo.now());
              })),
          levelPicker(level, (l) => set(() => level = l)),
          Field(parent, 'Parent’s name', icon: Icons.person_outline_rounded, validator: Validators.name, capital: TextCapitalization.words),
          Field(phone, 'Parent’s mobile', icon: Icons.phone_outlined, validator: Validators.phone, keyboard: TextInputType.phone, hint: '03001234567'),
          Field(email, 'Parent’s email (optional)', icon: Icons.mail_outline_rounded, keyboard: TextInputType.emailAddress, validator: (v) => (v ?? '').trim().isEmpty ? null : Validators.email(v)),
          staffPicker(repo, cid, staff, set),
          BusyButton(
            label: 'Create profile',
            onPressed: () async {
              final ok = form.currentState!.validate();
              set(() => dobError = Validators.childBirthDate(dob, repo.now()));
              if (!ok || dobError != null) return;
              String? made;
              if (await attempt(() async => made = await repo.addChildWithParent(childName: child.text, dob: dob, level: level, parentName: parent.text, parentPhone: phone.text, parentEmail: email.text, staffIds: staff.toList()), success: 'Child profile created') && c.mounted) {
                Navigator.pop(c, made);
              }
            },
          ),
        ]),
      ),
    ],
  );
  if (code == null || !context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.vpn_key_rounded, size: 34),
      title: const Text('Parent link code', textAlign: TextAlign.center),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('The parent signs up in the app and enters this code once. It works for 14 days.', textAlign: TextAlign.center),
        const SizedBox(height: 16),
        SelectableText(code, style: Theme.of(d).textTheme.headlineMedium?.copyWith(letterSpacing: 4)),
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actions: [OutlinedButton.icon(onPressed: () => copyCode(code), icon: const Icon(Icons.copy_rounded, size: 18), label: const Text('Copy')), FilledButton(onPressed: () => Navigator.pop(d), child: const Text('Done'))],
    ),
  );
}

class RequestsPage extends StatefulWidget {
  const RequestsPage({super.key, required this.cid});
  final String cid;
  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  String _filter = 'pending';

  Future<void> _approve(Doc r) async {
    final repo = AppScope.of(context);
    var level = 'Moderate';
    final staff = <String>{};
    await sheet(
      context,
      title: 'Set up ${r['childName']}’s profile',
      subtitle: 'You can change these later.',
      (c, set) => [
        levelPicker(level, (l) => set(() => level = l)),
        staffPicker(repo, widget.cid, staff, set),
        BusyButton(
          label: 'Approve and create profile',
          icon: Icons.check_rounded,
          onPressed: () async {
            if (await attempt(() => repo.approveRequest(r['id'], level: level, staffIds: staff.toList()), success: '${r['childName']} is now enrolled') && c.mounted) Navigator.pop(c);
          },
        ),
      ],
    );
  }

  Future<void> _reject(Doc r) async {
    final repo = AppScope.of(context);
    final reason = TextEditingController();
    await sheet(
      context,
      title: 'Decline ${r['childName']}’s request',
      (c, set) => [
        Field(reason, 'Reason shown to the parent', lines: 2, maxLength: 300),
        BusyButton(
          label: 'Decline request',
          danger: true,
          onPressed: () async {
            if (await attempt(() => repo.rejectRequest(r['id'], reason.text), success: 'Request declined') && c.mounted) Navigator.pop(c);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(() => repo.centreRequests(widget.cid), (context, all) {
      int count(String s) => all.where((r) => r['status'] == s).length;
      final list = all.where((r) => r['status'] == _filter).toList()..sort((a, b) => _filter == 'pending' ? '${a['createdAt']}'.compareTo('${b['createdAt']}') : '${b['createdAt']}'.compareTo('${a['createdAt']}'));
      return PageBody(maxWidth: PageBody.wide, children: [
        ChoiceRow<String>(options: [('pending', 'Waiting (${count('pending')})'), ('approved', 'Approved (${count('approved')})'), ('rejected', 'Declined (${count('rejected')})')], value: _filter, onChanged: (v) => setState(() => _filter = v)),
        if (list.isEmpty) EmptyState(Icons.inbox_outlined, _filter == 'pending' ? 'No requests waiting' : 'Nothing here', message: _filter == 'pending' ? 'When a parent chooses your centre, their request appears here.' : ''),
        for (final r in list)
          PanelRow(
            leading: PersonAvatar(r['childName'], size: 50),
            title: r['childName'],
            subtitle: 'Age ${Validators.ageInYears(parseDay(r['dob']), repo.now())} · born ${niceDay(r['dob'])}\nSent ${niceTime(r['createdAt'])}',
            footer: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Divider(height: 24),
              SelectableText('${r['parentName']}\n${r['parentPhone']}  ·  ${r['parentEmail']}'),
              if (r['notes'] != '') Padding(padding: const EdgeInsets.only(top: 8), child: Text('“${r['notes']}”', style: const TextStyle(fontStyle: FontStyle.italic))),
              if (r['status'] == 'rejected') Notice('${r['reason']}', title: 'Reason given', tone: Tone.bad),
              if (r['status'] == 'pending')
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.end, children: [
                    OutlinedButton(onPressed: () => _reject(r), child: const Text('Decline')),
                    FilledButton.icon(onPressed: () => _approve(r), icon: const Icon(Icons.check_rounded), label: const Text('Approve')),
                  ]),
                ),
            ]),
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
    await sheet(
      context,
      title: 'Invite a staff member',
      subtitle: 'They join by signing up as staff with this exact email.',
      (c, set) => [
        Form(
          key: form,
          child: Column(children: [
            Field(name, 'Full name', icon: Icons.person_outline_rounded, validator: Validators.name, capital: TextCapitalization.words),
            Field(email, 'Email', icon: Icons.mail_outline_rounded, validator: Validators.email, keyboard: TextInputType.emailAddress),
            Field(phone, 'Mobile', icon: Icons.phone_outlined, validator: Validators.phone, keyboard: TextInputType.phone, hint: '03001234567'),
            Field(title, 'Job title', icon: Icons.work_outline_rounded, validator: (v) => Validators.required(v, 'Job title'), capital: TextCapitalization.sentences, hint: 'Speech therapist'),
            BusyButton(
              label: 'Send invitation',
              onPressed: () async {
                if (!form.currentState!.validate()) return;
                if (await attempt(() => repo.inviteStaff(name: name.text, email: email.text, phone: phone.text, title: title.text), success: 'Invited. Tell them to sign up as staff with this email.') && c.mounted) Navigator.pop(c);
              },
            ),
          ]),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _invite(context), icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('Invite staff')),
      body: Live<List<Doc>>(() => repo.staff(cid), (context, staff) => Live<List<Doc>>(() => repo.staffInvites(cid), (context, invites) => Live<List<Doc>>(() => repo.centreChildren(cid, staffOnly: false), (context, kids) {
            if (staff.isEmpty && invites.isEmpty) return const EmptyState(Icons.badge_outlined, 'No staff yet', message: 'Invite your first team member. They only see the children you assign to them.');
            final sorted = [...staff]..sort((a, b) => a['active'] == b['active'] ? '${a['name']}'.compareTo('${b['name']}') : (a['active'] == true ? -1 : 1));
            return PageBody(maxWidth: PageBody.wide, fab: true, children: [
              for (final s in sorted)
                PanelRow(
                  leading: PersonAvatar(s['name'], size: 50),
                  title: s['name'],
                  subtitle: '${s['title']}\n${s['email']}\nChildren: ${kids.where((k) => (k['staffIds'] as List).contains(s['id'])).map((k) => k['name']).join(', ').orElse('none')}',
                  trailing: Semantics(
                    label: 'Access for ${s['name']}',
                    child: Switch(
                      value: s['active'] == true,
                      onChanged: (v) async {
                        if (!v && !await confirm(context, title: 'Turn off access?', message: '${s['name']} will lose access straight away, be removed from children and have their sessions deleted.', action: 'Turn off', danger: true)) return;
                        await attempt(() => repo.setStaffActive(s['id'], v), success: v ? 'Access restored' : 'Access turned off');
                      },
                    ),
                  ),
                ),
              if (invites.isNotEmpty) const Section('Waiting to join'),
              for (final i in invites)
                PanelRow(
                  leading: const IconTile(Icons.schedule_send_outlined),
                  title: i['name'],
                  subtitle: '${i['title']}\n${i['email']}',
                  trailing: IconButton(
                    tooltip: 'Cancel invitation',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () async {
                      if (await confirm(context, title: 'Cancel invitation?', message: i['email'], action: 'Cancel invitation', danger: true)) await attempt(() => repo.cancelInvite(i['email']), success: 'Invitation cancelled');
                    },
                  ),
                ),
            ]);
          }))),
    );
  }
}

class ActivitiesPage extends StatelessWidget {
  const ActivitiesPage({super.key, required this.cid});
  final String cid;

  Future<void> _edit(BuildContext context, [Doc? a]) async {
    final repo = AppScope.of(context);
    final form = GlobalKey<FormState>();
    final title = TextEditingController(text: a?['title']), how = TextEditingController(text: a?['instructions']);
    final titleUr = TextEditingController(text: a?['titleUr']), howUr = TextEditingController(text: a?['instructionsUr']);
    await sheet(
      context,
      title: a == null ? 'New activity' : 'Edit activity',
      subtitle: 'The app reads the instructions aloud to the child.',
      (c, set) => [
        Form(
          key: form,
          child: Column(children: [
            Field(title, 'Title', maxLength: 80, validator: (v) => Validators.required(v, 'Title')),
            Field(how, 'What should the child do?', lines: 2, maxLength: 500, validator: (v) => Validators.required(v, 'Instructions')),
            Field(titleUr, 'Urdu title (optional)', maxLength: 80),
            Field(howUr, 'Urdu instructions (optional)', lines: 2, maxLength: 500),
          ]),
        ),
        BusyButton(
          label: 'Save activity',
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            if (await attempt(() => repo.saveActivity(id: a?['id'], title: title.text, instructions: how.text, titleUr: titleUr.text, instructionsUr: howUr.text), success: 'Activity saved') && c.mounted) Navigator.pop(c);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context), icon: const Icon(Icons.add_rounded), label: const Text('New activity')),
      body: Live<List<Doc>>(() => repo.activities(cid), (context, mine) => PageBody(maxWidth: PageBody.wide, fab: true, children: [
            TwoColumns(left: [
              Section('Your centre’s activities (${mine.length})'),
              if (mine.isEmpty) const Notice('None yet. Create one for something your centre teaches in its own way.', icon: Icons.lightbulb_outline_rounded),
              for (final a in mine)
                PanelRow(
                  leading: const IconTile(Icons.volunteer_activism_outlined),
                  title: a['title'],
                  subtitle: a['instructions'],
                  onTap: () => _edit(context, a),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline_rounded),
                    onPressed: () async {
                      if (await confirm(context, title: 'Delete “${a['title']}”?', message: 'Tasks already assigned stay unchanged.', action: 'Delete', danger: true)) await attempt(() => repo.deleteActivity(a['id']), success: 'Activity deleted');
                    },
                  ),
                ),
            ], right: [
              Section('Built-in games (${Activity.games().length})', subtitle: 'Assign them from a child’s Games tab'),
              for (final g in Activity.games()) PanelRow(leading: const IconTile(Icons.sports_esports_outlined, size: 40), title: g.title, subtitle: g.prompt),
            ]),
          ])),
    );
  }
}

class SchedulePage extends StatelessWidget {
  const SchedulePage({super.key, required this.cid, required this.staffOnly});
  final String cid;
  final bool staffOnly;

  Future<void> _edit(BuildContext context, List<Doc> team, List<Doc> kids, [Doc? old]) async {
    final repo = AppScope.of(context);
    final staff = team.where((s) => s['active'] == true).toList();
    if (staff.isEmpty) return toast('Invite a staff member first', Toast.warning);
    TimeOfDay time(int m) => TimeOfDay(hour: m ~/ 60, minute: m % 60);
    int mins(TimeOfDay t) => t.hour * 60 + t.minute;
    var staffId = staff.any((s) => s['id'] == old?['staffId']) ? old!['staffId'] as String : null;
    var childId = kids.any((k) => k['id'] == old?['childId']) ? old!['childId'] as String : '';
    var day = (old?['weekday'] ?? repo.now().weekday) as int;
    var start = (old?['start'] ?? 540) as int, end = (old?['end'] ?? 600) as int;
    final note = TextEditingController(text: old?['note']);
    String nameOf(List<Doc> list, String? id) => list.where((x) => x['id'] == id).firstOrNull?['name'] ?? '';
    await sheet(context, title: old == null ? 'Add a weekly session' : 'Edit session', (c, set) {
      Widget pick(String label, int value, ValueChanged<int> done) => Expanded(
            child: OutlinedButton(
              onPressed: () async {
                final t = await showTimePicker(context: c, initialTime: time(value), helpText: label);
                if (t != null) set(() => done(mins(t)));
              },
              child: Text('$label ${clock(value)}', textAlign: TextAlign.center),
            ),
          );
      return [
        DropdownButtonFormField<String>(isExpanded: true, initialValue: staffId, decoration: const InputDecoration(labelText: 'Staff member', prefixIcon: Icon(Icons.badge_outlined)), items: [for (final s in staff) DropdownMenuItem(value: s['id'] as String, child: Text(s['name']))], onChanged: (v) => staffId = v),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(isExpanded: true, initialValue: childId, decoration: const InputDecoration(labelText: 'Child', prefixIcon: Icon(Icons.child_care_rounded)), items: [const DropdownMenuItem(value: '', child: Text('No child (general duty)')), for (final k in kids) DropdownMenuItem(value: k['id'] as String, child: Text(k['name']))], onChanged: (v) => childId = v!),
        const SizedBox(height: 14),
        ChoiceRow<int>(label: 'Every', options: [for (var i = 1; i <= 7; i++) (i, weekdays[i - 1].substring(0, 3))], value: day, onChanged: (v) => set(() => day = v)),
        Row(children: [
          pick('From', start, (v) {
            // Keep the same length when the start moves.
            final length = end - start;
            start = v;
            if (length > 0 && v + length < 1440) end = v + length;
          }),
          const SizedBox(width: 10),
          pick('To', end, (v) => end = v),
        ]),
        const SizedBox(height: 14),
        Field(note, 'Note (optional)', maxLength: 200),
        BusyButton(
          label: old == null ? 'Add session' : 'Save session',
          onPressed: () async {
            if (await attempt(() => repo.saveShift(id: old?['id'], staffId: staffId ?? '', staffName: nameOf(staff, staffId), childId: childId, childName: nameOf(kids, childId), weekday: day, start: start, end: end, note: note.text), success: old == null ? 'Session added' : 'Session saved') && c.mounted) Navigator.pop(c);
          },
        ),
      ];
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    if (staffOnly) return _week(context, const [], const []);
    return Live<List<Doc>>(() => repo.staff(cid), (context, team) => Live<List<Doc>>(() => repo.centreChildren(cid, staffOnly: false), (context, kids) => _week(context, team, kids)));
  }

  Widget _week(BuildContext context, List<Doc> team, List<Doc> kids) {
    final repo = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: staffOnly ? null : FloatingActionButton.extended(onPressed: () => _edit(context, team, kids), icon: const Icon(Icons.add_rounded), label: const Text('Add session')),
      body: Live<List<Doc>>(() => repo.shifts(cid), (context, all) {
        final list = all.where((s) => !staffOnly || s['staffId'] == repo.uid).toList()..sort((a, b) => (a['start'] as int).compareTo(b['start']));
        if (list.isEmpty) return EmptyState(Icons.event_available_rounded, 'No sessions scheduled', message: staffOnly ? 'Your therapist plans your week.' : 'Plan weekly sessions. The app stops you from booking anyone twice.');
        final now = repo.now().weekday;
        // The week starts from today, so what comes next is at the top.
        final order = [for (var i = 0; i < 7; i++) (now - 1 + i) % 7 + 1];
        return PageBody(maxWidth: PageBody.wide, fab: true, children: [
          for (final d in order)
            if (list.any((s) => s['weekday'] == d)) ...[
              Section(d == now ? 'Today, ${weekdays[d - 1]}' : weekdays[d - 1]),
              for (final s in list.where((s) => s['weekday'] == d))
                PanelRow(
                  leading: IconTile(s['childId'] == '' ? Icons.work_outline_rounded : Icons.child_care_rounded),
                  title: '${clock(s['start'])} to ${clock(s['end'])}',
                  subtitle: '${'${s['childName']}'.orElse('General duty')} · ${s['staffName']}${s['note'] == '' ? '' : '\n${s['note']}'}',
                  onTap: staffOnly ? null : () => _edit(context, team, kids, s),
                  trailing: staffOnly
                      ? null
                      : IconButton(
                          tooltip: 'Delete session',
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () async {
                            if (await confirm(context, title: 'Delete session?', message: '${s['staffName']}, ${weekdays[d - 1]} ${clock(s['start'])}', action: 'Delete', danger: true)) await attempt(() => repo.deleteShift(s['id']), success: 'Session deleted');
                          },
                        ),
                ),
            ],
        ]);
      }),
    );
  }
}
