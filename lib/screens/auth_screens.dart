import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/validators.dart';
import '../data/repository.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';
import '../ui/kit.dart';

/// The frame for every signed-out page: brand panel beside the form on wide
/// screens, logo above it on phones.
class _AuthFrame extends StatelessWidget {
  const _AuthFrame({required this.title, this.subtitle, required this.children, this.portal = false, this.logo = false});
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final bool portal, logo;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final canBack = Navigator.canPop(context);
    Widget form({required bool wide}) => SafeArea(
          child: Center(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    if (canBack) const BackButton(),
                    const Spacer(),
                    TextButton.icon(onPressed: LocalizationService.instance.toggleLanguage, icon: const Icon(Icons.translate_rounded, size: 18), label: Text(tr('اردو', 'English'))),
                  ]),
                  if (logo && !wide) const Padding(padding: EdgeInsets.only(top: 12, bottom: 4), child: Center(child: _Logo(88))),
                  const SizedBox(height: 14),
                  Text(title, textAlign: logo && !wide ? TextAlign.center : TextAlign.start, style: t.headlineMedium?.copyWith(fontSize: 27)),
                  if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(subtitle!, textAlign: logo && !wide ? TextAlign.center : TextAlign.start, style: t.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant))),
                  const SizedBox(height: 22),
                  ...children,
                ]),
              ),
            ),
          ),
        );
    return Scaffold(
      body: LayoutBuilder(builder: (context, box) {
        if (box.maxWidth < 900) return form(wide: false);
        return Row(children: [Expanded(flex: 5, child: _BrandPanel(portal: portal)), Expanded(flex: 6, child: form(wide: true))]);
      }),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo(this.size);
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(size * .28), boxShadow: Brand.shadow(context, raised: true)),
        clipBehavior: Clip.antiAlias,
        child: Image.asset('assets/images/app_logo.png', semanticLabel: 'Parwarish', errorBuilder: (_, _, _) => IconTile(Icons.spa_rounded, size: size)),
      );
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel({required this.portal});
  final bool portal;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final points = portal
        ? const [(Icons.child_care_rounded, 'Every child’s plan, progress and review in one place'), (Icons.groups_rounded, 'Staff see only the children assigned to them'), (Icons.verified_user_rounded, 'Centres are checked before they can enrol anyone')]
        : [(Icons.child_care_rounded, tr('Calm games and daily activities', 'پرسکون کھیل اور روزانہ سرگرمیاں')), (Icons.insights_rounded, tr('See what your child did today', 'دیکھیں بچے نے آج کیا کیا')), (Icons.rate_review_rounded, tr('Read your therapist’s review', 'معالج کی رائے پڑھیں'))];
    return Padding(
      padding: const EdgeInsets.all(18),
      child: DecoratedBox(
        decoration: BoxDecoration(gradient: Brand.hero(Theme.of(context).colorScheme), borderRadius: BorderRadius.circular(32), boxShadow: Brand.shadow(context, raised: true)),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(44),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const _Logo(92),
                const SizedBox(height: 26),
                Text('Parwarish.ai', style: t.displaySmall?.copyWith(color: Colors.white)),
                const SizedBox(height: 6),
                Text(portal ? 'Therapist and staff portal' : tr('Everyday skills, practised together', 'روزمرہ مہارتیں، مل کر'), style: t.titleMedium?.copyWith(color: Colors.white.withValues(alpha: .92), fontWeight: FontWeight.w500)),
                const SizedBox(height: 34),
                for (final (icon, text) in points)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Row(children: [
                      Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: Colors.white, size: 22)),
                      const SizedBox(width: 15),
                      Expanded(child: Text(text, style: t.bodyLarge?.copyWith(color: Colors.white, fontWeight: FontWeight.w500))),
                    ]),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Or extends StatelessWidget {
  const _Or();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          const Expanded(child: Divider(height: 1)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 14), child: Text(tr('or', 'یا'), style: Theme.of(context).textTheme.bodySmall)),
          const Expanded(child: Divider(height: 1)),
        ]),
      );
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.portalOnly = false});
  final bool portalOnly;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final repo = AppScope.of(context);
    pendingRole = null;
    final ok = await attempt(() => repo.auth.signIn(_email.text.trim(), _password.text), success: tr('Signed in', 'سائن ان ہو گیا'));
    if (ok) TextInput.finishAutofillContext();
  }

  Future<void> _forgot() async {
    final repo = AppScope.of(context);
    final email = TextEditingController(text: _email.text.trim());
    final form = GlobalKey<FormState>();
    await sheet(
      context,
      title: tr('Reset your password', 'پاس ورڈ دوبارہ بنائیں'),
      subtitle: tr('We will email you a link to choose a new one.', 'ہم نیا پاس ورڈ بنانے کا لنک ای میل کریں گے۔'),
      (c, _) => [
        Form(key: form, child: Field(email, tr('Email', 'ای میل'), icon: Icons.mail_outline_rounded, validator: Validators.email, keyboard: TextInputType.emailAddress)),
        BusyButton(
          label: tr('Send link', 'لنک بھیجیں'),
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            // The same words whether or not the account exists, so nobody can
            // use this page to find out who has one.
            final ok = await attempt(() => repo.auth.sendPasswordReset(email.text.trim()), success: tr('If an account exists, a reset link has been sent. Check spam too.', 'اگر اکاؤنٹ موجود ہے تو لنک بھیج دیا گیا ہے۔ اسپیم بھی دیکھیں۔'));
            if (ok && c.mounted) Navigator.pop(c);
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => _AuthFrame(
        portal: widget.portalOnly,
        logo: true,
        title: tr('Welcome', 'خوش آمدید'),
        subtitle: widget.portalOnly ? 'Therapist and staff portal' : tr('Sign in to continue', 'جاری رکھنے کے لیے سائن ان کریں'),
        children: [
          Form(
            key: _form,
            child: AutofillGroup(
              child: Column(children: [
                Field(_email, tr('Email', 'ای میل'), icon: Icons.mail_outline_rounded, validator: Validators.email, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.email]),
                PasswordField(_password, tr('Password', 'پاس ورڈ'), validator: (v) => Validators.required(v, tr('Password', 'پاس ورڈ')), onSubmitted: _submit),
              ]),
            ),
          ),
          Align(alignment: AlignmentDirectional.centerEnd, child: TextButton(onPressed: _forgot, child: Text(tr('Forgot password?', 'پاس ورڈ بھول گئے؟')))),
          const SizedBox(height: 10),
          BusyButton(label: tr('Sign in', 'سائن ان'), onPressed: _submit),
          const _Or(),
          _google(context, tr('Continue', 'جاری رکھیں'), role: null),
          const SizedBox(height: 18),
          Text(tr('New to Parwarish?', 'پہلی بار آئے ہیں؟'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          if (widget.portalOnly)
            ..._professionalDoors(context, true)
          else ...[
            column(OutlinedButton(onPressed: () => _openSignUp(context, 'parent', false), child: Text(tr('Create a parent account', 'والدین کا اکاؤنٹ بنائیں')))),
            column(TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfessionalScreen())),
              child: Text(tr('Therapist or staff member?', 'معالج یا عملہ؟')),
            )),
          ],
        ],
      );
}

/// Role picked on a sign-up screen, so a Google account finishes as that role.
String? pendingRole;

void _openSignUp(BuildContext context, String role, bool portalOnly) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => SignUpScreen(role: role, portalOnly: portalOnly)));

List<Widget> _professionalDoors(BuildContext context, bool portalOnly) => [
      column(OutlinedButton(onPressed: () => _openSignUp(context, 'therapist', portalOnly), child: const Text('Register as a therapist'))),
      column(OutlinedButton(onPressed: () => _openSignUp(context, 'staff', portalOnly), child: const Text('Join as invited staff'))),
    ];

class ProfessionalScreen extends StatelessWidget {
  const ProfessionalScreen({super.key});
  @override
  Widget build(BuildContext context) => _AuthFrame(
        portal: true,
        title: 'Therapists and staff',
        subtitle: 'Therapists are checked by an administrator. Staff need an invitation from their centre.',
        children: _professionalDoors(context, false),
      );
}

Widget _google(BuildContext context, String verb, {required String? role}) {
  final repo = AppScope.of(context);
  final nav = Navigator.of(context);
  return BusyButton(
    outlined: true,
    leading: Image.asset('assets/images/google_g.png', width: 20, height: 20, excludeFromSemantics: true, errorBuilder: (_, _, _) => const SizedBox.shrink()),
    label: '$verb ${tr('with Google', 'گوگل سے')}',
    onPressed: () async {
      pendingRole = role;
      final ok = await attempt(() => repo.auth.signInWithGoogle());
      // A closed popup is not an error, so only leave the page once signed in.
      if (ok && repo.auth.current != null) nav.popUntil((r) => r.isFirst);
    },
  );
}

/// What the person agrees to depends on who is signing up.
String consentText(String role) => switch (role) {
      'therapist' => tr('I confirm my registration details are true and can be checked. My name and centre will be shown to parents. I will keep family information private and use it only for care.', 'میں تصدیق کرتا/کرتی ہوں کہ میری رجسٹریشن کی معلومات درست ہیں اور ان کی جانچ ہو سکتی ہے۔ میرا نام اور مرکز والدین کو دکھایا جائے گا۔ میں خاندانوں کی معلومات نجی رکھوں گا/گی اور صرف دیکھ بھال کے لیے استعمال کروں گا/گی۔'),
      'staff' => tr('I agree that my name, email and phone are shared with the centre that invited me. I will keep family information private and use it only for care.', 'میں متفق ہوں کہ میرا نام، ای میل اور فون نمبر دعوت دینے والے مرکز کو دیا جائے۔ میں خاندانوں کی معلومات نجی رکھوں گا/گی اور صرف دیکھ بھال کے لیے استعمال کروں گا/گی۔'),
      _ => tr('I agree that when I join a centre, it can see my contact details and my child’s details and progress.', 'میں متفق ہوں کہ جب میں کسی مرکز سے منسلک ہوں تو وہ میری رابطہ معلومات اور میرے بچے کی تفصیلات اور پیش رفت دیکھ سکتا ہے۔'),
    };

class _ConsentTile extends StatelessWidget {
  const _ConsentTile(this.role, this.value, this.onChanged);
  final String role;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Panel(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.zero,
      border: value ? cs.primary : null,
      child: CheckboxListTile(
        value: value,
        onChanged: (v) => onChanged(v!),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: const EdgeInsets.fromLTRB(8, 6, 16, 6),
        title: Text(consentText(role), style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 13.5)),
      ),
    );
  }
}

/// Fields shared by sign-up and by first sign-in with Google.
class _Details {
  _Details(this.role);
  final String role;
  bool agreed = false;
  final name = TextEditingController(), phone = TextEditingController();
  void dispose() {
    name.dispose();
    phone.dispose();
  }

  bool get touched => name.text.isNotEmpty || phone.text.isNotEmpty;

  List<Widget> fields() => [
        if (role == 'staff') const Notice('Use the same email your therapist invited. Your name and job title come from the invitation.', icon: Icons.badge_outlined),
        Field(name, tr('Full name', 'پورا نام'), icon: Icons.person_outline_rounded, validator: Validators.name, capital: TextCapitalization.words, autofill: const [AutofillHints.name]),
        Field(phone, tr('Mobile number', 'موبائل نمبر'), icon: Icons.phone_outlined, validator: Validators.phone, keyboard: TextInputType.phone, hint: '03001234567', autofill: const [AutofillHints.telephoneNumber]),
      ];

  /// Staff start as a plain account and are promoted when the invite is accepted.
  Future<void> save(Repository repo) => repo.createProfile(role: role == 'therapist' ? 'therapist' : 'parent', name: name.text, phone: phone.text);
}

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, required this.role, required this.portalOnly});
  final String role;
  final bool portalOnly;
  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> with FollowsLanguage {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController(), _again = TextEditingController();
  late final _details = _Details(widget.role);
  bool _done = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _again.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return toast(tr('Please fix the highlighted fields', 'نشان زد خانے درست کریں'), Toast.warning);
    if (!_details.agreed) return toast(tr('Tick the agreement to continue', 'جاری رکھنے کے لیے اتفاق پر نشان لگائیں'), Toast.warning);
    final repo = AppScope.of(context);
    final nav = Navigator.of(context);
    pendingRole = widget.role;
    final ok = await attempt(() async {
      await repo.auth.signUp(_email.text.trim(), _password.text);
      await _details.save(repo);
    }, success: tr('Account created. Check your email to verify it.', 'اکاؤنٹ بن گیا۔ تصدیق کے لیے ای میل دیکھیں۔'));
    // If only the profile failed, the first screen offers to finish it.
    if (ok || repo.auth.current != null) {
      _done = true;
      nav.popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) => UnsavedGuard(
        dirty: () => !_done && (_details.touched || _email.text.isNotEmpty || _password.text.isNotEmpty),
        child: _AuthFrame(
          portal: widget.role != 'parent',
          title: switch (widget.role) { 'therapist' => 'Therapist registration', 'staff' => 'Staff sign-up', _ => tr('Parent account', 'والدین کا اکاؤنٹ') },
          subtitle: switch (widget.role) {
            'therapist' => 'After this you will enter your AHPC or PMDC number.',
            'staff' => 'For people invited by a centre.',
            _ => tr('Follow your child’s progress and work with a therapist.', 'بچے کی پیش رفت دیکھیں اور معالج کے ساتھ کام کریں۔'),
          },
          children: [
            Form(
              key: _form,
              child: AutofillGroup(
                child: Column(children: [
                  ..._details.fields(),
                  Field(_email, tr('Email', 'ای میل'), icon: Icons.mail_outline_rounded, validator: Validators.email, keyboard: TextInputType.emailAddress, autofill: const [AutofillHints.newUsername]),
                  PasswordField(_password, tr('Password', 'پاس ورڈ'), isNew: true, meter: true, email: () => _email.text, validator: (v) => Validators.newPassword(v, email: _email.text)),
                  PasswordField(_again, tr('Repeat password', 'پاس ورڈ دوبارہ'), isNew: true, validator: (v) => v == _password.text ? null : tr('Passwords do not match', 'پاس ورڈ ایک جیسے نہیں')),
                ]),
              ),
            ),
            _ConsentTile(_details.role, _details.agreed, (v) => setState(() => _details.agreed = v)),
            BusyButton(label: tr('Create account', 'اکاؤنٹ بنائیں'), onPressed: _submit),
            const _Or(),
            _google(context, tr('Sign up', 'سائن اپ'), role: widget.role),
          ],
        ),
      );
}

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key, this.portalOnly = false});
  final bool portalOnly;
  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileState();
}

class _CompleteProfileState extends State<CompleteProfileScreen> {
  final _form = GlobalKey<FormState>();
  _Details? _details;

  @override
  void initState() {
    super.initState();
    // The phone app is for parents unless another door was used.
    final role = pendingRole ?? (widget.portalOnly ? null : 'parent');
    if (role != null) _details = _Details(role);
  }

  @override
  void dispose() {
    _details?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    return _AuthFrame(
      portal: widget.portalOnly,
      title: tr('Finish your profile', 'پروفائل مکمل کریں'),
      subtitle: details == null ? 'This account is not set up yet. How will you use the portal?' : AppScope.of(context).auth.current?.email,
      children: [
        if (details == null) ...[
          column(OutlinedButton(onPressed: () => setState(() => _details = _Details('therapist')), child: const Text('I am a therapist'))),
          column(OutlinedButton(onPressed: () => setState(() => _details = _Details('staff')), child: const Text('I am invited staff'))),
        ] else ...[
          Form(key: _form, child: Column(children: details.fields())),
          _ConsentTile(details.role, details.agreed, (v) => setState(() => details.agreed = v)),
          BusyButton(
            label: tr('Continue', 'جاری رکھیں'),
            onPressed: () async {
              if (!_form.currentState!.validate()) return;
              if (!details.agreed) return toast(tr('Tick the agreement to continue', 'جاری رکھنے کے لیے اتفاق پر نشان لگائیں'), Toast.warning);
              await attempt(() => details.save(AppScope.of(context)), success: tr('Profile saved', 'محفوظ ہو گیا'));
            },
          ),
        ],
        column(TextButton(onPressed: () => signOut(context), child: Text(tr('Sign out', 'سائن آؤٹ')))),
      ],
    );
  }
}

/// Waits for the person to open the link in their mail, and moves on by itself
/// when they do.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailState();
}

class _VerifyEmailState extends State<VerifyEmailScreen> {
  static const _wait = 60;
  Timer? _timer;
  int _ticks = 0, _resendAt = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _ticks++);
      if (_ticks % 5 == 0) AppScope.of(context).auth.reload().then((_) {}, onError: (_) {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final left = _resendAt - _ticks;
    return Scaffold(
      body: SafeArea(
        child: EmptyState(Icons.mark_email_unread_rounded, tr('Verify your email', 'ای میل کی تصدیق کریں'),
            message: '${tr('We sent a link to', 'ہم نے لنک بھیجا ہے')} ${repo.auth.current?.email}\n${tr('Open it and this page will move on by itself. Check your spam folder if you cannot see it.', 'اسے کھولیں، یہ صفحہ خود آگے بڑھ جائے گا۔ اگر نہ ملے تو اسپیم فولڈر دیکھیں۔')}',
            action: Column(children: [
              BusyButton(
                  label: tr('I have verified', 'تصدیق ہو گئی'),
                  onPressed: () => attempt(() async {
                        final ok = (await repo.auth.reload())?.verified == true;
                        toast(ok ? tr('Email verified', 'ای میل کی تصدیق ہو گئی') : tr('Not verified yet', 'ابھی تصدیق نہیں ہوئی'), ok ? Toast.success : Toast.warning);
                      })),
              BusyButton(
                  outlined: true,
                  label: left > 0 ? '${tr('Send again in', 'دوبارہ بھیجیں')} $left' : tr('Send again', 'دوبارہ بھیجیں'),
                  onPressed: left > 0
                      ? null
                      : () async {
                          if (await attempt(repo.auth.sendVerification, success: tr('Link sent again', 'لنک دوبارہ بھیج دیا')) && mounted) setState(() => _resendAt = _ticks + _wait);
                        }),
              const SizedBox(height: 8),
              TextButton(onPressed: () => signOut(context), child: Text(tr('Use a different account', 'دوسرا اکاؤنٹ استعمال کریں'))),
            ])),
      ),
    );
  }
}

class BlockedScreen extends StatelessWidget {
  const BlockedScreen(this.title, this.message, {super.key});
  final String title, message;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: EmptyState(Icons.lock_outline_rounded, title, message: message, action: FilledButton(onPressed: () => signOut(context), child: Text(tr('Sign out', 'سائن آؤٹ'))))));
}
