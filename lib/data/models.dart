import '../core/constants/goal_catalog.dart';
import '../screens/games/games_registry.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String key) => DateTime.tryParse(key) ?? DateTime(2000);

const slots = ['morning', 'afternoon', 'evening'];
const supportLevels = ['Mild', 'Moderate', 'Severe'];
const buddies = ['rocket', 'star', 'lion', 'dolphin'];
const councils = ['AHPC', 'PMDC'];

/// Something a child can be asked to do: a game, a guided lesson or a goal.
class Activity {
  const Activity({required this.ref, required this.type, required this.title, required this.titleUr, this.prompt = '', this.promptUr = '', this.interaction = 'voice', this.video = '', this.goalId});
  final String ref;
  final String type; // game | lesson | custom
  final String title;
  final String titleUr;
  final String prompt;
  final String promptUr;
  final String interaction;
  final String video;
  final String? goalId;

  static List<Activity> games() => [
        for (final g in GamesRegistry.allGames)
          Activity(ref: g.id, type: 'game', title: g.titleEn, titleUr: g.titleUr, prompt: g.descriptionEn, promptUr: g.descriptionUr, interaction: 'touch')
      ];

  static Activity fromGoal(GoalDefinition g) => Activity(
        ref: g.id,
        goalId: g.id,
        type: g.gameId != null ? 'game' : 'lesson',
        title: g.titleEn,
        titleUr: g.titleUr,
        prompt: g.description,
        promptUr: g.titleUr,
        interaction: g.interactionType,
        video: GoalCatalog.defaultVideoForGoal(g.id),
      );
}

/// BR-04: what a child gets when the therapist has assigned nothing for today.
List<String> defaultGamesFor(String level) => switch (level) {
      'Severe' => ['pop_bubbles', 'wash_hands', 'breathing_flower'],
      'Mild' => ['pack_bag', 'wh_questions_story', 'abstract_reasoning'],
      _ => ['wash_hands', 'shape_tower', 'breathing_flower'],
    };

/// BR-07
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
