import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'data/auth_gateway.dart';
import 'data/demo.dart';
import 'data/repository.dart';
import 'data/store.dart';
import 'firebase_options.dart';
import 'services/localization_service.dart';
import 'services/theme_service.dart';

/// Build with --dart-define=DEMO=true to show the app with sample accounts.
const _demo = bool.fromEnvironment('DEMO');

Future<void> main() => start();

Future<void> start({bool portalOnly = kIsWeb}) async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await LocalizationService.instance.init();
  await ThemeService.instance.init();
  try {
    final Repository repo;
    if (_demo) {
      repo = await demoRepository();
    } else {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      if (!kIsWeb) FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
      repo = Repository(FirestoreStore(), FirebaseAuthGateway());
    }
    runApp(ParwarishApp(repo: repo, portalOnly: portalOnly, demo: _demo));
  } catch (e) {
    debugPrint('Startup failed: $e');
    runApp(MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off, size: 56),
              const SizedBox(height: 16),
              const Text('Parwarish could not start. Check your connection and try again.', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: () => start(portalOnly: portalOnly), child: const Text('Try again')),
            ]),
          ),
        ),
      ),
    ));
  }
}
