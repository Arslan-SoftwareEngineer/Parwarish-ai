// Web entry point: therapist & admin portal only.
// Parent and child spaces are mobile-only (see lib/main.dart).
// Build with: flutter build web --release -t lib/main_web.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart' hide FirebaseService;
import 'firebase_options.dart';
import 'services/firebase_service.dart';
import 'services/auth_service.dart';
import 'services/localization_service.dart';
import 'services/tts_service.dart';
import 'services/clinical_service.dart';
import 'services/theme_service.dart';
import 'screens/therapist/therapist_portal_screen.dart';
import 'screens/therapist/therapist_login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase.initializeApp() warning: $e');
  }

  await FirebaseService.instance.init();
  await LocalizationService.instance.init();
  await AuthService.instance.init();
  ClinicalService.instance.init();
  await TtsService.instance.init();
  await ThemeService.instance.init();

  // A saved parent/child session has no place on the web portal.
  final role = AuthService.instance.userRole;
  if (role.isNotEmpty && role != 'therapist' && role != 'admin') {
    await AuthService.instance.signOut();
  }

  runApp(const ParwarishPortalApp());
}

class ParwarishPortalApp extends StatelessWidget {
  const ParwarishPortalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        LocalizationService.instance.currentLocale,
        ThemeService.instance.themeModeNotifier,
        ThemeService.instance.colorSchemeNotifier,
        ThemeService.instance.fontScaleNotifier,
      ]),
      builder: (context, _) {
        final scheme = ThemeService.instance.currentColorScheme;
        final role = AuthService.instance.userRole;
        final isStaff = role == 'therapist' || role == 'admin';

        return MaterialApp(
          title: 'Parwarish.ai Clinical Portal',
          debugShowCheckedModeBanner: false,
          themeMode: ThemeService.instance.currentThemeMode,
          theme: AppTheme.lightTheme(scheme: scheme),
          darkTheme: AppTheme.darkTheme(scheme: scheme),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler:
                  TextScaler.linear(ThemeService.instance.currentFontScale),
            ),
            child: child!,
          ),
          home: isStaff
              ? const TherapistPortalScreen()
              : const TherapistLoginScreen(),
          routes: {
            '/therapist': (context) => const TherapistPortalScreen(),
            '/therapist_login': (context) => const TherapistLoginScreen(),
          },
          // Any other path (e.g. /parent, /child_space) falls back to login.
          onUnknownRoute: (_) => MaterialPageRoute(
            builder: (_) => const TherapistLoginScreen(),
          ),
        );
      },
    );
  }
}
