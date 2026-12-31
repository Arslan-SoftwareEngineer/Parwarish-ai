// The unit and business rule tests of the SRS/SDS, Chapter 6, by test ID.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parwarish_ai/core/constants/goal_catalog.dart';
import 'package:parwarish_ai/core/constants/clinical_domains.dart';
import 'package:parwarish_ai/core/validators.dart';
import 'package:parwarish_ai/data/auth_gateway.dart';
import 'package:parwarish_ai/data/models.dart';
import 'package:parwarish_ai/data/repository.dart';
import 'package:parwarish_ai/data/store.dart';
import 'package:parwarish_ai/screens/games/games_registry.dart';
import 'package:parwarish_ai/screens/parent/pin_store.dart';
import 'package:parwarish_ai/theme/app_theme.dart';
import 'package:parwarish_ai/widgets/celebration_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fixtures.dart';

void main() {
  group('Unit tests', () {
    const badEmail = 'Please enter a valid email address';
    test('UT-01 a correct email address is accepted', () => expect(Validators.email('abc@gmail.com'), isNull));
    test('UT-02 an email address without @ is refused', () => expect(Validators.email('abc.gmail.com'), badEmail));
    test('UT-03 an email address with no domain is refused', () => expect(Validators.email('abc@'), badEmail));
    test('UT-04 an empty password is refused', () => expect(Validators.required('', 'Password'), isNotNull));
    test('UT-05 streak goes up after yesterday', () => expect(nextStreak(3, '2026-09-14', DateTime(2026, 9, 15, 9)), 4));
    test('UT-06 streak stays the same on the same day', () => expect(nextStreak(3, '2026-09-15', DateTime(2026, 9, 15, 19)), 3));
    test('UT-07 streak starts again after a missed day', () => expect(nextStreak(5, '2026-09-12', DateTime(2026, 9, 15)), 1));
    test('UT-08 a streak of 0 on the same day becomes 1', () => expect(nextStreak(0, '2026-09-15', DateTime(2026, 9, 15, 19)), 1));
  });

  group('Roles and rules', () {
    late Repository repo;
    late String child;
    final wash = Activity.fromGoal(GoalCatalog.goalById('g_08_01')!);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repo = await demoRepository();
      child = (await repo.store.list('children')).single['id'];
    });
    Future<void> as(String who) => repo.auth.signIn('$who@demo.pk', demoPassword);
    Matcher refused(String text) => throwsA(isA<AppError>().having((e) => e.message, 'message', contains(text)));
    Future<int> tasks() async => (await repo.store.list('children/$child/tasks')).length;

    test('UT-09 and BR-T01 a parent cannot assign goals', () async {
      await as('parent');
      final before = await tasks();
      await expectLater(repo.assign(child, [wash], start: repo.now(), slot: 'evening'), refused('do not have permission'));
      expect(await tasks(), before);
    });
    test('UT-10 the therapist passes the role check, staff only for their own children', () async {
      await as('therapist');
      expect((await repo.careChild(child))['id'], child);
      await as('staff');
      expect((await repo.careChild(child))['id'], child);
      await as('admin');
      await expectLater(repo.careChild(child), refused('do not have permission'));
    });
    test('BR-T02 a therapist assigns goals', () async {
      await as('therapist');
      expect(await repo.assign(child, [wash], start: repo.now(), slot: 'evening'), (1, 0));
    });
    test('BR-T03 an unknown autism level is refused', () async {
      await as('therapist');
      await expectLater(repo.updateChild(child, level: 'Very High'), refused('Choose a support level'));
    });
    test('BR-T04 Severe gets its default activities when nothing is assigned', () => expect(defaultGamesFor('Severe'), ['pop_bubbles', 'wash_hands', 'breathing_flower']));
    test('BR-T05 streak: yesterday, today, three days ago, never', () {
      final now = DateTime(2026, 9, 15);
      expect([for (final last in ['2026-09-14', '2026-09-15', '2026-09-12', '']) nextStreak(3, last, now)], [4, 3, 1, 1]);
    });
    test('BR-T07 a wrong PIN is refused', () async {
      const pins = PinStore('parent');
      await pins.save('4821');
      expect(await pins.check('1470'), contains('Wrong PIN'));
      expect(await pins.check('4821'), isNull);
    });
  });

  test('FT-10 all 22 therapy domains have goals', () {
    expect(ClinicalTaxonomy.domains.length, 22);
    expect([for (final d in ClinicalTaxonomy.domains) if (GoalCatalog.goalsForDomain(d.id).isEmpty) d.id], isEmpty);
  });
  test('FT-12 no goal opens a voice lesson yet (DEF-08)', () {
    final kinds = {for (final g in GoalCatalog.all) Activity.fromGoal(g).interaction};
    expect(kinds, {'touch', 'practise', 'camera'});
  });
  test('FT-15 there are 20 games', () => expect(GamesRegistry.allGames.length, 20));

  testWidgets('FT-14 Laundry Sort: a wrong basket is a hint, not an error', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    ActivityResult.reset();
    await t.pumpWidget(MaterialApp(theme: AppTheme.lightTheme(), home: Builder(builder: (c) => GamesRegistry.getGameById('laundry_sort')!.builder(c, childId: 'k', isUrdu: false))));
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 200));
    }
    final keys = [for (final e in find.byWidgetPredicate((w) => w.key is ValueKey<String>).evaluate()) (e.widget.key as ValueKey<String>).value];
    debugPrint('keys $keys');
    final baskets = keys.where((k) => k.contains('basket')).toList();
    await t.tap(find.byKey(Key(baskets.last)));
    await t.pump(const Duration(milliseconds: 100));
    if (ActivityResult.struggles == 0) await t.pump(const Duration(milliseconds: 700));
    if (ActivityResult.struggles == 0) await t.tap(find.byKey(Key(baskets.first)));
    await t.pump(const Duration(milliseconds: 100));
    expect(ActivityResult.struggles, 1);
    expect(ActivityResult.completed, isFalse);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 12));
  });
}
