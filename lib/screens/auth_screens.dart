import 'package:flutter/material.dart';
import '../core/validators.dart';
import '../data/repository.dart';
import '../services/localization_service.dart';
import '../ui/kit.dart';

class _Brand extends StatelessWidget {
  const _Brand(this.subtitle);
  final String subtitle;
  @override
  Widget build(BuildContext context) => Column(children: [
        const SizedBox(height: 16),
        ClipRRect(borderRadius: BorderRadius.circular(22), child: Image.asset('assets/images/app_logo.png', height: 88, errorBuilder: (_, _, _) => const Icon(Icons.spa, size: 72))),
        const SizedBox(height: 8),
        Text('Parwarish', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        Padding(padding: const EdgeInsets.only(top: 4, bottom: 20), child: Text(subtitle, textAlign: TextAlign.center)),
      ]);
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
  bool _show = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final repo = AppScope.of(context);
    await attempt(() => repo.auth.signIn(_email.text.trim(), _password.text), success: tr('Welcome back', 'خوش آمدید'));
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(toolbarHeight: 68, actions: [Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: TextButton(onPressed: LocalizationService.instance.toggleLanguage, child: Text(tr('اردو', 'English'))))]),
      body: PageBody(maxWidth: 440, children: [
        _Brand(widget.portalOnly ? 'Therapist and staff portal' : tr('Sign in to continue', 'جاری رکھنے کے لیے سائن ان کریں')),
        Form(
          key: _form,
          child: AutofillGroup(
            child: Column(children: [
              Field(_email, tr('Email', 'ای میل'), validator: Validators.email, keyboard: TextInputType.emailAddress),
              TextFormField(
                controller: _password,
                obscureText: !_show,
                validator: (v) => Validators.required(v, tr('Password', 'پاس ورڈ')),
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(labelText: tr('Password', 'پاس ورڈ'), suffixIcon: IconButton(tooltip: 'Show password', icon: Icon(_show ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _show = !_show))),
              ),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () async {
              if (Validators.email(_email.text) != null) return toast(tr('Type your email above first', 'پہلے اوپر ای میل لکھیں'), Toast.warning);
              await attempt(() => repo.auth.sendPasswordReset(_email.text.trim()), success: tr('If an account exists, a reset link has been sent', 'اگر اکاؤنٹ موجود ہے تو لنک بھیج دیا گیا ہے'));
            },
            child: Text(tr('Forgot password?', 'پاس ورڈ بھول گئے؟')),
          ),
        ),
        ),
        BusyButton(label: tr('Sign in', 'سائن ان'), onPressed: _submit),
        ..._social(context, tr('Continue', 'جاری رکھیں'), role: null),
        const Divider(height: 32),
        if (widget.portalOnly)
          ..._professionalDoors(context, true)
        else ...[
          OutlinedButton(onPressed: () => _openSignUp(context, 'parent', false), child: Text(tr('Create a parent account', 'والدین کا اکاؤنٹ بنائیں'))),
          TextButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfessionalScreen())),
            child: Text(tr('Therapist or staff member?', 'معالج یا عملہ؟')),
          ),
        ],
      ]),
    );
  }
}

/// Role picked on a sign-up screen, so a Google or Apple account finishes as that role.
String? pendingRole;

void _openSignUp(BuildContext context, String role, bool portalOnly) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => SignUpScreen(role: role, portalOnly: portalOnly)));

List<Widget> _professionalDoors(BuildContext context, bool portalOnly) => [
      OutlinedButton(onPressed: () => _openSignUp(context, 'therapist', portalOnly), child: const Text('Register as a therapist')),
      OutlinedButton(onPressed: () => _openSignUp(context, 'staff', portalOnly), child: const Text('Join as invited staff')),
    ];

class ProfessionalScreen extends StatelessWidget {
  const ProfessionalScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Therapists and staff')),
        body: PageBody(maxWidth: 440, children: _professionalDoors(context, false)),
      );
}

Widget _googleIcon() => Image.asset('assets/images/google_g.png', width: 20, height: 20, errorBuilder: (_, _, _) => const Icon(Icons.account_circle_outlined, size: 20));

List<Widget> _social(BuildContext context, String verb, {required String? role}) {
  final repo = AppScope.of(context);
  final nav = Navigator.of(context);
  Future<void> use(String provider) async {
    pendingRole = role;
    final ok = await attempt(() => repo.auth.signInWithProvider(provider));
    // A closed popup is not an error, so only leave the page once signed in.
    if (ok && repo.auth.current != null) nav.popUntil((r) => r.isFirst);
  }

  return [
    BusyButton(outlined: true, leading: _googleIcon(), label: '$verb ${tr('with Google', 'گوگل سے')}', onPressed: () => use('google')),
    BusyButton(outlined: true, icon: Icons.apple, label: '$verb ${tr('with Apple', 'ایپل سے')}', onPressed: () => use('apple')),
  ];
}

/// What the person agrees to depends on who is signing up.
String consentText(String role) => switch (role) {
      'therapist' => tr('I confirm my registration details are true and can be checked. My name and centre will be shown to parents. I will keep family information private and use it only for care.', 'میں تصدیق کرتا/کرتی ہوں کہ میری رجسٹریشن کی معلومات درست ہیں اور ان کی جانچ ہو سکتی ہے۔ میرا نام اور مرکز والدین کو دکھایا جائے گا۔ میں خاندانوں کی معلومات نجی رکھوں گا/گی اور صرف دیکھ بھال کے لیے استعمال کروں گا/گی۔'),
      'staff' => tr('I agree that my name, email and phone are shared with the centre that invited me. I will keep family information private and use it only for care.', 'میں متفق ہوں کہ میرا نام، ای میل اور فون نمبر دعوت دینے والے مرکز کو دیا جائے۔ میں خاندانوں کی معلومات نجی رکھوں گا/گی اور صرف دیکھ بھال کے لیے استعمال کروں گا/گی۔'),
      _ => tr('I agree that when I join a centre, it can see my contact details and my child’s details and progress.', 'میں متفق ہوں کہ جب میں کسی مرکز سے منسلک ہوں تو وہ میری رابطہ معلومات اور میرے بچے کی تفصیلات اور پیش رفت دیکھ سکتا ہے۔'),
    };

Widget consentTile(String role, bool value, ValueChanged<bool> onChanged) => CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v!),
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(consentText(role)),
    );

/// Fields shared by sign-up and by first sign-in with Google or Apple.
class _Details {
  _Details(this.role);
  final String role;
  bool agreed = false;
  final name = TextEditingController(), phone = TextEditingController();
  void dispose() {
    name.dispose();
    phone.dispose();
  }

  List<Widget> fields() => [
        if (role == 'staff') const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('Use the same email your therapist invited. Your name and role come from the invitation.')),
        Field(name, tr('Full name', 'پورا نام'), validator: Validators.name),
        Field(phone, tr('Mobile number', 'موبائل نمبر'), validator: Validators.phone, keyboard: TextInputType.phone, hint: '03001234567'),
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

class _SignUpScreenState extends State<SignUpScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController(), _again = TextEditingController();
  late final _details = _Details(widget.role);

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
    if (ok) nav.popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(switch (widget.role) {
            'therapist' => 'Therapist registration',
            'staff' => 'Staff sign-up',
            _ => tr('Parent account', 'والدین کا اکاؤنٹ'),
          }),
        ),
        body: Form(
          key: _form,
          child: PageBody(maxWidth: 440, children: [
            ..._details.fields(),
            Field(_email, tr('Email', 'ای میل'), validator: Validators.email, keyboard: TextInputType.emailAddress),
            Field(_password, tr('Password', 'پاس ورڈ'), validator: Validators.newPassword, secret: true),
            Field(_again, tr('Repeat password', 'پاس ورڈ دوبارہ'), validator: (v) => v == _password.text ? null : tr('Passwords do not match', 'پاس ورڈ ایک جیسے نہیں'), secret: true),
            consentTile(_details.role, _details.agreed, (v) => setState(() => _details.agreed = v)),
            const SizedBox(height: 8),
            BusyButton(label: tr('Create account', 'اکاؤنٹ بنائیں'), onPressed: _submit),
            const Divider(height: 32),
            ..._social(context, tr('Sign up', 'سائن اپ'), role: widget.role),
          ]),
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
    return Scaffold(
      appBar: AppBar(title: Text(tr('Finish your profile', 'پروفائل مکمل کریں')), actions: [IconButton(tooltip: 'Sign out', onPressed: () => signOut(context), icon: const Icon(Icons.logout))]),
      body: Form(
        key: _form,
        child: PageBody(maxWidth: 440, children: [
          if (details == null) ...[
            const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('This account is not set up yet. How will you use the portal?', textAlign: TextAlign.center)),
            OutlinedButton(onPressed: () => setState(() => _details = _Details('therapist')), child: const Text('I am a therapist')),
            OutlinedButton(onPressed: () => setState(() => _details = _Details('staff')), child: const Text('I am invited staff')),
          ] else ...[
            ...details.fields(),
            consentTile(details.role, details.agreed, (v) => setState(() => details.agreed = v)),
            BusyButton(
              label: tr('Continue', 'جاری رکھیں'),
              onPressed: () async {
                if (!details.agreed) return toast(tr('Tick the agreement to continue', 'جاری رکھنے کے لیے اتفاق پر نشان لگائیں'), Toast.warning);
                if (_form.currentState!.validate()) await attempt(() => details.save(AppScope.of(context)), success: tr('Profile saved', 'محفوظ ہو گیا'));
              },
            ),
          ],
        ]),
      ),
    );
  }
}

class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: EmptyState(Icons.mark_email_unread, tr('Verify your email', 'ای میل کی تصدیق کریں'),
            message: '${tr('We sent a link to', 'ہم نے لنک بھیجا ہے')} ${repo.auth.current?.email}\n${tr('Check your spam folder if you cannot see it.', 'اگر نہ ملے تو اسپیم فولڈر دیکھیں۔')}',
            action: Column(children: [
              BusyButton(label: tr('I have verified', 'تصدیق ہو گئی'), onPressed: () async {
                await attempt(() async {
                  final u = await repo.auth.reload();
                  toast(u?.verified == true ? tr('Email verified', 'ای میل کی تصدیق ہو گئی') : tr('Not verified yet', 'ابھی تصدیق نہیں ہوئی'), u?.verified == true ? Toast.success : Toast.warning);
                });
              }),
              TextButton(onPressed: () => attempt(repo.auth.sendVerification, success: tr('Link sent again', 'لنک دوبارہ بھیج دیا')), child: Text(tr('Send again', 'دوبارہ بھیجیں'))),
              TextButton(onPressed: () => signOut(context), child: Text(tr('Sign out', 'سائن آؤٹ'))),
            ])),
      ),
    );
  }
}

class BlockedScreen extends StatelessWidget {
  const BlockedScreen(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: EmptyState(Icons.lock, message, action: FilledButton(onPressed: () => signOut(context), child: const Text('Sign out')))));
}
