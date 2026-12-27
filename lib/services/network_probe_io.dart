import 'dart:io';

Future<bool> isOnline() async {
  try {
    final found = await InternetAddress.lookup('firestore.googleapis.com').timeout(const Duration(seconds: 5));
    return found.isNotEmpty;
  } catch (_) {
    return false;
  }
}
