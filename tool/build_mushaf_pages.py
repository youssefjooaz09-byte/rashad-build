"""يبني assets/quran/pages.json من بيانات أسطر مصحف المدينة (quran.com QPC Hafs).

المصدر: api.quran.com/api/v4/verses/by_page/{1..604} مع words=true
و word_fields=text_uthmani,line_number,page_number. كل كلمة فيها رقم الصفحة
ورقم السطر (١..١٥) كما في مصحف المدينة المطبوع، فالتقسيم لأسطر جاهز من المصدر
ولا نبني أي سطر بالعين. لا يُحذف ولا يُعدّل أي حرف.

التشغيل:  python3 tool/build_mushaf_pages.py /tmp/qpages
"""
import json, os, sys, urllib.request

SRC = sys.argv[1] if len(sys.argv) > 1 else '/tmp/qpages'
OUT = 'assets/quran/pages.json'
AR = '٠١٢٣٤٥٦٧٨٩'


def arabic_int(s):
    s = ''.join(ch for ch in s if ch in AR)
    return int(''.join(str(AR.index(ch)) for ch in s))


def basmala():
    url = 'https://api.quran.com/api/v4/verses/by_key/1:1?fields=text_uthmani'
    req = urllib.request.Request(url, headers={'User-Agent': 'curl/8.5.0'})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)['verse']['text_uthmani']


pages = []
total_ayahs = 0
gaps = []
for p in range(1, 605):
    d = json.load(open(f'{SRC}/{p}.json'))
    lines = {}
    for v in d['verses']:
        for w in v['words']:
            lines.setdefault(w['line_number'], []).append(
                (w['char_type_name'], w['text_uthmani'], v['verse_key']))
    for v in d['verses']:
        total_ayahs += 1
    out = []
    for ln in range(1, 16):
        if ln in lines:
            row = []
            for kind, txt, key in lines[ln]:
                row.append(arabic_int(txt) if kind == 'end' else txt)
            out.append(row)
            continue
        # سطر فاضي = ترويسة سورة و/أو بسملة؛ نجيب السورة من أول آية في السطر اللي بعده
        nxt = next((lines[k] for k in range(ln + 1, 16) if k in lines), None)
        if nxt is None:
            out.append([])
            gaps.append((p, ln, 'tail'))
            continue
        surah = int(nxt[0][2].split(':')[0])
        verse = int(nxt[0][2].split(':')[1])
        prev = out[-1] if out else None
        if p == 1 and ln == 1:
            out.append([{'h': 1}])
            gaps.append((p, ln, 'header 1'))
        elif verse == 1 and surah == 9:
            out.append([{'h': 9}])
            gaps.append((p, ln, 'header 9'))
        elif verse == 1 and surah not in (1, 9) and not (prev and isinstance(prev[0], dict) and prev[0].get('h') == surah):
            # آخر سطر فاضي قبل بداية السورة: لو اللي بعده بسملة يبقى ده سطر
            # الترويسة، ولو مفيش بسملة (السورة بتبدأ في السطر اللي بعده على طول)
            # يبقى السطر ده ترويسة وبسملة مع بعض.
            gap_next = (ln + 1) in lines
            out.append([{'h': surah}] + ([{'b': 1}] if gap_next else []))
            gaps.append((p, ln, f'header {surah}'))
        elif verse == 1 and surah not in (1, 9):
            out.append([{'b': 1}])
            gaps.append((p, ln, f'basmala {surah}'))
        else:
            out.append([])
            gaps.append((p, ln, f'blank before {nxt[0][2]}'))
    pages.append(out)

data = {
    'v': 1,
    'source': 'quran.com QPC Hafs word data (api.quran.com v4); King Fahd Complex Madinah mushaf, 604 pages x 15 lines',
    'basmala': basmala(),
    'pages': pages,
}
os.makedirs('assets/quran', exist_ok=True)
with open(OUT, 'w', encoding='utf-8') as f:
    json.dump(data, f, ensure_ascii=False, separators=(',', ':'))

print('pages', len(pages), 'ayahs', total_ayahs, 'bytes', os.path.getsize(OUT))
for g in gaps:
    print('gap', g)
