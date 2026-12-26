import 'dart:async';
import 'package:flutter/material.dart';
import '../data/auth_gateway.dart';
import '../data/repository.dart';
import '../services/localization_service.dart';

/// Gives every screen access to the repository.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.repo, required super.child});
  final Repository repo;
  static Repository of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<AppScope>()!.repo;
  @override
  bool updateShouldNotify(AppScope old) => old.repo != repo;
}

/// Bilingual text for parent and child screens.
String tr(String en, String ur) => LocalizationService.instance.isUrdu ? ur : en;

final messengerKey = GlobalKey<ScaffoldMessengerState>();

enum Toast { success, error, warning, info }

void toast(String message, [Toast kind = Toast.success]) {
  final (color, icon) = switch (kind) {
    Toast.success => (const Color(0xFF3C6E55), Icons.check_circle),
    Toast.error => (const Color(0xFF9F3F37), Icons.error),
    Toast.warning => (const Color(0xFF8A5316), Icons.warning_amber),
    Toast.info => (const Color(0xFF3F4C8C), Icons.info),
  };
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: color,
      duration: const Duration(seconds: 4),
      content: Row(children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(color: Colors.white))),
      ]),
    ));
}

/// Runs an action, showing a success toast or the error. Returns true on success.
Future<bool> attempt(Future<void> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null) toast(success);
    return true;
  } on AppError catch (e) {
    toast(e.message, Toast.error);
  } catch (e, s) {
    debugPrint('$e\n$s');
    if ('$e'.contains('permission-denied')) {
      toast(tr('The server refused this request. Please contact support.', 'سرور نے یہ درخواست رد کر دی۔'), Toast.error);
      return false;
    }
    toast(tr('Something went wrong. Please check your connection and try again.', 'کچھ غلط ہو گیا۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔'), Toast.error);
  }
  return false;
}

Future<bool> confirm(BuildContext context, {required String title, required String message, String? action, bool danger = false}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        icon: Icon(danger ? Icons.warning_amber_rounded : Icons.help_outline, size: 36, color: danger ? Theme.of(c).colorScheme.error : null),
        title: Text(title, textAlign: TextAlign.center),
        content: SingleChildScrollView(child: Text(message, textAlign: TextAlign.center)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Cancel', 'منسوخ'))),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: Theme.of(c).colorScheme.error) : null,
            onPressed: () => Navigator.pop(c, true),
            child: Text(action ?? tr('Confirm', 'تصدیق')),
          ),
        ],
      ),
    ) ??
    false;

/// A button that shows progress and ignores repeat taps while working.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed, this.icon, this.tonal = false, this.outlined = false, this.leading, this.expand = true});
  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final Widget? leading;
  final bool tonal, outlined, expand;
  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = _busy
        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 10)],
            if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 8)],
            Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
          ]);
    final onTap = _busy || widget.onPressed == null ? null : _run;
    final style = ButtonStyle(minimumSize: WidgetStatePropertyAll(Size(widget.expand ? double.infinity : 64, 48)));
    final button = widget.outlined
        ? OutlinedButton(onPressed: onTap, style: style, child: child)
        : widget.tonal
            ? FilledButton.tonal(onPressed: onTap, style: style, child: child)
            : FilledButton(onPressed: onTap, style: style, child: child);
    return widget.expand ? _column(button) : button;
  }
}

/// Stops a button stretching across a wide screen and keeps it apart from its neighbours.
Widget _column(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Center(heightFactor: 1, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 360), child: SizedBox(width: double.infinity, child: child))),
    );

Widget _tidy(Widget w) => w is ButtonStyleButton ? _column(w) : w;

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.title, {super.key, this.message = '', this.action});
  final IconData icon;
  final String title, message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            if (message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(message, textAlign: TextAlign.center)),
            if (action != null) Padding(padding: const EdgeInsets.only(top: 16), child: _tidy(action!)),
          ]),
        ),
      );
}

/// Cross-fades when a different screen or tab takes this place.
Widget fadeTo(Widget child, [Object? key]) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      child: KeyedSubtree(key: ValueKey(key ?? child.runtimeType), child: child),
    );

/// Loading, error and data states for a stream.
class Live<T> extends StatefulWidget {
  const Live(this.stream, this.builder, {super.key, this.id});
  final Stream<T> Function() stream;
  final Widget Function(BuildContext, T) builder;

  /// Change this to subscribe again.
  final Object? id;
  @override
  State<Live<T>> createState() => _LiveState<T>();
}

class _LiveState<T> extends State<Live<T>> {
  late Stream<T> _stream = widget.stream();
  @override
  void didUpdateWidget(Live<T> old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _stream = widget.stream();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<T>(
        stream: _stream,
        builder: (context, s) {
          // Some of these are whole screens, so give those a page of their own.
          final fullPage = Scaffold.maybeOf(context) == null;
          Widget page(Widget child) => fullPage ? Scaffold(body: SafeArea(child: child)) : child;
          if (s.hasError) {
            debugPrint('Load failed: ${s.error}');
            final retry = FilledButton.tonal(onPressed: () => setState(() => _stream = widget.stream()), child: Text(tr('Retry', 'دوبارہ')));
            return page(EmptyState(Icons.cloud_off, tr('Could not load this', 'لوڈ نہیں ہو سکا'),
                message: s.error is Refused
                    ? '${tr('The server refused access to this account.', 'سرور نے رسائی رد کر دی۔')}\n${(s.error as Refused).what}'
                    : '${s.error}'.contains('permission-denied') ? tr('The server refused access to this account.', 'سرور نے رسائی رد کر دی۔') : tr('Check your internet connection.', 'اپنا انٹرنیٹ چیک کریں۔'),
                action: fullPage ? Column(children: [retry, TextButton(onPressed: () => signOut(context), child: Text(tr('Sign out', 'سائن آؤٹ')))]) : retry));
          }
          if (s.connectionState == ConnectionState.waiting) {
            return page(const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())));
          }
          return widget.builder(context, s.data as T);
        },
      );
}

/// Scrollable page body that stays clear of system bars, the keyboard and
/// notches, and does not stretch across wide screens.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 720});
  final List<Widget> children;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, box) {
          final side = box.maxWidth > maxWidth ? (box.maxWidth - maxWidth) / 2 : 0.0;
          return ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(16 + side, 16, 16 + side, 32),
            children: [for (final c in children) _tidy(c)],
          );
        }),
      );
}

class Section extends StatelessWidget {
  const Section(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          ?trailing,
        ]),
      );
}

/// Tiles that wrap to as many columns as the width allows.
class StatRow extends StatelessWidget {
  const StatRow(this.items, {super.key});
  final List<(IconData, String, String)> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth > 560 ? 4 : 2;
        final w = (box.maxWidth - (cols - 1) * 8) / cols;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (icon, value, label) in items)
            SizedBox(
              width: w,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, color: Theme.of(context).colorScheme.primary),
                    const SizedBox(height: 8),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: Theme.of(context).textTheme.headlineSmall)),
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
              ),
            ),
        ]);
      });
}

/// Bottom sheet that rises above the keyboard and navigation bar.
Future<T?> sheet<T>(BuildContext context, List<Widget> Function(BuildContext, StateSetter) build) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (c) => StatefulBuilder(
        builder: (c, set) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(c).bottom + MediaQuery.paddingOf(c).bottom),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final w in build(c, set)) _tidy(w)]),
        ),
      ),
    );

class Field extends StatelessWidget {
  const Field(this.controller, this.label, {super.key, this.validator, this.keyboard, this.lines = 1, this.secret = false, this.hint, this.maxLength});
  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboard;
  final int lines;
  final int? maxLength;
  final bool secret;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          validator: validator,
          keyboardType: keyboard,
          obscureText: secret,
          minLines: lines,
          maxLines: secret ? 1 : (lines == 1 ? 1 : lines + 3),
          maxLength: maxLength,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      );
}

String minutes(int seconds) => seconds == 0 ? '0 min' : (seconds < 60 ? '<1 min' : '${(seconds / 60).round()} min');
String clock(int m) => '${(m ~/ 60) % 12 == 0 ? 12 : (m ~/ 60) % 12}:${(m % 60).toString().padLeft(2, '0')} ${m < 720 ? 'AM' : 'PM'}';

/// Notification bell with unread count.
class Bell extends StatelessWidget {
  const Bell({super.key});
  @override
  Widget build(BuildContext context) {
    final repo = AppScope.of(context);
    return StreamBuilder<List<Doc>>(
      stream: repo.notes(),
      builder: (context, s) {
        final notes = [...?s.data]..sort((a, b) => '${b['at']}'.compareTo('${a['at']}'));
        final unread = notes.where((n) => n['read'] != true).length;
        return IconButton(
          tooltip: 'Notifications',
          icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_none)),
          onPressed: () => sheet(context, (c, _) => [
                Section(tr('Notifications', 'اطلاعات'),
                    trailing: notes.isEmpty
                        ? null
                        : TextButton(
                            onPressed: () async {
                              if (await confirm(c, title: tr('Clear all?', 'سب ہٹائیں؟'), message: tr('This removes every notification.', 'تمام اطلاعات ہٹ جائیں گی۔'))) {
                                await attempt(repo.clearNotes, success: tr('Notifications cleared', 'اطلاعات ہٹا دی گئیں'));
                                if (c.mounted) Navigator.pop(c);
                              }
                            },
                            child: Text(tr('Clear all', 'سب ہٹائیں')))),
                if (notes.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text(tr('Nothing new', 'کوئی نئی اطلاع نہیں'), textAlign: TextAlign.center)),
                for (final n in notes)
                  ListTile(
                    leading: Icon(n['read'] == true ? Icons.drafts_outlined : Icons.mark_email_unread),
                    title: Text(n['title']),
                    subtitle: Text(n['body']),
                  ),
              ]).then((_) {
            for (final n in notes.where((n) => n['read'] != true)) {
              unawaited(repo.markRead(n['id']).catchError((_) {}));
            }
          }),
        );
      },
    );
  }
}

Future<void> signOut(BuildContext context) async {
  final repo = AppScope.of(context);
  if (!await confirm(context, title: tr('Sign out?', 'سائن آؤٹ؟'), message: tr('You will need your password to sign in again.', 'دوبارہ داخل ہونے کے لیے پاس ورڈ درکار ہوگا۔'), action: tr('Sign out', 'سائن آؤٹ'))) return;
  if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  await attempt(repo.auth.signOut, success: tr('Signed out', 'سائن آؤٹ ہو گیا'));
}
