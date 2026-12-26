import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app.dart';
import 'data/auth_gateway.dart';
import 'data/repository.dart';
import 'data/store.dart';
import 'firebase_options.dart';
import 'services/localization_service.dart';
import 'services/theme_service.dart';

Future<void> main() => start();

/// Sites that serve Firebase's sign-in pages under their own address. Each one
/// also needs `https://<host>/__/auth/handler` as a redirect URI on the Google
/// web client, or Google sign-in is refused there.
const _ownSignInHosts = {
  'parwarish-ai.web.app',
  'parwarish-ai--iphone-aupin8dq.web.app',
  'parwarish-portal.vercel.app',
};

/// Phone browsers block storage shared between sites, which breaks Google
/// sign-in when its helper page lives on a different address from the app.
FirebaseOptions _options() {
  final options = DefaultFirebaseOptions.currentPlatform;
  return kIsWeb && _ownSignInHosts.contains(Uri.base.host) ? options.copyWith(authDomain: Uri.base.host) : options;
}

Future<void> start({bool portalOnly = kIsWeb}) async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await LocalizationService.instance.init();
  await ThemeService.instance.init();
  try {
    await Firebase.initializeApp(options: _options());
    if (!kIsWeb) FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
    runApp(ParwarishApp(repo: Repository(FirestoreStore(), FirebaseAuthGateway()), portalOnly: portalOnly));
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
