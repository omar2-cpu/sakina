"""يرسم أيقونة التطبيق (هلال ونجمة) بكل المقاسات المطلوبة لأندرويد."""
import math, os, sys
from PIL import Image, ImageDraw

RES = sys.argv[1]
GREEN, CREAM, GOLD = (31, 77, 63), (246, 241, 231), (216, 178, 106)

def draw(size, round_mask=False, bg=True):
    s = size * 4  # رسم بدقة أعلى ثم تصغير
    img = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if bg:
        if round_mask: d.ellipse([0, 0, s - 1, s - 1], fill=GREEN)
        else: d.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * 0.22), fill=GREEN)
    # هلال: دائرة فاتحة ناقص دائرة مزاحة
    cx, cy, r = s * 0.46, s * 0.52, s * 0.27
    moon = Image.new('L', (s, s), 0); md = ImageDraw.Draw(moon)
    md.ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    r2, ox = r * 0.86, r * 0.42
    md.ellipse([cx - r2 + ox, cy - r2 - r * 0.12, cx + r2 + ox, cy + r2 - r * 0.12], fill=0)
    img.paste(Image.new('RGBA', (s, s), CREAM + (255,)), (0, 0), moon)
    # نجمة خماسية
    sx, sy, R, rr = s * 0.66, s * 0.40, s * 0.085, s * 0.036
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rad = R if i % 2 == 0 else rr
        pts.append((sx + rad * math.cos(a), sy + rad * math.sin(a)))
    d.polygon(pts, fill=GOLD)
    return img.resize((size, size), Image.LANCZOS)

sizes = {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}
for k, v in sizes.items():
    draw(v).save(os.path.join(RES, f'mipmap-{k}', 'ic_launcher.png'))
# أيقونة adaptive: الخلفية لون والمقدمة الهلال
fg = {'mdpi': 108, 'hdpi': 162, 'xhdpi': 216, 'xxhdpi': 324, 'xxxhdpi': 432}
for k, v in fg.items():
    big = draw(int(v * 0.62), bg=False)
    canvas = Image.new('RGBA', (v, v), (0, 0, 0, 0))
    canvas.paste(big, ((v - big.width) // 2, (v - big.height) // 2), big)
    canvas.save(os.path.join(RES, f'mipmap-{k}', 'ic_launcher_foreground.png'))
os.makedirs(os.path.join(RES, 'mipmap-anydpi-v26'), exist_ok=True)
open(os.path.join(RES, 'mipmap-anydpi-v26', 'ic_launcher.xml'), 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_bg"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
</adaptive-icon>
''')
open(os.path.join(RES, 'values', 'colors.xml'), 'w').write('''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_bg">#1F4D3F</color>
</resources>
''')
draw(512).save(os.path.join(os.path.dirname(__file__), 'icon-512.png'))
print('ok')
