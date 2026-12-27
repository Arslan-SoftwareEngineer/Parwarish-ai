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
import 'services/network_status.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'ui/kit.dart';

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
  NetworkStatus.instance.start();
  try {
    await Firebase.initializeApp(options: _options());
    if (!kIsWeb) FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
    runApp(ParwarishApp(repo: Repository(FirestoreStore(), FirebaseAuthGateway()), portalOnly: portalOnly));
  } catch (e) {
    debugPrint('Startup failed: $e');
    runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: Scaffold(
        body: EmptyState(Icons.cloud_off_rounded, 'Parwarish could not start',
            message: 'Check your connection and try again.', action: FilledButton(onPressed: () => start(portalOnly: portalOnly), child: const Text('Try again'))),
      ),
    ));
  }
}
