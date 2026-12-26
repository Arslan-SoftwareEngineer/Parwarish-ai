import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/localization_service.dart';
import '../../services/theme_service.dart';
import '../../ui/kit.dart';
import 'child_report.dart';
import 'pin.dart';

class ParentHome extends StatefulWidget {
  const ParentHome({super.key, required this.me, required this.onChildMode});
  final Doc me;
  final VoidCallback onChildMode;
  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(repo.myChildren, (context, children) {
      final titles = [tr('My Children', 'میرے بچے'), tr('Analytics', 'تجزیہ'), tr('Therapist Review', 'معالج کی رائے')];
      // The dashboard unlocks only once a child is enrolled.
      if (children.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: Text('${tr('Hello', 'سلام')}, ${widget.me['name']}'), actions: [const Bell(), IconButton(tooltip: 'Sign out', onPressed: () => signOut(context), icon: const Icon(Icons.logout))]),
          body: const _Enrolment(),
        );
      }
      return Scaffold(
        appBar: AppBar(title: Text(titles[_tab]), actions: [const Bell(), IconButton(tooltip: 'Settings', onPressed: _settings, icon: const Icon(Icons.settings_outlined))]),
        body: fadeTo(switch (_tab) {
          0 => PageBody(children: [
              for (final c in children) _ChildCard(child: c, onStart: () => _enterChildSpace(c)),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(tr('Add another child', 'ایک اور بچہ شامل کریں'))), body: const _Enrolment()))),
                  icon: const Icon(Icons.add),
                  label: Text(tr('Add another child', 'ایک اور بچہ شامل کریں'))),
            ]),
          1 => _Picker(children: children, builder: (c) => AnalyticsView(childId: c['id'])),
          _ => _Picker(children: children, builder: (c) => ReviewList(childId: c['id'])),
        }, _tab),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: [
            NavigationDestination(icon: const Icon(Icons.family_restroom), label: tr('Children', 'بچے')),
            NavigationDestination(icon: const Icon(Icons.insights), label: tr('Analytics', 'تجزیہ')),
            NavigationDestination(icon: const Icon(Icons.rate_review_outlined), label: tr('Review', 'رائے')),
          ],
        ),
      );
    });
  }

  Future<void> _enterChildSpace(Doc child) async {
    if (!await PinStore.exists()) {
      if (!mounted || !await setUpPin(context)) return;
    }
    if (!mounted || !await confirm(context, title: tr('Open Child Space?', 'بچوں کی دنیا کھولیں؟'), message: tr('Hand the phone to ${child['name']}. You will need your PIN to come back.', 'فون ${child['name']} کو دیں۔ واپسی کے لیے پن درکار ہوگا۔'), action: tr('Open', 'کھولیں'))) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('child_mode', child['id']);
    widget.onChildMode();
  }

  void _settings() {
    final repo = AppScope.of(context);
    sheet(context, (c, set) {
      final theme = ThemeService.instance;
      return [
        Section(tr('Settings', 'ترتیبات')),
        SwitchListTile(title: const Text('اردو'), value: LocalizationService.instance.isUrdu, onChanged: (v) => set(() => LocalizationService.instance.setLocale(v ? 'ur' : 'en'))),
        ListTile(title: Text(tr('Appearance', 'تھیم')), trailing: DropdownButton<ThemeMode>(value: theme.currentThemeMode, items: [for (final m in ThemeMode.values) DropdownMenuItem(value: m, child: Text(m.name))], onChanged: (m) => set(() => theme.setThemeMode(m!)))),
        ListTile(title: Text(tr('Colour', 'رنگ')), trailing: DropdownButton<AppColorScheme>(value: theme.currentColorScheme, items: [for (final c in AppColorScheme.values) DropdownMenuItem(value: c, child: Text(c.name))], onChanged: (c) => set(() => theme.setColorScheme(c!)))),
        ListTile(title: Text(tr('Text size', 'تحریر کا سائز')), trailing: DropdownButton<double>(value: theme.currentFontScale, items: const [DropdownMenuItem(value: 1.0, child: Text('Normal')), DropdownMenuItem(value: 1.15, child: Text('Large')), DropdownMenuItem(value: 1.3, child: Text('Extra large'))], onChanged: (v) => set(() => theme.setFontScale(v!)))),
        ListTile(
          leading: const Icon(Icons.pin_outlined),
          title: Text(tr('Reset parent PIN', 'پن دوبارہ بنائیں')),
          onTap: () async {
            // Forgetting the PIN is recovered by signing in again.
            if (!await confirm(c, title: tr('Reset PIN?', 'پن ہٹائیں؟'), message: tr('You will be signed out. Sign in again to create a new PIN.', 'آپ سائن آؤٹ ہوں گے۔ دوبارہ سائن ان کر کے نیا پن بنائیں۔'), danger: true)) return;
            await PinStore.clear();
            if (c.mounted) Navigator.pop(c);
            await attempt(repo.auth.signOut, success: tr('PIN removed', 'پن ہٹا دیا گیا'));
          },
        ),
        ListTile(leading: const Icon(Icons.logout), title: Text(tr('Sign out', 'سائن آؤٹ')), onTap: () {
          Navigator.pop(c);
          signOut(context);
        }),
      ];
    });
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child, required this.onStart});
  final Doc child;
  final VoidCallback onStart;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          StreamBuilder<List<Doc>>(
            stream: repo.tasks(child['id']),
            builder: (context, s) {
              final p = Progress((s.data ?? []).where((t) => t['date'] == repo.today).toList());
              return ListTile(
                leading: CircleAvatar(child: Text((child['name'] as String).characters.first.toUpperCase())),
                title: Text(child['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${child['centreName']}\n${tr('Today', 'آج')}: ${p.done}/${p.total}  ·  🔥 ${currentStreak(child, AppScope.of(context).now())}'),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChildReportScreen(childId: child['id'], name: child['name']))),
              );
            },
          ),
          FilledButton.tonalIcon(onPressed: onStart, icon: const Icon(Icons.play_arrow), label: Text(tr('Open Child Space', 'بچوں کی دنیا کھولیں'))),
        ]),
      ),
    );
  }
}

class _Picker extends StatefulWidget {
  const _Picker({required this.children, required this.builder});
  final List<Doc> children;
  final Widget Function(Doc) builder;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  String? _id;
  @override
  Widget build(BuildContext context) {
    final child = widget.children.where((c) => c['id'] == _id).firstOrNull ?? widget.children.first;
    return Column(children: [
      if (widget.children.length > 1)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            for (final c in widget.children) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ChoiceChip(label: Text(c['name']), selected: c['id'] == child['id'], onSelected: (_) => setState(() => _id = c['id']))),
          ]),
        ),
      Expanded(child: KeyedSubtree(key: ValueKey(child['id']), child: widget.builder(child))),
    ]);
  }
}

/// Send a request to a verified centre, or link a profile with a code.
class _Enrolment extends StatefulWidget {
  const _Enrolment();
  @override
  State<_Enrolment> createState() => _EnrolmentState();
}

class _EnrolmentState extends State<_Enrolment> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _notes = TextEditingController(), _code = TextEditingController();
  String? _centre;
  DateTime? _dob;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final repo = AppScope.of(context);
    if (!_form.currentState!.validate()) return;
    if (_centre == null) return toast(tr('Choose a therapy centre', 'مرکز منتخب کریں'), Toast.warning);
    final dobError = Validators.childBirthDate(_dob, repo.now());
    if (dobError != null) return toast(dobError, Toast.warning);
    if (!await confirm(context, title: tr('Send request?', 'درخواست بھیجیں؟'), message: tr('The centre will see your name, phone and these child details.', 'مرکز کو آپ کا نام، فون اور بچے کی معلومات نظر آئیں گی۔'), action: tr('Send', 'بھیجیں'))) return;
    final ok = await attempt(() => repo.sendRequest(centreId: _centre!, childName: _name.text, dob: _dob, notes: _notes.text), success: tr('Request sent to the therapist', 'درخواست بھیج دی گئی'));
    if (ok && mounted) {
      _name.clear();
      _notes.clear();
      setState(() => _dob = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return PageBody(maxWidth: 520, children: [
      Live<List<Doc>>(repo.myRequests, (context, requests) {
        final list = [...requests]..sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (list.isNotEmpty) Section(tr('Your requests', 'آپ کی درخواستیں')),
          for (final r in list)
            Card(
              child: ListTile(
                leading: Icon(switch (r['status']) { 'approved' => Icons.check_circle, 'rejected' => Icons.cancel, 'cancelled' => Icons.block, _ => Icons.hourglass_top }),
                title: Text('${r['childName']} · ${r['centreName']}'),
                subtitle: Text(r['status'] == 'rejected' ? '${tr('Not approved', 'منظور نہیں')}: ${r['reason']}' : switch (r['status']) { 'approved' => tr('Approved', 'منظور'), 'cancelled' => tr('Cancelled', 'منسوخ'), _ => tr('Waiting for the therapist', 'معالج کے جواب کا انتظار') }),
                trailing: r['status'] != 'pending'
                    ? null
                    : TextButton(
                        onPressed: () async {
                          if (await confirm(context, title: tr('Cancel request?', 'درخواست منسوخ؟'), message: '${r['childName']} · ${r['centreName']}', danger: true)) {
                            await attempt(() => repo.cancelRequest(r['id']), success: tr('Request cancelled', 'درخواست منسوخ'));
                          }
                        },
                        child: Text(tr('Cancel', 'منسوخ'))),
              ),
            ),
        ]);
      }),
      Section(tr('Request a therapist', 'معالج کو درخواست دیں')),
      Form(
        key: _form,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Live<List<Doc>>(repo.approvedCentres, (context, centres) => centres.isEmpty
              ? Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(tr('No verified centres are available yet.', 'ابھی کوئی تصدیق شدہ مرکز دستیاب نہیں۔')))
              : Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: centres.any((c) => c['id'] == _centre) ? _centre : null,
                    decoration: InputDecoration(labelText: tr('Therapy centre', 'تھراپی مرکز')),
                    items: [for (final c in centres) DropdownMenuItem(value: c['id'] as String, child: Text('${c['name']} · ${c['city']}', overflow: TextOverflow.ellipsis))],
                    onChanged: (v) => _centre = v,
                  ),
                )),
          Field(_name, tr('Child’s name', 'بچے کا نام'), validator: Validators.name),
          OutlinedButton.icon(
            onPressed: () async {
              final now = repo.now();
              final d = await showDatePicker(context: context, initialDate: _dob ?? DateTime(now.year - 5), firstDate: DateTime(now.year - 13), lastDate: now);
              if (d != null) setState(() => _dob = d);
            },
            icon: const Icon(Icons.cake_outlined),
            label: Text(_dob == null ? tr('Date of birth', 'تاریخ پیدائش') : dayKey(_dob!)),
          ),
          const SizedBox(height: 12),
          Field(_notes, tr('Anything the therapist should know (optional)', 'کوئی اور بات (اختیاری)'), lines: 2, maxLength: 500),
          BusyButton(label: tr('Send request', 'درخواست بھیجیں'), icon: Icons.send, onPressed: _send),
        ]),
      ),
      Section(tr('Have a code from your centre?', 'مرکز سے کوڈ ملا ہے؟')),
      Field(_code, tr('8-character code', 'آٹھ حروف کا کوڈ'), maxLength: 8),
      BusyButton(tonal: true, label: tr('Link my child', 'بچہ منسلک کریں'), onPressed: () async {
        if (await attempt(() => repo.claimChild(_code.text), success: tr('Child linked', 'بچہ منسلک ہو گیا'))) _code.clear();
      }),
    ]);
  }
}
