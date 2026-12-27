import 'package:flutter/material.dart';

/// A button that shows progress and ignores repeat taps while working.
class BusyButton extends StatefulWidget {
  const BusyButton({super.key, required this.label, required this.onPressed, this.icon, this.tonal = false, this.outlined = false, this.danger = false, this.leading, this.expand = true});
  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  final Widget? leading;
  final bool tonal, outlined, danger, expand;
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
    final cs = Theme.of(context).colorScheme;
    final child = _busy
        ? SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.6, color: cs.outline, semanticsLabel: 'Working'))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (widget.leading != null) ...[widget.leading!, const SizedBox(width: 10)],
            if (widget.icon != null) ...[Icon(widget.icon, size: 20), const SizedBox(width: 9)],
            Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
          ]);
    final onTap = _busy || widget.onPressed == null ? null : _run;
    final red = widget.danger && onTap != null;
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(widget.expand ? double.infinity : 64, 50)),
      backgroundColor: red ? WidgetStatePropertyAll(cs.error) : null,
      foregroundColor: red ? WidgetStatePropertyAll(cs.onError) : null,
    );
    final button = widget.outlined
        ? OutlinedButton(onPressed: onTap, style: style, child: child)
        : widget.tonal
            ? FilledButton.tonal(onPressed: onTap, style: style, child: child)
            : FilledButton(onPressed: onTap, style: style, child: child);
    return widget.expand ? column(button) : button;
  }
}

/// Stops a button stretching across a wide screen and keeps it apart from its neighbours.
Widget column(Widget child) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(heightFactor: 1, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: SizedBox(width: double.infinity, child: child))),
    );

/// Applied to every direct child of a page or sheet.
Widget tidy(Widget w) => w is ButtonStyleButton ? column(w) : w;
