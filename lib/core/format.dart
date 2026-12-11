const _eastern = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];

/// Converts Western digits to Arabic-Indic digits for display.
String ar(Object value) {
  final s = value.toString();
  final buf = StringBuffer();
  for (final ch in s.split('')) {
    final code = ch.codeUnitAt(0);
    if (code >= 48 && code <= 57) {
      buf.write(_eastern[code - 48]);
    } else {
      buf.write(ch);
    }
  }
  return buf.toString();
}

const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String arabicDate(DateTime d) => '${ar(d.day)} ${_months[d.month - 1]} ${ar(d.year)}';

/// عدّاد زمني موحّد: m:ss، أو h:mm:ss لو زادت الساعة.
/// المدد السالبة بتتقصّ لصفر عشان إشارة السالب ما تتسرّبش للشاشة.
String clock(Duration d) {
  final t = d.isNegative ? Duration.zero : d;
  final h = t.inHours;
  final m = t.inMinutes % 60;
  final s = t.inSeconds % 60;
  final ss = s.toString().padLeft(2, '0');
  if (h > 0) return '${ar(h)}:${ar(m.toString().padLeft(2, '0'))}:${ar(ss)}';
  return '${ar(t.inMinutes)}:${ar(ss)}';
}

/// عدّاد المشغّل بالأرقام اللاتينية زي المرجع اللي طلبه يوسف: mm:ss،
/// والسالب بيتكتب بإشارته (-27:23) لأن ده شكل «الباقي» في المرجع.
String clockLatin(Duration d) {
  final neg = d.isNegative;
  final t = neg ? Duration(microseconds: -d.inMicroseconds) : d;
  final h = t.inHours;
  final m = t.inMinutes % 60;
  final ss = (t.inSeconds % 60).toString().padLeft(2, '0');
  final body = h > 0
      ? '$h:${m.toString().padLeft(2, '0')}:$ss'
      : '${t.inMinutes.toString().padLeft(2, '0')}:$ss';
  return neg ? '-$body' : body;
}
