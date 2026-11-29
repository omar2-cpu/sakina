"""يجهّز بيانات التطبيق (قرآن، تفسير، حصن المسلم، الأربعين النووية) كملفات JSON مضغوطة داخل assets."""
import json, os, sys, urllib.request, concurrent.futures as cf

SRC = sys.argv[1]          # فولدر الملفات الخام
OUT = sys.argv[2]          # app/assets/data
os.makedirs(OUT, exist_ok=True)
load = lambda f, enc='utf-8': json.load(open(os.path.join(SRC, f), encoding=enc))
dump = lambda f, obj: json.dump(obj, open(os.path.join(OUT, f), 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))

# القرآن: [ {n,name,en,type,a:[[tanzil,qpc,page,juz,hizbQuarter,sajda]]} ]
# نصّان: رسم Tanzil للخطوط العامة، ورسم مجمع الملك فهد (QPC) لخط حفص الرسمي
import unicodedata, re
q = load('quran.json')['data']['surahs']
qpc = {v['verse_key']: re.sub(r'\s*[٠-٩]+$', '', v['text_qpc_hafs'].replace(' ', ' ')).strip() for v in load('qpc.json')['verses']}
BAS = unicodedata.normalize('NFC', 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ')
def tz(s, a):
    t = unicodedata.normalize('NFC', a['text'])
    if s['number'] != 1 and a['numberInSurah'] == 1 and t.startswith(BAS): t = t[len(BAS):].strip()
    return t
dump('quran.json', [{
    'n': s['number'], 'name': s['name'].replace('سُورَةُ ', ''), 'en': s['englishName'],
    'type': 'M' if s['revelationType'] == 'Meccan' else 'D',
    'a': [[tz(s, a), qpc[f"{s['number']}:{a['numberInSurah']}"], a['page'], a['juz'], a['hizbQuarter'], 1 if a['sajda'] else 0] for a in s['ayahs']],
} for s in q])

for name in ('muyassar', 'jalalayn'):
    t = load(name + '.json')['data']['surahs']
    dump(f'tafsir_{name}.json', [[a['text'] for a in s['ayahs']] for s in t])

# الأربعين النووية
n = load('nawawi.json')['hadiths']
dump('nawawi.json', [h['text'] for h in n if h['text'].strip()])

# حصن المسلم كامل
cats = load('hisn.json', 'utf-8-sig')['العربية']
def fetch(c):
    import time
    req = urllib.request.Request(c['TEXT'], headers={'User-Agent': 'Mozilla/5.0'})
    for attempt in range(5):
        try:
            raw = urllib.request.urlopen(req, timeout=60).read().decode('utf-8-sig'); break
        except Exception:
            if attempt == 4: raise
            time.sleep(2 + attempt * 2)
    d = json.loads(raw); items = list(d.values())[0]
    return {'id': c['ID'], 't': c['TITLE'], 'z': [[i['ARABIC_TEXT'].strip(), int(i.get('REPEAT') or 1)] for i in items]}
if os.environ.get('SKIP_HISN'): sys.exit(0)
with cf.ThreadPoolExecutor(3) as ex:
    hisn = list(ex.map(fetch, cats))
dump('hisn.json', hisn)
print('surahs', len(q), 'hisn cats', len(hisn), 'nawawi', len(n))
