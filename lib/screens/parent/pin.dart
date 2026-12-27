import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/validators.dart';
import '../../ui/kit.dart';
import 'pin_store.dart';

/// Asks for the parent PIN. Stays open after a wrong try so the parent can see
/// how many are left.
Future<bool> askPin(BuildContext context, PinStore store, {VoidCallback? onWrong}) async =>
    await showDialog<bool>(
      context: context,
      builder: (_) => _PinPad(
        title: tr('Parent PIN', 'والدین کا پن'),
        onEntered: (pin) async {
          final error = await store.check(pin);
          if (error != null) onWrong?.call();
          return error;
        },
      ),
    ) ??
    false;

/// Creates the PIN the first time the child space is used.
Future<bool> setUpPin(BuildContext context, PinStore store) async {
  String? first;
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (c, set) => _PinPad(
        title: first == null ? tr('Create a parent PIN', 'والدین کا پن بنائیں') : tr('Enter the PIN again', 'پن دوبارہ لکھیں'),
        hint: tr('Your child will need you to enter it to leave the Child Space.', 'بچوں کی دنیا سے نکلنے کے لیے یہ پن درکار ہوگا۔'),
        onEntered: (pin) async {
          if (first == null) {
            final problem = Validators.pin(pin);
            if (problem != null) return problem;
            set(() => first = pin);
            return '';
          }
          if (pin != first) {
            set(() => first = null);
            return tr('The PINs did not match. Start again.', 'پن ایک جیسے نہیں۔ دوبارہ شروع کریں۔');
          }
          await store.save(pin);
          return null;
        },
      ),
    ),
  );
  if (ok == true) toast(tr('PIN saved', 'پن محفوظ ہو گیا'));
  return ok ?? false;
}

/// Four dots and a number pad. [onEntered] returns null to close, an empty
/// string to ask for another entry, or a message to show.
class _PinPad extends StatefulWidget {
  const _PinPad({required this.title, this.hint, required this.onEntered});
  final String title;
  final String? hint;
  final Future<String?> Function(String pin) onEntered;
  @override
  State<_PinPad> createState() => _PinPadState();
}

class _PinPadState extends State<_PinPad> {
  String _pin = '', _error = '';
  bool _checking = false;

  Future<void> _add(String digit) async {
    if (_checking || _pin.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _pin += digit;
      _error = '';
    });
    if (_pin.length < 4) return;
    _checking = true;
    // Let the fourth dot fill before anything changes.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final result = await widget.onEntered(_pin);
    if (!mounted) return;
    if (result == null) return Navigator.pop(context, true);
    setState(() {
      _error = result;
      _pin = '';
      _checking = false;
    });
  }

  void _back() {
    if (_pin.isNotEmpty && !_checking) setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.backspace) {
      _back();
      return KeyEventResult.handled;
    }
    final c = e.character;
    if (c == null || !RegExp(r'^\d$').hasMatch(c)) return KeyEventResult.ignored;
    _add(c);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget key(String label, {IconData? icon, VoidCallback? onTap, String? tip}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Semantics(
              button: true,
              label: tip,
              child: Material(
                color: onTap == null ? Colors.transparent : cs.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: onTap,
                  child: SizedBox(height: 58, child: Center(child: icon != null ? Icon(icon) : Text(label, textScaler: TextScaler.noScaling, style: Theme.of(context).textTheme.headlineSmall))),
                ),
              ),
            ),
          ),
        );
    return Focus(
      autofocus: true,
      onKeyEvent: _key,
      child: AlertDialog(
        scrollable: true,
        insetPadding: const EdgeInsets.all(20),
        title: Text(widget.title, textAlign: TextAlign.center),
        content: SizedBox(
          width: 300,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (widget.hint != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(widget.hint!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall)),
            Semantics(
              label: '${_pin.length} / 4',
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 4; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    margin: const EdgeInsets.all(9),
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: i < _pin.length ? cs.primary : Colors.transparent, border: Border.all(color: i < _pin.length ? cs.primary : cs.outline, width: 2)),
                  ),
              ]),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Center(child: Text(_error, textAlign: TextAlign.center, style: TextStyle(color: cs.error, fontWeight: FontWeight.w600))),
            ),
            // Digits read left to right in Urdu too.
            Directionality(
              textDirection: TextDirection.ltr,
              child: Column(children: [
                for (final row in ['123', '456', '789']) Row(children: [for (final d in row.split('')) key(d, onTap: () => _add(d))]),
                Row(children: [key(''), key('0', onTap: () => _add('0')), key('', icon: Icons.backspace_outlined, tip: tr('Delete', 'مٹائیں'), onTap: _back)]),
              ]),
            ),
          ]),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel', 'منسوخ')))],
      ),
    );
  }
}
