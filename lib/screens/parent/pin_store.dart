import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../ui/kit.dart';

/// The parent PIN, stored only as a salted hash and kept per account, so two
/// parents can share a phone. Wrong tries lock it for longer each time, and
/// the lock survives an app restart.
class PinStore {
  const PinStore(this.uid);
  final String uid;

  static const maxTries = 5;
  static const _locks = [Duration(minutes: 1), Duration(minutes: 5), Duration(minutes: 15)];
  static const _rounds = 20000;

  String _k(String name) => 'pin_${name}_$uid';

  static String _hash(String salt, String pin) {
    var h = sha256.convert(utf8.encode('$salt:$pin')).bytes;
    for (var i = 0; i < _rounds; i++) {
      h = sha256.convert(h).bytes;
    }
    return base64Encode(h);
  }

  Future<bool> exists() async => (await SharedPreferences.getInstance()).containsKey(_k('hash'));

  Future<void> save(String pin) async {
    final p = await SharedPreferences.getInstance();
    final salt = base64Encode(List.generate(16, (_) => Random.secure().nextInt(256)));
    await p.setString(_k('salt'), salt);
    await p.setString(_k('hash'), _hash(salt, pin));
    await _forgive(p);
  }

  Future<void> _forgive(SharedPreferences p) async {
    for (final k in ['tries', 'until', 'locks']) {
      await p.remove(_k(k));
    }
  }

  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await _forgive(p);
    await p.remove(_k('salt'));
    await p.remove(_k('hash'));
  }

  /// Returns null when correct, otherwise the message to show.
  Future<String?> check(String pin, {DateTime? now}) async {
    final p = await SharedPreferences.getInstance();
    final time = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final until = p.getInt(_k('until')) ?? 0;
    if (time < until) {
      final wait = ((until - time) / 60000).ceil();
      return tr('Locked. Try again in $wait min.', 'لاک ہے۔ $wait منٹ بعد کوشش کریں۔');
    }
    if (_hash(p.getString(_k('salt')) ?? '', pin) == p.getString(_k('hash'))) {
      await _forgive(p);
      return null;
    }
    final tries = (p.getInt(_k('tries')) ?? 0) + 1;
    if (tries >= maxTries) {
      final locks = p.getInt(_k('locks')) ?? 0;
      final lock = _locks[min(locks, _locks.length - 1)];
      await p.setInt(_k('until'), time + lock.inMilliseconds);
      await p.setInt(_k('locks'), locks + 1);
      await p.remove(_k('tries'));
      return tr('Too many wrong tries. Locked for ${lock.inMinutes} min.', 'بہت غلط کوششیں۔ ${lock.inMinutes} منٹ کے لیے لاک۔');
    }
    await p.setInt(_k('tries'), tries);
    return tr('Wrong PIN. ${maxTries - tries} tries left.', 'غلط پن۔ ${maxTries - tries} کوششیں باقی۔');
  }
}

/// Which child is using this phone, tied to the parent who handed it over.
class ChildMode {
  static const _child = 'child_mode', _parent = 'child_mode_parent';

  static String? read(SharedPreferences p, String uid) => p.getString(_parent) == uid ? p.getString(_child) : null;

  static Future<void> enter(String uid, String childId) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_parent, uid);
    await p.setString(_child, childId);
  }

  static Future<void> leave() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_child);
    await p.remove(_parent);
  }
}
