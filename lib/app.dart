import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'data/auth_gateway.dart';
import 'data/repository.dart';
import 'screens/admin/admin_home.dart';
import 'screens/auth_screens.dart';
import 'screens/child/child_space.dart';
import 'screens/onboarding.dart';
import 'screens/parent/parent_home.dart';
import 'screens/therapist/therapist_home.dart';
import 'services/localization_service.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'ui/kit.dart';

class ParwarishApp extends StatelessWidget {
  const ParwarishApp({super.key, required this.repo, this.portalOnly = false, this.demo = false});
  final Repository repo;

  /// The web build serves therapists, staff and admins.
  final bool portalOnly, demo;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance;
    return AppScope(
      repo: repo,
      child: AnimatedBuilder(
        animation: Listenable.merge([LocalizationService.instance.currentLocale, theme.themeModeNotifier, theme.colorSchemeNotifier, theme.fontScaleNotifier]),
        builder: (context, _) => MaterialApp(
          title: 'Parwarish.ai',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messengerKey,
          theme: AppTheme.lightTheme(scheme: theme.currentColorScheme),
          darkTheme: AppTheme.darkTheme(scheme: theme.currentColorScheme),
          themeMode: theme.currentThemeMode,
          builder: (context, child) {
            final dark = Theme.of(context).brightness == Brightness.dark;
            final media = MediaQuery.of(context);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: Theme.of(context).scaffoldBackgroundColor,
                systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
              ),
              child: MediaQuery(
                data: media.copyWith(textScaler: media.textScaler.clamp(minScaleFactor: theme.currentFontScale, maxScaleFactor: 1.6)),
                child: Directionality(
                  textDirection: LocalizationService.instance.isUrdu ? TextDirection.rtl : TextDirection.ltr,
                  child: Column(children: [
                    if (demo)
                      Material(
                        color: const Color(0xFF8A5316),
                        child: SafeArea(bottom: false, child: const Padding(padding: EdgeInsets.all(4), child: Center(child: Text('DEMO MODE · sample data, nothing is saved', style: TextStyle(color: Colors.white, fontSize: 12))))),
                      ),
                    Expanded(child: demo ? MediaQuery.removePadding(context: context, removeTop: true, child: child!) : child!),
                  ]),
                ),
              ),
            );
          },
          home: Gate(portalOnly: portalOnly),
        ),
      ),
    );
  }
}

/// Decides the first screen from the signed-in account (FR-03).
class Gate extends StatefulWidget {
  const Gate({super.key, required this.portalOnly});
  final bool portalOnly;
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _prefs = p);
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final prefs = _prefs;
    if (prefs == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return StreamBuilder<AuthUser?>(
      stream: repo.auth.changes,
      initialData: repo.auth.current,
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) {
          if (!widget.portalOnly && prefs.getBool('onboarded') != true) {
            return Onboarding(onDone: () {
              prefs.setBool('onboarded', true);
              setState(() {});
            });
          }
          return LoginScreen(portalOnly: widget.portalOnly);
        }
        // A child is using this phone: stay in the child space after a restart.
        final childId = prefs.getString('child_mode');
        if (childId != null && !widget.portalOnly) return ChildSpace(childId: childId, onExit: () => setState(() {}));
        return Live<Doc?>(
          id: user.uid,
          () => repo.watchProfile(user.uid),
          (context, me) {
            if (me == null) return const CompleteProfileScreen();
            if (me['status'] == 'disabled') return const BlockedScreen('This account has been disabled. Contact your centre or the administrator.');
            if (!user.verified) return const VerifyEmailScreen();
            return switch (me['role']) {
              'admin' => const AdminHome(),
              'therapist' || 'staff' => TherapistGate(me: me),
              'parent' => InviteCheck(
                  email: user.email,
                  child: widget.portalOnly ? const BlockedScreen('Parents use the Parwarish mobile app. This web portal is for therapists and staff.') : ParentHome(me: me, onChildMode: () => setState(() {}))),
              _ => const BlockedScreen('Access denied.'),
            };
          },
        );
      },
    );
  }
}

/// Offers a pending staff invitation before showing the parent area.
class InviteCheck extends StatelessWidget {
  const InviteCheck({super.key, required this.email, required this.child});
  final String email;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<Doc?>(() => repo.store.watchDoc('staffInvites/$email'), (context, invite) {
      if (invite == null) return child;
      return Scaffold(
        body: SafeArea(
          child: EmptyState(Icons.badge_outlined, 'You are invited to join a centre as ${invite['title']}',
              action: Column(children: [
                BusyButton(label: 'Accept invitation', onPressed: () => attempt(() => repo.acceptStaffInvite(), success: 'Welcome to the team')),
                TextButton(onPressed: () => signOut(context), child: const Text('Sign out')),
              ])),
        ),
      );
    });
  }
}
