import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../services/report_files.dart';
import '../theme/app_theme.dart';
import '../ui/kit.dart';
import 'report_pdf.dart';

/// Builds the PDF for a saved report and hands it to [use].
Future<void> withReportPdf(Repository repo, String childId, Doc report, Future<void> Function(Uint8List bytes, String name) use) async {
  final child = await repo.watchChild(childId).first;
  if (child == null) return toast(tr('This profile no longer exists', 'یہ پروفائل اب موجود نہیں'), Toast.warning);
  final tasks = report['activities'] != null ? const <Doc>[] : tasksOn(await repo.tasks(childId).first, '${report['date']}');
  await use(await buildReportPdf(child: child, report: report, tasks: tasks), reportFileName(child, report));
}

Future<void> showPdf(Uint8List bytes, String name) async {
  if (!await openPdf(bytes, name)) toast(tr('No app on this phone can show PDFs. Save or share it instead.', 'اس فون پر پی ڈی ایف کھولنے والی ایپ نہیں۔ اسے محفوظ یا شیئر کریں۔'), Toast.warning);
}

/// One report as a PDF that can be opened, saved and shared.
class ReportTile extends StatelessWidget {
  const ReportTile({super.key, required this.childId, required this.report});
  final String childId;
  final Doc report;

  Future<void> _use(BuildContext context, Future<void> Function(Uint8List, String) use) {
    final repo = AppScope.of(context);
    return attempt(() => withReportPdf(repo, childId, report, use));
  }

  @override
  Widget build(BuildContext context) {
    final sent = report['published'] == true;
    final day = parseDay('${report['date']}');
    return PanelRow(
      leading: const IconTile(Icons.picture_as_pdf_rounded, color: Brand.coral),
      title: '${weekdayShort(day.weekday)}, ${niceDay('${report['date']}')}',
      subtitle: '${report['author']} · ${sent ? tr('sent', 'بھیجی گئی') : 'saved'} ${niceTime('${report['updatedAt'] ?? ''}')}\n${report['summary']}',
      trailing: sent ? null : const Pill('Draft', tone: Tone.wait, icon: Icons.edit_note_rounded),
      onTap: () => _use(context, showPdf),
      footer: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          BusyButton(expand: false, tonal: true, icon: Icons.visibility_outlined, label: tr('Open PDF', 'پی ڈی ایف کھولیں'), onPressed: () => _use(context, showPdf)),
          BusyButton(
            expand: false,
            outlined: true,
            icon: Icons.download_rounded,
            label: tr('Save', 'محفوظ کریں'),
            onPressed: () => _use(context, (bytes, name) async {
              if (await savePdf(bytes, name)) toast(tr('PDF saved', 'پی ڈی ایف محفوظ ہو گئی'));
            }),
          ),
          if (canShareFiles) BusyButton(expand: false, outlined: true, icon: Icons.share_rounded, label: tr('Share', 'شیئر کریں'), onPressed: () => _use(context, (bytes, name) => sharePdf(bytes, name))),
        ]),
      ),
    );
  }
}
