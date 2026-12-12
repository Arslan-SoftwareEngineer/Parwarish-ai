import 'package:flutter/material.dart';
import '../../core/constants/curriculum_guide.dart';
import '../../services/goal_session_context.dart';
import 'adl/wash_hands_game.dart';
import 'adl/pack_bag_game.dart';
import 'adl/brush_teeth_game.dart';
import 'adl/getting_dressed_fasteners_game.dart';
import 'sorting/toy_chest_cleanup_game.dart';
import 'sorting/laundry_sort_game.dart';
import 'sorting/shape_tower_game.dart';
import 'sorting/fruit_merge_game.dart';
import 'calming/pop_bubbles_game.dart';
import 'calming/breathing_flower_game.dart';
import 'calming/build_vehicle_game.dart';
import 'calming/shadow_match_game.dart';
import 'language/receptive_explorer_game.dart';
import 'language/expressive_sentence_builder_game.dart';
import 'language/wh_questions_story_game.dart';
import 'language/abstract_reasoning_game.dart';
import 'behavioral/attending_name_eye_game.dart';
import 'behavioral/block_pattern_imitation_game.dart';
import 'behavioral/social_turn_taking_game.dart';
import 'academic/pre_academic_match_game.dart';

export 'adl/wash_hands_game.dart';
export 'adl/pack_bag_game.dart';
export 'adl/brush_teeth_game.dart';
export 'adl/getting_dressed_fasteners_game.dart';
export 'sorting/toy_chest_cleanup_game.dart';
export 'sorting/laundry_sort_game.dart';
export 'sorting/shape_tower_game.dart';
export 'sorting/fruit_merge_game.dart';
export 'calming/pop_bubbles_game.dart';
export 'calming/breathing_flower_game.dart';
export 'calming/build_vehicle_game.dart';
export 'calming/shadow_match_game.dart';
export 'language/receptive_explorer_game.dart';
export 'language/expressive_sentence_builder_game.dart';
export 'language/wh_questions_story_game.dart';
export 'language/abstract_reasoning_game.dart';
export 'behavioral/attending_name_eye_game.dart';
export 'behavioral/block_pattern_imitation_game.dart';
export 'behavioral/social_turn_taking_game.dart';
export 'academic/pre_academic_match_game.dart';

class GameMetadata {
  final String id;
  final String titleEn;
  final String titleUr;
  final String descriptionEn;
  final String descriptionUr;
  final IconData icon;
  final Color themeColor;
  final String category; // Legacy bucket: 'adl', 'sorting', 'calming', 'language', 'behavioral', 'academic'
  final SkillPillar skillPillar;
  final SkillCategory skillCategory;
  final CurriculumLevel curriculumLevel;
  final List<String> curriculumHighlights;
  final Widget Function(BuildContext context, {String? childId, bool? isUrdu}) builder;

  const GameMetadata({
    required this.id,
    required this.titleEn,
    required this.titleUr,
    required this.descriptionEn,
    required this.descriptionUr,
    required this.icon,
    required this.themeColor,
    required this.category,
    required this.skillPillar,
    required this.skillCategory,
    this.curriculumLevel = CurriculumLevel.intermediate,
    this.curriculumHighlights = const [],
    required this.builder,
  });

  SkillCategoryInfo get skillCategoryInfo =>
      CurriculumGuideData.infoFor(skillCategory);
}

class GamesRegistry {
  GamesRegistry._();

  static final List<GameMetadata> allGames = [
    // =========================================================================
    // LANGUAGE SKILLS — RECEPTIVE, EXPRESSIVE, & ABSTRACT LANGUAGE
    // =========================================================================
    GameMetadata(
      id: 'receptive_explorer',
      titleEn: 'Room & Helper Finder',
      titleUr: 'کمرے، مددگار اور الفاظ',
      descriptionEn: 'Identify rooms, helpers, object functions, prepositions & what does not belong!',
      descriptionUr: 'کمرے، مددگار، چیزوں کے کام، اوپر نیچے اور الگ چیز پہچانیں!',
      icon: Icons.hearing_rounded,
      themeColor: const Color(0xFF2563EB),
      category: 'language',
      skillPillar: SkillPillar.language,
      skillCategory: SkillCategory.receptiveLanguage,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const [
        'Identifies rooms & places',
        'Object functions & attributes',
        'Community helpers',
        'Prepositions & exclusion',
      ],
      builder: (context, {childId, isUrdu}) => ReceptiveExplorerGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'expressive_sentence_builder',
      titleEn: 'Sentence & Request Studio',
      titleUr: 'جملے بنائیں اور بولیں',
      descriptionEn: 'Build "I want...", "I see...", pronouns, functions, and honest "I don\'t know"!',
      descriptionUr: 'آسان جملے، پسند کی چیز مانگنا اور انجان چیز پر ایمانداری سیکھیں!',
      icon: Icons.record_voice_over_rounded,
      themeColor: const Color(0xFF7C3AED),
      category: 'language',
      skillPillar: SkillPillar.language,
      skillCategory: SkillCategory.expressiveLanguage,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const [
        'Requests in a sentence',
        'Simple sentences & pronouns',
        'Labels object functions',
        'States "I don\'t know"',
      ],
      builder: (context, {childId, isUrdu}) => ExpressiveSentenceBuilderGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'wh_questions_story',
      titleEn: 'Story & Wh-Quest',
      titleUr: 'کہانی اور سوالات',
      descriptionEn: 'Order 3-step picture stories and answer Who, Where, When & Which questions!',
      descriptionUr: 'کہانی کے کارڈز ترتیب سے لگائیں اور کون، کہاں، کب کے جواب دیں!',
      icon: Icons.auto_stories_rounded,
      themeColor: const Color(0xFF0284C7),
      category: 'language',
      skillPillar: SkillPillar.language,
      skillCategory: SkillCategory.receptiveLanguage,
      curriculumLevel: CurriculumLevel.advanced,
      curriculumHighlights: const [
        'Places sequence cards in order',
        'Answers Who/Where/When/Which',
        'Story comprehension & retell',
      ],
      builder: (context, {childId, isUrdu}) => WhQuestionsStoryGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'abstract_reasoning',
      titleEn: 'Why, If & Detective',
      titleUr: 'کیوں اور اگر؟ جاسوس',
      descriptionEn: 'Solve Why & If puzzles, spot silly picture mistakes & understand feelings!',
      descriptionUr: 'کیوں اور اگر کے سوالات حل کریں اور تصویر میں عجیب بات پہچانیں!',
      icon: Icons.psychology_rounded,
      themeColor: const Color(0xFFEC4899),
      category: 'language',
      skillPillar: SkillPillar.language,
      skillCategory: SkillCategory.abstractLanguage,
      curriculumLevel: CurriculumLevel.advanced,
      curriculumHighlights: const [
        'Answers Why & If questions',
        'Describes picture irregularities',
        'Perspective taking & predictions',
        'Logical sentence completions',
      ],
      builder: (context, {childId, isUrdu}) => AbstractReasoningGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),

    // =========================================================================
    // BEHAVIORAL SKILLS — ATTENDING, IMITATION, SOCIAL & SCHOOL READINESS
    // =========================================================================
    GameMetadata(
      id: 'attending_name_eye',
      titleEn: 'Look & Listen Hero',
      titleUr: 'توجہ اور سننے کا ہیرو',
      descriptionEn: 'Practice eye focus on name call, giving 2 objects & 2-to-3 step instructions!',
      descriptionUr: 'نام پکارنے پر توجہ دیں اور دو یا تین مراحل کی ہدایات مکمل کریں!',
      icon: Icons.visibility_rounded,
      themeColor: const Color(0xFF0284C7),
      category: 'behavioral',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.attendingImitation,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const [
        '5s eye contact on name call',
        'Asks "What?" when called',
        'Gives two objects',
        'Follows 2- & 3-step instructions',
      ],
      builder: (context, {childId, isUrdu}) => AttendingNameEyeGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'block_pattern_imitation',
      titleEn: 'Copy the Block Builder',
      titleUr: 'بلاکس اور حرکات کی نقل',
      descriptionEn: 'Copy 1-to-4 block grid models and imitate actions paired with fun sounds!',
      descriptionUr: 'ماڈل دیکھ کر بلاکس کا ڈیزائن بنائیں اور آواز کے ساتھ حرکات نقل کریں!',
      icon: Icons.grid_view_rounded,
      themeColor: const Color(0xFF0EA5E9),
      category: 'behavioral',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.attendingImitation,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const [
        'Imitates block patterns (1-4)',
        'Imitates sequenced motor actions',
        'Imitates actions with sounds',
      ],
      builder: (context, {childId, isUrdu}) => BlockPatternImitationGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'social_turn_taking',
      titleEn: 'Play Together Board',
      titleUr: 'مل کر کھیلیں اور باری لیں',
      descriptionEn: 'Wait your turn in a board game, raise your hand, offer help & chat kindly!',
      descriptionUr: 'بورڈ گیم میں باری کا انتظار کریں، ہاتھ کھڑا کریں اور دوست کی مدد کریں!',
      icon: Icons.groups_rounded,
      themeColor: const Color(0xFF8B5CF6),
      category: 'behavioral',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.socialReadiness,
      curriculumLevel: CurriculumLevel.advanced,
      curriculumHighlights: const [
        'Plays board game & waits turn',
        'Raises hand to answer',
        'Offers assistance & reciprocates',
      ],
      builder: (context, {childId, isUrdu}) => SocialTurnTakingGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),

    // =========================================================================
    // PRE-ACADEMIC & ACADEMIC SKILLS
    // =========================================================================
    GameMetadata(
      id: 'pre_academic_match',
      titleEn: 'Letters, Numbers & Words',
      titleUr: 'حروف، گنتی اور الفاظ',
      descriptionEn: 'Count quantities, match A↔a letters, complete patterns, rhyme & add numbers!',
      descriptionUr: 'گنتی، بڑے چھوٹے حروف، پیٹرن، ہم قافیہ الفاظ اور جمع سیکھیں!',
      icon: Icons.school_rounded,
      themeColor: const Color(0xFFF59E0B),
      category: 'academic',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.preAcademic,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const [
        'Matches number to quantity',
        'More & less, Uppercase ↔ lowercase',
        'Completes patterns & rhymes',
        'Single-digit addition',
      ],
      builder: (context, {childId, isUrdu}) => PreAcademicMatchGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),

    // =========================================================================
    // SELF-HELP & DAILY LIVING SKILLS (ADL)
    // =========================================================================
    GameMetadata(
      id: 'getting_dressed_fasteners',
      titleEn: 'Dress Up & Fasteners Pro',
      titleUr: 'کپڑے پہنیں اور بٹن لگائیں',
      descriptionEn: 'Put on socks, pants, shirt, coat & shoes in order, plus buttons, zip & snaps!',
      descriptionUr: 'ترتیب سے کپڑے پہنیں اور بٹن، زپ اور اسنیپ بند کریں!',
      icon: Icons.checkroom_rounded,
      themeColor: const Color(0xFF10B981),
      category: 'self_help',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.selfHelpSensory,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const [
        'Puts on socks, pants, shirt, coat, shoes',
        'Fastens buttons, zippers & snaps',
      ],
      builder: (context, {childId, isUrdu}) => GettingDressedFastenersGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'wash_hands',
      titleEn: 'Wash Hands Routine',
      titleUr: 'ہاتھ دھونے کی روٹین',
      descriptionEn: 'Soap, scrub, rinse and dry hands in a 2.5D interactive sink!',
      descriptionUr: 'صابن لگائیں، رگڑیں اور تولیہ سے خشک کریں!',
      icon: Icons.clean_hands_rounded,
      themeColor: const Color(0xFF3B82F6),
      category: 'adl',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.selfHelpSensory,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Washes hands 4-step routine'],
      builder: (context, {childId, isUrdu}) => WashHandsGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'pack_bag',
      titleEn: 'Pack Backpack Routine',
      titleUr: 'سکول بیگ پیک کرنا',
      descriptionEn: 'Sort essential school supplies and zip up your backpack!',
      descriptionUr: 'سکول کا سامان درست طریقے سے بیگ میں پیک کریں!',
      icon: Icons.backpack_rounded,
      themeColor: const Color(0xFFF59E0B),
      category: 'adl',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.selfHelpSensory,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['School readiness organization', 'Zippers'],
      builder: (context, {childId, isUrdu}) => PackBagGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'brush_teeth',
      titleEn: 'Brush Teeth Routine',
      titleUr: 'دانت صاف کرنا',
      descriptionEn: 'Scrub teeth quadrants clean until every tooth sparkles bright!',
      descriptionUr: 'ٹوتھ برش سے دانتوں کو موتیوں کی طرح چمکائیں!',
      icon: Icons.sentiment_very_satisfied_rounded,
      themeColor: const Color(0xFF10B981),
      category: 'adl',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.selfHelpSensory,
      curriculumLevel: CurriculumLevel.advanced,
      curriculumHighlights: const ['Brushes teeth'],
      builder: (context, {childId, isUrdu}) => BrushTeethGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),

    // =========================================================================
    // COGNITIVE SORTING, MATCHING & SENSORY REGULATION
    // =========================================================================
    GameMetadata(
      id: 'toy_chest_cleanup',
      titleEn: 'Toy Chest Cleanup',
      titleUr: 'کمرے کی صفائی',
      descriptionEn: 'Sort toys, books, and clothes into their proper storage bins!',
      descriptionUr: 'کھلونے، کتابیں اور کپڑے ان کی صحیح جگہوں پر رکھیں!',
      icon: Icons.cleaning_services_rounded,
      themeColor: const Color(0xFFF59E0B),
      category: 'sorting',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.preAcademic,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Matches items from the same category'],
      builder: (context, {childId, isUrdu}) => ToyChestCleanupGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'laundry_sort',
      titleEn: 'Laundry Sort',
      titleUr: 'کپڑے چھانٹنا',
      descriptionEn: 'Swipe shirts to the blue basket and socks to the green basket!',
      descriptionUr: 'شرٹس نیلے باکس میں اور جرابیں سبز باکس میں ڈالیں!',
      icon: Icons.local_laundry_service_rounded,
      themeColor: const Color(0xFF0284C7),
      category: 'sorting',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.preAcademic,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Identifies categories & sorting'],
      builder: (context, {childId, isUrdu}) => LaundrySortGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'shape_tower',
      titleEn: 'Shape Tower',
      titleUr: 'شکلوں کا ٹاور',
      descriptionEn: 'Stack colorful rings onto the peg from largest to smallest!',
      descriptionUr: 'چھلوں کو بڑے سے چھوٹے کی ترتیب میں کھمبے پر سجائیں!',
      icon: Icons.layers_rounded,
      themeColor: const Color(0xFF8B5CF6),
      category: 'sorting',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.preAcademic,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Size seriation & attribute sorting'],
      builder: (context, {childId, isUrdu}) => ShapeTowerGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'fruit_merge',
      titleEn: 'Fruit Merge',
      titleUr: 'پھلوں کا ملاپ',
      descriptionEn: 'Drag identical fruits together to merge them into bigger fruit!',
      descriptionUr: 'ایک جیسے پھل ملا کر نیا مزیدار پھل بنائیں!',
      icon: Icons.auto_fix_high_rounded,
      themeColor: const Color(0xFFEA580C),
      category: 'sorting',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.preAcademic,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Identifies identical items & synthesis'],
      builder: (context, {childId, isUrdu}) => FruitMergeGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'pop_bubbles',
      titleEn: 'Pop Bubbles',
      titleUr: 'پاپ بلبلے',
      descriptionEn: 'Pop floating ocean bubbles with gentle musical chimes!',
      descriptionUr: 'خوبصورت بلبلے پھوڑیں اور سریلی آوازیں سنیں!',
      icon: Icons.bubble_chart_rounded,
      themeColor: const Color(0xFF06B6D4),
      category: 'calming',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.selfHelpSensory,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Visual tracking & gentle touch tolerance'],
      builder: (context, {childId, isUrdu}) => PopBubblesGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'breathing_flower',
      titleEn: 'Breathing Flower',
      titleUr: 'کھلتا پھول',
      descriptionEn: 'Follow the blooming lotus flower to breathe calmly and deeply!',
      descriptionUr: 'پھول کے ساتھ لمبی اور پرسکون سانس لیں اور چھوڑیں!',
      icon: Icons.spa_rounded,
      themeColor: const Color(0xFF10B981),
      category: 'calming',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.selfHelpSensory,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Sensory regulation & calm pacing'],
      builder: (context, {childId, isUrdu}) => BreathingFlowerGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'build_vehicle',
      titleEn: 'Build a Vehicle',
      titleUr: 'گاڑی بنائیں',
      descriptionEn: 'Assemble vehicle parts on the blueprint and drive away!',
      descriptionUr: 'گاڑی کے حصے جوڑیں اور گاڑی چلائیں!',
      icon: Icons.directions_car_rounded,
      themeColor: const Color(0xFF3B82F6),
      category: 'calming',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.attendingImitation,
      curriculumLevel: CurriculumLevel.intermediate,
      curriculumHighlights: const ['Sequenced actions with objects'],
      builder: (context, {childId, isUrdu}) => BuildVehicleGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
    GameMetadata(
      id: 'shadow_match',
      titleEn: 'Shadow Match',
      titleUr: 'سائے کی پہچان',
      descriptionEn: 'Match everyday objects with their mysterious shadow silhouettes!',
      descriptionUr: 'چیزوں کو ان کے اصل سائے کے ساتھ ملائیں!',
      icon: Icons.auto_awesome_rounded,
      themeColor: const Color(0xFF8B5CF6),
      category: 'calming',
      skillPillar: SkillPillar.behavioral,
      skillCategory: SkillCategory.preAcademic,
      curriculumLevel: CurriculumLevel.advanced,
      curriculumHighlights: const ['Names object when only part/silhouette is visible'],
      builder: (context, {childId, isUrdu}) => ShadowMatchGame(
        childId: childId,
        isUrdu: isUrdu,
      ),
    ),
  ];

  static GameMetadata? getGameById(String gameId) {
    try {
      return allGames.firstWhere((game) => game.id == gameId);
    } catch (_) {
      return null;
    }
  }

  static List<GameMetadata> getGamesByPillar(SkillPillar pillar) =>
      allGames.where((g) => g.skillPillar == pillar).toList();

  static List<GameMetadata> getGamesBySkillCategory(SkillCategory category) =>
      allGames.where((g) => g.skillCategory == category).toList();

  static Future<bool?> openGame(
    BuildContext context,
    String gameId, {
    String? childId,
    bool? isUrdu,
    String? goalId,
    int? domainId,
  }) async {
    final game = getGameById(gameId);
    if (game == null) return false;

    // Tag activity logs written by the game with the goal it was opened for.
    if (goalId != null) {
      GoalSessionContext.set(goalId: goalId, domainId: domainId ?? 0);
    }
    try {
      return await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          settings: RouteSettings(
            name: 'game/$gameId',
            arguments: {'goal_id': goalId, 'domain_id': domainId},
          ),
          builder: (ctx) => game.builder(ctx, childId: childId, isUrdu: isUrdu),
        ),
      );
    } finally {
      if (goalId != null) GoalSessionContext.clear();
    }
  }
}
