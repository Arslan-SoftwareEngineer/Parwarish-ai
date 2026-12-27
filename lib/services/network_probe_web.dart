import 'dart:js_interop';

@JS('navigator.onLine')
external bool get _onLine;

Future<bool> isOnline() async => _onLine;
