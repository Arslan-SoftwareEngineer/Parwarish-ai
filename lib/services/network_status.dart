import 'dart:async';
import 'package:flutter/foundation.dart';
import 'network_probe_io.dart' if (dart.library.js_interop) 'network_probe_web.dart';

/// Whether the device can reach the internet, checked every few seconds.
/// Only a hint for the banner: saving always goes through Firestore, which
/// keeps changes and sends them later.
class NetworkStatus extends ValueNotifier<bool> {
  NetworkStatus._() : super(true);
  static final instance = NetworkStatus._();
  Timer? _timer;

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 12), (_) => check());
    check();
  }

  Future<void> check() async => value = await isOnline();
}
