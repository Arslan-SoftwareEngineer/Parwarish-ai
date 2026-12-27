import 'dart:convert';
import 'package:flutter/material.dart';
import '../../data/repository.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../account.dart';

/// Developer dashboard: verifications, accounts and the activity log.
class AdminHome extends StatefulWidget {
  const AdminHome({super.key, required this.me});
  final Doc me;
  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(repo.allUsers, (context, users) => Live<List<Doc>>(repo.verifications, (context, checks) => Live<List<Doc>>(repo.allChildren, (context, kids) {
          final pending = checks.where((v) => v['status'] == 'pending').length;
          return Shell(
            name: '${widget.me['name'] ?? 'Admin'}',
            role: 'Administrator',
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
            onAccount: () => openAccount(context, widget.me),
            items: [
              NavItem(Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, 'Overview', () => _Overview(users: users, checks: checks, kids: kids, go: (i) => setState(() => _tab = i))),
              NavItem(Icons.verified_outlined, Icons.verified_rounded, 'Centres', () => _Centres(checks: checks), badge: pending),
              NavItem(Icons.group_outlined, Icons.group_rounded, 'Users', () => _Users(users: users)),
              NavItem(Icons.history_rounded, Icons.history_rounded, 'Activity log', () => const _Log()),
            ],
          );
        })));
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.users, required this.checks, required this.kids, required this.go});
  final List<Doc> users, checks, kids;
  final ValueChanged<int> go;
  @override
  Widget build(BuildContext context) {
    int role(String r) => users.where((u) => u['role'] == r).length;
    int status(String s) => checks.where((v) => v['status'] == s).length;
    final waiting = status('pending');
    return PageBody(maxWidth: PageBody.wide, children: [
      HeroPanel(eyebrow: 'Parwarish administration', title: waiting == 0 ? 'No centres waiting' : '$waiting centre${waiting == 1 ? '' : 's'} to check', subtitle: niceDay(AppScope.of(context).today), trailing: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 46)),
      if (waiting > 0) PanelRow(leading: const IconTile(Icons.pending_actions_rounded, color: Brand.coral), title: 'Review waiting centres', subtitle: 'They cannot enrol children until you decide', onTap: () => go(1)),
      const Section('People'),
      StatRow([(Icons.family_restroom_rounded, '${role('parent')}', 'Parents'), (Icons.medical_services_outlined, '${role('therapist')}', 'Therapists'), (Icons.badge_outlined, '${role('staff')}', 'Staff'), (Icons.child_care_rounded, '${kids.length}', 'Children')]),
      const Section('Status'),
      StatRow([
        (Icons.local_hospital_outlined, '${status('approved')}', 'Verified centres'),
        (Icons.pending_actions_rounded, '$waiting', 'Waiting for review'),
        (Icons.block_rounded, '${users.where((u) => u['status'] == 'disabled').length}', 'Disabled accounts'),
        (Icons.link_off_rounded, '${kids.where((k) => k['parentUid'] == '').length}', 'Unlinked children'),
      ]),
    ]);
  }
}

(Tone, IconData, String) _status(String s) => switch (s) {
      'approved' => (Tone.good, Icons.check_rounded, 'Verified'),
      'pending' => (Tone.wait, Icons.schedule_rounded, 'Waiting'),
      _ => (Tone.bad, Icons.close_rounded, 'Not approved'),
    };

class _Centres extends StatefulWidget {
  const _Centres({required this.checks});
  final List<Doc> checks;
  @override
  State<_Centres> createState() => _CentresState();
}

class _CentresState extends State<_Centres> {
  String _filter = '';

  Future<void> _review(Doc v) async {
    final repo = AppScope.of(context);
    final reason = TextEditingController();
    final twins = widget.checks.where((o) => o['id'] != v['id'] && o['council'] == v['council'] && '${o['regNo']}'.toUpperCase() == '${v['regNo']}'.toUpperCase()).toList();
    final approved = v['status'] == 'approved';
    await sheet(
      context,
      title: v['centreName'],
      subtitle: 'Submitted ${niceTime(v['submittedAt'])}',
      (c, set) => [
        ListTile(contentPadding: EdgeInsets.zero, leading: PersonAvatar(v['therapistName'] ?? '?'), title: Text('${v['therapistName']}'), subtitle: Text('${v['email']}')),
        ListTile(contentPadding: EdgeInsets.zero, leading: const IconTile(Icons.numbers_rounded), title: SelectableText('${v['regNo']}'), subtitle: Text('${v['council']} registration')),
        if (twins.isNotEmpty) Notice('Also used by ${twins.map((t) => '${t['centreName']} (${t['email']})').join(', ')}.', title: 'This number appears more than once', icon: Icons.warning_amber_rounded, tone: Tone.bad),
        if ((v['certificate'] ?? '') != '')
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: ClipRRect(borderRadius: BorderRadius.circular(16), child: InteractiveViewer(maxScale: 5, child: Image.memory(base64Decode(v['certificate']), errorBuilder: (_, _, _) => const Text('The photo could not be shown.')))),
          ),
        if (!approved) ...[
          const Notice('Check this number with the council before approving.'),
          BusyButton(
            label: 'Approve centre',
            icon: Icons.verified_rounded,
            onPressed: () async {
              if (!await confirm(c, title: 'Approve this centre?', message: '${v['council']} ${v['regNo']}\nThey will be able to enrol children and invite staff.', action: 'Approve', icon: Icons.verified_outlined)) return;
              if (await attempt(() => repo.decideVerification(v['id'], approve: true), success: 'Centre approved') && c.mounted) Navigator.pop(c);
            },
          ),
          const SizedBox(height: 14),
        ],
        Field(reason, approved ? 'Reason for suspending' : 'Reason, if not approving', helper: 'The therapist will see this', maxLength: 300, lines: 2),
        BusyButton(
          outlined: true,
          label: approved ? 'Suspend centre' : 'Do not approve',
          onPressed: () async {
            if (reason.text.trim().isEmpty) return toast('Write a reason for the therapist', Toast.warning);
            if (!await confirm(c, title: approved ? 'Suspend this centre?' : 'Do not approve?', message: approved ? 'The therapist and all staff lose access until you approve it again. Records are kept.' : 'The therapist can correct the details and submit again.', action: approved ? 'Suspend' : 'Confirm', danger: true)) return;
            if (await attempt(() => repo.decideVerification(v['id'], approve: false, reason: reason.text), success: approved ? 'Centre suspended' : 'Centre not approved') && c.mounted) Navigator.pop(c);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    const order = {'pending': 0, 'approved': 1, 'rejected': 2};
    final list = widget.checks.where((v) => _filter.isEmpty || v['status'] == _filter).toList()
      ..sort((a, b) => a['status'] == b['status'] ? '${b['submittedAt']}'.compareTo('${a['submittedAt']}') : (order[a['status']] ?? 3) - (order[b['status']] ?? 3));
    if (widget.checks.isEmpty) return const EmptyState(Icons.verified_outlined, 'No centres yet', message: 'Therapists appear here after they submit their registration.');
    return PageBody(maxWidth: PageBody.wide, children: [
      ChoiceRow<String>(options: const [('', 'All'), ('pending', 'Waiting'), ('approved', 'Verified'), ('rejected', 'Not approved')], value: _filter, onChanged: (v) => setState(() => _filter = v)),
      if (list.isEmpty) const EmptyState(Icons.inbox_outlined, 'Nothing here'),
      for (final v in list)
        Builder(builder: (context) {
          final (tone, icon, label) = _status(v['status']);
          return PanelRow(leading: const IconTile(Icons.local_hospital_outlined), title: v['centreName'], subtitle: '${v['therapistName']}\n${v['council']} ${v['regNo']}', trailing: Pill(label, tone: tone, icon: icon), onTap: () => _review(v));
        }),
    ]);
  }
}

class _Users extends StatefulWidget {
  const _Users({required this.users});
  final List<Doc> users;
  @override
  State<_Users> createState() => _UsersState();
}

class _UsersState extends State<_Users> {
  String _query = '', _role = '';

  Future<void> _set(Doc u, bool on) async {
    final repo = AppScope.of(context);
    if (!on && !await confirm(context, title: 'Disable account?', message: '${u['name']} (${u['email']}) will lose access straight away. Their records are kept.', action: 'Disable', danger: true)) return;
    await attempt(() => repo.setUserStatus(u['id'], on), success: on ? 'Account enabled' : 'Account disabled');
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final list = widget.users.where((u) => (_role.isEmpty || u['role'] == _role) && ('${u['name']}'.toLowerCase().contains(q) || '${u['email']}'.toLowerCase().contains(q))).toList()..sort((a, b) => '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()));
    return PageBody(maxWidth: PageBody.wide, children: [
      SearchField(label: 'Search by name or email', onChanged: (v) => setState(() => _query = v)),
      ChoiceRow<String>(options: const [('', 'Everyone'), ('parent', 'Parents'), ('therapist', 'Therapists'), ('staff', 'Staff'), ('admin', 'Admins')], value: _role, onChanged: (v) => setState(() => _role = v)),
      if (list.isEmpty) const EmptyState(Icons.search_off_rounded, 'Nobody matches'),
      for (final u in list)
        PanelRow(
          leading: PersonAvatar('${u['name'] ?? '?'}'),
          title: '${u['name'] ?? 'No name'}',
          subtitle: '${u['email'] ?? ''}\n${'${u['role']}'.replaceFirstMapped(RegExp('^.'), (m) => m[0]!.toUpperCase())}${u['status'] == 'disabled' ? ' · Disabled' : ''}',
          trailing: u['role'] == 'admin' ? const Pill('Admin') : Semantics(label: 'Account enabled', child: Switch(value: u['status'] != 'disabled', onChanged: (v) => _set(u, v))),
        ),
    ]);
  }
}

class _Log extends StatelessWidget {
  const _Log();

  static (IconData, Color, String) _describe(String action) => switch (action) {
        'centre_approved' => (Icons.verified_rounded, Brand.leaf, 'approved the centre'),
        'centre_rejected' => (Icons.close_rounded, Brand.coral, 'did not approve the centre'),
        'centre_suspended' => (Icons.pause_circle_outline_rounded, Brand.coral, 'suspended the centre'),
        'account_disabled' => (Icons.block_rounded, Brand.coral, 'disabled the account'),
        'account_enabled' => (Icons.check_circle_outline_rounded, Brand.leaf, 'enabled the account'),
        'staff_off' => (Icons.person_off_outlined, Brand.amberDeep, 'turned off staff access for'),
        'staff_on' => (Icons.how_to_reg_rounded, Brand.leaf, 'turned on staff access for'),
        'child_added' => (Icons.person_add_alt_1_rounded, Brand.teal, 'added the child'),
        'child_removed' => (Icons.delete_outline_rounded, Brand.coral, 'removed the child'),
        'request_approved' => (Icons.how_to_reg_rounded, Brand.teal, 'enrolled the child'),
        _ => (Icons.history_rounded, Brand.inkSoft, action),
      };

  @override
  Widget build(BuildContext context) => Live<List<Doc>>(AppScope.of(context).auditLog, (context, log) {
        if (log.isEmpty) return const EmptyState(Icons.history_rounded, 'Nothing recorded yet', message: 'Approvals, removed records and access changes are listed here. Nobody can edit or delete them.');
        return PageBody(maxWidth: PageBody.wide, children: [
          const Notice('The latest 200 sensitive actions. Entries cannot be edited or deleted, by anyone.', icon: Icons.lock_outline_rounded),
          for (final e in log)
            Builder(builder: (context) {
              final (icon, color, words) = _describe('${e['action']}');
              return PanelRow(leading: IconTile(icon, color: color, size: 42), title: '${e['byName']} $words ${e['detail']}', subtitle: '${niceTime(e['at'])} · ${e['role']}');
            }),
        ]);
      });
}
