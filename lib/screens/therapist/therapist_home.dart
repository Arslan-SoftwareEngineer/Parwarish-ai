import 'package:flutter/material.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../account.dart';
import '../auth_screens.dart';
import 'child_detail.dart';
import 'manage.dart';
import 'verification.dart';

/// Routes therapists through verification and staff to their limited view.
class TherapistGate extends StatelessWidget {
  const TherapistGate({super.key, required this.me});
  final Doc me;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final staff = me['role'] == 'staff';
    final cid = staff ? me['centreId'] as String : repo.uid;
    return Live<Doc?>(() => repo.watchCentre(cid), (context, centre) {
      final status = centre?['status'];
      if (staff) {
        if (status != 'approved') return const BlockedScreen('Your centre is not active', 'It may be waiting for a check by the administrator. Ask your therapist.');
        return Live<Doc?>(() => repo.watchStaffMember(cid, repo.uid), (context, s) => s?['active'] == true ? TherapistHome(me: me, centre: centre!) : const BlockedScreen('Your access is turned off', 'Ask your therapist to turn it back on.'));
      }
      if (status == 'approved') return TherapistHome(me: me, centre: centre!);
      if (status == 'pending') {
        return Scaffold(
            body: SafeArea(
                child: EmptyState(Icons.hourglass_top_rounded, 'Verification in progress',
                    message: 'An administrator is checking the registration for ${centre!['name']}. This page opens by itself when they finish.', action: OutlinedButton(onPressed: () => signOut(context), child: const Text('Sign out')))));
      }
      return Live<Doc?>(repo.watchMyVerification, (context, old) => VerificationScreen(previous: old, city: centre?['city'] ?? ''));
    });
  }
}

/// Home for therapists and, with fewer pages, for staff.
class TherapistHome extends StatefulWidget {
  const TherapistHome({super.key, required this.me, required this.centre});
  final Doc me, centre;
  @override
  State<TherapistHome> createState() => _TherapistHomeState();
}

class _TherapistHomeState extends State<TherapistHome> {
  String _page = 'Overview';
  bool get _staff => widget.me['role'] == 'staff';

  void _go(String page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final cid = widget.centre['id'] as String;
    // Staff never ask the server for requests, which are not theirs to see.
    if (_staff) return _shell(cid, const []);
    return StreamBuilder<List<Doc>>(stream: _requests ??= repo.centreRequests(cid), builder: (context, s) => _shell(cid, s.data ?? const []));
  }

  Stream<List<Doc>>? _requests;

  Widget _shell(String cid, List<Doc> requests) {
    final waiting = requests.where((r) => r['status'] == 'pending').length;
    final items = [
      NavItem(Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, 'Overview', () => _Overview(me: widget.me, centre: widget.centre, staffOnly: _staff, waiting: waiting, go: _go)),
      NavItem(Icons.child_care_outlined, Icons.child_care_rounded, 'Children', () => ChildrenPage(cid: cid, staffOnly: _staff)),
      if (!_staff) NavItem(Icons.inbox_outlined, Icons.inbox_rounded, 'Requests', () => RequestsPage(cid: cid), badge: waiting),
      NavItem(Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Schedule', () => SchedulePage(cid: cid, staffOnly: _staff)),
      if (!_staff) NavItem(Icons.badge_outlined, Icons.badge_rounded, 'Staff', () => StaffPage(cid: cid)),
      if (!_staff) NavItem(Icons.extension_outlined, Icons.extension_rounded, 'Activities', () => ActivitiesPage(cid: cid)),
    ];
    final index = items.indexWhere((i) => i.label == _page);
    return Shell(
      items: items,
      index: index < 0 ? 0 : index,
      onChanged: (i) => _go(items[i].label),
      name: '${widget.me['name']}',
      role: _staff ? 'Staff' : 'Therapist',
      onAccount: () => openAccount(context, widget.me),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.me, required this.centre, required this.staffOnly, required this.waiting, required this.go});
  final Doc me, centre;
  final bool staffOnly;
  final int waiting;
  final void Function(String) go;

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final cid = centre['id'] as String;
    return Live<List<Doc>>(() => repo.centreChildren(cid, staffOnly: staffOnly), (context, kids) => Live<List<Doc>>(() => repo.staff(cid), (context, staff) => Live<List<Doc>>(() => repo.shifts(cid), (context, shifts) {
          final today = shifts.where((s) => s['weekday'] == repo.now().weekday && (!staffOnly || s['staffId'] == repo.uid)).toList()..sort((a, b) => (a['start'] as int).compareTo(b['start']));
          final alone = kids.where((k) => (k['staffIds'] as List).isEmpty).toList();
          final unlinked = kids.where((k) => k['parentUid'] == '').toList();
          final active = staff.where((s) => s['active'] == true).length;
          return PageBody(maxWidth: PageBody.wide, children: [
            HeroPanel(
              eyebrow: 'Hello, ${me['name']}',
              title: centre['name'],
              subtitle: '${centre['city']} · ${niceDay(repo.today)}',
              trailing: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(18)), child: const Icon(Icons.verified_rounded, color: Colors.white, size: 30, semanticLabel: 'Verified centre')),
            ),
            StatRow([
              (Icons.child_care_rounded, '${kids.length}', staffOnly ? 'Children assigned to you' : 'Children admitted'),
              (Icons.badge_rounded, '$active', 'Staff members'),
              (Icons.event_rounded, '${today.length}', staffOnly ? 'Your sessions today' : 'Sessions today'),
              if (staffOnly) (Icons.favorite_rounded, '${kids.where((k) => highSupport.contains(k['level'])).length}', 'Need higher support') else (Icons.inbox_rounded, '$waiting', 'Requests waiting'),
            ]),
            TwoColumns(left: [
              const Section('Today’s sessions'),
              if (today.isEmpty) const Notice('No sessions planned for today.', icon: Icons.event_available_rounded),
              for (final s in today) PanelRow(leading: _TimeTile(s['start']), title: '${s['childName']}'.orElse('General duty'), subtitle: '${clock(s['start'])} to ${clock(s['end'])} · ${s['staffName']}'),
            ], right: [
              if (!staffOnly) ...[
                const Section('Needs your attention'),
                if (waiting == 0 && alone.isEmpty && unlinked.isEmpty && active > 0) const Notice('Everything is up to date.', icon: Icons.check_circle_outline_rounded, tone: Tone.good),
                if (waiting > 0) PanelRow(leading: const IconTile(Icons.inbox_rounded, color: Brand.coral), title: '$waiting parent request${waiting == 1 ? '' : 's'} waiting', subtitle: 'Approve or decline', onTap: () => go('Requests')),
                if (active == 0) PanelRow(leading: const IconTile(Icons.person_add_alt_1_rounded), title: 'Invite your first staff member', subtitle: 'They only see children you assign', onTap: () => go('Staff')),
                if (alone.isNotEmpty) PanelRow(leading: const IconTile(Icons.person_off_outlined, color: Brand.amberDeep), title: '${alone.length} without staff', subtitle: alone.map((k) => k['name']).take(3).join(', '), onTap: () => go('Children')),
                if (unlinked.isNotEmpty) PanelRow(leading: const IconTile(Icons.link_off_rounded, color: Brand.violet), title: '${unlinked.length} waiting for a parent to sign up', subtitle: unlinked.map((k) => k['name']).take(3).join(', '), onTap: () => go('Children')),
              ] else ...[
                const Section('Your children'),
                if (kids.isEmpty) const Notice('No children are assigned to you yet.'),
                for (final k in kids.take(5)) PanelRow(leading: PersonAvatar(k['name']), title: k['name'], subtitle: '${k['level']} support', onTap: () => openChild(context, k['id'], cid, true)),
              ],
            ]),
          ]);
        })));
  }
}

class _TimeTile extends StatelessWidget {
  const _TimeTile(this.start);
  final int start;
  @override
  Widget build(BuildContext context) {
    final parts = clock(start).split(' ');
    final t = Theme.of(context).textTheme;
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, borderRadius: BorderRadius.circular(14)),
      child: Column(children: [FittedBox(child: Text(parts[0], style: t.titleSmall)), Text(parts[1], style: t.labelSmall)]),
    );
  }
}

void openChild(BuildContext context, String childId, String cid, bool staff) => Navigator.push(context, MaterialPageRoute(builder: (_) => ChildDetailScreen(childId: childId, cid: cid, isStaff: staff)));

class ChildrenPage extends StatefulWidget {
  const ChildrenPage({super.key, required this.cid, required this.staffOnly});
  final String cid;
  final bool staffOnly;
  @override
  State<ChildrenPage> createState() => _ChildrenPageState();
}

class _ChildrenPageState extends State<ChildrenPage> {
  String _query = '', _level = '';

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: widget.staffOnly ? null : FloatingActionButton.extended(onPressed: () => addFamily(context, widget.cid), icon: const Icon(Icons.person_add_alt_1_rounded), label: const Text('Add child')),
      body: Live<List<Doc>>(() => repo.centreChildren(widget.cid, staffOnly: widget.staffOnly), (context, all) {
        final q = _query.toLowerCase();
        final kids = all.where((k) => (_level.isEmpty || k['level'] == _level) && ('${k['name']}'.toLowerCase().contains(q) || '${k['parentName']}'.toLowerCase().contains(q))).toList()..sort((a, b) => '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()));
        if (all.isEmpty) {
          return EmptyState(Icons.child_care_rounded, 'No children yet', message: widget.staffOnly ? 'Your therapist will assign children to you.' : 'Approve a parent’s request, or add a child yourself.');
        }
        return PageBody(maxWidth: PageBody.wide, fab: true, children: [
          SearchField(label: 'Search by child or parent', onChanged: (v) => setState(() => _query = v)),
          ChoiceRow<String>(options: [('', 'All (${all.length})'), for (final l in supportLevels) (l, '$l (${all.where((k) => k['level'] == l).length})')], value: _level, onChanged: (v) => setState(() => _level = v)),
          if (kids.isEmpty) const EmptyState(Icons.search_off_rounded, 'No child matches'),
          for (final k in kids)
            PanelRow(
              leading: PersonAvatar(k['name'], size: 50),
              title: k['name'],
              subtitle: 'Age ${Validators.ageInYears(parseDay(k['dob']), repo.now())} · ${k['level']} support\nParent: ${k['parentName']}',
              trailing: k['parentUid'] == '' ? const Pill('Parent not joined', tone: Tone.wait, icon: Icons.mark_email_unread_outlined) : null,
              onTap: () => openChild(context, k['id'], widget.cid, widget.staffOnly),
            ),
        ]);
      }),
    );
  }
}
