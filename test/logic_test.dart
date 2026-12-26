import 'package:flutter_test/flutter_test.dart';
import 'package:parwarish_ai/core/validators.dart';
import 'package:parwarish_ai/data/models.dart';
import 'package:parwarish_ai/screens/parent/pin.dart';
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

  test('PIN locks after five wrong tries and unlocks later', () async {
    SharedPreferences.setMockInitialValues({});
    await PinStore.save('4821');
    expect(await PinStore.check('4821', now: now), isNull);
    for (var i = 0; i < 5; i++) {
      expect(await PinStore.check('0000', now: now), isNotNull);
    }
    expect(await PinStore.check('4821', now: now), contains('Locked'));
    expect(await PinStore.check('4821', now: now.add(const Duration(minutes: 2))), isNull);
    expect((await SharedPreferences.getInstance()).getString('pin_hash'), isNot(contains('4821')));
  });
}
