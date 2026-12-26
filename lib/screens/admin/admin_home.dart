import 'dart:convert';
import 'package:flutter/material.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';

/// Developer dashboard: verifications, accounts and system health.
class AdminHome extends StatelessWidget {
  const AdminHome({super.key});

  Future<void> _review(BuildContext context, Doc v) async {
    final repo = AppScope.of(context);
    final reason = TextEditingController();
    await sheet(context, (c, set) => [
          Section(v['centreName']),
          Text('${v['therapistName']} · ${v['email']}\n${v['council']} registration: ${v['regNo']}'),
          if ((v['certificate'] ?? '') != '') Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: InteractiveViewer(child: Image.memory(base64Decode(v['certificate']), errorBuilder: (_, _, _) => const Text('The photo could not be shown.')))),
          const Text('Check the number with the council before approving.'),
          const SizedBox(height: 12),
          BusyButton(
            label: 'Approve',
            onPressed: () async {
              if (!await confirm(c, title: 'Approve this centre?', message: '${v['council']} ${v['regNo']}')) return;
              if (await attempt(() => repo.decideVerification(v['id'], approve: true), success: 'Centre approved') && c.mounted) Navigator.pop(c);
            },
          ),
          const SizedBox(height: 12),
          Field(reason, 'Reason, if rejecting'),
          BusyButton(
            tonal: true,
            label: 'Reject or suspend',
            onPressed: () async {
              if (await attempt(() => repo.decideVerification(v['id'], approve: false, reason: reason.text), success: 'Centre rejected') && c.mounted) Navigator.pop(c);
            },
          ),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin'),
          actions: [IconButton(tooltip: 'Sign out', onPressed: () => signOut(context), icon: const Icon(Icons.logout))],
          bottom: const TabBar(tabs: [Tab(text: 'Overview'), Tab(text: 'Verifications'), Tab(text: 'Users')]),
        ),
        body: Live<List<Doc>>(repo.allUsers, (context, users) => Live<List<Doc>>(repo.verifications, (context, checks) => Live<List<Doc>>(repo.allChildren, (context, kids) {
              int role(String r) => users.where((u) => u['role'] == r).length;
              final sorted = [...checks]..sort((a, b) => (a['status'] == 'pending' ? 0 : 1) - (b['status'] == 'pending' ? 0 : 1));
              return TabBarView(children: [
                PageBody(maxWidth: 960, children: [
                  StatRow([
                    (Icons.family_restroom, '${role('parent')}', 'Parents'),
                    (Icons.medical_services_outlined, '${role('therapist')}', 'Therapists'),
                    (Icons.badge_outlined, '${role('staff')}', 'Staff'),
                    (Icons.child_care, '${kids.length}', 'Children'),
                    (Icons.local_hospital_outlined, '${checks.where((v) => v['status'] == 'approved').length}', 'Verified centres'),
                    (Icons.pending_actions, '${checks.where((v) => v['status'] == 'pending').length}', 'Waiting for review'),
                    (Icons.block, '${users.where((u) => u['status'] == 'disabled').length}', 'Disabled accounts'),
                    (Icons.link_off, '${kids.where((k) => k['parentUid'] == '').length}', 'Unlinked children'),
                  ]),
                ]),
                PageBody(maxWidth: 960, children: [
                  if (sorted.isEmpty) const EmptyState(Icons.verified_outlined, 'Nothing to review'),
                  for (final v in sorted) Card(child: ListTile(title: Text('${v['centreName']} · ${v['therapistName']}'), subtitle: Text('${v['council']} ${v['regNo']}'), trailing: Chip(label: Text(v['status'])), onTap: () => _review(context, v))),
                ]),
                PageBody(maxWidth: 960, children: [
                  for (final u in users)
                    Card(
                      child: SwitchListTile(
                        title: Text('${u['name']} · ${u['role']}'),
                        subtitle: Text(u['email'] ?? ''),
                        value: u['status'] != 'disabled',
                        onChanged: u['role'] == 'admin'
                            ? null
                            : (v) async {
                                if (!v && !await confirm(context, title: 'Disable account?', message: u['email'] ?? '', danger: true)) return;
                                await attempt(() => repo.setUserStatus(u['id'], v), success: v ? 'Account enabled' : 'Account disabled');
                              },
                      ),
                    ),
                ]),
              ]);
            }))),
      ),
    );
  }
}
