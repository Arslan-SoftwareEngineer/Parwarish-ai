import 'package:flutter/foundation.dart' show debugPrint;
import '../store.dart';
import 'core.dart';

/// In-app notifications.
mixin NoticeOps on RepoCore {
  Stream<List<Doc>> notes() => store.watch('users/$uid/notes');

  /// Tells [userId] something about a child or request they are part of. The
  /// main action is already saved, so a failed notice never undoes it.
  Future<void> notify(String userId, String title, String body, {String? childId, String? requestId}) async {
    if (userId.isEmpty) return;
    try {
      await store.set('users/$userId/notes/${store.newId()}', {'title': title, 'body': body.length > 480 ? '${body.substring(0, 480)}…' : body, 'read': false, 'at': stamp, 'childId': ?childId, 'requestId': ?requestId});
    } catch (e) {
      debugPrint('Notice not sent: $e');
    }
  }

  /// Child Space runs on the parent's own account, so this lands with them.
  Future<void> alertParent(String title, String body) => notify(uid, title, body);

  Future<void> markRead(Iterable<String> ids) => commitAll([for (final id in ids) Write.set('users/$uid/notes/$id', {'read': true}, merge: true)]);

  Future<void> clearNotes() async => commitAll([for (final n in await store.list('users/$uid/notes')) Write.delete('users/$uid/notes/${n['id']}')]);
}
