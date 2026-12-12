import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parwarish_ai/core/constants/clinical_domains.dart';
import 'package:parwarish_ai/core/constants/curriculum_guide.dart';
import 'package:parwarish_ai/models/child_model.dart';
import 'package:parwarish_ai/models/daily_session_model.dart';
import 'package:parwarish_ai/screens/child/child_dashboard.dart';
import 'package:parwarish_ai/screens/games/games_registry.dart';
import 'package:parwarish_ai/screens/therapist/therapist_portal_screen.dart';
import 'package:parwarish_ai/services/auth_service.dart';
import 'package:parwarish_ai/services/clinical_service.dart';
import 'package:parwarish_ai/services/localization_service.dart';
import 'package:parwarish_ai/widgets/celebration_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'active_child_id': 'child_test_curriculum',
      'user_role': 'therapist',
      'current_user_email': 'dr_ayesha@parwarish.ai',
    });
    await LocalizationService.instance.init();
    await AuthService.instance.init();
    ClinicalService.instance.init();
  });

  group('1. Maurice Curriculum Guide & Skill Categorization', () {
    test('All Intermediate & Advanced curriculum items map to valid domains & games', () {
      expect(CurriculumGuideData.byLevel(CurriculumLevel.intermediate).length, equals(83));
      expect(CurriculumGuideData.byLevel(CurriculumLevel.advanced).length, equals(85));

      for (final item in CurriculumGuideData.allItems) {
        expect(ClinicalTaxonomy.getDomainById(item.mappedDomainId), isNotNull,
            reason: '${item.id} must map to a valid domain');
        expect(GamesRegistry.getGameById(item.mappedGameId), isNotNull,
            reason: '${item.id} must map to a valid game (${item.mappedGameId})');
        expect(item.titleEn.isNotEmpty, isTrue);
        expect(item.titleUr.isNotEmpty, isTrue);
      }
    });

    test('GamesRegistry categorizes all 20 games across Language & Behavioral pillars', () {
      expect(GamesRegistry.allGames.length, equals(20));

      final languageGames = GamesRegistry.getGamesByPillar(SkillPillar.language);
      final behavioralGames = GamesRegistry.getGamesByPillar(SkillPillar.behavioral);
      expect(languageGames.length, equals(4));
      expect(behavioralGames.length, equals(16));

      for (final cat in SkillCategory.values) {
        expect(GamesRegistry.getGamesBySkillCategory(cat).isNotEmpty, isTrue,
            reason: 'Category $cat should have at least 1 game');
      }
    });
  });

  group('2. Language Skills Curriculum Games', () {
    testWidgets('ReceptiveExplorerGame plays through all 6 rounds with gentle hint and celebrates',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: ReceptiveExplorerGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      // Gentle hint on wrong choice
      await tester.tap(find.byKey(const Key('receptive_option_bedroom')));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Look for the stove and cooking pot!'), findsOneWidget);

      // Complete all 6 rounds
      for (final key in [
        'receptive_option_kitchen',
        'receptive_option_scissors',
        'receptive_option_doctor',
        'receptive_option_under',
        'receptive_option_shoe',
        'receptive_option_sun',
      ]) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 600));
      }

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });

    testWidgets('ExpressiveSentenceBuilderGame builds 5 curriculum sentences and celebrates',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: ExpressiveSentenceBuilderGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      final sentences = [
        ['I', 'want', 'ball'],
        ['I', 'see', 'cat'],
        ['I', 'write', 'with pencil'],
        ['She', 'is', 'reading'],
        ['I', "don't", 'know'],
      ];

      for (final words in sentences) {
        for (final w in words) {
          final key = Key('sentence_word_${w.replaceAll(' ', '_')}');
          await tester.ensureVisible(find.byKey(key));
          await tester.tap(find.byKey(key));
          await tester.pump(const Duration(milliseconds: 200));
        }
        await tester.pump(const Duration(milliseconds: 1000));
      }

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });

    testWidgets('WhQuestionsStoryGame orders sequence cards, answers Wh-questions, and celebrates',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: WhQuestionsStoryGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      for (final key in ['story_seq_first', 'story_seq_next', 'story_seq_last']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 800));

      for (final key in ['wh_choice_sara', 'wh_choice_ocean', 'wh_choice_night', 'wh_choice_car']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 600));
      }

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });

    testWidgets('AbstractReasoningGame solves Why/If/Irregularities/Perspective/Logic and celebrates',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: AbstractReasoningGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      for (final key in [
        'abstract_opt_stay_dry',
        'abstract_opt_wash',
        'abstract_opt_fish_bike',
        'abstract_opt_sad',
        'abstract_opt_cold',
      ]) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 600));
      }

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });
  });

  group('3. Behavioral, Imitation, Social, Academic & Self-Help Games', () {
    testWidgets('AttendingNameEyeGame completes eye-focus + multi-step instructions',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: AttendingNameEyeGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      for (int i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('attending_eye_target')));
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.byKey(const Key('attending_what_btn')));
      await tester.pump(const Duration(milliseconds: 800));

      // Stage 1: Give Two Objects
      for (final key in ['attending_target_ball', 'attending_target_apple']) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 800));

      // Stage 2: 2-step
      for (final key in ['attending_target_star', 'attending_target_bell']) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 800));

      // Stage 3: 3-step
      for (final key in [
        'attending_target_apple',
        'attending_target_star',
        'attending_target_ball',
      ]) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 800));

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });

    testWidgets('BlockPatternImitationGame copies 1-to-4 block grids & action-sounds',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: BlockPatternImitationGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      // Round 1: 1-block (blue at cell 0)
      await tester.tap(find.byKey(const Key('block_color_0')));
      await tester.tap(find.byKey(const Key('block_cell_0')));
      await tester.pump(const Duration(milliseconds: 800));

      // Round 2: 2-block (amber at 0, blue at 2)
      await tester.tap(find.byKey(const Key('block_color_1')));
      await tester.tap(find.byKey(const Key('block_cell_0')));
      await tester.tap(find.byKey(const Key('block_color_0')));
      await tester.tap(find.byKey(const Key('block_cell_2')));
      await tester.pump(const Duration(milliseconds: 800));

      // Round 3: 3-block (green 0, pink 1, blue 2)
      await tester.tap(find.byKey(const Key('block_color_2')));
      await tester.tap(find.byKey(const Key('block_cell_0')));
      await tester.tap(find.byKey(const Key('block_color_3')));
      await tester.tap(find.byKey(const Key('block_cell_1')));
      await tester.tap(find.byKey(const Key('block_color_0')));
      await tester.tap(find.byKey(const Key('block_cell_2')));
      await tester.pump(const Duration(milliseconds: 800));

      // Round 4: 4-block (blue 0, amber 1, green 2, pink 3)
      await tester.tap(find.byKey(const Key('block_color_0')));
      await tester.tap(find.byKey(const Key('block_cell_0')));
      await tester.tap(find.byKey(const Key('block_color_1')));
      await tester.tap(find.byKey(const Key('block_cell_1')));
      await tester.tap(find.byKey(const Key('block_color_2')));
      await tester.tap(find.byKey(const Key('block_cell_2')));
      await tester.tap(find.byKey(const Key('block_color_3')));
      await tester.tap(find.byKey(const Key('block_cell_3')));
      await tester.pump(const Duration(milliseconds: 800));

      // Stage 5: Action-Sound Imitation
      for (final id in ['clap', 'stomp', 'wave']) {
        await tester.ensureVisible(find.byKey(Key('action_sound_$id')));
        await tester.tap(find.byKey(Key('action_sound_$id')));
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(milliseconds: 800));

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });

    testWidgets('PreAcademicMatchGame completes all 6 pre-academic/academic challenges',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: PreAcademicMatchGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      for (final key in [
        'academic_choice_4',
        'academic_choice_plate_b',
        'academic_choice_m',
        'academic_choice_blue',
        'academic_choice_hat',
        'academic_choice_5',
      ]) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 600));
      }

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });

    testWidgets('SocialTurnTakingGame plays turn-taking board & social readiness prompts',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: SocialTurnTakingGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      // Roll 1 -> Wait for Buddy -> Roll 2
      await tester.tap(find.byKey(const Key('social_roll_turn_btn')));
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.tap(find.byKey(const Key('social_roll_turn_btn')));
      await tester.pump(const Duration(milliseconds: 800));

      for (final key in ['social_opt_raise_hand', 'social_opt_help_peer', 'social_opt_reciprocate']) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.tap(find.byKey(Key(key)));
        await tester.pump(const Duration(milliseconds: 600));
      }

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });

    testWidgets('GettingDressedFastenersGame completes dressing order, buttons, zipper & snaps',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1000));
      await tester.pumpWidget(const MaterialApp(
        home: GettingDressedFastenersGame(childId: 'child_01', isUrdu: false),
      ));
      await tester.pump(const Duration(milliseconds: 200));

      for (final id in ['socks', 'pants', 'shirt', 'coat', 'shoes']) {
        await tester.ensureVisible(find.byKey(Key('dress_item_$id')));
        await tester.tap(find.byKey(Key('dress_item_$id')));
        await tester.pump(const Duration(milliseconds: 150));
      }
      await tester.pump(const Duration(milliseconds: 700));

      // Buttons
      for (int i = 0; i < 3; i++) {
        await tester.tap(find.byKey(Key('fastener_button_$i')));
        await tester.pump(const Duration(milliseconds: 150));
      }
      await tester.pump(const Duration(milliseconds: 700));

      // Zipper
      final slider = find.byKey(const Key('fastener_zipper_slider'));
      await tester.drag(slider, const Offset(400, 0));
      await tester.pump(const Duration(milliseconds: 700));

      // Snaps
      for (int i = 0; i < 2; i++) {
        await tester.tap(find.byKey(Key('fastener_snap_$i')));
        await tester.pump(const Duration(milliseconds: 150));
      }
      await tester.pump(const Duration(milliseconds: 700));

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byType(CelebrationOverlay), findsOneWidget);
    });
  });

  group('4. Therapist Curriculum Browser & Child Routing Integration', () {
    testWidgets('TherapistPortalScreen renders Curriculum & Games view and filters by pillar',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(
        home: TherapistPortalScreen(initialTabIndex: 4),
      ));
      await tester.pumpAndSettle();

      expect(find.text('ABA Curriculum Guide & Skill-Categorized Games'), findsOneWidget);
      expect(find.text('Categorized Interactive Games (20)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pillar_chip_language')));
      await tester.pumpAndSettle();
      expect(find.text('Categorized Interactive Games (4)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pillar_chip_behavioral')));
      await tester.pumpAndSettle();
      expect(find.text('Categorized Interactive Games (16)'), findsOneWidget);
    });

    testWidgets('ChildDashboard routes assigned Maurice curriculum goals to matching games',
        (tester) async {
      final child = ChildModel(
        id: 'child_curr_route',
        parentUid: 'parent_demo_01',
        name: 'Zara',
        autismLevel: 'Mild',
        currentStreak: 3,
        lastLogin: DateTime.now(),
      );

      await ClinicalService.instance.pushGoalsToChild(
        childId: 'child_curr_route',
        callerRole: 'therapist',
        goals: [
          ActiveGoalItem(
            goalId: 'g_01_04',
            domainId: 1,
            domainName: 'Receptive Language',
            goalTitle: 'Rooms, Helpers & Object Functions',
            assignedAt: DateTime.now(),
          ),
          ActiveGoalItem(
            goalId: 'g_02_06',
            domainId: 2,
            domainName: 'Expressive Language',
            goalTitle: 'Abstract Language: Why, If & Logical Completions',
            assignedAt: DateTime.now(),
          ),
          ActiveGoalItem(
            goalId: 'g_05_04',
            domainId: 5,
            domainName: 'Imitation & Modeling',
            goalTitle: 'Block Pattern & Action-Sound Imitation',
            assignedAt: DateTime.now(),
          ),
        ],
      );

      await tester.pumpWidget(MaterialApp(home: ChildDashboard(child: child)));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.byKey(const Key('game_card_receptive_explorer')), 200);
      expect(find.byKey(const Key('game_card_receptive_explorer')), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const Key('game_card_abstract_reasoning')), 200);
      expect(find.byKey(const Key('game_card_abstract_reasoning')), findsOneWidget);
      await tester.scrollUntilVisible(find.byKey(const Key('game_card_block_pattern_imitation')), 200);
      expect(find.byKey(const Key('game_card_block_pattern_imitation')), findsOneWidget);
    });
  });
}
