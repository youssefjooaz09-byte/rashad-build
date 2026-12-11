import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';
import '../core/xz.dart';

import 'quran_repo.dart';

class HadithChapter {
  const HadithChapter({required this.b, required this.t, required this.n});
  final int b;
  final String t;
  final int n;
}

class HadithBook {
  const HadithBook({required this.id, required this.name, required this.author, required this.n, required this.chapters});
  final String id;
  final String name;
  final String author;
  final int n;
  final List<HadithChapter> chapters;
}

class LibBook {
  const LibBook({required this.id, required this.t, required this.a, required this.c, required this.pdf, required this.src, required this.mb});
  final String id;
  final String t;
  final String a;
  final String c;
  final String pdf;
  final String src;
  final double mb;
}

class MajlisSeries {
  const MajlisSeries({required this.id, required this.t, required this.a, required this.c, required this.src, required this.n, required this.ok, required this.pat, required this.d});
  final String id;
  final String t;
  final String a;
  final String c;
  final String src;
  final int n;
  final List<int> ok;
  final List<dynamic> pat;
  final String d;

  /// Audio URL of episode [n], built the same way the site builds it.
  String url(int n) {
    final pad = pat[2] is int ? pat[2] as int : 2;
    return '${pat[0]}${pat[1]}${n.toString().padLeft(pad, '0')}${pat[3]}';
  }
}

class VideoCourse {
  const VideoCourse({required this.id, required this.t, required this.a, required this.d, required this.lessons});
  final String id;
  final String t;
  final String a;
  final String d;
  final List<VideoLesson> lessons;
}

class VideoLesson {
  const VideoLesson({required this.t, required this.url, required this.mb});
  final String t;
  final String url;
  final double mb;
}

class QuizQ {
  const QuizQ({required this.id, required this.cat, required this.q, required this.a, required this.wrong, required this.explain});
  final String id;
  final String cat;
  final String q;
  final String a;
  final List<String> wrong;
  final String explain;
}

class StoryRef {
  const StoryRef({required this.id, required this.t, required this.s, required this.a, required this.b});
  final String id;
  final String t;
  final int s;
  final int a;
  final int b;
}

class Hekaya {
  const Hekaya({required this.id, required this.t, required this.c, required this.sum, required this.body});
  final String id;
  final String t;
  final String c;
  final String sum;
  final List<String> body;
}

class MunshidTrack {
  const MunshidTrack({required this.title, required this.url});
  final String title;
  final String url;
}

class Munshid {
  const Munshid({required this.id, required this.n, required this.r, required this.b, this.tracks = const []});
  final String id;
  final String n;
  final String r;
  final String b;
  final List<MunshidTrack> tracks;
}

class GlossTerm {
  const GlossTerm({required this.t, required this.lug, required this.ist, required this.src});
  final String t;
  final String lug;
  final String ist;
  final String src;
}

class ProphetRef {
  const ProphetRef({required this.name, required this.refs});
  final String name;
  final List<List<int>> refs;
}

class QisasSection {
  const QisasSection({required this.t, required this.paras});
  final String t;
  final List<String> paras;
}

class QisasBookPart {
  const QisasBookPart({required this.part, required this.title, required this.sections});
  final int part;
  final String title;
  final List<QisasSection> sections;
}

class Topic {
  const Topic({required this.id, required this.title, required this.sections});
  final String id;
  final String title;
  final List<QisasSection> sections;
}

/// Everything that ships inside the APK, read from the site's vetted data.
class ContentRepo {
  ContentRepo._();
  static final ContentRepo i = ContentRepo._();

  bool _loaded = false;

  List<HadithBook> books = const [];
  List<List<String>> tafsir = const [];
  List<QisasBookPart> qisas = const [];
  List<String> names = const [];
  List<GlossTerm> glossary = const [];
  List<ProphetRef> prophets = const [];
  List<LibBook> library = const [];
  List<MajlisSeries> majalis = const [];
  List<VideoCourse> videos = const [];
  List<QuizQ> quiz = const [];
  List<StoryRef> stories = const [];
  List<Hekaya> hekayat = const [];
  List<Munshid> munshids = const [];
  List<Topic> topics = const [];
  List<Map<String, dynamic>> photos = const [];

  final Map<String, List<List<dynamic>>> _chapterCache = {};

  Future<void> load() async {
    if (_loaded) return;
    final index = jsonDecode(await rootBundle.loadString('assets/data/hadith_index.json')) as Map<String, dynamic>;
    books = (index['books'] as List).map((b) {
      final m = b as Map<String, dynamic>;
      return HadithBook(
        id: m['id'] as String,
        name: m['name'] as String,
        author: m['author'] as String,
        n: m['n'] as int,
        chapters: (m['chapters'] as List)
            .map((c) => HadithChapter(
                  b: (c as Map<String, dynamic>)['b'] as int,
                  t: c['t'] as String,
                  n: c['n'] as int,
                ))
            .toList(),
      );
    }).toList();

    final t = await _xzJson('assets/data/tafsir.xz') as List;
    tafsir = t.map((e) => (e as List).map((x) => x?.toString() ?? '').toList()).toList();

    final q = await _xzJson('assets/data/qisas.xz') as List;
    qisas = q.map((p) {
      final m = p as Map<String, dynamic>;
      return QisasBookPart(
        part: (m['part'] as num?)?.toInt() ?? 1,
        title: m['title'] as String,
        sections: (m['secs'] as List).map((s) {
          final sm = s as Map<String, dynamic>;
          return QisasSection(
            t: sm['t'] as String? ?? '',
            paras: (sm['p'] as List).map((x) => x.toString()).toList(),
          );
        }).toList(),
      );
    }).toList();

    final n = jsonDecode(await rootBundle.loadString('assets/data/names.json')) as List;
    names = n.map((e) => (e as List)[1].toString()).toList();

    final g = jsonDecode(await rootBundle.loadString('assets/data/glossary.json')) as List;
    glossary = g.map((e) {
      final m = e as Map<String, dynamic>;
      return GlossTerm(
        t: m['t'] as String,
        lug: m['lug'] as String? ?? '',
        ist: m['ist'] as String? ?? '',
        src: m['src'] as String? ?? '',
      );
    }).toList();

    final pr = jsonDecode(await rootBundle.loadString('assets/data/prophets.json')) as List;
    prophets = pr.map((e) {
      final m = e as Map<String, dynamic>;
      return ProphetRef(
        name: m['name'] as String,
        refs: (m['refs'] as List).map((r) => (r as List).map((x) => (x as num).toInt()).toList()).toList(),
      );
    }).toList();

    final lb = jsonDecode(await rootBundle.loadString('assets/data/library.json')) as List;
    library = lb.map((e) {
      final m = e as Map<String, dynamic>;
      return LibBook(
        id: m['id'] as String,
        t: m['t'] as String,
        a: m['a'] as String,
        c: m['c'] as String,
        pdf: m['pdf'] as String,
        src: m['src'] as String? ?? '',
        mb: (m['mb'] as num?)?.toDouble() ?? 0,
      );
    }).toList();

    final mj = jsonDecode(await rootBundle.loadString('assets/data/majalis.json')) as List;
    majalis = mj.map((e) {
      final m = e as Map<String, dynamic>;
      return MajlisSeries(
        id: m['id'].toString(),
        t: m['t'] as String,
        a: m['a'] as String,
        c: m['c'] as String? ?? '',
        src: m['src'] as String? ?? '',
        n: (m['n'] as num?)?.toInt() ?? 0,
        ok: (m['ok'] as List?)?.map((x) => (x as num).toInt()).toList() ?? const [],
        pat: (m['pat'] as List?) ?? const [],
        d: m['d'] as String? ?? '',
      );
    }).toList();

    final vd = jsonDecode(await rootBundle.loadString('assets/data/videos.json')) as List;
    videos = vd.map((e) {
      final m = e as Map<String, dynamic>;
      return VideoCourse(
        id: m['id'].toString(),
        t: m['t'] as String,
        a: m['a'] as String? ?? '',
        d: m['d'] as String? ?? '',
        lessons: (m['l'] as List).map((l) {
          final row = l as List;
          return VideoLesson(
            t: row[0].toString(),
            url: 'https://d1.islamhouse.com/data/ar/ih_videos/mp4/${row[1]}',
            mb: (row.length > 2 && row[2] is num) ? (row[2] as num).toDouble() : 0,
          );
        }).toList(),
      );
    }).toList();

    final qz = jsonDecode(await rootBundle.loadString('assets/data/quiz.json')) as List;
    quiz = qz.map((e) {
      final m = e as Map<String, dynamic>;
      return QuizQ(
        id: m['id'].toString(),
        cat: m['cat'] as String? ?? '',
        q: m['q'] as String,
        a: m['a'] as String,
        wrong: (m['d'] as List).map((x) => x.toString()).toList(),
        explain: m['e'] as String? ?? '',
      );
    }).toList();

    final st = jsonDecode(await rootBundle.loadString('assets/data/stories.json')) as List;
    stories = st.map((e) {
      final m = e as Map<String, dynamic>;
      return StoryRef(
        id: m['id'].toString(),
        t: m['t'] as String,
        s: (m['s'] as num?)?.toInt() ?? 1,
        a: (m['a'] as num?)?.toInt() ?? 1,
        b: (m['b'] as num?)?.toInt() ?? 1,
      );
    }).toList();

    final hk = jsonDecode(await rootBundle.loadString('assets/data/hekayat.json')) as List;
    hekayat = hk.map((e) {
      final m = e as Map<String, dynamic>;
      return Hekaya(
        id: m['id'].toString(),
        t: m['t'] as String,
        c: m['c'] as String? ?? '',
        sum: m['sum'] as String? ?? '',
        body: (m['m'] as List).map((x) => x.toString()).toList(),
      );
    }).toList();

    final ib = jsonDecode(await rootBundle.loadString('assets/data/ibtihalat.json')) as List;
    munshids = ib.map((e) {
      final m = e as Map<String, dynamic>;
      // Track rows are [archive folder, file name, title]; the site streams them
      // straight from archive.org.
      final tracks = (m['t'] as List? ?? const []).map((t) {
        final row = t as List;
        final folder = row[0].toString();
        final file = row[1].toString();
        return MunshidTrack(
          title: row.length > 2 ? row[2].toString() : file,
          url: 'https://archive.org/download/$folder/${Uri.encodeComponent(file)}',
        );
      }).toList();
      return Munshid(
        id: m['id'].toString(),
        n: m['n'] as String,
        r: m['r'] as String? ?? '',
        b: m['b'] as String? ?? '',
        tracks: tracks,
      );
    }).toList();

    final tp = jsonDecode(await rootBundle.loadString('assets/data/topics.json')) as List;
    topics = tp.map((e) {
      final m = e as Map<String, dynamic>;
      final data = m['data'] as Map<String, dynamic>;
      final sections = <QisasSection>[];
      data.forEach((key, value) {
        if (value is List) {
          sections.add(QisasSection(
            t: key,
            paras: value
                .map((x) => x is List ? x.map((y) => y.toString()).join(' — ') : x.toString())
                .toList(),
          ));
        } else if (value is String) {
          sections.add(QisasSection(t: key, paras: [value]));
        }
      });
      final id = m['id'] as String;
      return Topic(
        id: id,
        title: id == 'amana' ? 'الأمانة' : (id == 'sabr' ? 'الصبر' : id),
        sections: sections,
      );
    }).toList();

    final ph = jsonDecode(await rootBundle.loadString('assets/data/nature.json')) as List;
    photos = ph.map((e) => (e as Map<String, dynamic>)).toList();

    _loaded = true;
  }

  /// فكّ ضغط XZ + JSON في isolate منفصل، فالواجهة ما تتجمّدش أثناء الإقلاع
  /// ولا أثناء فتح فصل حديث لأول مرة.
  Future<Object?> _xzJson(String asset) async {
    final data = await rootBundle.load(asset);
    final bytes = Uint8List.fromList(
      Uint8List.view(data.buffer, data.offsetInBytes, data.lengthInBytes),
    );
    // الملفات الصغيرة (فصول الحديث) بتتفكّ في نفس المكان: أسرع، ومفيش داعي
    // نكلّف isolate لكل فصل. الكبيرة بس (التفسير، القصص، الفتاوى) بتخرج بره.
    if (bytes.length < 200 * 1024) {
      return jsonDecode(utf8.decode(unxz(bytes)));
    }
    return Isolate.run(() => jsonDecode(utf8.decode(unxz(bytes))));
  }

  Future<List<List<dynamic>>> chapter(HadithBook book, HadithChapter ch) async {
    final key = '${book.id}-${ch.b}';
    final cached = _chapterCache[key];
    if (cached != null) return cached;
    final rows = await _xzJson('assets/data/hadith/$key.json.xz') as List;
    // ٢١٢ حديث في المصدر نصّهم فاضي؛ منعرضهمش ككروت فاضية.
    final items = rows
        .map((r) => (r as List))
        .where((r) => r.length > 1 && r[1].toString().trim().isNotEmpty)
        .toList();
    _chapterCache[key] = items;
    return items;
  }

  /// Tafsir al-Saadi is only published for some surahs on the site, so it is
  /// loaded on demand the first time the reader asks for it.
  Map<int, List<String>> saadi = const {};
  bool _saadiLoaded = false;

  Future<void> ensureSaadi() async {
    if (_saadiLoaded) return;
    final m = await _xzJson('assets/data/saadi.json.xz') as Map<String, dynamic>;
    saadi = m.map((k, v) => MapEntry(int.parse(k), (v as List).map((e) => e.toString()).toList()));
    _saadiLoaded = true;
  }

  bool hasSaadi(int surah) => saadi.containsKey(surah);

  String? saadiOf(int surah, int ayah) {
    final list = saadi[surah];
    if (list == null || ayah - 1 >= list.length) return null;
    final text = list[ayah - 1].trim();
    return text.isEmpty ? null : text;
  }

  String? tafsirOf(int surah, int ayah) {
    if (surah - 1 >= tafsir.length) return null;
    final list = tafsir[surah - 1];
    if (ayah - 1 >= list.length) return null;
    final text = list[ayah - 1].trim();
    return text.isEmpty ? null : text;
  }

  /// Full-text hadith search. Streams chapter by chapter so memory stays flat.
  Future<List<HadithHit>> searchHadith(
    String query, {
    void Function(int done, int total)? onProgress,
    int limit = 80,
    bool Function()? isCancelled,
  }) async {
    final raw = query.trim();
    if (raw.length < 3) return const [];
    final q = QuranRepo.normalize(raw);
    final hits = <HadithHit>[];
    var done = 0;
    final total = books.fold<int>(0, (a, b) => a + b.chapters.length);
    for (final book in books) {
      for (final ch in book.chapters) {
        // بحث جديد بدأ؟ نوقف الفحص القديم بدل ما يكمّل على الفاضي.
        if (isCancelled?.call() ?? false) return hits;
        done++;
        onProgress?.call(done, total);
        final rows = await chapter(book, ch);
        for (final row in rows) {
          final text = row[1].toString();
          if (text.contains(raw) || QuranRepo.normalize(text).contains(q)) {
            hits.add(HadithHit(
              book: book,
              chapter: ch,
              number: row[0] as int,
              part: row.length > 2 ? row[2].toString() : '',
              text: text,
            ));
            if (hits.length >= limit) return hits;
          }
        }
        _chapterCache.remove('${book.id}-${ch.b}');
      }
    }
    return hits;
  }
}

class HadithHit {
  const HadithHit({
    required this.book,
    required this.chapter,
    required this.number,
    required this.text,
    this.part = '',
  });
  final HadithBook book;
  final HadithChapter chapter;
  final int number;

  /// رقم الحديث كما يعرضه الموقع لو المصدر قسّمه (مثال: 690.2).
  final String part;
  final String text;
}
