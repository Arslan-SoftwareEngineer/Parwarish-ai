import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/localization_service.dart';
import '../../services/tts_service.dart';
import '../../ui/kit.dart';
import '../../widgets/celebration_overlay.dart';
import '../games/games_registry.dart';
import '../parent/pin.dart';
import 'lesson_screen.dart';

const buddyIcons = {'rocket': '🚀', 'star': '⭐', 'lion': '🦁', 'dolphin': '🐬'};
const _slotNames = {'morning': ('Morning', 'صبح', '🌅'), 'afternoon': ('Afternoon', 'دوپہر', '☀️'), 'evening': ('Evening', 'شام', '🌙')};

/// The child's own area. Leaving needs the parent PIN (BR-09).
class ChildSpace extends StatefulWidget {
  const ChildSpace({super.key, required this.childId, required this.onExit});
  final String childId;
  final VoidCallback onExit;
  @override
  State<ChildSpace> createState() => _ChildSpaceState();
}

class _ChildSpaceState extends State<ChildSpace> with WidgetsBindingObserver {
  late String _childId = widget.childId;
  bool _unlocked = false, _opening = false;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    TtsService.instance.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      TtsService.instance.stop();
    } else if (_unlocked) {
      _newDay();
    }
  }

  /// The app may stay open past midnight, so count the day again on return.
  Future<void> _newDay() async {
    final repo = AppScope.of(context);
    await attempt(() async {
      await repo.registerVisit(_childId);
      await repo.ensureDefaults(_childId);
    });
    if (mounted) setState(() {});
  }

  /// Brothers and sisters can swap. Each profile still needs its own buddy.
  Future<void> _switch() async {
    final repo = AppScope.of(context);
    var kids = <Doc>[];
    if (!await attempt(() async => kids = await repo.myChildren().first) || !mounted) return;
    if (kids.length < 2) return toast(tr('There is only one profile here.', 'یہاں صرف ایک پروفائل ہے۔'), Toast.info);
    final id = await sheet<String>(context, (c, set) => [
          Section(tr('Who is playing?', 'کون کھیلے گا؟')),
          for (final k in kids) ListTile(leading: const Text('🧒', style: TextStyle(fontSize: 30)), title: Text(k['name']), selected: k['id'] == _childId, onTap: () => Navigator.pop(c, k['id'] as String)),
        ]);
    if (id == null || id == _childId || !mounted) return;
    await (await SharedPreferences.getInstance()).setString('child_mode', id);
    setState(() {
      _childId = id;
      _unlocked = false;
      _tab = 0;
    });
  }

  Future<void> _leave() async {
    final repo = AppScope.of(context);
    unawaitedAlert() => repo.alertParent(tr('Security alert', 'سیکیورٹی الرٹ'), tr('Someone tried to leave the Child Space with a wrong PIN.', 'کسی نے غلط پن سے نکلنے کی کوشش کی۔')).catchError((_) {});
    if (!await askPin(context, onWrong: unawaitedAlert)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('child_mode');
    TtsService.instance.stop();
    widget.onExit();
  }

  Future<void> _unlock(Doc child, String buddy) async {
    final repo = AppScope.of(context);
    final saved = child['buddy'] as String? ?? '';
    if (saved.isNotEmpty && saved != buddy) {
      HapticFeedback.lightImpact();
      return toast(tr('Let’s try another friend 😊', 'کوئی اور دوست چنیں 😊'), Toast.info);
    }
    final ok = await attempt(() async {
      if (saved.isEmpty) await repo.setBuddy(_childId, buddy);
      await repo.registerVisit(_childId);
      await repo.ensureDefaults(_childId);
    });
    if (ok && mounted) setState(() => _unlocked = true);
  }

  Future<void> _open(Doc task) async {
    if (_opening) return;
    _opening = true;
    final repo = AppScope.of(context);
    await attempt(() => repo.registerVisit(_childId));
    if (!mounted) return;
    final urdu = LocalizationService.instance.isUrdu;
    ActivityResult.completed = false;
    ActivityResult.struggles = 0;
    final watch = Stopwatch()..start();
    try {
      final gameId = task['type'] == 'game' ? (GamesRegistry.getGameById(task['ref'])?.id ?? _goalGame(task)) : null;
      if (gameId != null) {
        await GamesRegistry.openGame(context, gameId, childId: _childId, isUrdu: urdu);
      } else {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => LessonScreen(lessonTitle: urdu ? task['titleUr'] : task['title'], videoUrl: task['video'] ?? '', englishPrompt: task['prompt'] ?? task['title'], urduPrompt: task['promptUr'] ?? task['titleUr'], interactionType: task['interaction'] ?? 'voice', isUrdu: urdu)));
      }
      TtsService.instance.stop();
      // BR-14: leaving early records nothing.
      if (ActivityResult.completed) {
        await attempt(() => repo.completeTask(_childId, task['id'], seconds: watch.elapsed.inSeconds, struggles: ActivityResult.struggles), success: tr('Great job! 🌟', 'شاباش! 🌟'));
      }
    } finally {
      _opening = false;
    }
  }

  String? _goalGame(Doc task) {
    final a = Activity.games().where((g) => g.title == task['title']).firstOrNull;
    return a?.ref;
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Live<Doc?>(
        id: _childId,
        () => repo.watchChild(_childId),
        (context, child) {
          final bar = AppBar(
            automaticallyImplyLeading: false,
            title: Text(child?['name'] ?? tr('Child Space', 'بچوں کی دنیا')),
            actions: [
              IconButton(tooltip: tr('Switch profile', 'پروفائل بدلیں'), onPressed: _switch, icon: const Icon(Icons.switch_account_outlined)),
              IconButton(tooltip: 'Language', onPressed: LocalizationService.instance.toggleLanguage, icon: const Icon(Icons.translate)),
              IconButton(tooltip: tr('For parents', 'والدین کے لیے'), onPressed: _leave, icon: const Icon(Icons.lock_outline)),
            ],
          );
          if (child == null) {
            return Scaffold(appBar: bar, body: EmptyState(Icons.child_care, tr('This profile is not available', 'یہ پروفائل دستیاب نہیں'), message: tr('Ask a grown-up for help.', 'کسی بڑے سے مدد لیں۔')));
          }
          if (!_unlocked) return Scaffold(appBar: bar, body: _buddies(child));
          return Live<List<Doc>>(
            id: _childId,
            () => repo.tasks(_childId),
            (context, all) {
              final todays = all.where((t) => t['date'] == repo.today).toList()..sort((a, b) => slots.indexOf(a['slot']).compareTo(slots.indexOf(b['slot'])));
              final p = Progress(todays);
              final streak = currentStreak(child, repo.now());
              return Scaffold(
                appBar: bar,
                body: _tab == 0 ? _today(todays, p) : _rewards(streak),
                bottomNavigationBar: NavigationBar(
                  height: 76,
                  selectedIndex: _tab,
                  onDestinationSelected: (i) => setState(() => _tab = i),
                  destinations: [
                    NavigationDestination(icon: const Text('🏠', style: TextStyle(fontSize: 26)), label: tr('My Day', 'میرا دن')),
                    NavigationDestination(icon: const Text('🏆', style: TextStyle(fontSize: 26)), label: tr('Badges', 'انعامات')),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buddies(Doc child) => PageBody(maxWidth: 480, children: [
        Text((child['buddy'] ?? '') == '' ? tr('Pick your secret friend', 'اپنا خفیہ دوست چنیں') : tr('Who is your secret friend?', 'آپ کا خفیہ دوست کون ہے؟'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            for (final b in buddies)
              Card(child: InkWell(onTap: () => _unlock(child, b), borderRadius: BorderRadius.circular(24), child: Center(child: FittedBox(child: Padding(padding: const EdgeInsets.all(12), child: Text(buddyIcons[b]!, style: const TextStyle(fontSize: 64))))))),
          ],
        ),
      ]);

  Widget _today(List<Doc> todays, Progress p) {
    final face = p.done == 0 ? '😴' : (p.done == p.total ? '🤩' : '😊');
    return PageBody(children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Text(face, style: const TextStyle(fontSize: 80)).animate(onPlay: (c) => c.repeat(reverse: true)).scale(begin: const Offset(.94, .94), end: const Offset(1.04, 1.04), duration: 1400.ms),
            Text('${p.done} / ${p.total}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: p.ratio, minHeight: 14)),
          ]),
        ),
      ),
      if (todays.isEmpty) EmptyState(Icons.wb_sunny_outlined, tr('Nothing for today', 'آج کچھ نہیں')),
      for (final slot in slots)
        if (todays.any((t) => t['slot'] == slot)) ...[
          Section('${_slotNames[slot]!.$3}  ${tr(_slotNames[slot]!.$1, _slotNames[slot]!.$2)}'),
          for (final t in todays.where((t) => t['slot'] == slot))
            Card(
              child: ListTile(
                minVerticalPadding: 18,
                leading: Text(t['status'] == 'done' ? '✅' : (t['type'] == 'game' ? '🎮' : '📖'), style: const TextStyle(fontSize: 34)),
                title: Text(tr(t['title'], (t['titleUr'] ?? '') == '' ? t['title'] : t['titleUr']), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.play_circle_fill, size: 40),
                onTap: () => _open(t),
              ),
            ),
        ],
    ]);
  }

  Widget _rewards(int streak) => PageBody(children: [
        Center(child: Text('🔥 $streak', style: Theme.of(context).textTheme.displaySmall)),
        Center(child: Text(tr('days in a row', 'دن لگاتار'))),
        const SizedBox(height: 16),
        for (final (need, en, ur) in badges)
          Card(child: ListTile(minVerticalPadding: 16, leading: Text(streak >= need ? '🏅' : '🔒', style: const TextStyle(fontSize: 32)), title: Text(tr(en, ur)), subtitle: Text('$need ${tr('days', 'دن')}'))),
      ]);
}
