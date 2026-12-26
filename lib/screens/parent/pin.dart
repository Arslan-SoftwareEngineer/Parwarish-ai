import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/validators.dart';
import '../../ui/kit.dart';

/// The parent PIN, stored only as a salted hash, with a lock-out after
/// repeated wrong attempts that survives an app restart.
class PinStore {
  static const maxTries = 5;
  static String _hash(String salt, String pin) => sha256.convert(utf8.encode('$salt:$pin')).toString();

  static Future<bool> exists() async => (await SharedPreferences.getInstance()).containsKey('pin_hash');

  static Future<void> save(String pin) async {
    final p = await SharedPreferences.getInstance();
    final salt = List.generate(16, (_) => Random.secure().nextInt(256)).join('.');
    await p.setString('pin_salt', salt);
    await p.setString('pin_hash', _hash(salt, pin));
    await p.remove('pin_tries');
    await p.remove('pin_locked_until');
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    for (final k in ['pin_salt', 'pin_hash', 'pin_tries', 'pin_locked_until', 'child_mode']) {
      await p.remove(k);
    }
  }

  /// Returns null when correct, otherwise the message to show.
  static Future<String?> check(String pin, {DateTime? now}) async {
    final p = await SharedPreferences.getInstance();
    final time = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final until = p.getInt('pin_locked_until') ?? 0;
    if (time < until) return tr('Locked. Try again in ${((until - time) / 1000).ceil()} seconds.', 'لاک ہے۔ کچھ دیر بعد کوشش کریں۔');
    if (_hash(p.getString('pin_salt') ?? '', pin) == p.getString('pin_hash')) {
      await p.remove('pin_tries');
      return null;
    }
    final tries = (p.getInt('pin_tries') ?? 0) + 1;
    if (tries >= maxTries) {
      await p.setInt('pin_locked_until', time + 60000);
      await p.remove('pin_tries');
      return tr('Too many wrong tries. Locked for 1 minute.', 'بہت غلط کوششیں۔ ایک منٹ کے لیے لاک۔');
    }
    await p.setInt('pin_tries', tries);
    return tr('Wrong PIN. ${maxTries - tries} tries left.', 'غلط پن۔ ${maxTries - tries} کوششیں باقی۔');
  }
}

Future<String?> _pinDialog(BuildContext context, String title) {
  final c = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        obscureText: true,
        maxLength: 4,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (v) => Navigator.pop(d, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: Text(tr('Cancel', 'منسوخ'))),
        FilledButton(onPressed: () => Navigator.pop(d, c.text), child: Text(tr('OK', 'ٹھیک'))),
      ],
    ),
  );
}

Future<bool> askPin(BuildContext context, {VoidCallback? onWrong}) async {
  final pin = await _pinDialog(context, tr('Parent PIN', 'والدین کا پن'));
  if (pin == null) return false;
  final error = await PinStore.check(pin);
  if (error != null) {
    onWrong?.call();
    toast(error, Toast.error);
    return false;
  }
  return true;
}

/// Creates the PIN the first time the child space is used.
Future<bool> setUpPin(BuildContext context) async {
  final first = await _pinDialog(context, tr('Create a 4-digit parent PIN', 'چار ہندسوں کا پن بنائیں'));
  if (first == null || !context.mounted) return false;
  final problem = Validators.pin(first);
  if (problem != null) {
    toast(problem, Toast.warning);
    return false;
  }
  final again = await _pinDialog(context, tr('Enter the PIN again', 'پن دوبارہ لکھیں'));
  if (again == null) return false;
  if (again != first) {
    toast(tr('The PINs did not match', 'پن ایک جیسے نہیں'), Toast.error);
    return false;
  }
  await PinStore.save(first);
  toast(tr('PIN saved', 'پن محفوظ ہو گیا'));
  return true;
}
