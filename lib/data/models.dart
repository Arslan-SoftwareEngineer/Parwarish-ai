import 'dart:math';
import '../core/constants/goal_catalog.dart';
import '../core/constants/home_practice.dart';
import '../screens/games/games_registry.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String key) => DateTime.tryParse(key) ?? DateTime(2000);

const slots = ['morning', 'afternoon', 'evening'];
const supportLevels = ['Mild', 'Moderate', 'Severe'];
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
      'Severe' => ['pop_bubbles', 'wash_hands', 'breathing_flower'],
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
