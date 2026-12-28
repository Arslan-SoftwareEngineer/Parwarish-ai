import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';
import 'package:web/web.dart';

/// Browsers download instead, and the person shares from there.
const canShareFiles = false;

Future<bool> openPdf(Uint8List bytes, String name) => _link(bytes, name, download: false);
Future<bool> savePdf(Uint8List bytes, String name) => _link(bytes, name, download: true);
Future<bool> sharePdf(Uint8List bytes, String name) => _link(bytes, name, download: true);

Future<bool> _link(Uint8List bytes, String name, {required bool download}) async {
  final url = URL.createObjectURL(Blob([bytes.toJS].toJS, BlobPropertyBag(type: 'application/pdf')));
  final link = HTMLAnchorElement()..href = url;
  download ? link.download = name : link.target = '_blank';
  document.body!.append(link);
  link.click();
  link.remove();
  // The new tab needs the address while it loads.
  Timer(const Duration(minutes: 2), () => URL.revokeObjectURL(url));
  return true;
}
