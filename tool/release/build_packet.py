#!/usr/bin/env python3
"""يبني باكت مراجعة واحد (markdown) من الكود الحالي على الجهاز.

الاستخدام:
    python3 tool/release/build_packet.py > /downloads/review_rashad_packet_v2.md

القاعدة: الملفات اللي شايلة الخطر بتتحطّ كاملة، والباقي مسار + سطر واحد.
السقف ~٤٠٠٠ سطر، والهيدر بيقول اللي اتشال.
"""
import io
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

FULL = [
    ("lib/theme/maab_theme.dart", "اللوحة والتوكنز: كل ألوان الوضعين في مكان واحد، والثيم بيتبنى منها."),
    ("lib/theme/design.dart", "D: الأسطح الجاهزة والمسافات والخطوط. بيقرأ كل ألوانه من MaabPalette."),
    ("lib/features/quran/mushaf_page.dart", "رسم صفحة المصحف: ١٥ سطر، الضبط على الحافتين، الوردة، السجدة، ترويسة السورة."),
    ("lib/features/quran/mushaf_reader_screen.dart", "قارئ الصفحات: التنقّل، الإيماءة، التظليل، حفظ الموضع، فتح الآية بالضغط."),
    ("lib/core/updater.dart", "فحص التحديث: https إجباري، الخطأ مش null، والملاحظات بتوصل للتنبيه."),
    ("lib/core/bg_update.dart", "فحص التحديث في الخلفية وكتابة update_pending_*."),
    ("lib/data/adhan_library.dart", "كتالوج الأذان: السبعة أصوات المضمّنة وأسماؤها وترخيصها."),
    ("lib/features/quran/quran_screen.dart", "فهرس القرآن: مدخل السورة، البحث، وكارت «كمّل قراءة» اللي بيفتح صفحة المصحف."),
    ("lib/features/quran/quran_search_screen.dart", "بحث الآيات: النتيجة بتفتح السورة من مكانها."),
    ("test/mushaf_text_guard_test.dart", "حارس النصّ: الترتيب على مستوى الصفحة، والخط من نفس عائلة pubspec."),
    ("test/mushaf_mark_glyph_test.dart", "حارس العلامات: بكسل مرجعي لكل صنف علامة."),
    ("test/navigation_direction_test.dart", "حارس الأسهم: بيقرا كل سهم في lib ويقيسه باللي حواليه (بند ١٩)."),
    ("lib/features/worship/adhkar_screen.dart", "شاشة الأذكار: أيقونات التصنيفات، المسبحة، الهيدر بالعنوان الفرعي، صباح/مساء."),
    ("test/audio_entry_routing_test.dart", "حارس ربط المداخل الصوتية: كل مدخل بيفتح الشاشة اللي اسمه عليها."),
]

EXCERPTS = [
    ("lib/core/app_state.dart", "حالة التطبيق (مقتطفات): الموضع والاستئناف والعلامة، التصدير والاستيراد كامل، المفضّلة والمدينة، تنبيه الاستيقاظ وأصوات الأذان.", [
        (61, 115),
        (288, 384),
        (460, 548),
        (605, 660),
    ]),
    ("lib/features/home/home_screen.dart", "الرئيسية (مقتطف): كارت «كمّل قراءة» اللي بيفتح المصحف على الموضع المحفوظ.", [
        (543, 626),
    ]),
    ("lib/features/quran/site_reader_screen.dart", "قارئ الموقع (مقتطف): منتقي السورة اللي بيحوّل للمصحف، والحفظ بعد التنقّل (بقى saveResume).", [
        (40, 80),
        (336, 392),
    ]),
    ("lib/core/clock.dart", "ساعة التطبيق: التعريف اللي بيتثبّت في الاختبارات (بند ٢٢).", [
        (1, 10),
    ]),
    ("lib/features/worship/prayer_screen.dart", "عدّاد الصلاة (مقتطف): بقى بيقرأ الوقت من appNow مش من DateTime.now.", [
        (355, 372),
    ]),
    ("test/golden_test.dart", "لقطة الرئيسية (مقتطف): تثبيت الساعة قبل البناء.", [
        (105, 125),
        (137, 152),
    ]),
    ("tool/shots/review_shots_test.dart", "لقطات المراجعة (مقتطف): تثبيت الساعة في setUp/tearDown.", [
        (72, 90),
    ]),
    ("test/import_guard_test.dart", "حارس الاستيراد والقيم التالفة: ١١ اختبار.", [
        (1, 98),
    ]),
    ("lib/features/library/library_screen.dart", "المكتبة (مقتطف): قايمة المداخل — إذاعة القرآن بقت RadioScreen بدل LiveScreen.", [
        (74, 118),
    ]),
    ("lib/features/more/all_sections_screen.dart", "جميع الأقسام (مقتطف): نفس الربط اتصلح هنا كمان.", [
        (186, 210),
    ]),
    ("lib/features/quran/surah_screen.dart", "قارئ السورة (مقتطف): الحفظ بقى saveResume بالصفحة والاسم بدل saveLastRead.", [
        (135, 160),
    ]),
]

OTHERS = [
    ("lib/shell.dart", "الهيكل بخمس تبويبات وPopScope. بند ١٧ (سباق الديالوج في _checkUpdate و_onTabRequest) اتصلح: طابور طلبات في ShellTabs و_prompting بـtry/finally."),
    ("lib/features/worship/muezzin_screen.dart", "المؤذّن: `MuezzinPrayersSection` مدمج. بند ١٥ اتصلح — `AdhanLimits` بقى في `lib/widgets/adhan_limits.dart`."),
    ("lib/features/worship/adhan_screen.dart", "`AdhanLimits` بقى مستورد من `lib/widgets/adhan_limits.dart` (بند ١٥)."),
    ("test/palette_tokens_test.dart", "توقّع primary الغامق green700، وتأكيد إن التلاتة مش متساويين، وإن cardGreen = primary في الوضعين (بند ١٣)."),
    ("test/golden_test.dart", "لقطة المؤذّن بقت على MuezzinPrayersSection بعد دمج الشاشات."),
    ("tool/shots/review_shots_test.dart", "لقطات المراجعة. الساعة بتتثبّت في setUp/tearDown، فالـ١٢ لقطة بتشتغل مرتين ورا بعض بنفس النتيجة — الجملة القديمة «تلات لقطات فيهم عدّاد حيّ» كانت غلط واتصلحت."),
    ("pubspec.yaml", "QuranMushaf → AmiriQuran.ttf، وUthmanicHafs → UthmanicHafs.otf (مش مستخدم في المصحف)."),
    ("android/app/src/main/AndroidManifest.xml", "اسم التطبيق على الجهاز: Rashad."),
    ("tool/release/push_release.sh", "سكربت الدفع: كلون + شجرة + رفع رقم النسخة + commit + push. متشغّلش."),
]

QUESTION = """## السؤال لميوز

المراجعة دي على v9. الجولات السبع اللي قبلها متعملة كلها، والكود اللي اتغيّر فيها مضمون هنا (و`navigation_direction_test` و`adhkar_screen` بقوا كاملين).

1. **(١)** `site_reader_screen`: بنحمّل `MushafData` جوه `_savePosition` قبل `saveResume`. فيه مسار تاني لسه بيكتب سورة/آية بلا صفحة؟
2. **(٢)** `cityIndex` بقى `(0, kCities.length - 1)`. الـ`getter` بتاع `city` لسه بيرجع القاهرة لأي رقم ≤ ٠ — تمام؟
3. **(٣)** `MaabText` بقى بلا ألوان، و`onDark` اتشال لأنه كان ميت. فيه استخدام لـ`MaabText` في الوضع الغامق من غير `copyWith(color:)`؟
4. **(٤)** `saveMushafPage` اتمسحت. فيه أي حاجة كانت بتعتمد عليها؟
5. **(٥)** `golden_test` بيرجّع `appNow` في `tearDownAll`.
6. **(حارس الربط)** بقى ٥٦ مدخل من المكتبة وجميع الأقسام، وقواعد صارمة: مفيش سكوت، وكل مفتاح لازم يتلقى، وأي مدخل في القايمتين مش في الجدول بيتحسب خطأ (واللي بيفتح رابط بره التطبيق مسموح باسمه). فاضل بره الحارس: مداخل `sections_overview_screen`، وكروت الرئيسية، ونتائج البحث الموحّد، وصفوف الإعدادات، وضغطة الإشعار.
7. **(saveLastRead)** اتمسحت، وقارئ السورة بقى `saveResume`. فيه أي مسار تاني لسه بيكتب موضع قراءة؟
8. أي حاجة تانية خطر على المستخدم قبل البناء التالي.

ردّك المطلوب: قائمة مرقّمة، كل بند فيه الملف والسطر، وحكم واضح (يتصلح قبل البناء / جاهز للبناء).
"""

def read_full(rel):
    with io.open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return f.read().rstrip("\n").split("\n")


def build():
    out = []
    body = []

    for rel, note in FULL:
        lines = read_full(rel)
        body.append("### `%s` — %d سطر\n\n%s\n\n```dart\n%s\n```\n" % (rel, len(lines), note, "\n".join(lines)))

    for rel, note, ranges in EXCERPTS:
        lines = read_full(rel)
        chunks = []
        for a, b in ranges:
            a = max(1, a)
            b = min(len(lines), b)
            chunks.append("// ===== %s: %d–%d =====\n%s" % (rel, a, b, "\n".join(lines[a - 1:b])))
        body.append(
            "### `%s` — مقتطف (%d سطر من %d)\n\n%s\n\n```dart\n%s\n```\n"
            % (rel, sum(min(len(lines), b) - max(1, a) + 1 for a, b in ranges), len(lines), note, "\n\n".join(chunks))
        )

    body_text = "\n".join(body)
    n_body = body_text.count("\n") + 1

    head = []
    head.append("# باكت مراجعة «رشاد» — النسخة التاسعة\n")
    head.append("مراجعة كود لتطبيق أندرويد عربي (Flutter)، بعد تنفيذ بنود مراجعتك الثمانية وإصلاح ضبط سطور المصحف.\n")
    head.append("الحالة: الشغل كله على الجهاز، مفيش push، ومفيش ملف إصدار اتلمس. النسخة المحلية 1.16.26+76 والمقترح 1.16.27+77.\n")

    head.append("## اللي اتغيّر من آخر مراجعة\n")
    head.append("""### الجولة الأولى (تمانيتك الأولى) — كلها متعملة

1. **فتح السورة**: كل مداخل السورة على `MushafReaderScreen`، و`SiteSurahReaderScreen` للتنقّل الداخلي بس.
2. **التباين واللوحة**: نصّ المصحف الفاتح `goldInk` (٦.٩١:١ بدل ٢.٢٤:١)، وتوكنز الغامق بقت مختلفة، و`design.dart` بيقرأ من `MaabPalette`.
3. **أمان الحالة**: try/catch على `prayerOffsets` و`dhikrProgress`، ورفض ملف مش رشاد، و`_applyPrayerSettings` بعد الاستيراد، و`place` مع `cityIndex`، وحصر `setQuranScale`، وتنبيه من `saveMushafPage`.
4. **المؤذّن**: `AdhanLimits` مرة واحدة، والمؤذّن شاشة واحدة، والسبعة أسماء زي ما هي.
5. **تخطيط المصحف**: الضغط على الكلمة نفسها، صفحة ١ بتحترم التظليل والضغط، و`_dragDx` بيتسند فعلًا.
6. **الحرّاس**: ترتيب السطور بـcursor، الخط من عائلة pubspec، ارتفاع السطر الحقيقي.
7. **الخط**: `QuranMushaf` → `AmiriQuran.ttf`.
8. **المحدِّث**: https إجباري، والملاحظات بتوصل للتنبيه.

### الجولة التانية (التمانبة اللي اخترتها) — كلها متعملة

1. **(٢) حارس الحزب**: صفحة ٥ دخلت قايمة الصفحات المختبرة، فبقى الاختبار بيتأكد من الرسم مش من البيانات.
2. **(٥) الاستئناف عند التشغيل**: `_onPlaying` بينادي `_savePosition(to)` — صفحة + سورة + آية — بدل `saveMushafPage(to)` لوحدها.
3. **(٧) علامة بمفتاح صفر**: الزرار بيحسب مفتاح الآية مرة واحدة، ولو صفر بيرفض ويكتب رسالة بدل ما يسجّل «الآية ٠». و`hasBookmark` بقى بيطلب سورة > ٠.
4. **(٨) زرار تشغيل ميت**: بيختفي لما مفيش صوت محمّل، بدل ما يبقى شكله شغّال وضغطته فاضية.
5. **(٩) قيم مستوردة تالفة**: `importData` بيحصر `quranScale` و`adhkarScale` و`mushafPage` و`bm*` و`cityIndex` في مداها، والـgetters بتحصر كمان. ولقيت باج حقيقي وأنا بكتب الاختبار: قيمة int في مفتاح double كانت بتخلّي `getDouble` يرمي استثناء، فبقى فيه `_readDouble` آمن والاستيراد بيكتب المفاتيح العشرية double.
6. **(١٨) كارت الحديث**: مسافة سفلية للقايمة ١٩٦ بدل ١٣٢، ولقطة آخر الصفحة بتوريه كامل فوق الشريط.
7. **(١٩) اتجاه الأسهم**: في RTL أيقونة `chevron_left` بتتعكس لسهم يمين، وده كان معناها «رجوع». اتغيّر ٢٠ موضع لـ`chevron_right` (بيتعكس لشمال = قدّام)، وسهمَي الرئيسية لـ`arrow_forward_ios`. أزواج «السابق/التالي» في التقويم الهجري والقِصص ما اتلمستش.
8. **(٢٢) اللقطة المتقطّعة**: السبب إن عدّاد الصلاة في `prayer_screen.dart` كان بيقرأ `DateTime.now()` مباشرة بدل `appNow()`. اتصلح، وساعة اللقطات بتتثبّت. الدليل: ٣٨ لقطة اتشغّلت مرتين ورا بعض من غير تحديث، ومرّت في المرة التانية بلا فرق.

### الجولة التالتة (اللي ميوز طلبها في مراجعة v3)

1. **(٥) أول ضغطة على سورة**: `MushafReaderScreen` بقى بياخد `initialSurah`/`initialAyah` وبيحوّلهم لصفحة **بعد** ما المصحف يتحمّل، والقفز بـ`jumpToPage`. المداخل الأربعة (الفهرس، الأجزاء، الرئيسية، منتقي قارئ الموقع) بقت بتبعته السورة والآية مش صفحة محسوبة بدري. ونتيجة بحث الآيات بقت تفتح القارئ المحروس بدل `SurahScreen`.
2. **(٧) اسم العلامة**: `setBookmark` بقى بياخد `surahName` زي `_savePosition`. و`bookmarkSurah`/`bookmarkAyah`/`lastSurah`/`lastAyah` بقوا محصورين في الـgetters.
3. **(٩) مدى القيم**: `lastSurah`/`lastAyah`/`wakeMin`/`startTab`/`pre_*` دخلوا الحصر، و`adhkarScale` بقى سقفه ١.٧ في الاستيراد والـsetter والـgetter (كان ١.٦ في مكان و١.٧ في مكان).
4. **(١٩) سهم «السورة التالية»**: كان `Icons.arrow_back` — بقى `arrow_forward` (بيتعكس لشمال في RTL).

### الجولة الرابعة (يوسف رفض التأجيل، والكود ده بكود ميوز الجاهز)

1. **(٥) الحفظ نص-نص**: `saveResume` في `app_state.dart` بتكتب `mushafPage` + `lastSurah` + `lastAyah` + الاسم + `readDays` في نداء واحد. القارئ بقى بيحفظ بتسلسل (`_saveChain` + `_savePositionNow`)، فمفيش كتابتين متداخلتين، وشيلت `saveMushafPage` المنفصلة من `dispose`. `site_reader_screen` بقى بيستخدم `saveResume`، ولو المصحف مش محمّل بيحمّله الأول بدل ما يكتب سورة/آية بلا صفحة. دليل: اختبار بيسحب صفحة ٣→٤ ويتأكد إن التلات مفاتيح اتكتبوا مع بعض.
2. **(٩) adhkarScale**: ١.٦ في الـgetter والـsetter والـranges والسلايدر (كان ١.٧ في تلاتة منهم).
3. **(١٩) الأسهم**: `test/navigation_direction_test.dart` بيقرا كل سهم في `lib` (٣٣ سهم) ويقيسه باللي حواليه (±٢٠٠ حرف: «السابق»/`maybePop`/`_offset--` = رجوع). لقى ٣ زراير رجوع سهمها كان قدّام (ramadan ٧١، qibla ١٢١، all_sections ٥١٥) واتنين مقلوبين (hijri ٦٥/٨٢، qisas ٢٣٩/٢٥٢) — كلهم اتصلحوا، وهيدر «جميع الأقسام» رجوعه راح يمين والبحث شمال. الحارس اتأكدت إنه بيمسك الغلط بعكس سهم مؤقت.
4. **(٢) حارس الصفحات**: اختبار مستقل بيتأكد إن ٥ و١٧٦ و٢٢١ لسه في قايمة الصفحات المختبرة، عشان ما يتشالش في صمت.
5. **(١٨) padding الرئيسية**: `MediaQuery.padding.bottom + MaabSize.navBar + 24` بدل ١٩٦.
6. **(٨) onOpen**: زرار التشغيل في شريط المشغّل ظاهر دايمًا؛ من غير صوت بيفتح منتقي القارئ (`test/maab_player_bar_test.dart`).
7. **(٢٢) الساعة**: `appNow` أصلًا `DateTime Function()` قابل للاستبدال في `clock.dart`، و`golden_test` و`review_shots_test` بيثبّتوها في `setUp`/`tearDown`. مفيش حاجة اسمها `appNowFn` ومالهاش لزوم.

### الجولة الخامسة (بعد حكم ميوز على v5)

1. **(١) site_reader**: كان بيكتب `lastSurah`/`lastAyah` من غير `mushafPage` لو المصحف مش محمّل — الحالة الوحيدة اللي بيضيع فيها موضع. بقى بيحمّل `MushafData` الأول (`load()` نداء تاني بيرجع فورًا) وبعدها `saveResume` بالتلاتة. ولو التحميل فشل مش بيكتب نصّ موضع.
2. **(٢) cityIndex**: الـranges بقت `(0, kCities.length - 1)` بدل `(0, 999)` — المدن ٤١. الـ`ranges` بقت `final` مش `const` لأن الطول مش تعبير ثابت.
3. **(٣) MaabText**: كان مثبّت ألوان الوضع الفاتح (`ink`/`ink2`/`muted`/`gold600`) ومستخدم فعلًا في `sections_overview_screen` اللي بيشتغل في الوضعين. اتشالت كل الألوان من الستايلات، و`onDark` (كان ميت ومش مستخدم) اتشال. حارس جديد في `palette_tokens_test` بيفشل لو رجع أي `color: MaabColors.` جوّه `MaabText`. واللقطات والـgolden اتشغّلوا من غير تحديث — مفيش بكسل اتغيّر.
4. **(٤) saveMushafPage**: اتمسحت خالص. مفيش أي منادٍ بيقدر يرجّع الكتابة المنفصلة؛ الاستئناف كله من `saveResume`. (اختبارات `bookmark_test` وسكربت اللقطات بقوا بيزوّدوا الموضع بـ`saveResume`.)
5. **(٥) golden_test**: الساعة بتترجّع في `tearDownAll` (`appNow = DateTime.now`) بعد ما كانت بتفضل مثبّتة لباقي الملفات.

### الجولة السادسة (باج من المختبر بعد 1.16.27)

**الباج**: زر «إذاعة القرآن الكريم» كان بيفتح بث الحرمين.
**السبب**: المدخل مربوط بـ`LiveScreen()` (شاشة الحرمين) في مكانين — `library_screen.dart:112` و`all_sections_screen.dart:199` — بدل `RadioScreen()` (إذاعة القاهرة من `kRadioSources`). الرابط نفسه سليم: `RadioScreen` بيقرا `kRadioSources` (الموقع الرسمي + بث بديل)، و`LiveScreen` بيقرا `kLiveStreams` (الحرم). يعني الغلط في الربط مش في الروابط.
**الإصلاح**: المدخلين بقوا `RadioScreen()`. والـimport اللي فضل مش مستخدم في `all_sections_screen` اتشال.
**الحارس**: `test/audio_entry_routing_test.dart` — بيقرا الكود ويتأكد إن ٨ مداخل صوتية كل واحد بيفتح الشاشة اللي اسمه عليها (إذاعة القرآن → RadioScreen، الحرمين → LiveScreen، المؤذّن، القراء، دروس الشيوخ، الابتهالات، قصص الأنبياء بالراوي، مقتطفات القراء المصريين)، واختبار تاني بيمنع ربط إذاعة القرآن بـLiveScreen في أي مكان.
**باقي الإذاعات**: اتفحصت كلها — الحرمين · بث مباشر → LiveScreen، المؤذّن → MuezzinScreen، القراء → RecitersScreen، دروس الشيوخ → LessonsScreen، الابتهالات → IbtihalatScreen، قصص الأنبياء بالراوي → QisasAudioScreen، مقتطفات القراء المصريين → EgyptRecitersScreen. مفيش غير الاتنين اللي كانوا غلط.

### الجولة السابعة (بعد مراجعة ميوز على v7)

1. **حارس الربط (٣ ثغرات من رد ميوز)**: الشاشة بتتقري بـ`const` أو من غيره، والنافذة بتقف عند أول `icon:` (بداية المدخل اللي بعده) مش عند `title:` (لأن `subtitle:` فيه نفس الحروف — ده كان بيخلّي معظم المداخل تتقري «مفيش شاشة»). عنوان متوقع ومفيش شاشة بعده = فشل مش سكوت. وكل مفتاح في الجدول لازم يتلقى مرة، وإلا الاختبار بيفشل ويقول المدخل الناقص. الجدول نفسه وسّع من ٨ مداخل صوتية لـ**٥٦ مدخل** (كل المكتبة + كل «جميع الأقسام»)، لأن فئة الباج «عنوان/شاشة مش متطابقين» مش صوتية بس. ومدخل بيتعرّف بـ`icon:` قبله، فالعناوين اللي جوه شاشات (`FiqhScreen(title: …)`) وعناوين الـAppBar مش بتتحسب. اتأكدت إن الحارس بيمسك الغلط: بدّلت «الاختبارات» لـ`HadithScreen` → فشل وحدّد السطر، ورجّعت.
2. **cityIndex**: الـgetter بقى `i >= 0`. أول مدينة في `kCities` هي القاهرة (٣٠.٠٤٤٤، ٣١.٢٣٥٧) بنفس إحداثيات الـ`_defaultCity`، فالمدينة رقم صفر بقت بتتختار ومفيش فرق في النتيجة الافتراضية.
3. **saveLastRead اتمسحت**: كان لسه ليها منادٍ واحد — `surah_screen.dart` (قارئ السورة المتصل). اتحوّل لـ`saveResume` (بيحمّل المصحف الأول لو مش محمّل، وبيكتب الصفحة والسورة والآية والاسم مع بعض) وبعدها اتمسحت الدالة. يعني مبقى فيه أي مسار بيكتب سورة/آية بلا صفحة.
4. **حارس الأسهم**: اتضاف `navigate_next` و`keyboard_arrow_left/right`، والحكم بقى بالمسافة لأقرب علامة (رجوع/قدّام) بدل ما يرجع «تعارض» ويتخطى السهم — يعني زوج «السابق/التالي» في الهجري والقصص بقى محروس فعلًا (اتأكدت: عكس سهم الهجري → فشل). والعدّاد بقى `>= ٣٣` (عدد الأسهم في lib) فسهم بيختفي = فشل.
5. **تعليق goldText**: ٦.٩١:١ بدل ٤.٦:١.

### أرقام

٥١ ملف اختبار / ٩١٢ اختبار — كلهم خضر (٤٧٣+٢٠+٢٣٣+٤٩+٣٨+٣٤+٦٥ على ٧ دفعات لأن سقف التنفيذ هنا دقيقتين). `flutter analyze lib`: نضيف إلا ٢ info قديمة (curly_braces في app_state:844 و reminders:784)، وصفر errors/warnings. زادت ٤ ملفات اختبار: `resume_save_test` و`navigation_direction_test` و`maab_player_bar_test` و`audio_entry_routing_test`، و`import_guard_test` بقى ١١ اختبار، و`palette_tokens_test` زاد حارس MaabText.
""")

    head.append("## نطاق الباكت\n")
    head.append("مضمون كامل: ١٤ ملف. مقتطفات: ١٠ ملفات (أرقام السطور مكتوبة جوّاه). الباقي اللي اتغيّر مسار + سطر واحد. الملف ده فوق السقف اللي اتفقنا عليه (~٤٠٠٠) بحوالي ١١٣٠ سطر، وده لأنك طلبت في v3 ملفات (prayer_screen، clock، golden_test، review_shots_test، import_guard_test) وفي v6 كمان navigation_direction_test وadhkar_screen كاملين.\n")
    head.append("**اللي اتشال عن قصد**: `lib/shell.dart` (بند ١٧ اتصلح بس ملفه مش هنا)، وملفات المؤذّن و`AdhanLimits` (بند ١٥ اتصلح بس مش هنا)، وباقي الشاشات (الأذكار، المكتبة، الإعدادات، القرّاء، الأقسام)، والبيانات والأصول (نصّ القرآن، pages.json، الخطوط، الأصوات)، وسكربتات اللقطات، وworkflow الـCI. كلهم ليهم مسار + سطر في آخر الملف، وأي واحد فيهم تحتاجه كامل قوله وأنا أبعته.\n")
    head.append("**حاجة تعرفها قبل ما تحكم**: باكت نصّي مش بيوريك الشكل. اللقطات الحقيقية اتبعتت للمنسّق منفصلة (مصحف فاتح/غامق، الرئيسية، الأذكار، الصلاة، فهرس القرآن، الأقسام).\n")

    head.append(QUESTION)

    head.append("## الكود\n")
    text = "\n".join(head) + "\n" + body_text + "\n## الباقي اللي اتغيّر (مسار + سطر)\n\n"
    text += "\n".join("- `%s` — %s" % (rel, note) for rel, note in OTHERS) + "\n"

    total = text.count("\n") + 1
    sys.stderr.write("packet: %d سطر (جسم الملفات %d)\n" % (total, n_body))
    return text


if __name__ == "__main__":
    sys.stdout.write(build())
