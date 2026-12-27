import 'package:flutter/material.dart';
import '../core/validators.dart';
import '../data/repository.dart';
import '../services/localization_service.dart';
import '../services/session_monitor.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../ui/kit.dart';
import 'auth_screens.dart' show consentText;
import 'parent/pin_store.dart';

void openAccount(BuildContext context, Doc me) => Navigator.push(context, MaterialPageRoute(builder: (_) => AccountScreen(me: me)));

/// Details, password, appearance and sign-out, for every role.
class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key, required this.me});
  final Doc me;
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> with FollowsLanguage {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.me['name']), _phone = TextEditingController(text: widget.me['phone']);
  bool get _parent => widget.me['role'] == 'parent';
  bool get _changed => _name.text.trim() != _saved.$1 || _phone.text.trim() != _saved.$2;
  late (String, String) _saved = ('${widget.me['name'] ?? ''}', '${widget.me['phone'] ?? ''}');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _password() async {
    final repo = AppScope.of(context);
    final form = GlobalKey<FormState>();
    final old = TextEditingController(), next = TextEditingController(), again = TextEditingController();
    await sheet(
      context,
      title: tr('Change password', 'پاس ورڈ بدلیں'),
      (c, _) => [
        Form(
          key: form,
          child: Column(children: [
            PasswordField(old, tr('Current password', 'موجودہ پاس ورڈ'), validator: (v) => Validators.required(v, tr('Password', 'پاس ورڈ'))),
            PasswordField(next, tr('New password', 'نیا پاس ورڈ'), isNew: true, meter: true, email: () => repo.auth.current?.email ?? '', validator: (v) => Validators.newPassword(v, email: repo.auth.current?.email)),
            PasswordField(again, tr('Repeat new password', 'نیا پاس ورڈ دوبارہ'), isNew: true, validator: (v) => v == next.text ? null : tr('Passwords do not match', 'پاس ورڈ ایک جیسے نہیں')),
          ]),
        ),
        BusyButton(
          label: tr('Save password', 'پاس ورڈ محفوظ کریں'),
          onPressed: () async {
            if (!form.currentState!.validate()) return;
            if (await attempt(() => repo.changePassword(old.text, next.text), success: tr('Password changed', 'پاس ورڈ بدل گیا')) && c.mounted) Navigator.pop(c);
          },
        ),
      ],
    );
  }

  Future<void> _resetPin() async {
    final repo = AppScope.of(context);
    // Forgetting the PIN is recovered by signing in again.
    if (!await confirm(context, title: tr('Reset PIN?', 'پن ہٹائیں؟'), message: tr('You will be signed out. Sign in again to create a new PIN.', 'آپ سائن آؤٹ ہوں گے۔ دوبارہ سائن ان کر کے نیا پن بنائیں۔'), danger: true)) return;
    await PinStore(repo.uid).clear();
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await attempt(repo.auth.signOut, success: tr('PIN removed', 'پن ہٹا دیا گیا'));
  }

  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    final theme = ThemeService.instance;
    final role = widget.me['role'] as String;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Account', 'اکاؤنٹ'))),
      body: PageBody(maxWidth: 620, children: [
        PanelRow(leading: PersonAvatar(_saved.$1, size: 54), title: _saved.$1, subtitle: '${widget.me['email'] ?? ''}\n${switch (role) { 'parent' => tr('Parent', 'والدین'), 'therapist' => 'Therapist', 'staff' => 'Staff', _ => 'Administrator' }}'),
        Section(tr('Your details', 'آپ کی معلومات')),
        Form(
          key: _form,
          onChanged: () => setState(() {}),
          child: Column(children: [
            Field(_name, tr('Full name', 'پورا نام'), icon: Icons.person_outline_rounded, validator: Validators.name, enabled: _parent, helper: _parent ? null : 'Verified name. Ask an administrator to change it.'),
            Field(_phone, tr('Mobile number', 'موبائل نمبر'), icon: Icons.phone_outlined, validator: Validators.phone, keyboard: TextInputType.phone),
          ]),
        ),
        BusyButton(
          label: tr('Save changes', 'محفوظ کریں'),
          onPressed: !_changed
              ? null
              : () async {
                  if (!_form.currentState!.validate()) return;
                  if (await attempt(() => repo.updateProfile(name: _parent ? _name.text : null, phone: _phone.text), success: tr('Details saved', 'معلومات محفوظ ہو گئیں')) && mounted) {
                    setState(() => _saved = (_name.text.trim(), _phone.text.trim()));
                  }
                },
        ),
        Section(tr('Appearance', 'انداز')),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_parent) ChoiceRow<bool>(label: tr('Language', 'زبان'), options: const [(false, 'English'), (true, 'اردو')], value: LocalizationService.instance.isUrdu, onChanged: (v) => LocalizationService.instance.setLocale(v ? 'ur' : 'en')),
            ChoiceRow<ThemeMode>(label: tr('Theme', 'تھیم'), options: [(ThemeMode.system, tr('Same as phone', 'فون جیسا')), (ThemeMode.light, tr('Light', 'روشن')), (ThemeMode.dark, tr('Dark', 'گہرا'))], value: theme.currentThemeMode, onChanged: (v) => setState(() => theme.setThemeMode(v))),
            ChoiceRow<double>(label: tr('Text size', 'تحریر کا سائز'), options: [(1.0, tr('Normal', 'عام')), (1.15, tr('Large', 'بڑا')), (1.3, tr('Extra large', 'بہت بڑا'))], value: theme.currentFontScale, onChanged: (v) => setState(() => theme.setFontScale(v))),
            Text(tr('Colour', 'رنگ'), style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 10),
            Wrap(spacing: 11, runSpacing: 11, children: [
              for (final c in AppColorScheme.values)
                Semantics(
                  button: true,
                  selected: c == theme.currentColorScheme,
                  label: c.name,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => theme.setColorScheme(c)),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: AppTheme.getPrimaryColor(c), boxShadow: Brand.shadow(context)),
                      child: c == theme.currentColorScheme ? const Icon(Icons.check_rounded, color: Colors.white) : null,
                    ),
                  ),
                ),
            ]),
          ]),
        ),
        Section(tr('Security', 'سیکیورٹی')),
        if (repo.auth.hasPassword)
          PanelRow(leading: const IconTile(Icons.password_rounded), title: tr('Change password', 'پاس ورڈ بدلیں'), onTap: _password)
        else
          PanelRow(leading: const IconTile(Icons.g_mobiledata_rounded), title: tr('You sign in with Google', 'آپ گوگل سے سائن ان کرتے ہیں'), subtitle: tr('Your password is managed in your Google account.', 'پاس ورڈ گوگل اکاؤنٹ میں ہے۔')),
        if (_parent)
          PanelRow(leading: const IconTile(Icons.pin_outlined), title: tr('Reset parent PIN', 'پن دوبارہ بنائیں'), subtitle: tr('For when you have forgotten it', 'اگر آپ بھول گئے ہوں'), onTap: _resetPin)
        else
          PanelRow(leading: const IconTile(Icons.timer_outlined), title: 'Automatic sign-out', subtitle: 'After ${SessionMonitor.limit.inMinutes} minutes without use'),
        Section(tr('Privacy', 'رازداری')),
        Notice(role == 'admin' ? 'Your approvals and account changes are kept in the activity log.' : consentText(role), icon: Icons.privacy_tip_outlined),
        const SizedBox(height: 12),
        OutlinedButton.icon(onPressed: () => signOut(context), icon: const Icon(Icons.logout_rounded), label: Text(tr('Sign out', 'سائن آؤٹ'))),
      ]),
    );
  }
}
