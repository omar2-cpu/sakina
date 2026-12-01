"""٣ مفاهيم لشعار سكينة — مرسومة هندسيًا بالكود (بدون صور جاهزة)، وورقة مقارنة.
الاستخدام: python logo_concepts.py <فولدر الخطوط> <فولدر الخرج>
"""
import math, os, sys
from PIL import Image, ImageDraw, ImageFont

FONTS, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
GREEN, DEEP, CREAM, GOLD = (31, 77, 63), (18, 48, 39), (246, 241, 231), (216, 178, 106)
SS = 4  # رسم بدقة ٤ أضعاف ثم تصغير = حواف ناعمة


def canvas(size, bg=True, radius=0.225):
    s = size * SS
    im = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if bg:
        d.rounded_rectangle([0, 0, s - 1, s - 1], radius=int(s * radius), fill=GREEN)
    return im, d, s


def star8(cx, cy, r_out, r_in, rot=0):
    """نجمة ثمانية (خاتم سليمان) كمضلّع"""
    pts = []
    for i in range(16):
        a = math.pi / 8 * i + rot
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


# ── المفهوم أ: نجمة ثمانية (زي علامة الحزب في المصحف) وجواها حرف «س» ──
def concept_a(size=512, bg=True):
    im, d, s = canvas(size, bg)
    c = s / 2
    d.polygon(star8(c, c, s * 0.36, s * 0.30, math.pi / 8), outline=GOLD, width=int(s * 0.03))
    d.ellipse([c - s * 0.235, c - s * 0.235, c + s * 0.235, c + s * 0.235], outline=GOLD, width=int(s * 0.014))
    f = ImageFont.truetype(os.path.join(FONTS, 'Amiri-Bold.ttf'), int(s * 0.33))
    d.text((c + s * 0.01, c - s * 0.005), 'س', font=f, fill=CREAM, anchor='mm')
    return im.resize((size, size), Image.LANCZOS)


# ── المفهوم ب: محراب (قوس مدبّب) ونقطة نور ──
def pointed_arch(cx, base, w, spring, steps=60):
    """قوس مدبّب حقيقي: قوسين من دايرتين متقاطعتين فوق جانبين رأسيين"""
    R = w * 0.82
    xl = cx - w / 2 + R                      # مركز القوس الشمال
    dx = cx - xl
    apex_y = spring - math.sqrt(R * R - dx * dx)
    a_end = math.atan2(apex_y - spring, cx - xl)  # زاوية القمة
    pts = [(cx - w / 2, base)]
    for i in range(steps + 1):
        a = math.pi + (a_end + 2 * math.pi - math.pi) * i / steps if a_end < 0 else math.pi
        pts.append((xl + R * math.cos(a), spring + R * math.sin(a)))
    right = [(2 * cx - x, y) for (x, y) in reversed(pts[1:])]
    return pts + right + [(cx + w / 2, base)]


def concept_b(size=512, bg=True):
    im, d, s = canvas(size, bg)
    c = s / 2
    d.polygon(pointed_arch(c, s * 0.78, s * 0.46, s * 0.47), fill=CREAM)
    d.polygon(pointed_arch(c, s * 0.78, s * 0.30, s * 0.50), fill=GREEN)
    r = s * 0.05
    d.ellipse([c - r, s * 0.50 - r, c + r, s * 0.50 + r], fill=GOLD)
    d.rectangle([c - s * 0.30, s * 0.78, c + s * 0.30, s * 0.80], fill=GOLD)
    return im.resize((size, size), Image.LANCZOS)


# ── المفهوم ج: قوس الشمس (مسار اليوم) والصلوات الخمس نقط عليه ──
def concept_c(size=512, bg=True):
    im, d, s = canvas(size, bg)
    c = s / 2
    R, cy = s * 0.30, s * 0.62
    d.arc([c - R, cy - R, c + R, cy + R], 180, 360, fill=CREAM, width=int(s * 0.04))
    d.line([c - R * 1.25, cy, c + R * 1.25, cy], fill=GOLD, width=int(s * 0.022))
    # ٥ صلوات على القوس، والشمس (الصلاة الحالية) أكبر ودهبي
    for i, ang in enumerate([180, 215, 270, 315, 360]):
        a = math.radians(ang)
        x, y = c + R * math.cos(a), cy + R * math.sin(a)
        rr = s * (0.07 if i == 2 else 0.04)
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=GOLD if i == 2 else CREAM)
    return im.resize((size, size), Image.LANCZOS)


concepts = [('A', 'نجمة الحزب + س', concept_a), ('B', 'المحراب ونقطة النور', concept_b), ('C', 'قوس الشمس والصلوات', concept_c)]

# ── ورقة المقارنة: كل مفهوم كبير + على خلفية فاتحة وداكنة + حجم صغير زي الشاشة الرئيسية ──
W, H = 1500, 760
sheet = Image.new('RGB', (W, H), (250, 248, 243))
dd = ImageDraw.Draw(sheet)
label_f = ImageFont.truetype(os.path.join(FONTS, 'NotoKufiArabic.ttf'), 30)
small_f = ImageFont.truetype(os.path.join(FONTS, 'NotoKufiArabic.ttf'), 22)
for i, (key, name, fn) in enumerate(concepts):
    x0 = 60 + i * 480
    big = fn(300)
    sheet.paste(big, (x0 + 50, 60), big)
    fn(512).save(os.path.join(OUT, f'concept_{key}.png'))
    dd.text((x0 + 200, 390), f'{key}', font=label_f, fill=GREEN, anchor='mm')
    dd.text((x0 + 200, 430), name, font=small_f, fill=(90, 90, 90), anchor='mm')
    # فاتح وداكن وصغير
    for j, bgc in enumerate([(240, 240, 240), (20, 20, 20)]):
        bx = x0 + 70 + j * 150
        dd.rounded_rectangle([bx, 480, bx + 130, 610], radius=20, fill=bgc)
        ic = fn(96)
        sheet.paste(ic, (bx + 17, 497), ic)
    tiny = fn(48)
    sheet.paste(tiny, (x0 + 175, 650), tiny)
    dd.text((x0 + 200, 720), 'المقاس الحقيقي على الموبايل', font=ImageFont.truetype(os.path.join(FONTS, 'NotoKufiArabic.ttf'), 16), fill=(130, 130, 130), anchor='mm')
sheet.save(os.path.join(OUT, 'logo_concepts.png'))
print('ok')
