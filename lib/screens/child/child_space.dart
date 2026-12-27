import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../services/localization_service.dart';
import '../../services/tts_service.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../widgets/celebration_overlay.dart';
import '../games/games_registry.dart';
import '../parent/pin.dart';
import '../parent/pin_store.dart';
import 'lesson_screen.dart';

const buddyIcons = {'rocket': '🚀', 'star': '⭐', 'lion': '🦁', 'dolphin': '🐬'};
const _buddyNames = {'rocket': ('Rocket', 'راکٹ'), 'star': ('Star', 'ستارہ'), 'lion': ('Lion', 'شیر'), 'dolphin': ('Dolphin', 'ڈولفن')};
const _slotIcons = {'morning': '🌅', 'afternoon': '☀️', 'evening': '🌙'};

void _say(String text) => TtsService.instance.speak(text, langCode: LocalizationService.instance.isUrdu ? 'ur' : 'en');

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
  DateTime _lastAlert = DateTime(2000);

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

  /// Brothers and sisters can swap. Each profile still needs its own friend.
  Future<void> _switch(List<Doc> kids) async {
    final uid = AppScope.of(context).uid;
    final id = await sheet<String>(context, title: tr('Who is playing?', 'کون کھیلے گا؟'), (c, set) => [
          for (final k in kids) PanelRow(leading: PersonAvatar(k['name'], size: 54), title: k['name'], trailing: k['id'] == _childId ? const Icon(Icons.check_circle_rounded, color: Brand.leaf) : null, onTap: () => Navigator.pop(c, k['id'] as String)),
        ]);
    if (id == null || id == _childId || !mounted) return;
    await ChildMode.enter(uid, id);
    setState(() {
      _childId = id;
      _unlocked = false;
      _tab = 0;
    });
  }

  /// One alert a minute is enough to tell a parent, without flooding them.
  void _alert() {
    final repo = AppScope.of(context);
    if (repo.now().difference(_lastAlert).inSeconds < 60) return;
    _lastAlert = repo.now();
    unawaited(repo.alertParent(tr('Security alert', 'سیکیورٹی الرٹ'), tr('Someone tried to leave the Child Space with a wrong PIN.', 'کسی نے غلط پن سے نکلنے کی کوشش کی۔')));
  }

  Future<void> _leave() async {
    if (!await askPin(context, PinStore(AppScope.of(context).uid), onWrong: _alert)) return;
    await ChildMode.leave();
    TtsService.instance.stop();
    widget.onExit();
  }

  Future<void> _unlock(Doc child, String buddy) async {
    final repo = AppScope.of(context);
    final saved = child['buddy'] as String? ?? '';
    if (saved.isNotEmpty && saved != buddy) {
      HapticFeedback.lightImpact();
      _say(tr('Let’s try another friend', 'کوئی اور دوست چنیں'));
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
    final urdu = LocalizationService.instance.isUrdu;
    ActivityResult.reset();
    final watch = Stopwatch()..start();
    try {
      // The child never waits for the server; a slow save finishes behind the game.
      unawaited(attempt(() => repo.registerVisit(_childId)));
      final game = gameOf(task);
      if (game != null) {
        await GamesRegistry.openGame(context, game, childId: _childId, isUrdu: urdu);
      } else {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LessonScreen(
              title: taskTitle(task),
              prompt: tr(task['prompt'] ?? '', ((task['promptUr'] ?? '') as String).orElse(task['prompt'] ?? '')).orElse(taskTitle(task)),
              tip: tr(task['tip'] ?? '', task['tipUr'] ?? ''),
              kind: task['interaction'] ?? 'practise',
              videoUrl: task['video'] ?? '',
              isUrdu: urdu,
            ),
          ),
        );
      }
      TtsService.instance.stop();
      // BR-14: leaving early records nothing.
      if (ActivityResult.completed) {
        await attempt(() => repo.completeTask(_childId, task['id'], seconds: watch.elapsed.inSeconds, struggles: ActivityResult.struggles), success: tr('You earned a star! ⭐', 'آپ کو ستارہ ملا! ⭐'));
      }
    } finally {
      _opening = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Live<List<Doc>>(repo.myChildren, (context, kids) {
        final child = kids.where((k) => k['id'] == _childId).firstOrNull;
        final bar = AppBar(
          automaticallyImplyLeading: false,
          toolbarHeight: 66,
          titleSpacing: 18,
          title: Row(children: [
            PersonAvatar(child?['name'] ?? '?', size: 38),
            const SizedBox(width: 12),
            Expanded(child: Text(child?['name'] ?? tr('Child Space', 'بچوں کی دنیا'), overflow: TextOverflow.ellipsis)),
          ]),
          actions: [
            if (kids.length > 1) IconButton(tooltip: tr('Switch profile', 'پروفائل بدلیں'), onPressed: () => _switch(kids), icon: const Icon(Icons.switch_account_outlined)),
            IconButton(tooltip: tr('اردو', 'English'), onPressed: LocalizationService.instance.toggleLanguage, icon: const Icon(Icons.translate_rounded)),
            IconButton(tooltip: tr('For parents', 'والدین کے لیے'), onPressed: _leave, icon: const Icon(Icons.lock_outline_rounded)),
            const SizedBox(width: 6),
          ],
        );
        if (child == null) {
          return Scaffold(appBar: bar, body: EmptyState(Icons.child_care_rounded, tr('This profile is not available', 'یہ پروفائل دستیاب نہیں'), message: tr('Ask a grown-up for help.', 'کسی بڑے سے مدد لیں۔')));
        }
        if (!_unlocked) return Scaffold(appBar: bar, body: _FriendPicker(first: (child['buddy'] ?? '') == '', onPick: (b) => _unlock(child, b)));
        return Live<List<Doc>>(id: _childId, () => repo.tasks(_childId), (context, all) {
          final todays = all.where((t) => t['date'] == repo.today).toList()..sort((a, b) => slots.indexOf(a['slot']).compareTo(slots.indexOf(b['slot'])));
          return Scaffold(
            appBar: bar,
            body: fadeTo(_tab == 0 ? _MyDay(tasks: todays, buddy: child['buddy'], onOpen: _open) : _Badges(child: child), _tab),
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(boxShadow: Brand.shadow(context)),
              child: NavigationBar(
                height: 80,
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: [
                  NavigationDestination(icon: const Text('🏠', style: TextStyle(fontSize: 26)), label: tr('My Day', 'میرا دن'), tooltip: ''),
                  NavigationDestination(icon: const Text('🏆', style: TextStyle(fontSize: 26)), label: tr('Badges', 'انعامات'), tooltip: ''),
                ],
              ),
            ),
          );
        });
      }),
    );
  }
}

/// Each child opens their own profile by tapping their secret friend (BR-12).
class _FriendPicker extends StatefulWidget {
  const _FriendPicker({required this.first, required this.onPick});
  final bool first;
  final ValueChanged<String> onPick;
  @override
  State<_FriendPicker> createState() => _FriendPickerState();
}

class _FriendPickerState extends State<_FriendPicker> {
  String get _text => widget.first ? tr('Pick your secret friend', 'اپنا خفیہ دوست چنیں') : tr('Who is your secret friend?', 'آپ کا خفیہ دوست کون ہے؟');

  @override
  void initState() {
    super.initState();
    _say(_text);
  }

  @override
  Widget build(BuildContext context) => PageBody(maxWidth: 480, children: [
        const SizedBox(height: 8),
        Text(_text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          children: [
            for (final b in buddies)
              Semantics(
                button: true,
                label: tr(_buddyNames[b]!.$1, _buddyNames[b]!.$2),
                child: Panel(margin: EdgeInsets.zero, radius: 30, padding: const EdgeInsets.all(12), onTap: () => widget.onPick(b), child: Center(child: FittedBox(child: Text(buddyIcons[b]!, style: const TextStyle(fontSize: 68))))),
              ),
          ],
        ),
      ]);
}

/// Today as a short, predictable list: what is first, what comes after, and a
/// star for each thing finished.
class _MyDay extends StatelessWidget {
  const _MyDay({required this.tasks, required this.buddy, required this.onOpen});
  final List<Doc> tasks;
  final String buddy;
  final ValueChanged<Doc> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = Progress(tasks);
    final todo = tasks.where((t) => t['status'] != 'done').toList();
    final t = Theme.of(context).textTheme;
    final still = MediaQuery.disableAnimationsOf(context);
    final white = Colors.white.withValues(alpha: .92);
    return PageBody(children: [
      HeroPanel(
        onTap: todo.isEmpty ? null : () => onOpen(todo.first),
        eyebrow: todo.isEmpty ? null : tr('First', 'پہلے'),
        title: tasks.isEmpty ? tr('Nothing for today', 'آج کچھ نہیں') : (todo.isEmpty ? tr('All done today!', 'آج سب مکمل!') : taskTitle(todo.first)),
        subtitle: todo.length > 1 ? '${tr('Then', 'پھر')}: ${taskTitle(todo[1])}' : null,
        trailing: Text(buddyIcons[buddy] ?? '😊', style: const TextStyle(fontSize: 58)).animate(onPlay: (c) => still ? c.stop() : c.repeat(reverse: true)).moveY(begin: -3, end: 3, duration: 1600.ms, curve: Curves.easeInOut),
        footer: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (tasks.isNotEmpty)
            Semantics(
              label: '${p.done} / ${p.total}',
              child: Wrap(spacing: 4, runSpacing: 4, children: [for (var i = 0; i < p.total; i++) Icon(i < p.done ? Icons.star_rounded : Icons.star_outline_rounded, color: i < p.done ? const Color(0xFFFFD27A) : white, size: 30)]),
            ),
          if (todo.isNotEmpty) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Brand.tealDeep, minimumSize: const Size(0, 60), textStyle: t.titleMedium),
              onPressed: () => onOpen(todo.first),
              icon: const Icon(Icons.play_arrow_rounded, size: 30),
              label: Text(tr('Start', 'شروع کریں')),
            ),
          ],
        ]),
      ),
      for (final slot in slots)
        if (tasks.any((t) => t['slot'] == slot)) ...[
          Section('${_slotIcons[slot]}  ${slotName(slot)}'),
          for (final task in tasks.where((t) => t['slot'] == slot)) _ActivityCard(task: task, onOpen: () => onOpen(task)),
        ],
    ]);
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.task, required this.onOpen});
  final Doc task;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) {
    final done = task['status'] == 'done';
    final game = GamesRegistry.getGameById(gameOf(task) ?? '');
    final cs = Theme.of(context).colorScheme;
    return Panel(
      onTap: onOpen,
      padding: const EdgeInsets.all(14),
      border: done ? Brand.leaf.withValues(alpha: .5) : null,
      child: Row(children: [
        IconTile(game?.icon ?? Icons.volunteer_activism_rounded, size: 60, color: game?.themeColor ?? Brand.violet),
        const SizedBox(width: 14),
        Expanded(child: Text(taskTitle(task), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18))),
        IconButton(tooltip: tr('Hear it', 'سنیں'), onPressed: () => _say(taskTitle(task)), icon: Icon(Icons.volume_up_rounded, color: cs.onSurfaceVariant)),
        done ? const Icon(Icons.star_rounded, size: 44, color: Brand.amber) : Icon(Icons.play_circle_fill_rounded, size: 46, color: cs.primary),
      ]),
    );
  }
}

/// Badges stay once earned, even after a missed day.
class _Badges extends StatelessWidget {
  const _Badges({required this.child});
  final Doc child;
  @override
  Widget build(BuildContext context) {
    final streak = currentStreak(child, AppScope.of(context).now()), best = bestStreak(child);
    final next = badges.where((b) => b.$1 > best).firstOrNull;
    return PageBody(children: [
      HeroPanel(
        eyebrow: tr('Days in a row', 'لگاتار دن'),
        title: '🔥 $streak',
        subtitle: next == null ? tr('You have every badge!', 'آپ کے پاس سب انعامات ہیں!') : tr('Next badge at ${next.$1} days', 'اگلا انعام ${next.$1} دن پر'),
        trailing: const Text('🏆', style: TextStyle(fontSize: 54)),
      ),
      for (final (need, en, ur) in badges)
        PanelRow(
          leading: Opacity(opacity: best >= need ? 1 : .35, child: const Text('🏅', style: TextStyle(fontSize: 40))),
          title: tr(en, ur),
          subtitle: '$need ${tr(need == 1 ? 'day' : 'days in a row', 'دن')}',
          trailing: best >= need ? Pill(tr('Earned', 'مل گیا'), tone: Tone.good, icon: Icons.check_rounded) : SizedBox(width: 74, child: ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: best / need, minHeight: 9))),
        ),
    ]);
  }
}
