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
import 'screens/parent/pin_store.dart';
import 'screens/therapist/therapist_home.dart';
import 'services/localization_service.dart';
import 'services/session_monitor.dart';
import 'services/theme_service.dart';
import 'theme/app_theme.dart';
import 'ui/kit.dart';

class ParwarishApp extends StatefulWidget {
  const ParwarishApp({super.key, required this.repo, this.portalOnly = false});
  final Repository repo;

  /// The web build serves therapists, staff and admins.
  final bool portalOnly;
  @override
  State<ParwarishApp> createState() => _ParwarishAppState();
}

class _ParwarishAppState extends State<ParwarishApp> {
  late final _session = SessionMonitor(onWarn: _warn, onExpire: expire);

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    _session.stop();
    super.dispose();
  }

  bool _key(KeyEvent _) {
    _session.touch();
    return false;
  }

  void _warn() {
    final context = navigatorKey.currentContext;
    if (context == null) return;
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        icon: const Icon(Icons.timer_outlined, size: 34),
        title: const Text('Still there?', textAlign: TextAlign.center),
        content: const Text('To protect the children’s records you will be signed out in one minute.', textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [FilledButton(onPressed: () => Navigator.pop(c), child: const Text('Stay signed in'))],
      ),
    );
  }

  Future<void> expire() async {
    _session.stop();
    navigatorKey.currentState?.popUntil((r) => r.isFirst);
    await attempt(widget.repo.auth.signOut);
    toast('You were signed out because the app was not used for ${SessionMonitor.limit.inMinutes} minutes.', Toast.info);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeService.instance;
    return AppScope(
      repo: widget.repo,
      child: AnimatedBuilder(
        animation: Listenable.merge([LocalizationService.instance.currentLocale, theme.themeModeNotifier, theme.colorSchemeNotifier, theme.fontScaleNotifier]),
        builder: (context, _) => MaterialApp(
          title: 'Parwarish.ai',
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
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
                systemNavigationBarColor: Theme.of(context).colorScheme.surface,
                systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
              ),
              child: MediaQuery(
                data: media.copyWith(textScaler: media.textScaler.clamp(minScaleFactor: theme.currentFontScale, maxScaleFactor: 1.6)),
                child: Directionality(
                  textDirection: LocalizationService.instance.isUrdu ? TextDirection.rtl : TextDirection.ltr,
                  child: Listener(
                    behavior: HitTestBehavior.translucent,
                    onPointerDown: (_) => _session.touch(),
                    onPointerSignal: (_) => _session.touch(),
                    child: OfflineBanner(child: child!),
                  ),
                ),
              ),
            );
          },
          home: Gate(portalOnly: widget.portalOnly, session: _session, onExpired: expire),
        ),
      ),
    );
  }
}

/// Decides the first screen from the signed-in account (FR-03).
class Gate extends StatefulWidget {
  const Gate({super.key, required this.portalOnly, required this.session, required this.onExpired});
  final bool portalOnly;
  final SessionMonitor session;
  final Future<void> Function() onExpired;
  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  SharedPreferences? _prefs;

  /// A sign-in remembered from before a long break.
  bool _stale = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      _stale = AppScope.of(context).auth.current != null && SessionMonitor.stale(p, DateTime.now());
      setState(() => _prefs = p);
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
      // Fade whenever the account moves between signed out, child space and dashboards.
      builder: (context, snapshot) {
        final user = snapshot.data;
        if (user == null) _stale = false;
        final screen = _screen(repo, prefs, user);
        return fadeTo(screen, '${user?.uid}|${screen.runtimeType}|${user == null ? '' : ChildMode.read(prefs, user.uid)}');
      },
    );
  }

  Widget _guard(Widget child) => _SessionGuard(session: widget.session, stale: _stale, onExpired: widget.onExpired, child: child);

  Widget _screen(Repository repo, SharedPreferences prefs, AuthUser? user) {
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
    final childId = ChildMode.read(prefs, user.uid);
    if (childId != null && !widget.portalOnly) return ChildSpace(childId: childId, onExit: () => setState(() {}));
    return Live<Doc?>(
      id: '${user.uid}${user.verified}',
      () => repo.watchProfile(user.uid),
      (context, me) {
        if (me == null) return CompleteProfileScreen(portalOnly: widget.portalOnly);
        if (me['status'] == 'disabled') return const BlockedScreen('This account has been disabled', 'Contact your centre or the administrator.');
        if (!user.verified) return const VerifyEmailScreen();
        return switch (me['role']) {
          'admin' => _guard(AdminHome(me: me)),
          'therapist' || 'staff' => _guard(TherapistGate(me: me)),
          'parent' => InviteCheck(
              child: widget.portalOnly
                  ? const BlockedScreen('This portal is for centres', 'Parents use the Parwarish mobile app. This website is for therapists and staff.')
                  : ParentHome(me: me, onChildMode: () => setState(() {}))),
          _ => const BlockedScreen('Access denied', 'This account has no role. Contact the administrator.'),
        };
      },
    );
  }
}

/// Runs the inactivity timer while a professional's dashboard is open.
class _SessionGuard extends StatefulWidget {
  const _SessionGuard({required this.session, required this.stale, required this.onExpired, required this.child});
  final SessionMonitor session;
  final bool stale;
  final Future<void> Function() onExpired;
  final Widget child;
  @override
  State<_SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<_SessionGuard> {
  @override
  void initState() {
    super.initState();
    if (widget.stale) {
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.onExpired());
    } else {
      widget.session.start();
    }
  }

  @override
  void dispose() {
    widget.session.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Offers a pending staff invitation before showing the parent area.
class InviteCheck extends StatelessWidget {
  const InviteCheck({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Live<Doc?>(repo.watchMyInvite, (context, invite) {
      if (invite == null) return child;
      return Scaffold(
        body: SafeArea(
          child: EmptyState(Icons.badge_outlined, 'You are invited to join a centre',
              message: 'Role: ${invite['title']}. If you accept, this becomes a staff account.',
              action: Column(children: [
                BusyButton(label: 'Accept invitation', icon: Icons.check_rounded, onPressed: () => attempt(() => repo.acceptStaffInvite(), success: 'Welcome to the team')),
                BusyButton(
                    label: 'Decline',
                    outlined: true,
                    onPressed: () async {
                      if (await confirm(context, title: 'Decline this invitation?', message: 'The centre can invite you again later.', action: 'Decline', danger: true)) await attempt(repo.declineStaffInvite, success: 'Invitation declined');
                    }),
                const SizedBox(height: 8),
                TextButton(onPressed: () => signOut(context), child: const Text('Sign out')),
              ])),
        ),
      );
    });
  }
}
