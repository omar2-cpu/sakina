"""أيقونة سكينة النهائية من التصميم المختار (#1 من Nano Banana Pro).
بنفصل الشكل الأبيض والهلال الدهبي من الصورة، ونرسم الخلفية (تدرّج + نقشة) بالكود،
ونطلّع: أيقونات أندرويد (عادية + adaptive)، أيقونة الإشعارات، أيقونة المتجر.

الاستخدام: python make_icon_v2.py <top.png> <bottom.png> <res-folder> <out-folder>
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TOP, BOTTOM, RES, OUT = sys.argv[1:5]
os.makedirs(OUT, exist_ok=True)

# ── ١) نجمع الصورة الأصلية 1024×1024 ──
src = Image.new('RGB', (1024, 1024))
src.paste(Image.open(TOP).convert('RGB').resize((1024, 512)), (0, 0))
src.paste(Image.open(BOTTOM).convert('RGB').resize((1024, 512)), (0, 512))
src.save(os.path.join(OUT, 'source_1024.png'))

# ── ٢) نفصل الطبقات بدقة مضاعفة عشان الحواف تبقى ناعمة ──
S = 2048
big = np.asarray(src.resize((S, S), Image.LANCZOS)).astype(np.float32) / 255.0
r, g, b = big[..., 0], big[..., 1], big[..., 2]

def smooth(x, lo, hi):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)

# الأبيض: كل القنوات عالية ومتقاربة
white = smooth(np.minimum(np.minimum(r, g), b), 0.70, 0.88) * smooth(1 - (np.max(big, -1) - np.min(big, -1)), 0.80, 0.93)
# الدهبي: أحمر وأخضر عاليين والأزرق واطي
gold = smooth(r - b, 0.30, 0.45) * smooth(r, 0.70, 0.85)

# نشيل الزوايا البيضا اللي برا المربع المدوّر في الصورة الأصلية
inside = Image.new('L', (S, S), 0)
ImageDraw.Draw(inside).rounded_rectangle([int(S * 0.02), int(S * 0.02), int(S * 0.98), int(S * 0.98)], radius=int(S * 0.2), fill=255)
inside = np.asarray(inside).astype(np.float32) / 255
white *= inside
gold *= inside

def to_img(a):
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), 'L')

white_m, gold_m = to_img(white), to_img(gold)
# تنعيم بسيط للحواف
white_m = white_m.filter(ImageFilter.GaussianBlur(1.2)).point(lambda v: 0 if v < 40 else (255 if v > 215 else v))
gold_m = gold_m.filter(ImageFilter.GaussianBlur(1.2)).point(lambda v: 0 if v < 40 else (255 if v > 215 else v))

# طبقة الشكل (أبيض + دهبي) على خلفية شفافة
GOLD = (245, 192, 55)
glyph = Image.new('RGBA', (S, S), (0, 0, 0, 0))
glyph.paste(Image.new('RGBA', (S, S), (255, 255, 255, 255)), (0, 0), white_m)
glyph.paste(Image.new('RGBA', (S, S), GOLD + (255,)), (0, 0), gold_m)
bbox = glyph.getbbox()
glyph = glyph.crop(bbox)
glyph.save(os.path.join(OUT, 'glyph.png'))

# ── ٣) الخلفية: تدرّج أخضر + نقشة نجوم ثمانية خفيفة (لون على لون) ──
TOP_C, BOT_C = np.array([86, 205, 128]), np.array([18, 128, 76])

def background(size, rounded=False):
    y = np.linspace(0, 1, size)[:, None, None]
    grad = (TOP_C * (1 - y) + BOT_C * y).repeat(size, 1).astype(np.uint8)
    bg = Image.fromarray(grad, 'RGB').convert('RGBA')
    pat = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(pat)
    def star(cx, cy, R):
        pts = []
        for i in range(16):
            a = math.pi / 8 * i + math.pi / 8
            rr = R if i % 2 == 0 else R * 0.72
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        d.polygon(pts, outline=(255, 255, 255, 34), width=max(2, size // 220))
    step = size / 2.2
    for i in range(-1, 4):
        for j in range(-1, 4):
            star(i * step + (step / 2 if j % 2 else 0), j * step * 0.9, step * 0.62)
    bg = Image.alpha_composite(bg, pat)
    if rounded:
        m = Image.new('L', (size, size), 0)
        ImageDraw.Draw(m).rounded_rectangle([0, 0, size - 1, size - 1], radius=int(size * 0.225), fill=255)
        out = Image.new('RGBA', (size, size), (0, 0, 0, 0))
        out.paste(bg, (0, 0), m)
        return out
    return bg

def place(canvas, g, frac):
    """نحط الشكل في النص بحيث أطول ضلع = frac من المربع"""
    size = canvas.size[0]
    scale = size * frac / max(g.size)
    gg = g.resize((max(1, int(g.size[0] * scale)), max(1, int(g.size[1] * scale))), Image.LANCZOS)
    canvas.alpha_composite(gg, ((size - gg.size[0]) // 2, (size - gg.size[1]) // 2))
    return canvas

# ── ٤) أيقونة كاملة (للمتجر والأيقونات القديمة) ──
full = place(background(1024, rounded=True), glyph, 0.74)
full.save(os.path.join(OUT, 'icon_1024.png'))
full.resize((512, 512), Image.LANCZOS).save(os.path.join(OUT, 'icon_512.png'))

dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for k, f in dens.items():
    d = os.path.join(RES, f'mipmap-{k}')
    os.makedirs(d, exist_ok=True)
    full.resize((int(48 * f), int(48 * f)), Image.LANCZOS).save(os.path.join(d, 'ic_launcher.png'))
    # adaptive: الخلفية لوحدها، والشكل لوحده جوه المنطقة الآمنة (٦٦٪ من 108dp)
    s = int(108 * f)
    background(s).save(os.path.join(d, 'ic_launcher_background.png'))
    place(Image.new('RGBA', (s, s), (0, 0, 0, 0)), glyph, 0.56).save(os.path.join(d, 'ic_launcher_foreground.png'))
    # أيقونة الإشعارات: أبيض بس على شفاف (أندرويد بيلوّنها)
    n = int(24 * f)
    mono = Image.new('RGBA', glyph.size, (0, 0, 0, 0))
    alpha = glyph.split()[3]
    mono.paste(Image.new('RGBA', glyph.size, (255, 255, 255, 255)), (0, 0), alpha)
    nd = os.path.join(RES, f'drawable-{k}')
    os.makedirs(nd, exist_ok=True)
    place(Image.new('RGBA', (n, n), (0, 0, 0, 0)), mono, 0.92).save(os.path.join(nd, 'ic_stat_mosque.png'))

os.makedirs(os.path.join(RES, 'mipmap-anydpi-v26'), exist_ok=True)
open(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher.xml'), 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
''')

# ── ٥) ورقة معاينة: كبير + أشكال الأقنعة المختلفة + المقاس الحقيقي ──
prev = Image.new('RGB', (1400, 520), (245, 245, 245))
pd = ImageDraw.Draw(prev)
prev.paste(full.resize((380, 380), Image.LANCZOS), (40, 70), full.resize((380, 380), Image.LANCZOS))
fg = place(background(432), glyph, 0.56)
for i, shape in enumerate(['circle', 'squircle', 'rounded']):
    m = Image.new('L', (220, 220), 0)
    md = ImageDraw.Draw(m)
    if shape == 'circle':
        md.ellipse([0, 0, 219, 219], fill=255)
    elif shape == 'squircle':
        md.rounded_rectangle([0, 0, 219, 219], radius=80, fill=255)
    else:
        md.rounded_rectangle([0, 0, 219, 219], radius=36, fill=255)
    crop = fg.crop((48, 48, 384, 384)).resize((220, 220), Image.LANCZOS)
    prev.paste(crop, (480 + i * 250, 70), m)
for i, sz in enumerate([96, 72, 48]):
    ic = full.resize((sz, sz), Image.LANCZOS)
    prev.paste(ic, (500 + i * 150, 360), ic)
prev.save(os.path.join(OUT, 'icon_preview.png'))
print('bbox', bbox, 'glyph', glyph.size)
