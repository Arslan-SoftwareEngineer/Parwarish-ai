import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parwarish_ai/app.dart';
import 'package:parwarish_ai/core/constants/goal_catalog.dart';
import 'package:parwarish_ai/data/auth_gateway.dart';
import 'package:parwarish_ai/data/models.dart';
import 'package:parwarish_ai/data/repository.dart';
import 'package:parwarish_ai/data/store.dart';
import 'package:parwarish_ai/screens/games/curriculum_game_shell.dart';
import 'package:parwarish_ai/screens/games/games_registry.dart';
import 'package:parwarish_ai/screens/parent/pin_store.dart';
import 'package:parwarish_ai/services/localization_service.dart';
import 'package:parwarish_ai/services/theme_service.dart';
import 'package:parwarish_ai/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fixtures.dart';

/// System tests: the whole app against test accounts.
void main() {
  Future<Repository> boot(WidgetTester t, {Size size = const Size(360, 640), String? user, bool onboarded = true, double textScale = 1}) async {
    SharedPreferences.setMockInitialValues({'onboarded': onboarded});
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final repo = (await t.runAsync(demoRepository))!;
    if (user != null) await t.runAsync(() => repo.auth.signIn('$user@demo.pk', demoPassword));
    await t.pumpWidget(ParwarishApp(repo: repo));
    await settle(t);
    return repo;
  }

  testWidgets('onboarding walks through to sign in', (t) async {
    await boot(t, onboarded: false);
    expect(find.text('Welcome to Parwarish'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await t.tap(find.text('Next'));
      await settle(t);
    }
    await t.tap(find.text('Get started'));
    await settle(t);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('sign in shows validation, then a wrong password message', (t) async {
    await boot(t);
    await t.tap(find.text('Sign in'));
    await settle(t);
    expect(find.text('Email is required'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).at(0), 'parent@demo.pk');
    await t.enterText(find.byType(TextFormField).at(1), 'wrong');
    await t.tap(find.text('Sign in'));
    await settle(t);
    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  /// Opens a page from the bottom bar, or from "More" when it lives there.
  Future<void> openPage(WidgetTester t, String page) async {
    if (find.text(page).evaluate().isEmpty) {
      await t.tap(find.text('More'));
      await settle(t);
    }
    await t.tap(find.text(page).last);
    await settle(t);
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await t.ensureVisible(find.text(text).first);
    await settle(t);
    await t.tap(find.text(text).first);
    await settle(t);
  }

  Future<void> enterPin(WidgetTester t, String pin) async {
    for (final d in pin.split('')) {
      await t.tap(find.descendant(of: find.byType(AlertDialog), matching: find.widgetWithText(InkWell, d)));
      await t.pump(const Duration(milliseconds: 50));
    }
    // The PIN is hashed many times, off the fake clock.
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await settle(t);
  }

  for (final (name, size, scale) in [('small phone, large text', const Size(320, 568), 1.5), ('phone', const Size(390, 844), 1.0), ('laptop', const Size(1366, 768), 1.0)]) {
    testWidgets('parent tabs and child report: $name', (t) async {
      await boot(t, user: 'parent', size: size, textScale: scale);
      await tapText(t, 'Ali Ahmed');
      expect(find.text('Assigned'), findsOneWidget);
      await t.tap(find.byTooltip('Day before'));
      await settle(t);
      expect(find.text('Yesterday'), findsOneWidget);
      await t.pageBack();
      await settle(t);
      for (final tab in ['Analytics', 'Reports']) {
        await openPage(t, tab);
      }
    });

    testWidgets('therapist pages: $name', (t) async {
      await boot(t, user: 'therapist', size: size, textScale: scale);
      expect(find.text('Roshni Therapy Centre'), findsOneWidget);
      for (final page in ['Children', 'Requests', 'Schedule', 'Staff', 'Activities']) {
        await openPage(t, page);
      }
      await t.tap(find.byTooltip('Account'));
      await settle(t);
      expect(find.text('Automatic sign-out'), findsNothing, reason: 'further down the page');
      await t.scrollUntilVisible(find.text('Automatic sign-out'), 200, scrollable: find.byType(Scrollable).first);
    });

    testWidgets('child detail tabs: $name', (t) async {
      await boot(t, user: 'therapist', size: size, textScale: scale);
      await openPage(t, 'Children');
      await tapText(t, 'Ali Ahmed');
      for (final tab in ['Activities', 'Games', 'Reports']) {
        await t.ensureVisible(find.widgetWithText(Tab, tab));
        await t.tap(find.widgetWithText(Tab, tab));
        await settle(t);
      }
    });

    testWidgets('forms open: $name', (t) async {
      await boot(t, user: 'therapist', size: size, textScale: scale);
      for (final (page, button, title) in [('Children', 'Add child', 'Add a child and parent'), ('Staff', 'Invite staff', 'Invite a staff member'), ('Activities', 'New activity', 'New activity'), ('Schedule', 'Add session', 'Add a weekly session')]) {
        await openPage(t, page);
        await t.tap(find.widgetWithText(FloatingActionButton, button));
        await settle(t);
        expect(find.text(title), findsWidgets);
        await t.tap(find.byTooltip('Close'));
        await settle(t);
      }
    });

    testWidgets('admin pages: $name', (t) async {
      await boot(t, user: 'admin', size: size, textScale: scale);
      for (final page in ['Centres', 'Users', 'Activity log']) {
        await openPage(t, page);
      }
      await t.scrollUntilVisible(find.textContaining('approved the centre'), 200, scrollable: find.byType(Scrollable).first);
    });
  }

  testWidgets('admin and staff dashboards, wide screen', (t) async {
    final repo = await boot(t, user: 'admin', size: const Size(1280, 800));
    expect(find.text('Verified centres'), findsOneWidget);
    await t.runAsync(() => repo.auth.signIn('staff@demo.pk', demoPassword));
    await settle(t);
    expect(find.text('Children assigned to you'), findsOneWidget);
    expect(find.text('Requests'), findsNothing);
    expect(find.text('Staff members'), findsOneWidget);
    expect(find.text('Activities'), findsNothing);
  });

  testWidgets('child space: PIN, friend, first and then, leaving needs the PIN', (t) async {
    await boot(t, user: 'parent', size: const Size(390, 844));
    await tapText(t, 'Open Child Space');
    await enterPin(t, '1234');
    expect(find.textContaining('harder to guess'), findsOneWidget);
    await enterPin(t, '4821');
    await enterPin(t, '4822');
    expect(find.textContaining('did not match'), findsOneWidget);
    await enterPin(t, '4821');
    await enterPin(t, '4821');
    await t.tap(find.text('Open'));
    await settle(t);
    await t.tap(find.text('🦁'));
    await settle(t);
    expect(find.text('My Day'), findsOneWidget);
    expect(find.text('First'), findsOneWidget);
    expect(find.textContaining('Then:'), findsOneWidget);
    await t.tap(find.byIcon(Icons.lock_outline_rounded));
    await settle(t);
    await enterPin(t, '0000');
    expect(find.textContaining('Wrong PIN'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(find.text('My Day'), findsOneWidget);
    await t.tap(find.text('Badges'));
    await settle(t);
    expect(find.text('First Spark'), findsOneWidget);
    expect(find.text('Earned'), findsOneWidget);
    await t.tap(find.byIcon(Icons.lock_outline_rounded));
    await settle(t);
    await enterPin(t, '4821');
    expect(find.text('Open Child Space'), findsWidgets);
  });

  testWidgets('a goal opens its game from the child space', (t) async {
    final repo = await boot(t, size: const Size(390, 844));
    await t.runAsync(() async {
      await repo.auth.signIn('therapist@demo.pk', demoPassword);
      final child = (await repo.centreChildren(repo.uid, staffOnly: false).first).single;
      for (final task in await repo.tasks(child['id']).first) {
        await repo.removeTask(child['id'], task['id']);
      }
      final goals = [for (final id in ['g_01_01', 'g_11_01']) Activity.fromGoal(GoalCatalog.goalById(id)!)];
      await repo.assign(child['id'], goals, start: repo.now(), slot: 'morning');
      await repo.auth.signIn('parent@demo.pk', demoPassword);
      await ChildMode.enter(repo.uid, child['id']);
    });
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(ParwarishApp(repo: repo));
    await settle(t);
    await t.tap(find.text('🚀'));
    await settle(t);
    expect(find.text('Identifying Objects by Name'), findsNothing, reason: 'therapist wording');
    await tapText(t, 'Room & Helper Finder');
    expect(find.byType(CurriculumGameScaffold), findsOneWidget);
    await t.tap(find.byKey(const Key('game_back_btn')));
    await settle(t);
    await t.runAsync(() async {
      final child = (await repo.myChildren().first).single;
      expect((await repo.tasks(child['id']).first).where((x) => x['status'] == 'done'), isEmpty, reason: 'BR-14: leaving early records nothing');
    });
    await tapText(t, 'Use my spoon');
    expect(find.text('For the grown-up'), findsOneWidget);
    await tapText(t, 'I did it!');
    expect(find.text('One more star'), findsOneWidget);
    await t.tap(find.text('Continue'));
    await settle(t);
    await t.runAsync(() async {
      final child = (await repo.myChildren().first).single;
      expect((await repo.tasks(child['id']).first).where((x) => x['status'] == 'done').single['title'], 'Use my spoon');
    });
  });

  for (final urdu in [false, true]) {
    testWidgets('all games open on a small phone, ${urdu ? 'Urdu' : 'English'}', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final broken = <String>[];
      for (final g in GamesRegistry.allGames) {
        await t.pumpWidget(MaterialApp(key: ValueKey(g.id), theme: AppTheme.lightTheme(), home: Builder(builder: (c) => g.builder(c, childId: 'k', isUrdu: urdu))));
        await t.pump(const Duration(milliseconds: 600));
        final e = t.takeException();
        if (e != null) broken.add('${g.id}: ${'$e'.split('\n').first}');
        final where = RegExp(r'lib/screens/[\w/]+\.dart:\d+').firstMatch('$e')?.group(0);
        if (where != null) broken.add(where);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 12));
      }
      expect(broken, isEmpty);
    });
  }

  testWidgets('drag games can be finished by tapping, and hands are wetted first', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> play(String id) async {
      ActivityResult.reset();
      await t.pumpWidget(MaterialApp(key: ValueKey(id), theme: AppTheme.lightTheme(), home: Builder(builder: (c) => GamesRegistry.getGameById(id)!.builder(c, childId: 'k', isUrdu: false))));
      await settle(t);
    }

    Future<void> press(String key) async {
      await t.tap(find.byKey(Key(key)));
      await settle(t);
    }

    await play('toy_chest_cleanup');
    await press('tap_book_1');
    await press('storage_zone_toys');
    expect(ActivityResult.struggles, 1, reason: 'a wrong place is an extra try, not an error');
    for (final (item, zone) in [('teddy_1', 'toys'), ('teddy_2', 'toys'), ('book_1', 'books'), ('book_2', 'books'), ('shirt_1', 'clothes'), ('shirt_2', 'clothes')]) {
      await press('tap_$item');
      await press('storage_zone_$zone');
    }
    await t.pump(const Duration(seconds: 3));
    expect(ActivityResult.completed, isTrue);
    expect(find.text('Well done!'), findsOneWidget);

    await play('pack_bag');
    for (var i = 0; i < 12 && !ActivityResult.completed; i++) {
      await t.tap(find.byKey(const Key('backpack_drag_target')));
      await settle(t);
      // The next thing on the shelf, so a toy that does not belong is skipped.
      if (find.byIcon(Icons.arrow_forward_ios_rounded).evaluate().isNotEmpty && i.isOdd) await t.tap(find.byIcon(Icons.arrow_forward_ios_rounded), warnIfMissed: false);
      await t.pump(const Duration(seconds: 3));
    }
    expect(ActivityResult.completed, isTrue);

    await play('wash_hands');
    expect(find.text('Tap the tap to wet your hands'), findsOneWidget);
    await press('faucet_handle');
    await t.pump(const Duration(seconds: 2));
    expect(find.text('Tap the soap 2 times'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 12));
  });

  testWidgets('left stays left in Urdu', (t) async {
    await t.pumpWidget(MaterialApp(theme: AppTheme.lightTheme(), builder: (_, w) => Directionality(textDirection: TextDirection.rtl, child: w!), home: Builder(builder: (c) => GamesRegistry.getGameById('laundry_sort')!.builder(c, childId: 'k', isUrdu: true))));
    await settle(t);
    expect(t.getCenter(find.byKey(const Key('basket_shirts_left'))).dx, lessThan(t.getCenter(find.byKey(const Key('basket_socks_right'))).dx));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 12));
  });

  testWidgets('report filters', (t) async {
    await boot(t, user: 'parent', size: const Size(390, 844));
    await openPage(t, 'Analytics');
    await t.tap(find.text('Month'));
    await settle(t);
    expect(t.takeException(), isNull);
  });

  testWidgets('analytics counts games and tasks, and can go back a week', (t) async {
    await boot(t, user: 'parent', size: const Size(390, 844));
    await openPage(t, 'Analytics');
    expect(find.text('Games completed'), findsOneWidget);
    expect(find.text('All tasks done'), findsOneWidget);
    expect(find.text('0/3'), findsWidgets);
    await t.tap(find.text('All'));
    await settle(t);
    expect(find.byTooltip('Earlier'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('a child set up by the therapist appears for the parent without a code', (t) async {
    final repo = await boot(t);
    await t.runAsync(() async {
      await repo.auth.signIn('therapist@demo.pk', demoPassword);
      await repo.addChildWithParent(childName: 'Misaal', dob: DateTime(repo.now().year - 5, 2, 3), level: 'Moderate to Severe', parentName: 'New Parent', parentPhone: '03001234567', parentEmail: 'new@demo.pk');
      await repo.auth.signUp('new@demo.pk', demoPassword);
      await repo.createProfile(role: 'parent', name: 'New Parent', phone: '03001234567');
    });
    await settle(t);
    await settle(t);
    expect(find.text('Misaal'), findsOneWidget);
    expect(find.textContaining('code'), findsNothing);
  });

  testWidgets('removing a child needs their name typed', (t) async {
    await boot(t, user: 'therapist', size: const Size(1366, 768));
    await openPage(t, 'Children');
    await tapText(t, 'Ali Ahmed');
    await t.tap(find.byTooltip('Edit profile'));
    await settle(t);
    await tapText(t, 'Remove from centre');
    FilledButton delete() => t.widget(find.widgetWithText(FilledButton, 'Delete'));
    expect(delete().onPressed, isNull);
    await t.enterText(find.byType(TextField).last, 'ali ahmed');
    await t.pump();
    expect(delete().onPressed, isNotNull);
    await t.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(t);
    expect(find.text('No children yet'), findsOneWidget);
  });

  testWidgets('a parent opens, saves and shares a report as a PDF', (t) async {
    final calls = <String>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('parwarish/pdf'), (call) async {
      final bytes = call.arguments['bytes'] as Uint8List;
      calls.add('${call.method} ${call.arguments['name']} ${String.fromCharCodes(bytes.take(5))}');
      return true;
    });
    await boot(t, user: 'parent', size: const Size(390, 844));
    await openPage(t, 'Reports');
    for (final button in ['Open PDF', 'Save', 'Share']) {
      await t.ensureVisible(find.text(button).first);
      await t.runAsync(() async {
        await t.tap(find.text(button).first);
        await Future<void>.delayed(const Duration(milliseconds: 1500));
      });
      await settle(t);
    }
    expect(calls.map((c) => c.split(' ').first), ['open', 'save', 'share']);
    expect(calls.first, matches(RegExp(r'^open Ali Ahmed report \d{4}-\d\d-\d\d\.pdf %PDF-$')));
  });

  testWidgets('the therapist fills in a report for an earlier day', (t) async {
    final repo = await boot(t, user: 'therapist', size: const Size(1366, 1800));
    await openPage(t, 'Children');
    await tapText(t, 'Ali Ahmed');
    await t.tap(find.widgetWithText(Tab, 'Reports'));
    await settle(t);
    expect(find.text('What did you see?').evaluate().length + find.text('Why was it not done?').evaluate().length, 3);
    await t.tap(find.byTooltip('Day before'));
    await settle(t);
    expect(find.textContaining('Nothing was assigned for this day'), findsOneWidget);
    await tapText(t, 'Happy');
    await t.enterText(find.widgetWithText(TextFormField, 'Summary (required)'), 'A quiet day at home.');
    await tapText(t, 'Send to parent');
    await t.tap(find.text('Send'));
    await settle(t);
    final yesterday = dayKey(repo.now().subtract(const Duration(days: 1)));
    final child = (await t.runAsync(() => repo.store.list('children')))!.first['id'];
    final saved = (await t.runAsync(() => repo.store.get('children/$child/reviews/$yesterday')))!;
    expect((saved['summary'], saved['mood'], saved['published']), ('A quiet day at home.', 'happy', true));
  });

  testWidgets('leaving a half-written review asks first', (t) async {
    await boot(t, user: 'therapist', size: const Size(390, 844));
    await openPage(t, 'Children');
    await tapText(t, 'Ali Ahmed');
    await t.ensureVisible(find.widgetWithText(Tab, 'Reports'));
    await t.tap(find.widgetWithText(Tab, 'Reports'));
    await settle(t);
    await t.ensureVisible(find.widgetWithText(TextFormField, 'What went well'));
    await t.enterText(find.widgetWithText(TextFormField, 'What went well'), 'Something new');
    await settle(t);
    await t.pageBack();
    await settle(t);
    expect(find.text('Leave without saving?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await settle(t);
    expect(find.text('Something new'), findsOneWidget);
  });

  testWidgets('dark mode and every colour build', (t) async {
    for (final c in AppColorScheme.values) {
      for (final theme in [AppTheme.lightTheme(scheme: c), AppTheme.darkTheme(scheme: c)]) {
        final cs = theme.colorScheme;
        double lum(Color x) => x.computeLuminance();
        double contrast(Color a, Color b) => (lum(a) > lum(b) ? (lum(a) + .05) / (lum(b) + .05) : (lum(b) + .05) / (lum(a) + .05));
        expect(contrast(cs.primary, cs.onPrimary), greaterThan(4.5), reason: '${c.name} button text');
        expect(contrast(cs.surface, cs.onSurfaceVariant), greaterThan(4.5), reason: '${c.name} small text');
        expect(contrast(cs.error, cs.onError), greaterThan(4.5));
      }
    }
  });

  testWidgets('a refused account can still sign out', (t) async {
    SharedPreferences.setMockInitialValues({'onboarded': true});
    final auth = MemoryAuthGateway()..add('x@x.pk', 'Pass1234');
    await t.runAsync(() => auth.signIn('x@x.pk', 'Pass1234'));
    await t.pumpWidget(ParwarishApp(repo: Repository(_Refused(), auth)));
    await settle(t);
    expect(find.text('The server refused access to this account.'), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
    await t.tap(find.text('Sign out'));
    await settle(t);
    await t.tap(find.text('Sign out').last);
    await settle(t);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('each role has its own sign-up screen', (t) async {
    await boot(t, size: const Size(390, 844));
    Future<void> open(String text) async {
      await t.ensureVisible(find.text(text));
      await settle(t);
      await t.tap(find.text(text));
      await settle(t);
    }

    await open('Create a parent account');
    expect(find.textContaining('my child’s details'), findsOneWidget);
    expect(find.text('Therapist'), findsNothing);
    expect(find.text('Staff'), findsNothing);
    await t.pageBack();
    await settle(t);
    for (final (door, words) in [('Register as a therapist', 'registration details'), ('Join as invited staff', 'centre that invited me')]) {
      await open('Therapist or staff member?');
      await open(door);
      expect(find.textContaining(words), findsOneWidget);
      expect(find.textContaining('child’s'), findsNothing);
      await t.pageBack();
      await settle(t);
      await t.pageBack();
      await settle(t);
    }
  });

  testWidgets('Urdu lays out right to left', (t) async {
    await LocalizationService.instance.setLocale('ur');
    addTearDown(() => LocalizationService.instance.setLocale('en'));
    await boot(t, user: 'parent', size: const Size(320, 568));
    expect(Directionality.of(t.element(find.text('Ali Ahmed'))), TextDirection.rtl);
  });
}

/// pumpAndSettle never returns while looping animations are on screen.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

class _Refused extends MemoryStore {
  @override
  Stream<Map<String, dynamic>?> watchDoc(String path) => Stream.error('[cloud_firestore/permission-denied]');
}
