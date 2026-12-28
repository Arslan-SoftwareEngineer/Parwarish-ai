import '../data/models.dart';
import '../data/store.dart' show Doc;
import 'scope.dart';

String minutes(int seconds) => seconds == 0 ? '0 min' : (seconds < 60 ? '<1 min' : '${(seconds / 60).round()} min');
String clock(int m) => '${(m ~/ 60) % 12 == 0 ? 12 : (m ~/ 60) % 12}:${(m % 60).toString().padLeft(2, '0')} ${m < 720 ? 'AM' : 'PM'}';

const _en = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const _ur = ['جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی', 'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'];
const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _weekdaysUr = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];

String weekdayShort(int day) => tr(weekdays[day - 1].substring(0, 3), _weekdaysUr[day - 1]);

/// 2026-12-27 becomes 27 Dec 2026.
String niceDay(String key) {
  final d = DateTime.tryParse(key);
  return d == null ? key : '${d.day} ${tr(_en[d.month - 1], _ur[d.month - 1])} ${d.year}';
}

/// 2026-12-27 becomes 27 Dec.
String shortDay(String key) {
  final d = DateTime.tryParse(key);
  return d == null ? key : '${d.day} ${monthName(d.month)}';
}

String monthName(int month) => tr(_en[month - 1], _ur[month - 1]);

/// Today, Yesterday, Tomorrow or the date.
String relativeDay(String key, DateTime now) {
  for (final (offset, en, ur) in [(0, 'Today', 'آج'), (-1, 'Yesterday', 'گزشتہ کل'), (1, 'Tomorrow', 'آنے والا کل')]) {
    if (key == dayKey(DateTime(now.year, now.month, now.day + offset))) return tr(en, ur);
  }
  return niceDay(key);
}

/// A saved time as "27 Dec 2026, 4:05 PM" in the phone's own zone.
String niceTime(String? iso) {
  final d = DateTime.tryParse(iso ?? '')?.toLocal();
  return d == null ? '' : '${niceDay(dayKey(d))}, ${clock(d.hour * 60 + d.minute)}';
}

String slotName(String slot) => switch (slot) {
      'morning' => tr('Morning', 'صبح'),
      'afternoon' => tr('Afternoon', 'دوپہر'),
      _ => tr('Evening', 'شام'),
    };

extension OrElse on String {
  String orElse(String other) => trim().isEmpty ? other : this;
}

/// A task's name in the current language.
String taskTitle(Doc t) => tr(t['title'] ?? '', ((t['titleUr'] ?? '') as String).orElse(t['title'] ?? ''));
