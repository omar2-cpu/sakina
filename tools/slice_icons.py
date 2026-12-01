"""يقطّع أيقونات Nano Banana Pro من الصورتين، ويشيل الخلفية البيضا، ويحفظ كل أيقونة 256px."""
import numpy as np, os, sys
from PIL import Image, ImageDraw

names = ['sc_khatma','sc_names','sc_duas','sc_calendar','sc_qibla','sc_tasbih','sc_azkar','prayer_isha',
         'prayer_maghrib','prayer_asr','prayer_dhuhr','prayer_sunrise','prayer_fajr','sc_log']
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
cells = []
for sheet, count in (('tools/icons_src/sheet1.png', 8), ('tools/icons_src/sheet2.png', 6)):
    im = Image.open(sheet).convert('RGB')
    for k in range(count):
        x, y = (k % 4) * 360, (k // 4) * 360
        cells.append(im.crop((x, y, x + 360, y + 360)))
for name, cell in zip(names, cells):
    a = np.asarray(cell).astype(int)
    # بكسلات مش بيضا (لون واضح أو غامقة)
    diff = (255 - a.min(-1)) + (a.max(-1) - a.min(-1))
    ys, xs = np.where(diff > 95)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    t = cell.crop(box)
    s = max(t.size)
    sq = Image.new('RGB', (s, s), (255, 255, 255)); sq.paste(t, ((s - t.size[0]) // 2, (s - t.size[1]) // 2))
    sq = sq.resize((256, 256), Image.LANCZOS)
    m = Image.new('L', (1024, 1024), 0)
    ImageDraw.Draw(m).rounded_rectangle([30, 30, 993, 993], radius=235, fill=255)
    m = m.resize((256, 256), Image.LANCZOS)
    o = sq.convert('RGBA'); o.putalpha(m)
    o.save(os.path.join(out, name + '.png'))
# ورقة مراجعة
sheet = Image.new('RGBA', (7 * 140, 2 * 140), (30, 34, 32, 255))
for i, n in enumerate(names):
    ic = Image.open(os.path.join(out, n + '.png')).resize((120, 120), Image.LANCZOS)
    sheet.alpha_composite(ic, ((i % 7) * 140 + 10, (i // 7) * 140 + 10))
sheet.save('tools/icons_src/review.png')
print('ok', len(names))
