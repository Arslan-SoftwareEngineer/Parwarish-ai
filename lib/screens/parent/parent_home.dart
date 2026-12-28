import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/validators.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../ui/kit.dart';
import '../account.dart';
import 'child_report.dart';
import 'pin.dart';
import 'pin_store.dart';

class ParentHome extends StatefulWidget {
  const ParentHome({super.key, required this.me, required this.onChildMode});
  final Doc me;
  final VoidCallback onChildMode;
  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome> {
  int _tab = 0;
  StreamSubscription<List<Doc>>? _waiting;

  /// Profiles already tried, so a refused one is not tried in a loop.
  final _tried = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _waiting ??= AppScope.of(context).childrenForMyEmail().listen(_join, onError: (_) {});
  }

  @override
  void dispose() {
    _waiting?.cancel();
    super.dispose();
  }

  /// A therapist may have set up the child before the parent signed up. The
  /// confirmed email address is the proof, so nothing has to be typed.
  Future<void> _join(List<Doc> found) async {
    final repo = AppScope.of(context);
    for (final c in found) {
      if (!_tried.add(c['id'])) continue;
      await attempt(() => repo.joinChild(c['id']), success: tr('${c['name']} was added by ${c['centreName']}', '${c['centreName']} نے ${c['name']} کو شامل کر دیا'));
    }
  }

  Widget _children(List<Doc> children) => PageBody(maxWidth: PageBody.wide, children: [
        HeroPanel(eyebrow: '${tr('Hello', 'سلام')}, ${widget.me['name']}', title: tr('How is today going?', 'آج کا دن کیسا ہے؟'), subtitle: niceDay(AppScope.of(context).today)),
        for (final c in children) _ChildCard(child: c, onStart: () => _enterChildSpace(c)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(tr('Add another child', 'ایک اور بچہ شامل کریں'))), body: const Enrolment()))),
            icon: const Icon(Icons.add_rounded),
            label: Text(tr('Add another child', 'ایک اور بچہ شامل کریں'))),
      ]);

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<List<Doc>>(repo.myChildren, (context, children) {
      // The dashboard unlocks only once a child is enrolled.
      if (children.isEmpty) {
        return Scaffold(
          appBar: AppBar(toolbarHeight: 66, titleSpacing: 20, title: const Text('Parwarish.ai'), actions: [
            const Bell(),
            IconButton(tooltip: tr('Account', 'اکاؤنٹ'), onPressed: () => openAccount(context, widget.me), icon: PersonAvatar('${widget.me['name']}', size: 34)),
            const SizedBox(width: 10),
          ]),
          body: Enrolment(welcome: '${widget.me['name']}'),
        );
      }
      final sorted = [...children]..sort((a, b) => '${a['name']}'.compareTo('${b['name']}'));
      return Shell(
        name: '${widget.me['name']}',
        role: tr('Parent', 'والدین'),
        index: _tab,
        onChanged: (i) => setState(() => _tab = i),
        onAccount: () => openAccount(context, widget.me),
        items: [
          NavItem(Icons.family_restroom_outlined, Icons.family_restroom_rounded, tr('Children', 'بچے'), () => _children(sorted)),
          NavItem(Icons.insights_outlined, Icons.insights_rounded, tr('Analytics', 'تجزیہ'), () => _Picker(children: sorted, builder: (c) => AnalyticsView(childId: c['id']))),
          NavItem(Icons.picture_as_pdf_outlined, Icons.picture_as_pdf_rounded, tr('Reports', 'رپورٹیں'), () => _Picker(children: sorted, builder: (c) => ReportList(childId: c['id']))),
        ],
      );
    });
  }

  Future<void> _enterChildSpace(Doc child) async {
    final uid = AppScope.of(context).uid;
    final pin = PinStore(uid);
    if (!await pin.exists()) {
      if (!mounted || !await setUpPin(context, pin)) return;
    }
    if (!mounted || !await confirm(context, title: tr('Open Child Space?', 'بچوں کی دنیا کھولیں؟'), message: tr('Hand the phone to ${child['name']}. You will need your PIN to come back.', 'فون ${child['name']} کو دیں۔ واپسی کے لیے پن درکار ہوگا۔'), action: tr('Open', 'کھولیں'), icon: Icons.child_care_rounded)) return;
    await ChildMode.enter(uid, child['id']);
    widget.onChildMode();
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child, required this.onStart});
  final Doc child;
  final VoidCallback onStart;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final t = Theme.of(context).textTheme;
    void open() => Navigator.push(context, MaterialPageRoute(builder: (_) => ChildReportScreen(childId: child['id'], name: child['name'])));
    return Live<List<Doc>>(id: child['id'], () => repo.tasks(child['id']), (context, tasks) {
      final p = Progress(tasks.where((t) => t['date'] == repo.today).toList());
      final last = tasks.where((t) => t['status'] == 'done').fold('', (String d, t) => '${t['date']}'.compareTo(d) > 0 ? '${t['date']}' : d);
      final streak = currentStreak(child, repo.now());
      final best = bestStreak(child);
      return Panel(
        onTap: open,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            PersonAvatar(child['name'], size: 54),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(child['name'], style: t.titleLarge),
                Text('${child['centreName']}', style: t.bodySmall),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 6, children: [
                  Pill(streak == 0 ? (best == 0 ? tr('No streak yet', 'ابھی سلسلہ نہیں') : tr('Best streak: $best day${best == 1 ? '' : 's'}', 'بہترین سلسلہ: $best دن')) : tr('$streak-day streak', '$streak دن لگاتار'), tone: Tone.wait, icon: Icons.local_fire_department_rounded),
                  Pill(p.total == 0 ? (last == '' ? tr('Nothing assigned yet', 'ابھی کوئی کام نہیں') : tr('Last active ${shortDay(last)}', 'آخری سرگرمی ${shortDay(last)}')) : '${p.done}/${p.total} ${tr('done', 'مکمل')}', tone: p.total > 0 && p.done == p.total ? Tone.good : Tone.plain, icon: Icons.task_alt_rounded),
                ]),
              ]),
            ),
            const SizedBox(width: 10),
            ProgressRing(value: p.ratio, size: 66, child: Text(p.total == 0 ? '–' : '${(p.ratio * 100).round()}%', style: t.titleMedium)),
          ]),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, box) {
            final day = OutlinedButton(onPressed: open, child: Text(tr('See the day', 'آج کا دن دیکھیں'), textAlign: TextAlign.center));
            final play = FilledButton.icon(onPressed: onStart, icon: const Icon(Icons.play_arrow_rounded), label: Text(tr('Open Child Space', 'بچوں کی دنیا کھولیں'), textAlign: TextAlign.center));
            // Side by side where both fit, otherwise the main one on top.
            if (box.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 330) return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [play, const SizedBox(height: 10), day]);
            return Row(mainAxisAlignment: MainAxisAlignment.end, children: [day, const SizedBox(width: 10), play]);
          }),
        ]),
      );
    });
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
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.children.length > 1)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 4),
          child: Row(children: [
            for (final c in widget.children) Padding(padding: const EdgeInsetsDirectional.only(end: 8), child: ChoiceChip(label: Text(c['name']), selected: c['id'] == child['id'], onSelected: (_) => setState(() => _id = c['id']))),
          ]),
        ),
      Expanded(child: KeyedSubtree(key: ValueKey(child['id']), child: widget.builder(child))),
    ]);
  }
}

/// Send a request to a verified centre.
class Enrolment extends StatefulWidget {
  const Enrolment({super.key, this.welcome});
  final String? welcome;
  @override
  State<Enrolment> createState() => _EnrolmentState();
}

class _EnrolmentState extends State<Enrolment> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _notes = TextEditingController();
  String? _centre, _dobError;
  DateTime? _dob;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final repo = AppScope.of(context);
    final ok = _form.currentState!.validate();
    setState(() => _dobError = Validators.childBirthDate(_dob, repo.now()));
    if (!ok || _dobError != null) return toast(tr('Please fix the highlighted fields', 'نشان زد خانے درست کریں'), Toast.warning);
    if (!await confirm(context, title: tr('Send request?', 'درخواست بھیجیں؟'), message: tr('The centre will see your name, phone, email and these child details.', 'مرکز کو آپ کا نام، فون، ای میل اور بچے کی معلومات نظر آئیں گی۔'), action: tr('Send', 'بھیجیں'), icon: Icons.send_rounded)) return;
    if (await attempt(() => repo.sendRequest(centreId: _centre!, childName: _name.text, dob: _dob, notes: _notes.text), success: tr('Request sent to the therapist', 'درخواست بھیج دی گئی')) && mounted) {
      _name.clear();
      _notes.clear();
      setState(() => _dob = null);
      _form.currentState!.reset();
    }
  }

  Widget _request(Doc r) {
    final repo = AppScope.of(context);
    final (tone, icon, label) = switch (r['status']) {
      'approved' => (Tone.good, Icons.check_rounded, tr('Approved', 'منظور')),
      'rejected' => (Tone.bad, Icons.close_rounded, tr('Not approved', 'منظور نہیں')),
      'cancelled' => (Tone.plain, Icons.block_rounded, tr('Cancelled', 'منسوخ')),
      _ => (Tone.wait, Icons.schedule_rounded, tr('Waiting', 'انتظار')),
    };
    return PanelRow(
      leading: PersonAvatar(r['childName'], size: 42),
      title: r['childName'],
      subtitle: '${r['centreName']}${r['status'] == 'rejected' ? '\n${r['reason']}' : (r['status'] == 'pending' ? '\n${tr('The therapist has not answered yet', 'معالج نے ابھی جواب نہیں دیا')}' : '')}',
      trailing: Pill(label, tone: tone, icon: icon),
      footer: r['status'] != 'pending'
          ? null
          : Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                  onPressed: () async {
                    if (await confirm(context, title: tr('Cancel request?', 'درخواست منسوخ؟'), message: '${r['childName']} · ${r['centreName']}', action: tr('Cancel request', 'منسوخ کریں'), danger: true)) {
                      await attempt(() => repo.cancelRequest(r['id']), success: tr('Request cancelled', 'درخواست منسوخ'));
                    }
                  },
                  child: Text(tr('Cancel request', 'منسوخ کریں')))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return PageBody(maxWidth: 560, children: [
      if (widget.welcome != null) HeroPanel(eyebrow: '${tr('Welcome', 'خوش آمدید')}, ${widget.welcome}', title: tr('Let’s connect you with a therapist', 'آئیں آپ کو معالج سے ملائیں'), subtitle: tr('Send a request to a centre. Your child’s profile opens here once the therapist approves it.', 'کسی مرکز کو درخواست بھیجیں۔ معالج کی منظوری کے بعد بچے کا پروفائل یہاں کھل جائے گا۔')),
      Live<List<Doc>>(repo.myRequests, (context, requests) {
        final list = [...requests]..sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (list.isNotEmpty) Section(tr('Your requests', 'آپ کی درخواستیں')),
          for (final r in list) _request(r),
        ]);
      }),
      Section(tr('Request a therapist', 'معالج کو درخواست دیں')),
      Live<List<Doc>>(repo.approvedCentres, (context, centres) {
        if (centres.isEmpty) return Notice(tr('No verified centres are available yet. Please check again later.', 'ابھی کوئی تصدیق شدہ مرکز دستیاب نہیں۔ بعد میں دیکھیں۔'), icon: Icons.local_hospital_outlined, tone: Tone.wait);
        final sorted = [...centres]..sort((a, b) => '${a['city']}${a['name']}'.compareTo('${b['city']}${b['name']}'));
        return Panel(
          child: Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: centres.any((c) => c['id'] == _centre) ? _centre : null,
                  decoration: InputDecoration(labelText: tr('Therapy centre', 'تھراپی مرکز'), prefixIcon: const Icon(Icons.local_hospital_outlined)),
                  validator: (v) => v == null ? tr('Choose a therapy centre', 'مرکز منتخب کریں') : null,
                  items: [for (final c in sorted) DropdownMenuItem(value: c['id'] as String, child: Text('${c['name']}, ${c['city']}', overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => _centre = v,
                ),
              ),
              Field(_name, tr('Child’s name', 'بچے کا نام'), icon: Icons.child_care_rounded, validator: Validators.name, capital: TextCapitalization.words),
              BirthDateField(value: _dob, now: repo.now(), error: _dobError, onChanged: (d) => setState(() {
                    _dob = d;
                    _dobError = Validators.childBirthDate(d, repo.now());
                  })),
              Field(_notes, tr('Anything the therapist should know (optional)', 'کوئی اور بات (اختیاری)'), lines: 2, maxLength: 500),
              BusyButton(label: tr('Send request', 'درخواست بھیجیں'), icon: Icons.send_rounded, onPressed: _send),
            ]),
          ),
        );
      }),
    ]);
  }
}
