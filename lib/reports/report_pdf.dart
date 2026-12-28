import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../core/validators.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../screens/games/games_registry.dart';
import '../ui/format.dart';
import '../ui/scope.dart';

/// "Aayan report 2026-12-18.pdf", without characters a phone cannot store.
String reportFileName(Doc child, Doc report) {
  final name = '${child['name']}'.replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '').trim();
  return '${name.isEmpty ? 'Child' : name} report ${report['date']}.pdf';
}

const _teal = PdfColor.fromInt(0xFF0F7C7C), _ink = PdfColor.fromInt(0xFF14262E), _soft = PdfColor.fromInt(0xFF5B6B73);
const _line = PdfColor.fromInt(0xFFD5E0E3), _tint = PdfColor.fromInt(0xFFEEF6F6), _amber = PdfColor.fromInt(0xFFB26A00), _leaf = PdfColor.fromInt(0xFF2F855A);

/// Turns a saved report into an A4 PDF in the language the app is set to.
/// Reports from before activities were copied in can pass that day's [tasks].
Future<Uint8List> buildReportPdf({required Doc child, required Doc report, List<Doc> tasks = const []}) async {
  Future<pw.Font> font(String path) async => pw.Font.ttf(await rootBundle.load(path));
  final base = await font('assets/fonts/DMSans-400.ttf'), bold = await font('assets/fonts/DMSans-700.ttf');
  final urdu = await font('assets/pdf/NotoNaskhArabic-400.ttf'), urduBold = await font('assets/pdf/NotoNaskhArabic-700.ttf');
  final logo = pw.MemoryImage((await rootBundle.load('assets/pdf/logo.png')).buffer.asUint8List());
  return _Page(child, report, tasks, base, bold, urdu, urduBold, logo).build();
}

class _Page {
  _Page(this.child, this.report, List<Doc> tasks, this.base, this.bold, this.urdu, this.urduBold, this.logo)
      : rows = [for (final a in (report['activities'] as List?) ?? [for (final t in tasks) reportActivity(t)]) Map<String, dynamic>.from(a as Map)];
  final Doc child, report;
  final List<Doc> rows;
  final pw.Font base, bold, urdu, urduBold;
  final pw.MemoryImage logo;
  final bool rtl = tr('en', 'ur') == 'ur';

  static final _arabic = RegExp(r'[\u0600-\u06FF\u0750-\u077F]');

  /// Text in its own direction, since a therapist may write in either script.
  /// Emoji are left out because the fonts have none.
  pw.Widget text(String value, {double size = 10, bool strong = false, PdfColor color = _ink, pw.TextAlign? align, int? maxLines}) {
    final clean = value.runes.where((r) => r < 0x2600 || (r >= 0xFB50 && r < 0xFE00) || (r >= 0xFE70 && r < 0xFF00)).map(String.fromCharCode).join().trim();
    final right = _arabic.hasMatch(clean);
    return pw.Text(clean,
        maxLines: maxLines,
        textDirection: right ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        textAlign: align ?? (rtl ? pw.TextAlign.right : (right ? pw.TextAlign.right : pw.TextAlign.left)),
        style: pw.TextStyle(font: right ? (strong ? urduBold : urdu) : (strong ? bold : base), fontFallback: right ? [base] : [urdu], fontSize: right ? size + 1 : size, color: color, lineSpacing: right ? 1 : 2.5));
  }

  pw.Widget heading(String value) => pw.Padding(padding: const pw.EdgeInsets.only(top: 13, bottom: 5), child: text(value, size: 13, strong: true, color: _teal));

  pw.Widget box(pw.Widget child, {PdfColor? color, pw.EdgeInsets padding = const pw.EdgeInsets.all(10)}) =>
      pw.Container(padding: padding, decoration: pw.BoxDecoration(color: color, border: pw.Border.all(color: _line, width: .8), borderRadius: pw.BorderRadius.circular(6)), child: child);

  List<pw.Widget> spaced(List<pw.Widget> items) => [
        for (final (i, w) in items.indexed) ...[if (i > 0) pw.SizedBox(width: 8), pw.Expanded(child: w)],
      ];

  pw.CrossAxisAlignment get start => pw.CrossAxisAlignment.start;

  String answer(String key) {
    final given = report[key] ?? '';
    final found = observations.firstWhere((o) => o.$1 == key).$4.where((a) => a.$1 == given).firstOrNull;
    return found == null ? '' : tr(found.$2, found.$3);
  }

  String help(Doc a) {
    final found = helpLevels.where((h) => h.$1 == a['help']).firstOrNull;
    return found == null ? '–' : tr(found.$2, found.$3);
  }

  String time(Object? iso) {
    final d = DateTime.tryParse('$iso')?.toLocal();
    return d == null ? '' : clock(d.hour * 60 + d.minute);
  }

  /// Minutes and seconds, because many activities take less than five minutes.
  String length(int s) => s < 60 ? tr('$s sec', '$s سیکنڈ') : tr('${s ~/ 60} min${s % 60 == 0 ? '' : ' ${s % 60} sec'}', '${s ~/ 60} منٹ${s % 60 == 0 ? '' : ' ${s % 60} سیکنڈ'}');

  pw.Widget header() => pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.center, children: [
        pw.ClipRRect(horizontalRadius: 8, verticalRadius: 8, child: pw.Image(logo, width: 42, height: 42)),
        pw.SizedBox(width: 12),
        pw.Expanded(
          child: pw.Column(crossAxisAlignment: start, children: [
            text(tr('Daily activity report', 'روزانہ سرگرمی رپورٹ'), size: 19, strong: true),
            pw.SizedBox(height: 2),
            text('Parwarish.ai', color: _soft),
          ]),
        ),
        text(niceDay('${report['date']}'), size: 13, strong: true, color: _teal),
      ]);

  pw.Widget facts() {
    final day = parseDay('${report['date']}');
    final list = [
      (tr('Child', 'بچہ'), '${child['name']}'),
      (tr('Age', 'عمر'), tr('${Validators.ageInYears(parseDay('${child['dob']}'), day)} years', '${Validators.ageInYears(parseDay('${child['dob']}'), day)} سال')),
      (tr('Day', 'دن'), tr(weekdays[day.weekday - 1], weekdayShort(day.weekday))),
      (tr('Therapy centre', 'تھراپی مرکز'), '${child['centreName']}'),
      (tr('Prepared by', 'تیار کردہ'), '${report['author']}'),
      (report['published'] == true ? tr('Sent', 'بھیجی گئی') : tr('Not sent yet', 'ابھی نہیں بھیجی'), niceTime('${report['updatedAt'] ?? ''}').orElse('–')),
    ];
    pw.Widget cell((String, String) f) => pw.Column(crossAxisAlignment: start, children: [text(f.$1, size: 8.5, color: _soft), pw.SizedBox(height: 2), text(f.$2, strong: true)]);
    return box(
      color: _tint,
      padding: const pw.EdgeInsets.all(12),
      pw.Column(children: [pw.Row(crossAxisAlignment: start, children: spaced([for (final f in list.take(3)) cell(f)])), pw.SizedBox(height: 10), pw.Row(crossAxisAlignment: start, children: spaced([for (final f in list.skip(3)) cell(f)]))]),
    );
  }

  pw.Widget totals() {
    final done = rows.where((a) => a['done'] == true).toList();
    int sum(String key) => rows.fold(0, (s, a) => s + ((a[key] ?? 0) as num).toInt());
    final list = [
      ('${done.where((a) => a['game'] != '').length}', tr('Games completed', 'مکمل کھیل')),
      ('${done.length}/${rows.length}', tr('All tasks done', 'مکمل کام')),
      (length(sum('seconds')), tr('Practice time', 'مشق کا وقت')),
      ('${sum('tries')}', tr('Extra tries', 'اضافی کوششیں')),
    ];
    return pw.Row(children: spaced([for (final (value, label) in list) box(pw.Column(crossAxisAlignment: start, children: [text(value, size: 15, strong: true), pw.SizedBox(height: 2), text(label, size: 8.5, color: _soft)]))]));
  }

  static const _columns = [31, 13, 14, 15, 12, 15];

  pw.Widget line(List<pw.Widget> cells) => pw.Row(crossAxisAlignment: start, children: [
        for (final (i, c) in cells.indexed) pw.Expanded(flex: _columns[i], child: pw.Padding(padding: const pw.EdgeInsetsDirectional.only(end: 6), child: c)),
      ]);

  pw.Widget tableHead() => pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: const pw.BoxDecoration(color: _teal, borderRadius: pw.BorderRadius.vertical(top: pw.Radius.circular(6))),
        child: line([for (final h in [tr('Activity', 'سرگرمی'), tr('When', 'کب'), tr('Result', 'نتیجہ'), tr('Time taken', 'لگا وقت'), tr('Extra tries', 'اضافی'), tr('Help needed', 'مدد')]) text(h, size: 9, strong: true, color: PdfColors.white)]),
      );

  pw.Widget activity(Doc a) {
    final game = GamesRegistry.getGameById('${a['game']}');
    final done = a['done'] == true;
    final skill = game == null ? tr('Practice with a grown-up', 'بڑوں کے ساتھ مشق') : tr('Game · ${game.skillCategoryInfo.childLabelEn}', 'کھیل · ${game.skillCategoryInfo.childLabelUr}');
    final at = time(a['finishedAt']);
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const pw.BoxDecoration(border: pw.Border(left: pw.BorderSide(color: _line, width: .8), right: pw.BorderSide(color: _line, width: .8), bottom: pw.BorderSide(color: _line, width: .8))),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        line([
          pw.Column(crossAxisAlignment: start, children: [text(tr('${a['title']}', '${a['titleUr']}'.trim().isEmpty ? '${a['title']}' : '${a['titleUr']}'), strong: true), pw.SizedBox(height: 1), text(skill, size: 8, color: _soft)]),
          pw.Column(crossAxisAlignment: start, children: [text(slotName('${a['slot']}'), size: 9), if (at != '') text(at, size: 8, color: _soft)]),
          text(done ? tr('Completed', 'مکمل') : tr('Not done', 'نہیں ہوا'), size: 9, strong: true, color: done ? _leaf : _amber),
          text(done ? length(((a['seconds'] ?? 0) as num).toInt()) : '–', size: 9),
          text(done ? '${a['tries'] ?? 0}' : '–', size: 9),
          text(done ? help(a) : '–', size: 9),
        ]),
        if ('${a['note'] ?? ''}'.trim() != '')
          pw.Container(
            margin: const pw.EdgeInsets.only(top: 6),
            padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: pw.BoxDecoration(color: _tint, borderRadius: pw.BorderRadius.circular(4)),
            child: pw.Row(crossAxisAlignment: start, children: [pw.Padding(padding: const pw.EdgeInsets.only(top: 1.2), child: text(tr('Therapist’s note', 'معالج کا نوٹ'), size: 8, color: _soft)), pw.SizedBox(width: 8), pw.Expanded(child: text('${a['note']}', size: 9.5))]),
          ),
      ]),
    );
  }

  List<pw.Widget> paragraphs(String key) => [
        for (final part in '${report[key]}'.trim().split(RegExp(r'\n+'))) pw.Padding(padding: const pw.EdgeInsets.only(bottom: 3), child: text(part)),
      ];

  /// The summary across the page, then the other parts two by two, so a normal
  /// day fits on one page.
  List<pw.Widget> words() {
    final parts = [
      for (final (key, label) in [('strengths', tr('What went well', 'کیا اچھا رہا')), ('concerns', tr('Areas to work on', 'توجہ طلب باتیں')), ('home', tr('Try at home', 'گھر پر کریں')), ('next', tr('Plan for next time', 'اگلی بار کا منصوبہ'))])
        if ('${report[key] ?? ''}'.trim() != '') box(padding: const pw.EdgeInsets.fromLTRB(10, 9, 10, 7), pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [text(label, size: 11, strong: true, color: _teal), pw.SizedBox(height: 4), ...paragraphs(key)])),
    ];
    return [
      pw.Inseparable(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [heading(tr('Summary', 'خلاصہ')), ...paragraphs('summary')])),
      for (var i = 0; i < parts.length; i += 2)
        pw.Padding(padding: const pw.EdgeInsets.only(top: 8), child: pw.Inseparable(child: pw.Row(crossAxisAlignment: start, children: spaced([parts[i], if (i + 1 < parts.length) parts[i + 1]])))),
    ];
  }

  Future<Uint8List> build() {
    final seen = [for (final o in observations) if (answer(o.$1) != '') (tr(o.$2, o.$3), answer(o.$1))];
    final doc = pw.Document(title: '${tr('Daily activity report', 'روزانہ سرگرمی رپورٹ')}, ${child['name']}, ${report['date']}', author: '${report['author']}', creator: 'Parwarish.ai');
    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 34, 40, 26),
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      theme: pw.ThemeData.withFont(base: base, bold: bold, fontFallback: [urdu]),
      footer: (c) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 10),
        child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          text(tr('A progress note for the family. It is not a medical diagnosis.', 'یہ خاندان کے لیے پیش رفت کا نوٹ ہے، طبی تشخیص نہیں۔'), size: 8, color: _soft),
          text(tr('Page ${c.pageNumber} of ${c.pagesCount}', 'صفحہ ${c.pageNumber} از ${c.pagesCount}'), size: 8, color: _soft),
        ]),
      ),
      build: (_) => [
        header(),
        pw.SizedBox(height: 12),
        facts(),
        if (rows.isNotEmpty) ...[pw.SizedBox(height: 8), totals()],
        heading(tr('What ${child['name']} did', 'بچے نے کیا کیا')),
        if (rows.isEmpty) text(tr('No activities were assigned for this day.', 'اس دن کوئی سرگرمی نہیں دی گئی تھی۔')) else tableHead(),
        for (final a in rows) pw.Inseparable(child: activity(a)),
        if (seen.isNotEmpty) ...[
          pw.Inseparable(
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
              heading(tr('How the day went', 'دن کیسا رہا')),
              pw.Row(crossAxisAlignment: start, children: spaced([for (final (label, value) in seen) box(pw.Column(crossAxisAlignment: start, children: [text(label, size: 8.5, color: _soft), pw.SizedBox(height: 2), text(value, strong: true)]))])),
            ]),
          ),
        ],
        ...words(),
      ],
    ));
    return doc.save();
  }
}
