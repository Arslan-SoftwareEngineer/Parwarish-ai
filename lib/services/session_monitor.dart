import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Signs therapists, staff and admins out after a quiet period, because their
/// accounts open many families' records and clinic computers are shared.
class SessionMonitor {
  SessionMonitor({required this.onWarn, required this.onExpire, DateTime Function()? clock}) : _now = clock ?? DateTime.now;
  final VoidCallback onWarn, onExpire;
  final DateTime Function() _now;

  static const limit = Duration(minutes: 30);
  static const warning = Duration(minutes: 1);
  static const _key = 'last_active';

  Timer? _warn, _expire;
  DateTime _saved = DateTime(2000);
  bool _on = false;
  bool get running => _on;

  void start() {
    if (_on) return;
    _on = true;
    touch();
  }

  /// Any tap, click, scroll or key press.
  void touch() {
    if (!_on) return;
    _warn?.cancel();
    _expire?.cancel();
    _warn = Timer(limit - warning, onWarn);
    _expire = Timer(limit, onExpire);
    final t = _now();
    if (t.difference(_saved) > const Duration(minutes: 1)) {
      _saved = t;
      SharedPreferences.getInstance().then((p) => p.setInt(_key, t.millisecondsSinceEpoch));
    }
  }

  void stop() {
    _on = false;
    _warn?.cancel();
    _expire?.cancel();
  }

  /// Whether the app was last used too long ago to trust a remembered sign-in.
  static bool stale(SharedPreferences p, DateTime now) {
    final last = p.getInt(_key);
    return last != null && now.millisecondsSinceEpoch - last > limit.inMilliseconds;
  }
}
