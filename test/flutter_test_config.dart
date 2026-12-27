import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lays screens out with the app's own font, so that text takes the room it
/// takes on a phone.
Future<void> testExecutable(FutureOr<void> Function() main) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final font = FontLoader('DMSans');
  for (final weight in [400, 500, 600, 700, 800]) {
    font.addFont(rootBundle.load('assets/fonts/DMSans-$weight.ttf'));
  }
  await font.load();
  await main();
}
