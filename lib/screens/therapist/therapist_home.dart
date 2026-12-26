import 'dart:convert';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';
import '../auth_screens.dart';
import 'child_detail.dart';
import 'manage.dart';

/// Routes therapists through verification and staff to their limited view.
class TherapistGate extends StatelessWidget {
  const TherapistGate({super.key, required this.me});
  final Doc me;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    if (me['role'] == 'staff') {
      return Live<Doc?>(() => repo.store.watchDoc('centres/${me['centreId']}/staff/${repo.uid}'), (context, s) => s?['active'] == true ? TherapistHome(me: me, centreId: me['centreId']) : const BlockedScreen('Your staff access has been turned off. Ask your therapist.'));
    }
    return Live<Doc?>(() => repo.store.watchDoc('centres/${repo.uid}'), (context, centre) {
      if (centre?['status'] == 'approved') return TherapistHome(me: me, centreId: repo.uid);
      if (centre?['status'] == 'pending') {
        return Scaffold(body: SafeArea(child: EmptyState(Icons.hourglass_top, 'Verification in progress', message: 'An administrator is checking your registration for ${centre!['name']}. This page updates by itself.', action: OutlinedButton(onPressed: () => signOut(context), child: const Text('Sign out')))));
      }
      return VerificationScreen(rejectedReason: centre?['reason'] ?? '');
    });
  }
}

class VerificationScreen extends StatefulWidget {
  const VerificationScreen({super.key, this.rejectedReason = ''});
  final String rejectedReason;
  @override
  State<VerificationScreen> createState() => _VerificationState();
}

class _VerificationState extends State<VerificationScreen> {
  final _form = GlobalKey<FormState>();
  final _centre = TextEditingController(), _city = TextEditingController(), _reg = TextEditingController();
  String _council = councils.first;
  String? _certificate;

  @override
  void dispose() {
    _centre.dispose();
    _city.dispose();
    _reg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Verify your practice'), actions: [IconButton(tooltip: 'Sign out', onPressed: () => signOut(context), icon: const Icon(Icons.logout))]),
        body: Form(
          key: _form,
          child: PageBody(maxWidth: 520, children: [
            if (widget.rejectedReason.isNotEmpty) Card(color: Theme.of(context).colorScheme.errorContainer, child: Padding(padding: const EdgeInsets.all(16), child: Text('Your last submission was not approved: ${widget.rejectedReason}'))),
            Field(_centre, 'Centre name', validator: (v) => Validators.required(v, 'Centre name')),
            Field(_city, 'City', validator: (v) => Validators.required(v, 'City')),
            SegmentedButton<String>(segments: const [ButtonSegment(value: 'AHPC', label: Text('AHPC (therapists)')), ButtonSegment(value: 'PMDC', label: Text('PMDC (doctors)'))], selected: {_council}, onSelectionChanged: (s) => setState(() => _council = s.first)),
            const SizedBox(height: 12),
            Field(_reg, '$_council registration number', validator: Validators.registrationNo),
            OutlinedButton.icon(
              icon: Icon(_certificate == null ? Icons.photo_camera : Icons.check_circle),
              label: Text(_certificate == null ? 'Photograph your certificate (optional)' : 'Certificate captured. Retake'),
              onPressed: () async {
                final photo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const _CapturePage()));
                if (photo != null) setState(() => _certificate = photo);
              },
            ),
            const SizedBox(height: 16),
            BusyButton(
              label: 'Submit for verification',
              onPressed: () async {
                final repo = AppScope.of(context);
                if (!_form.currentState!.validate()) return;
                if (!await confirm(context, title: 'Submit details?', message: '$_council number ${_reg.text.trim()} will be checked by an administrator.')) return;
                await attempt(() => repo.submitVerification(centreName: _centre.text, city: _city.text, council: _council, regNo: _reg.text, certificate: _certificate), success: 'Submitted for verification');
              },
            ),
          ]),
        ),
      );
}

class _CapturePage extends StatefulWidget {
  const _CapturePage();
  @override
  State<_CapturePage> createState() => _CapturePageState();
}

class _CapturePageState extends State<_CapturePage> {
  CameraController? _camera;
  String? _error;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw StateError('none');
      final c = CameraController(cameras.first, ResolutionPreset.medium, enableAudio: false);
      await c.initialize();
      if (!mounted) return await c.dispose();
      setState(() => _camera = c);
    } catch (_) {
      if (mounted) setState(() => _error = 'The camera is not available. Allow camera access, or submit without a photo.');
    }
  }

  @override
  void dispose() {
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Certificate photo')),
        body: SafeArea(child: _error != null ? EmptyState(Icons.no_photography, _error!) : (_camera == null ? const Center(child: CircularProgressIndicator()) : Center(child: CameraPreview(_camera!)))),
        floatingActionButton: _camera == null
            ? null
            : FloatingActionButton.extended(
                icon: const Icon(Icons.camera),
                label: const Text('Capture'),
                onPressed: () async {
                  await attempt(() async {
                    final bytes = await (await _camera!.takePicture()).readAsBytes();
                    if (context.mounted) Navigator.pop(context, base64Encode(bytes));
                  });
                },
              ),
      );
}

/// Home shell: a side rail on wide screens, a drawer on phones.
class TherapistHome extends StatefulWidget {
  const TherapistHome({super.key, required this.me, required this.centreId});
  final Doc me;
  final String centreId;
  @override
  State<TherapistHome> createState() => _TherapistHomeState();
}

class _TherapistHomeState extends State<TherapistHome> {
  int _page = 0;
  bool get _staff => widget.me['role'] == 'staff';

  @override
  Widget build(BuildContext context) {
    final cid = widget.centreId;
    final pages = <(IconData, String, Widget Function())>[
      (Icons.dashboard_outlined, 'Overview', () => _Overview(cid: cid, staffOnly: _staff, go: (name) => _goTo(name))),
      (Icons.child_care, 'Children', () => ChildrenPage(cid: cid, staffOnly: _staff)),
      if (!_staff) (Icons.inbox_outlined, 'Requests', () => RequestsPage(cid: cid)),
      if (!_staff) (Icons.badge_outlined, 'Staff', () => StaffPage(cid: cid)),
      if (!_staff) (Icons.extension_outlined, 'Activities', () => ActivitiesPage(cid: cid)),
      (Icons.calendar_month_outlined, 'Schedule', () => SchedulePage(cid: cid, staffOnly: _staff)),
    ];
    _names = [for (final p in pages) p.$2];
    final index = _page < pages.length ? _page : 0;
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 840;
      return Scaffold(
        appBar: AppBar(title: Text(pages[index].$2), actions: [const Bell(), IconButton(tooltip: 'Sign out', onPressed: () => signOut(context), icon: const Icon(Icons.logout))]),
        drawer: wide
            ? null
            : NavigationDrawer(
                selectedIndex: index,
                onDestinationSelected: (i) {
                  Navigator.pop(context);
                  setState(() => _page = i);
                },
                children: [
                  Padding(padding: const EdgeInsets.all(20), child: Text('${widget.me['name']}\n${_staff ? 'Staff' : 'Therapist'}')),
                  for (final p in pages) NavigationDrawerDestination(icon: Icon(p.$1), label: Text(p.$2)),
                ],
              ),
        body: Row(children: [
          if (wide)
            SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - kToolbarHeight),
                child: IntrinsicHeight(child: NavigationRail(selectedIndex: index, onDestinationSelected: (i) => setState(() => _page = i), labelType: NavigationRailLabelType.all, destinations: [for (final p in pages) NavigationRailDestination(icon: Icon(p.$1), label: Text(p.$2))])),
              ),
            ),
          Expanded(child: KeyedSubtree(key: ValueKey(pages[index].$2), child: pages[index].$3())),
        ]),
      );
    });
  }

  List<String> _names = [];
  void _goTo(String name) {
    final i = _names.indexOf(name);
    if (i >= 0) setState(() => _page = i);
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.cid, required this.staffOnly, required this.go});
  final String cid;
  final bool staffOnly;
  final void Function(String) go;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<Doc?>(() => repo.store.watchDoc('centres/$cid'), (context, centre) => Live<List<Doc>>(() => repo.centreChildren(cid, staffOnly: staffOnly), (context, kids) => Live<List<Doc>>(() => repo.staff(cid), (context, staff) {
          return PageBody(maxWidth: 960, children: [
            Card(child: ListTile(contentPadding: const EdgeInsets.all(20), leading: const Icon(Icons.local_hospital_outlined, size: 40), title: Text(centre?['name'] ?? '', style: Theme.of(context).textTheme.headlineSmall), subtitle: Text('${centre?['city'] ?? ''} · Verified · ${centre?['therapistName'] ?? ''}'))),
            const SizedBox(height: 8),
            StatRow([
              (Icons.child_care, '${kids.length}', staffOnly ? 'Children assigned to you' : 'Children admitted'),
              (Icons.badge_outlined, '${staff.where((s) => s['active'] == true).length}', 'Staff members'),
              (Icons.support_agent, '${kids.where((k) => k['level'] == 'Severe').length}', 'Higher support'),
              (Icons.person_off_outlined, '${kids.where((k) => (k['staffIds'] as List).isEmpty).length}', 'Without staff'),
            ]),
            const Section('Quick actions'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.tonalIcon(onPressed: () => go('Children'), icon: const Icon(Icons.child_care), label: const Text('Manage children')),
              if (!staffOnly) FilledButton.tonalIcon(onPressed: () => go('Staff'), icon: const Icon(Icons.badge), label: const Text('Manage staff')),
              if (!staffOnly) FilledButton.tonalIcon(onPressed: () => go('Requests'), icon: const Icon(Icons.inbox), label: const Text('Parent requests')),
            ]),
          ]);
        })));
  }
}

class ChildrenPage extends StatefulWidget {
  const ChildrenPage({super.key, required this.cid, required this.staffOnly});
  final String cid;
  final bool staffOnly;
  @override
  State<ChildrenPage> createState() => _ChildrenPageState();
}

class _ChildrenPageState extends State<ChildrenPage> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(() => repo.centreChildren(widget.cid, staffOnly: widget.staffOnly), (context, all) {
      final kids = all.where((k) => (k['name'] as String).toLowerCase().contains(_query.toLowerCase())).toList()..sort((a, b) => (a['name'] as String).compareTo(b['name']));
      return Scaffold(
        floatingActionButton: widget.staffOnly ? null : FloatingActionButton.extended(onPressed: () => addFamily(context, widget.cid), icon: const Icon(Icons.person_add), label: const Text('Add child')),
        body: PageBody(maxWidth: 960, children: [
          TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), labelText: 'Search by name'), onChanged: (v) => setState(() => _query = v)),
          const SizedBox(height: 8),
          if (kids.isEmpty) EmptyState(Icons.child_care, _query.isEmpty ? 'No children yet' : 'No child matches “$_query”'),
          for (final k in kids)
            Card(
              child: ListTile(
                leading: CircleAvatar(child: Text((k['name'] as String).characters.first.toUpperCase())),
                title: Text(k['name']),
                subtitle: Text('Age ${Validators.ageInYears(parseDay(k['dob']), repo.now())} · ${k['level']} support · ${k['parentName']}${k['parentUid'] == '' ? '\nParent not linked yet. Code ${k['inviteCode']}' : ''}'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChildDetailScreen(childId: k['id'], cid: widget.cid, isStaff: widget.staffOnly))),
              ),
            ),
          const SizedBox(height: 72),
        ]),
      );
    });
  }
}
