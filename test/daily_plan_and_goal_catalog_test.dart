import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parwarish_ai/core/constants/clinical_domains.dart';
import 'package:parwarish_ai/core/constants/goal_catalog.dart';
import 'package:parwarish_ai/core/constants/maurice_goals.dart';
import 'package:parwarish_ai/models/child_model.dart';
import 'package:parwarish_ai/screens/child/child_dashboard.dart';
import 'package:parwarish_ai/screens/games/games_registry.dart';
import 'package:parwarish_ai/services/clinical_service.dart';
import 'package:parwarish_ai/services/goal_session_context.dart';
import 'package:parwarish_ai/services/localization_service.dart';

String _today() {
  final n = DateTime.now();
  return '${n.year.toString().padLeft(4, '0')}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalizationService.instance.init();
  });

  group('Goal catalog', () {
    test('contains all 224 Maurice goals with unique ids and valid domains', () {
      expect(MauriceGoals.all.length, 224);
      final ids = MauriceGoals.all.map((g) => g.id).toSet();
      expect(ids.length, 224);
      for (final g in MauriceGoals.all) {
        expect(ClinicalTaxonomy.getDomainById(g.domainId), isNotNull, reason: g.id);
        expect(MauriceGoals.levels, contains(g.level), reason: g.id);
        expect(g.titleUr.isNotEmpty, isTrue, reason: g.id);
      }
      final legacyCount = ClinicalTaxonomy.domains.fold<int>(0, (n, d) => n + d.subGoals.length);
      expect(GoalCatalog.all.length, 224 + legacyCount);
    });

    test('every mapped game exists in the registry', () {
      for (final g in GoalCatalog.all) {
        if (g.gameId != null) {
          expect(GamesRegistry.getGameById(g.gameId!), isNotNull, reason: '${g.id} -> ${g.gameId}');
        }
      }
    });

    test('lookups cover both g_ and mt_ ids', () {
      expect(GoalCatalog.goalById('g_08_01')?.gameId, 'wash_hands');
      expect(GoalCatalog.goalById('mt_221')?.gameId, 'brush_teeth');
      expect(GoalCatalog.gameForGoal('mt_049'), isNull); // no game fits
      expect(GoalCatalog.goalsForDomain(7).first.id, 'g_07_01');
      expect(GoalCatalog.defaultVideoForGoal('mt_001'), startsWith('https://'));
    });
  });

  group('Daily plans', () {
    test('pushDailyPlan stores a plan per date and mirrors current goals', () async {
      final svc = ClinicalService.instance;
      final goals = [svc.buildPlanGoal('mt_221'), svc.buildPlanGoal('mt_043')];
      await svc.pushDailyPlan(
        childId: 'child_plan_test',
        date: '2030-01-02',
        goals: goals,
        callerRole: 'therapist',
      );
      final plan = await svc.fetchDailyPlan(childId: 'child_plan_test', date: '2030-01-02');
      expect(plan, isNotNull);
      expect(plan!.goals.map((g) => g.goalId), ['mt_221', 'mt_043']);
      expect(plan.goals.first.gameId, 'brush_teeth');
      expect(await svc.fetchDailyPlan(childId: 'child_plan_test', date: '2030-01-03'), isNull);
      final current = await svc.fetchChildGoals('child_plan_test');
      expect(current.length, 2);
    });

    test('parents cannot push plans and only admins can set goal videos', () async {
      final svc = ClinicalService.instance;
      expect(
        () => svc.pushDailyPlan(childId: 'x', date: '2030-01-01', goals: const [], callerRole: 'parent'),
        throwsA(isA<ClinicalAccessDeniedException>()),
      );
      expect(
        () => svc.setGoalVideoUrl(goalId: 'mt_001', url: 'https://example.com/a.mp4', callerRole: 'therapist'),
        throwsA(isA<ClinicalAccessDeniedException>()),
      );
      await svc.setGoalVideoUrl(goalId: 'mt_001', url: 'https://example.com/a.mp4', callerRole: 'admin');
      expect(svc.videoForGoal('mt_001'), 'https://example.com/a.mp4');
      await svc.setGoalVideoUrl(goalId: 'mt_001', url: '', callerRole: 'admin');
      expect(svc.videoForGoal('mt_001'), GoalCatalog.defaultVideoForGoal('mt_001'));
    });

    test('GoalSessionContext produces goal log fields only while set', () {
      expect(GoalSessionContext.logFields(), isEmpty);
      GoalSessionContext.set(goalId: 'mt_137', domainId: 8);
      expect(GoalSessionContext.logFields(), {'goal_id': 'mt_137', 'domain_id': 8});
      GoalSessionContext.clear();
      expect(GoalSessionContext.logFields(), isEmpty);
    });
  });

  testWidgets('Child dashboard shows only today\'s planned goals and their mapped games',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final svc = ClinicalService.instance;
    // Older current goals that must NOT show once a plan exists for today.
    await svc.pushGoalsToChild(
      childId: 'child_plan_dash',
      callerRole: 'therapist',
      goals: [svc.buildPlanGoal('g_17_01')],
    );
    await svc.pushDailyPlan(
      childId: 'child_plan_dash',
      date: _today(),
      goals: [svc.buildPlanGoal('mt_221'), svc.buildPlanGoal('mt_049')],
      callerRole: 'therapist',
      updateCurrentGoals: false,
    );

    final child = ChildModel(
      id: 'child_plan_dash',
      parentUid: 'parent_demo_01',
      name: 'Sara',
      autismLevel: 'Mild',
      currentStreak: 1,
      lastLogin: DateTime.now(),
    );
    await tester.pumpWidget(MaterialApp(home: ChildDashboard(child: child)));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byKey(const Key('game_card_brush_teeth')), 200);
    expect(find.byKey(const Key('game_card_brush_teeth')), findsOneWidget);
    // mt_049 (drinks from a cup) has no game, and there is no wash_hands fallback.
    expect(find.byKey(const Key('game_card_wash_hands')), findsNothing);
    // The older current goal (fruit merge) is not shown because today has a plan.
    expect(find.byKey(const Key('game_card_fruit_merge')), findsNothing);
  });
}
