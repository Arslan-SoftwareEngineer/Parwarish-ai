import 'package:flutter_test/flutter_test.dart';
import 'package:parwarish_ai/core/validators.dart';
import 'package:parwarish_ai/data/models.dart';
import 'package:parwarish_ai/core/constants/goal_catalog.dart';
import 'package:parwarish_ai/screens/games/games_registry.dart';
import 'package:parwarish_ai/screens/parent/pin_store.dart';
import 'package:parwarish_ai/services/session_monitor.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 3, 1, 10);

  test('BR-06 streak', () {
    expect(nextStreak(3, '2026-02-28', now), 4);
    expect(nextStreak(3, '2026-03-01', now), 3);
    expect(nextStreak(0, '2026-03-01', now), 1);
    expect(nextStreak(9, '2026-02-25', now), 1);
    expect(nextStreak(0, null, now), 1);
  });

  test('streak follows calendar days, not app launches', () {
    final child = {'streak': 4, 'lastDay': '2026-02-28'};
    expect(currentStreak(child, now), 4, reason: 'played yesterday');
    expect(currentStreak(child, DateTime(2026, 3, 2)), 0, reason: 'a day was missed');
    expect(currentStreak({'streak': 0, 'lastDay': ''}, now), 0);
    expect(nextStreak(4, '2026-03-05', now), 4, reason: 'clock moved back');
    expect(nextStreak(2, '2025-12-31', DateTime(2026, 1, 1, 0, 1)), 3);
  });

  test('validators cover bad input', () {
    for (final bad in ['', 'a', 'a@b', 'a b@c.com', '@x.com']) {
      expect(Validators.email(bad), isNotNull, reason: bad);
    }
    expect(Validators.email(' ok@x.pk '), isNull);
    expect(Validators.newPassword('short1'), isNotNull);
    expect(Validators.newPassword('allletters'), isNotNull);
    expect(Validators.newPassword('Good1234'), isNull);
    expect(Validators.phone('0300-1234567'), isNull);
    expect(Validators.phone('+923001234567'), isNull);
    expect(Validators.phone('12345'), isNotNull);
    expect(Validators.name('R2D2'), isNotNull);
    expect(Validators.name('علی'), isNull);
    expect(Validators.pin('1234'), isNotNull);
    expect(Validators.pin('7777'), isNotNull);
    expect(Validators.pin('4821'), isNull);
  });

  test('child age limits', () {
    expect(Validators.childBirthDate(DateTime(2024, 3, 2), now), isNotNull);
    expect(Validators.childBirthDate(DateTime(2024, 3, 1), now), isNull);
    expect(Validators.childBirthDate(DateTime(2013, 3, 2), now), isNull);
    expect(Validators.childBirthDate(DateTime(2013, 3, 1), now), isNotNull);
    expect(Validators.childBirthDate(null, now), isNotNull);
  });

  test('PIN locks after five wrong tries, longer each time', () async {
    SharedPreferences.setMockInitialValues({});
    const pin = PinStore('mum');
    await pin.save('4821');
    expect(await pin.check('4821', now: now), isNull);
    var time = now;
    for (final wait in [1, 5, 15, 15]) {
      for (var i = 0; i < 5; i++) {
        expect(await pin.check('0000', now: time), isNotNull);
      }
      expect(await pin.check('4821', now: time.add(Duration(minutes: wait, seconds: -1))), contains('Locked'));
      time = time.add(Duration(minutes: wait, seconds: 1));
    }
    expect(await pin.check('4821', now: time), isNull);
    final p = await SharedPreferences.getInstance();
    expect(p.getKeys().map((k) => '$k ${p.get(k)}').join(), isNot(contains('4821')), reason: 'only a hash is kept');
  });

  test('each parent on a shared phone has their own PIN and child mode', () async {
    SharedPreferences.setMockInitialValues({});
    await const PinStore('mum').save('4821');
    expect(await const PinStore('dad').exists(), isFalse);
    await ChildMode.enter('mum', 'kid');
    final p = await SharedPreferences.getInstance();
    expect(ChildMode.read(p, 'mum'), 'kid');
    expect(ChildMode.read(p, 'dad'), isNull);
    await ChildMode.leave();
    expect(ChildMode.read(p, 'mum'), isNull);
  });

  test('guessable passwords are refused and strength is graded', () {
    for (final bad in ['password1', 'Qwerty123', 'pakistan1', 'Parwarish1', '12345678a'.substring(0, 7)]) {
      expect(Validators.newPassword(bad), isNotNull, reason: bad);
    }
    expect(Validators.newPassword('arslan99xx', email: 'arslan@x.pk'), contains('email'));
    expect(Validators.newPassword('river7stone', email: 'arslan@x.pk'), isNull);
    expect(Validators.passwordStrength('abc'), 0);
    expect(Validators.passwordStrength('river7stone'), 1);
    expect(Validators.passwordStrength('River7stone!Blue'), 3);
  });

  test('earned badges survive a missed day', () {
    final child = {'streak': 1, 'bestStreak': 10, 'lastDay': '2026-02-20'};
    expect(currentStreak(child, now), 0);
    expect(bestStreak(child), 10);
    expect(bestStreak({'streak': 5}), 5, reason: 'saved before best streaks existed');
  });

  test('analytics opens on the last week with something completed', () {
    Map<String, dynamic> task(String date, [String status = 'done']) => {'date': date, 'status': status};
    final now = DateTime(2026, 12, 28, 21);
    final tasks = [task('2026-12-18'), task('2026-12-19'), task('2026-12-19', 'assigned'), task('2026-12-28', 'assigned')];
    final back = periodsSinceActivity(tasks, now, 7);
    expect(back, 1);
    final week = Period.ago(now, 7, back);
    expect((week.from, week.to), ('2026-12-15', '2026-12-21'));
    expect(week.of(tasks).length, 3);
    expect(week.bars(now).map((b) => b.of(tasks).length), [0, 0, 0, 1, 2, 0, 0]);
    final month = Period.ago(now, 30, 0);
    expect((month.from, month.bars(now).length, month.bars(now).last.to), ('2026-11-29', 6, '2026-12-28'));
    final everything = Period.ago(now, 0, 0);
    expect(everything.of(tasks).length, 4);
    expect((everything.bars(now).first.from, everything.bars(now).last.to), ('2026-07-01', '2026-12-31'));
    expect(periodsSinceActivity([task('2026-12-28', 'assigned')], now, 7), 0);
    expect(periodsSinceActivity([task('2026-12-22')], now, 7), 0, reason: 'six days ago is still this week');
  });

  test('every support level has a starting set of games', () {
    final games = {for (final g in Activity.games()) g.ref};
    for (final level in supportLevels) {
      expect(defaultGamesFor(level).length, 3);
      expect(games, containsAll(defaultGamesFor(level)));
    }
    expect(supportLevels, contains('Moderate to Severe'));
  });

  test('every goal opens its game, or a lesson written for a child', () {
    for (final g in GoalCatalog.all) {
      final a = Activity.fromGoal(g);
      final task = {'ref': a.ref, 'type': a.type, 'game': a.game, 'goalId': a.goalId};
      if (g.gameId != null) {
        expect(gameOf(task), g.gameId, reason: g.id);
        // Tasks saved by the earlier version did not carry the game.
        expect(gameOf({'ref': g.id, 'type': 'game', 'goalId': g.id}), g.gameId);
      } else {
        expect(gameOf(task), isNull);
        expect(a.tip, isNotEmpty, reason: '${g.id} needs home practice text');
      }
      expect(a.titleUr, matches(RegExp('[\u0600-\u06FF]')), reason: '${g.id} needs an Urdu title');
      expect(a.promptUr, matches(RegExp('[\u0600-\u06FF]')), reason: g.id);
      expect(isGameTask(task), isFalse);
      // The therapist's wording never reaches the family.
      expect(a.title.toLowerCase(), isNot(anyOf(contains('mand'), contains('tact'), contains('compliance'), contains('desensit'))), reason: g.id);
    }
    expect(GamesRegistry.allGames.length, 20);
  });

  testWidgets('an idle dashboard warns, then signs out', (t) async {
    SharedPreferences.setMockInitialValues({});
    var warned = 0, expired = 0;
    final m = SessionMonitor(onWarn: () => warned++, onExpire: () => expired++)..start();
    await t.pump(const Duration(minutes: 28));
    m.touch();
    await t.pump(const Duration(minutes: 28));
    expect((warned, expired), (0, 0), reason: 'activity starts the clock again');
    await t.pump(const Duration(minutes: 1, seconds: 1));
    expect((warned, expired), (1, 0));
    await t.pump(const Duration(minutes: 1));
    expect((warned, expired), (1, 1));
    m.stop();
  });
}
