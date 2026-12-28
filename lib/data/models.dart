import 'dart:math';
import '../core/constants/goal_catalog.dart';
import '../core/constants/home_practice.dart';
import '../screens/games/games_registry.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String key) => DateTime.tryParse(key) ?? DateTime(2000);

const slots = ['morning', 'afternoon', 'evening'];
const supportLevels = ['Mild', 'Moderate', 'Moderate to Severe', 'Severe'];

/// Levels that staff see counted as needing closer help.
const highSupport = {'Moderate to Severe', 'Severe'};
const buddies = ['rocket', 'star', 'lion', 'dolphin'];
const councils = ['AHPC', 'PMDC'];

/// Something a child can be asked to do: a game, a goal or a centre activity.
class Activity {
  const Activity({required this.ref, required this.type, required this.title, required this.titleUr, this.prompt = '', this.promptUr = '', this.tip = '', this.tipUr = '', this.interaction = 'practise', this.video = '', this.game, this.goalId, this.goalTitle = ''});
  final String ref;
  final String type; // game | goal | custom

  /// What the family sees and hears.
  final String title, titleUr, prompt, promptUr;

  /// Advice for the grown-up helping with the activity.
  final String tip, tipUr;
  final String interaction;
  final String video;

  /// The game that opens for this activity, if any.
  final String? game;
  final String? goalId;

  /// The therapist's wording of the goal. Never shown to the family.
  final String goalTitle;

  static List<Activity> games() => [
        for (final g in GamesRegistry.allGames)
          Activity(ref: g.id, game: g.id, type: 'game', title: g.titleEn, titleUr: g.titleUr, prompt: g.descriptionEn, promptUr: g.descriptionUr, interaction: 'touch')
      ];

  static Activity fromGoal(GoalDefinition g) {
    final game = g.gameId == null ? null : GamesRegistry.getGameById(g.gameId!);
    if (game != null) {
      return Activity(ref: g.id, goalId: g.id, goalTitle: g.titleEn, game: game.id, type: 'goal', title: game.titleEn, titleUr: game.titleUr, prompt: game.descriptionEn, promptUr: game.descriptionUr, interaction: 'touch');
    }
    final h = homePractice[g.id];
    return Activity(
      ref: g.id,
      goalId: g.id,
      goalTitle: g.titleEn,
      type: 'goal',
      title: h?.titleEn ?? 'Practise together',
      titleUr: h?.titleUr ?? 'مل کر مشق کریں',
      prompt: h?.promptEn ?? 'Let’s practise this with your grown-up.',
      promptUr: h?.promptUr ?? 'آئیں اپنے بڑے کے ساتھ مشق کریں۔',
      tip: h?.tipEn ?? '',
      tipUr: h?.tipUr ?? '',
      interaction: h?.kind ?? 'practise',
      video: GoalCatalog.defaultVideoForGoal(g.id),
    );
  }

  static Activity fromCentre(Map<String, dynamic> a) => Activity(
        ref: a['id'],
        type: 'custom',
        title: a['title'],
        titleUr: a['titleUr'] == '' ? a['title'] : a['titleUr'],
        prompt: a['instructions'],
        promptUr: a['instructionsUr'] == '' ? a['instructions'] : a['instructionsUr'],
      );
}

/// The game a saved task opens. Tasks saved before goals carried their game
/// are looked up from the goal.
String? gameOf(Map<String, dynamic> task) {
  final id = task['game'] ?? (task['goalId'] == null ? task['ref'] : GoalCatalog.gameForGoal(task['goalId']));
  return id == null ? null : GamesRegistry.getGameById(id)?.id;
}

/// Picked from the games list, as opposed to a goal that happens to use one.
bool isGameTask(Map<String, dynamic> task) => task['type'] == 'game' && task['goalId'] == null;

/// BR-04: what a child gets when the therapist has assigned nothing for today.
List<String> defaultGamesFor(String level) => switch (level) {
      'Severe' || 'Moderate to Severe' => ['pop_bubbles', 'wash_hands', 'breathing_flower'],
      'Mild' => ['pack_bag', 'wh_questions_story', 'abstract_reasoning'],
      _ => ['wash_hands', 'shape_tower', 'breathing_flower'],
    };

/// BR-07. Earned badges are kept: they follow the best streak, not today's.
const badges = [(1, 'First Spark', 'پہلی چمک'), (5, 'Streak Hero', 'مسلسل ہیرو'), (10, 'Routine Master', 'معمول کا ماہر'), (20, 'Super Legend', 'سپر لیجنڈ')];

/// BR-06, counted in calendar days on the phone's clock.
int nextStreak(int current, String? lastDay, DateTime now) {
  // The clock was moved back: neither reward nor punish.
  if (lastDay != null && lastDay.compareTo(dayKey(now)) > 0) return current;
  if (lastDay == dayKey(now)) return current < 1 ? 1 : current;
  if (lastDay == dayKey(DateTime(now.year, now.month, now.day - 1))) return current + 1;
  return 1;
}

/// What to show today: a streak with a missed day is already over.
int currentStreak(Map<String, dynamic> child, DateTime now) {
  final last = (child['lastDay'] ?? '') as String;
  final yesterday = dayKey(DateTime(now.year, now.month, now.day - 1));
  return last.compareTo(yesterday) >= 0 ? ((child['streak'] ?? 0) as num).toInt() : 0;
}

/// The longest streak so far, which is what badges depend on.
int bestStreak(Map<String, dynamic> child) => max(((child['bestStreak'] ?? 0) as num).toInt(), ((child['streak'] ?? 0) as num).toInt());

/// A run of whole days, both ends included, as saved day keys.
class Period {
  const Period(this.from, this.to);

  /// The last [days] days, or the same length [back] periods earlier. Zero
  /// days means everything up to today.
  factory Period.ago(DateTime now, int days, int back) => days == 0
      ? Period('', dayKey(now))
      : Period(dayKey(DateTime(now.year, now.month, now.day - days * (back + 1) + 1)), dayKey(DateTime(now.year, now.month, now.day - days * back)));
  final String from, to;

  List<Map<String, dynamic>> of(List<Map<String, dynamic>> tasks) => tasks.where((t) => '${t['date']}'.compareTo(from) >= 0 && '${t['date']}'.compareTo(to) <= 0).toList();

  /// What the chart shows: single days for a week, five-day steps for a month,
  /// and the last six months for everything.
  List<Period> bars(DateTime now) {
    if (from == '') return [for (var i = 5; i >= 0; i--) Period(dayKey(DateTime(now.year, now.month - i, 1)), dayKey(DateTime(now.year, now.month - i + 1, 0)))];
    final a = parseDay(from), z = parseDay(to);
    final days = DateTime.utc(z.year, z.month, z.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays + 1;
    final step = days <= 7 ? 1 : 5;
    return [for (var i = 0; i < days; i += step) Period(dayKey(DateTime(a.year, a.month, a.day + i)), dayKey(DateTime(a.year, a.month, a.day + i + step - 1)))];
  }
}

/// How many periods of [days] ago something was last completed, 0 for the
/// current one or when nothing has been.
int periodsSinceActivity(List<Map<String, dynamic>> tasks, DateTime now, int days) {
  final today = dayKey(now);
  final last = tasks.where((t) => t['status'] == 'done').map((t) => '${t['date']}').where((d) => d.compareTo(today) <= 0).fold('', (a, b) => a.compareTo(b) > 0 ? a : b);
  if (days == 0 || last == '') return 0;
  final d = parseDay(last);
  return DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(d.year, d.month, d.day)).inDays ~/ days;
}

class Progress {
  Progress(List<Map<String, dynamic>> tasks)
      : total = tasks.length,
        done = tasks.where((t) => t['status'] == 'done').length,
        seconds = tasks.fold(0, (s, t) => s + ((t['durationSec'] ?? 0) as num).toInt()),
        struggles = tasks.fold(0, (s, t) => s + ((t['struggles'] ?? 0) as num).toInt());
  final int total, done, seconds, struggles;
  double get ratio => total == 0 ? 0 : done / total;
  String get mood => done == 0 ? 'Sleepy' : (done == total ? 'Super Happy' : 'Cheerful');
}

/// What a therapist can say about one activity in a daily report.
const helpLevels = [('alone', 'On their own', 'خود کیا'), ('little', 'A little help', 'تھوڑی مدد'), ('lots', 'A lot of help', 'زیادہ مدد')];

const _ratings = [('good', 'Good', 'اچھا'), ('some', 'Sometimes', 'کبھی کبھی'), ('hard', 'Needs practice', 'مشق کی ضرورت')];

/// How the child was during the day: key, English, Urdu and the answers.
const observations = [
  ('mood', 'Mood', 'موڈ', [('happy', 'Happy', 'خوش'), ('calm', 'Calm', 'پرسکون'), ('tired', 'Tired', 'تھکا ہوا'), ('upset', 'Upset', 'پریشان')]),
  ('attention', 'Paying attention', 'توجہ', _ratings),
  ('communication', 'Communicating', 'بات چیت', _ratings),
  ('instructions', 'Following instructions', 'ہدایات پر عمل', _ratings),
];

/// One activity as it is written into a report. It is a copy, so a report that
/// was sent does not change when the task does. The therapist's own goal is
/// left out, because families read this.
Map<String, dynamic> reportActivity(Map<String, dynamic> task, {String help = '', String note = ''}) => {
      'task': task['id'],
      'title': task['title'] ?? '',
      'titleUr': task['titleUr'] ?? '',
      'game': gameOf(task) ?? '',
      'slot': task['slot'] ?? '',
      'done': task['status'] == 'done',
      'finishedAt': task['status'] == 'done' ? '${task['completedAt'] ?? ''}' : '',
      'seconds': ((task['durationSec'] ?? 0) as num).toInt(),
      'tries': ((task['struggles'] ?? 0) as num).toInt(),
      'help': help,
      'note': note.trim(),
    };

/// A day's tasks in the order they were meant to happen.
List<Map<String, dynamic>> tasksOn(List<Map<String, dynamic>> all, String day) =>
    all.where((t) => t['date'] == day).toList()..sort((a, b) => a['slot'] == b['slot'] ? '${a['completedAt'] ?? '~'}'.compareTo('${b['completedAt'] ?? '~'}') : slots.indexOf(a['slot']).compareTo(slots.indexOf(b['slot'])));
