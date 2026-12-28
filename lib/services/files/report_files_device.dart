import 'package:flutter/services.dart';

const _channel = MethodChannel('parwarish/pdf');

/// Phones have a share sheet of their own.
const canShareFiles = true;

/// Each returns false when nothing happened: no app can show PDFs, or the
/// person backed out of the save screen.
Future<bool> openPdf(Uint8List bytes, String name) => _send('open', bytes, name);
Future<bool> savePdf(Uint8List bytes, String name) => _send('save', bytes, name);
Future<bool> sharePdf(Uint8List bytes, String name) => _send('share', bytes, name);

Future<bool> _send(String method, Uint8List bytes, String name) async => await _channel.invokeMethod<bool>(method, {'bytes': bytes, 'name': name}) ?? false;
