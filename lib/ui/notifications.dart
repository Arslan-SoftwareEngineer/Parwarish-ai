import 'dart:async';
import 'package:flutter/material.dart';
import '../data/repository.dart';
import '../theme/app_theme.dart';
import 'feedback.dart';
import 'format.dart';
import 'scope.dart';
import 'surfaces.dart';

/// Notification bell with unread count.
class Bell extends StatefulWidget {
  const Bell({super.key});
  @override
  State<Bell> createState() => _BellState();
}

class _BellState extends State<Bell> {
  Stream<List<Doc>>? _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream ??= AppScope.of(context).notes();
  }

  Future<void> _open(List<Doc> notes) async {
    final repo = AppScope.of(context);
    await sheet(
      context,
      title: tr('Notifications', 'اطلاعات'),
      (c, _) => [
        if (notes.isEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 24), child: Text(tr('Nothing new', 'کوئی نئی اطلاع نہیں'), textAlign: TextAlign.center)),
        for (final n in notes.take(50))
          ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 4),
            leading: IconTile(n['read'] == true ? Icons.drafts_outlined : Icons.mark_email_unread_rounded, size: 42, color: n['read'] == true ? Theme.of(c).colorScheme.outline : Brand.amberDeep),
            title: Text(n['title']),
            subtitle: Text('${n['body']}\n${niceTime(n['at'])}'),
          ),
        if (notes.isNotEmpty)
          TextButton.icon(
            icon: const Icon(Icons.clear_all_rounded),
            label: Text(tr('Clear all', 'سب ہٹائیں')),
            onPressed: () async {
              if (!await confirm(c, title: tr('Clear all?', 'سب ہٹائیں؟'), message: tr('This removes every notification.', 'تمام اطلاعات ہٹ جائیں گی۔'))) return;
              await attempt(repo.clearNotes, success: tr('Notifications cleared', 'اطلاعات ہٹا دی گئیں'));
              if (c.mounted) Navigator.pop(c);
            },
          ),
      ],
    );
    final unread = [for (final n in notes) if (n['read'] != true) n['id'] as String];
    if (unread.isNotEmpty) unawaited(repo.markRead(unread).catchError((_) {}));
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Doc>>(
        stream: _stream,
        builder: (context, s) {
          final notes = [...?s.data]..sort((a, b) => '${b['at']}'.compareTo('${a['at']}'));
          final unread = notes.where((n) => n['read'] != true).length;
          return IconButton(
            tooltip: tr('Notifications', 'اطلاعات'),
            icon: Badge(isLabelVisible: unread > 0, textColor: Colors.white, backgroundColor: Brand.coral, label: Text(unread > 9 ? '9+' : '$unread'), child: const Icon(Icons.notifications_none_rounded)),
            onPressed: () => _open(notes),
          );
        },
      );
}
