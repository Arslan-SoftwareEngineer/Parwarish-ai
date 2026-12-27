import 'package:flutter/material.dart';
import '../data/auth_gateway.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';
import 'scope.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();
final navigatorKey = GlobalKey<NavigatorState>();

enum Toast { success, error, warning, info }

/// A short message that floats above the page. Kinds differ by icon as well as
/// colour, so they do not rely on colour alone.
void toast(String message, [Toast kind = Toast.success]) {
  final messenger = messengerKey.currentState;
  if (messenger == null) return;
  final (color, icon) = switch (kind) {
    Toast.success => (const Color(0xFF7BD3A4), Icons.check_circle_rounded),
    Toast.error => (const Color(0xFFFF9C90), Icons.error_rounded),
    Toast.warning => (const Color(0xFFFFC46B), Icons.warning_rounded),
    Toast.info => (const Color(0xFF8FD0E8), Icons.info_rounded),
  };
  final wide = MediaQuery.sizeOf(messenger.context).width > 640;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: const Color(0xFF14262E),
      elevation: 12,
      width: wide ? 440 : null,
      margin: wide ? null : const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      duration: Duration(seconds: message.length > 70 ? 6 : 4),
      content: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: 12),
        Expanded(child: Text(message, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, height: 1.35))),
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
    toast(tr('Something went wrong. Please check your connection and try again.', 'کچھ غلط ہو گیا۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔'), Toast.error);
  }
  return false;
}

/// Asks before anything that is hard to undo. With [typeToConfirm] the button
/// stays off until those exact words are typed.
Future<bool> confirm(BuildContext context, {required String title, required String message, String? action, bool danger = false, IconData? icon, String? typeToConfirm}) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => _ConfirmDialog(title: title, message: message, action: action, danger: danger, icon: icon, typeToConfirm: typeToConfirm),
    ) ??
    false;

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({required this.title, required this.message, this.action, required this.danger, this.icon, this.typeToConfirm});
  final String title, message;
  final String? action, typeToConfirm;
  final bool danger;
  final IconData? icon;
  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  String _typed = '';

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ready = widget.typeToConfirm == null || _typed.trim().toLowerCase() == widget.typeToConfirm!.trim().toLowerCase();
    return AlertDialog(
      insetPadding: const EdgeInsets.all(24),
      scrollable: true,
      icon: Center(
        heightFactor: 1,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(shape: BoxShape.circle, color: widget.danger ? cs.errorContainer : cs.primaryContainer),
          child: Icon(widget.icon ?? (widget.danger ? Icons.warning_amber_rounded : Icons.help_outline_rounded), size: 30, color: widget.danger ? cs.error : cs.primary),
        ),
      ),
      title: Text(widget.title, textAlign: TextAlign.center),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(widget.message, textAlign: TextAlign.center),
          if (widget.typeToConfirm != null) ...[
            const SizedBox(height: 16),
            TextField(autofocus: true, onChanged: (v) => setState(() => _typed = v), decoration: InputDecoration(labelText: 'Type “${widget.typeToConfirm}” to confirm')),
          ],
        ]),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      actionsOverflowButtonSpacing: 8,
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancel', 'منسوخ'))),
        FilledButton(
          style: widget.danger ? FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError) : null,
          onPressed: ready ? () => Navigator.pop(context, true) : null,
          child: Text(widget.action ?? tr('Confirm', 'تصدیق')),
        ),
      ],
    );
  }
}

/// A form or list that rises from the bottom on phones and sits in the middle
/// on wide screens. It stays clear of the keyboard and navigation bar.
Future<T?> sheet<T>(BuildContext context, List<Widget> Function(BuildContext, StateSetter) build, {required String title, String? subtitle}) {
  Widget body(BuildContext c, StateSetter set, {required bool dialog}) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(24, dialog ? 24 : 0, 24, 24 + (dialog ? 0 : MediaQuery.viewInsetsOf(c).bottom + MediaQuery.paddingOf(c).bottom)),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(crossAxisAlignment: subtitle == null ? CrossAxisAlignment.center : CrossAxisAlignment.start, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Semantics(header: true, child: Text(title, style: Theme.of(c).textTheme.titleLarge)),
                  if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle, style: Theme.of(c).textTheme.bodySmall)),
                ]),
              ),
              IconButton(tooltip: tr('Close', 'بند کریں'), onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded)),
            ]),
          ),
          for (final w in build(c, set)) tidy(w),
        ]),
      );
  if (MediaQuery.sizeOf(context).width >= 700) {
    return showDialog<T>(
      context: context,
      builder: (c) => Dialog(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Brand.radiusL)),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: StatefulBuilder(builder: (c, set) => body(c, set, dialog: true))),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (c) => StatefulBuilder(builder: (c, set) => body(c, set, dialog: false)),
  );
}

/// Asks before leaving a page with unsaved typing.
class UnsavedGuard extends StatelessWidget {
  const UnsavedGuard({super.key, required this.dirty, required this.child});
  final bool Function() dirty;
  final Widget child;
  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          final nav = Navigator.of(context);
          if (!dirty() || await confirm(context, title: tr('Leave without saving?', 'محفوظ کیے بغیر جائیں؟'), message: tr('What you typed will be lost.', 'جو لکھا ہے وہ ضائع ہو جائے گا۔'), action: tr('Leave', 'جائیں'), danger: true)) {
            nav.pop(result);
          }
        },
        child: child,
      );
}

Future<void> signOut(BuildContext context) async {
  final repo = AppScope.of(context);
  if (!await confirm(context, title: tr('Sign out?', 'سائن آؤٹ؟'), message: tr('You will need to sign in again to come back.', 'واپس آنے کے لیے دوبارہ سائن ان کرنا ہوگا۔'), action: tr('Sign out', 'سائن آؤٹ'), icon: Icons.logout_rounded)) return;
  if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  await attempt(repo.auth.signOut, success: tr('Signed out', 'سائن آؤٹ ہو گیا'));
}
