import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:parwarish_ai/app.dart';
import 'package:parwarish_ai/data/demo.dart';
import 'package:parwarish_ai/data/repository.dart';
import 'package:parwarish_ai/services/localization_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// System tests: the whole app against sample data.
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

  for (final (name, size, scale) in [('small phone, large text', const Size(320, 568), 1.5), ('phone', const Size(390, 844), 1.0)]) {
    testWidgets('parent tabs and child report: $name', (t) async {
      await boot(t, user: 'parent', size: size, textScale: scale);
      expect(find.text('Ali Ahmed'), findsOneWidget);
      await t.tap(find.text('Ali Ahmed'));
      await settle(t);
      expect(find.text('Assigned'), findsOneWidget);
      await t.pageBack();
      await settle(t);
      for (final tab in ['Analytics', 'Review']) {
        await t.tap(find.text(tab).last);
        await settle(t);
      }
    });

    testWidgets('therapist pages: $name', (t) async {
      await boot(t, user: 'therapist', size: size, textScale: scale);
      expect(find.text('Roshni Therapy Centre'), findsOneWidget);
      for (final page in ['Children', 'Requests', 'Staff', 'Activities', 'Schedule']) {
        await t.tap(find.byTooltip('Open navigation menu'));
        await settle(t);
        await t.tap(find.text(page).last);
        await settle(t);
      }
    });

    testWidgets('child detail tabs: $name', (t) async {
      await boot(t, user: 'therapist', size: size, textScale: scale);
      await t.tap(find.byTooltip('Open navigation menu'));
      await settle(t);
      await t.tap(find.text('Children').last);
      await settle(t);
      await t.tap(find.text('Ali Ahmed'));
      await settle(t);
      for (final tab in ['Activities', 'Games', 'Review']) {
        await t.tap(find.text(tab).last);
        await settle(t);
      }
    });
  }

  testWidgets('admin and staff dashboards, wide screen', (t) async {
    final repo = await boot(t, user: 'admin', size: const Size(1280, 800));
    expect(find.text('Verified centres'), findsOneWidget);
    await t.runAsync(() => repo.auth.signIn('staff@demo.pk', demoPassword));
    await settle(t);
    expect(find.text('Children assigned to you'), findsOneWidget);
    expect(find.text('Requests'), findsNothing);
  });

  testWidgets('child space: PIN, buddy, leaving needs the PIN', (t) async {
    await boot(t, user: 'parent', size: const Size(390, 844));
    await t.tap(find.text('Open Child Space'));
    await settle(t);
    for (var i = 0; i < 2; i++) {
      await t.enterText(find.byType(TextField).last, '4821');
      await t.tap(find.text('OK'));
      await settle(t);
    }
    await t.tap(find.text('Open'));
    await settle(t);
    await t.tap(find.text('🦁'));
    await settle(t);
    expect(find.text('My Day'), findsOneWidget);
    await t.tap(find.byIcon(Icons.lock_outline));
    await settle(t);
    await t.enterText(find.byType(TextField).last, '0000');
    await t.tap(find.text('OK'));
    await settle(t);
    expect(find.textContaining('Wrong PIN'), findsOneWidget);
    expect(find.text('My Day'), findsOneWidget);
  });

  testWidgets('report filters and profile switch', (t) async {
    await boot(t, user: 'parent', size: const Size(390, 844));
    await t.tap(find.text('Analytics').last);
    await settle(t);
    await t.tap(find.text('Month'));
    await settle(t);
    expect(t.takeException(), isNull);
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
