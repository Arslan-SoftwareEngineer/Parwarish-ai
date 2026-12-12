import 'clinical_domains.dart';
import 'maurice_goals.dart';

/// One goal a therapist can plan for a child, from either source:
/// - the original `g_XX_YY` sub-goals of [ClinicalTaxonomy] (level 'core'), or
/// - the 224 `mt_` goals of the Maurice (1996) curriculum guides.
class GoalDefinition {
  final String id;
  final int domainId;

  /// 'core' (original taxonomy goal) | 'beginning' | 'intermediate' | 'advanced'
  final String level;
  final String bookArea;
  final String titleEn;
  final String titleUr;
  final String description;

  /// A `GamesRegistry` id, or null when no game is mapped to this goal.
  final String? gameId;

  /// 'touch_game' | 'voice' | 'camera' | 'breathe'
  final String interactionType;

  /// Child lesson template key, or null to build a lesson from the goal itself.
  final String? questKey;
  final String defaultVideoUrl;

  const GoalDefinition({
    required this.id,
    required this.domainId,
    required this.level,
    required this.bookArea,
    required this.titleEn,
    required this.titleUr,
    required this.description,
    required this.gameId,
    required this.interactionType,
    required this.questKey,
    required this.defaultVideoUrl,
  });

  bool get isMaurice => id.startsWith('mt_');

  /// Short level badge: B / I / A, or C for original taxonomy goals.
  String get levelBadge {
    switch (level) {
      case 'beginning':
        return 'B';
      case 'intermediate':
        return 'I';
      case 'advanced':
        return 'A';
      default:
        return 'C';
    }
  }
}

/// Single lookup over every goal (g_ and mt_ ids) with explicit
/// goal -> game / lesson / video maps. Nothing here guesses from keywords.
class GoalCatalog {
  GoalCatalog._();

  static const String _butterfly =
      'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4';
  static const String _bee =
      'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

  /// Explicit game per original taxonomy goal (null = no matching game).
  static const Map<String, String?> legacyGameMap = {
    'g_01_01': 'receptive_explorer',
    'g_01_02': 'receptive_explorer',
    'g_01_03': 'attending_name_eye',
    'g_01_04': 'receptive_explorer',
    'g_01_05': 'receptive_explorer',
    'g_01_06': 'wh_questions_story',
    'g_02_01': 'expressive_sentence_builder',
    'g_02_02': 'expressive_sentence_builder',
    'g_02_03': 'wh_questions_story',
    'g_02_04': 'expressive_sentence_builder',
    'g_02_05': 'expressive_sentence_builder',
    'g_02_06': 'abstract_reasoning',
    'g_03_01': 'social_turn_taking',
    'g_03_02': 'social_turn_taking',
    'g_03_03': 'social_turn_taking',
    'g_03_04': 'social_turn_taking',
    'g_04_01': 'attending_name_eye',
    'g_04_02': 'attending_name_eye',
    'g_04_03': 'attending_name_eye',
    'g_05_01': 'block_pattern_imitation',
    'g_05_02': 'block_pattern_imitation',
    'g_05_03': 'block_pattern_imitation',
    'g_05_04': 'block_pattern_imitation',
    'g_06_01': 'receptive_explorer',
    'g_06_02': null,
    'g_06_03': null,
    'g_06_04': 'abstract_reasoning',
    'g_07_01': 'breathing_flower',
    'g_07_02': 'breathing_flower',
    'g_07_03': 'pop_bubbles',
    'g_08_01': 'wash_hands',
    'g_08_02': 'brush_teeth',
    'g_08_03': 'wash_hands',
    'g_09_01': 'getting_dressed_fasteners',
    'g_09_02': 'getting_dressed_fasteners',
    'g_09_03': 'getting_dressed_fasteners',
    'g_09_04': 'getting_dressed_fasteners',
    'g_10_01': null,
    'g_10_02': null,
    'g_11_01': null,
    'g_11_02': null,
    'g_11_03': 'breathing_flower',
    'g_12_01': null,
    'g_12_02': null,
    'g_12_03': 'shadow_match',
    'g_13_01': null,
    'g_13_02': null,
    'g_14_01': 'pack_bag',
    'g_14_02': 'toy_chest_cleanup',
    'g_15_01': null,
    'g_15_02': null,
    'g_16_01': 'laundry_sort',
    'g_16_02': 'shape_tower',
    'g_16_03': 'pre_academic_match',
    'g_17_01': 'fruit_merge',
    'g_17_02': 'build_vehicle',
    'g_17_03': 'pre_academic_match',
    'g_18_01': 'shadow_match',
    'g_18_02': 'shadow_match',
    'g_18_03': 'abstract_reasoning',
    'g_19_01': null,
    'g_19_02': 'breathing_flower',
    'g_20_01': 'expressive_sentence_builder',
    'g_20_02': 'expressive_sentence_builder',
    'g_21_01': null,
    'g_21_02': 'breathing_flower',
    'g_22_01': null,
    'g_22_02': null,
  };

  /// Explicit child lesson template per original taxonomy goal.
  /// Goals not listed get a lesson built from their own title.
  static const Map<String, String> legacyQuestMap = {
    'g_06_01': 'emotions_mirror',
    'g_06_02': 'emotions_mirror',
    'g_06_03': 'emotions_mirror',
    'g_06_04': 'emotions_mirror',
    'g_07_01': 'calm_down',
    'g_07_02': 'calm_down',
    'g_07_03': 'calm_down',
    'g_08_01': 'wash_hands',
    'g_08_03': 'wash_hands',
    'g_09_01': 'tie_shoes',
    'g_09_02': 'dress_up',
    'g_09_03': 'dress_up',
    'g_09_04': 'dress_up',
    'g_10_01': 'toilet_routine',
    'g_10_02': 'toilet_routine',
    'g_11_01': 'eating_routine',
    'g_11_02': 'eating_routine',
    'g_11_03': 'calm_down',
    'g_14_01': 'pack_bag',
    'g_19_02': 'calm_down',
  };

  /// Sample clip used by each lesson template (kept from the original app).
  static const Map<String, String> questVideoMap = {
    'wash_hands': _butterfly,
    'calm_down': _bee,
    'emotions_mirror': _bee,
    'tie_shoes': _butterfly,
    'pack_bag': _butterfly,
    'toilet_routine': _butterfly,
    'dress_up': _bee,
    'eating_routine': _butterfly,
  };

  static List<GoalDefinition>? _all;
  static Map<String, GoalDefinition>? _byId;

  static List<GoalDefinition> get all {
    if (_all != null) return _all!;
    final list = <GoalDefinition>[];
    for (final d in ClinicalTaxonomy.domains) {
      for (final g in d.subGoals) {
        final quest = legacyQuestMap[g.goalId];
        list.add(GoalDefinition(
          id: g.goalId,
          domainId: d.id,
          level: 'core',
          bookArea: d.category,
          titleEn: g.title,
          titleUr: g.title,
          description: g.description,
          gameId: legacyGameMap[g.goalId],
          interactionType: g.interactionType,
          questKey: quest,
          defaultVideoUrl: questVideoMap[quest] ?? _butterfly,
        ));
      }
    }
    for (final m in MauriceGoals.all) {
      list.add(GoalDefinition(
        id: m.id,
        domainId: m.domainId,
        level: m.level,
        bookArea: m.bookArea,
        titleEn: m.titleEn,
        titleUr: m.titleUr,
        description: m.bookArea,
        gameId: m.gameId,
        interactionType: m.interactionType,
        questKey: m.questKey,
        defaultVideoUrl: m.questKey != null
            ? (questVideoMap[m.questKey] ?? m.defaultVideoUrl)
            : m.defaultVideoUrl,
      ));
    }
    _all = List.unmodifiable(list);
    return _all!;
  }

  static Map<String, GoalDefinition> get _index =>
      _byId ??= {for (final g in all) g.id: g};

  static GoalDefinition? goalById(String id) => _index[id];

  /// Original taxonomy sub-goals first, then Maurice goals (B, I, A order).
  static List<GoalDefinition> goalsForDomain(int domainId) =>
      all.where((g) => g.domainId == domainId).toList();

  static String? gameForGoal(String id) => _index[id]?.gameId;

  static String? questKeyForGoal(String id) => _index[id]?.questKey;

  /// Built-in video for a goal; admin overrides live in Firestore
  /// (`goal_content/{goalId}`) and are applied by ClinicalService.videoForGoal.
  static String defaultVideoForGoal(String id) =>
      _index[id]?.defaultVideoUrl ?? _butterfly;
}
