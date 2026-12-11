import 'models.dart';
import 'quran_repo.dart';

/// حساب تقدّم الختمة بالأجزاء والسور من بيانات المصحف نفسها،
/// مش من أرقام مكتوبة بإيدي: كل آية عندها رقم جزءها، والجزء يبدأ من آية معروفة.
class KhatmProgress {
  /// الأجزاء التي تغطي سورة كاملة (سورة قد تمتد على أكثر من جزء).
  static Set<int> juzOfSurah(int surah) {
    final s = QuranRepo.i.surah(surah);
    return {for (final a in s.ayahs) a.juz};
  }

  /// السور التي تمّت بالكامل عند إتمام مجموعة الأجزاء [juzDone].
  static int surahsDone(Set<int> juzDone) {
    if (juzDone.isEmpty) return 0;
    var count = 0;
    for (var n = 1; n <= 114; n++) {
      final need = juzOfSurah(n);
      if (need.isNotEmpty && need.every(juzDone.contains)) count++;
    }
    return count;
  }

  /// الآيات التي غطّتها الأجزاء المعلّمة.
  static int ayahsDone(Set<int> juzDone) {
    if (juzDone.isEmpty) return 0;
    var n = 0;
    for (final s in QuranRepo.i.surahs) {
      for (final a in s.ayahs) {
        if (juzDone.contains(a.juz)) n++;
      }
    }
    return n;
  }

  static double percent(Set<int> juzDone) {
    final total = QuranRepo.i.totalAyahs;
    if (total == 0) return 0;
    return (ayahsDone(juzDone) / total).clamp(0.0, 1.0);
  }

  /// أول وآخر موضع في الجزء [juz] لعرضه في القائمة.
  static JuzStart? startOf(int juz) {
    for (final j in QuranRepo.i.juzStarts) {
      if (j.juz == juz) return j;
    }
    return null;
  }

  static JuzStart? endOf(int juz) {
    if (juz >= 30) return const JuzStart(juz: 30, surah: 114, ayah: 6);
    return startOf(juz + 1);
  }

  /// وصف قصير: «من البقرة ١٤٢ إلى آل عمران ٩٢».
  static String label(int juz) {
    final a = startOf(juz);
    final b = endOf(juz);
    if (a == null || b == null) return 'الجزء $juz';
    final fromName = QuranRepo.i.surah(a.surah).shortName;
    final toName = QuranRepo.i.surah(b.surah).shortName;
    if (a.surah == b.surah) return '$fromName ${a.ayah}–${b.ayah}';
    return 'من $fromName ${a.ayah} إلى $toName ${b.ayah}';
  }
}
