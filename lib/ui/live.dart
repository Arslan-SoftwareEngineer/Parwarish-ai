import 'package:flutter/material.dart';
import '../data/auth_gateway.dart';
import 'feedback.dart';
import 'scope.dart';
import 'surfaces.dart';

/// Cross-fades when a different screen or tab takes this place.
Widget fadeTo(Widget child, [Object? key]) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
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
          // Inside a page, sheet or dialog there is already something to draw on.
          final fullPage = Material.maybeOf(context) == null;
          Widget page(Widget child) => fullPage ? Scaffold(body: SafeArea(child: child)) : child;
          if (s.hasError) {
            debugPrint('Load failed: ${s.error}');
            final refused = s.error is Refused || '${s.error}'.contains('permission-denied');
            final retry = FilledButton.tonalIcon(onPressed: () => setState(() => _stream = widget.stream()), icon: const Icon(Icons.refresh_rounded), label: Text(tr('Try again', 'دوبارہ')));
            return page(EmptyState(refused ? Icons.lock_outline_rounded : Icons.cloud_off_rounded, tr('Could not load this', 'لوڈ نہیں ہو سکا'),
                message: refused
                    ? '${tr('The server refused access to this account.', 'سرور نے رسائی رد کر دی۔')}${s.error is Refused ? '\n${(s.error as Refused).what}' : ''}'
                    : tr('Check your internet connection.', 'اپنا انٹرنیٹ چیک کریں۔'),
                action: fullPage ? Column(children: [retry, const SizedBox(height: 10), OutlinedButton(onPressed: () => signOut(context), child: Text(tr('Sign out', 'سائن آؤٹ')))]) : retry));
          }
          if (s.connectionState == ConnectionState.waiting) {
            return page(const Center(child: Padding(padding: EdgeInsets.all(28), child: SizedBox(width: 34, height: 34, child: CircularProgressIndicator(strokeWidth: 3.5, strokeCap: StrokeCap.round, semanticsLabel: 'Loading')))));
          }
          return widget.builder(context, s.data as T);
        },
      );
}
