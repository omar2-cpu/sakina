"""يولّد layouts الـ Widgets والإشعار (XML) — الصفوف المتكررة أسهل تتولّد من تكرار يدوي."""
import os, sys

RES = sys.argv[1]
L = os.path.join(RES, 'layout')
os.makedirs(L, exist_ok=True)
os.makedirs(os.path.join(RES, 'values-night'), exist_ok=True)
A = 'xmlns:android="http://schemas.android.com/apk/res/android"'

def w(name, body):
    open(os.path.join(L, name), 'w', encoding='utf-8').write('<?xml version="1.0" encoding="utf-8"?>\n' + body)

def tv(id_, size, color='@color/w_text', bold=False, extra=''):
    width = '' if 'layout_width' in extra else 'android:layout_width="wrap_content" '
    return (f'<TextView android:id="@+id/{id_}" {width}android:layout_height="wrap_content" '
            f'android:textColor="{color}" android:textSize="{size}sp" android:maxLines="1" '
            f'{"android:textStyle=\"bold\" " if bold else ""}{extra}/>')

CHRONO = ('<Chronometer android:id="@+id/count" android:layout_width="wrap_content" android:layout_height="wrap_content" '
          'android:textColor="@color/w_accent" android:textSize="{s}sp" android:countDown="true"/>')

# ── صغير 2×2 ──
w('widget_small.xml', f'''<LinearLayout {A} android:id="@+id/root" android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="@drawable/widget_card" android:padding="14dp" android:layoutDirection="locale">
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:gravity="center_vertical">
        {tv("next", 15, bold=True, extra='android:layout_weight="1" android:layout_width="0dp" ')}
        <ImageView android:id="@+id/nextIcon" android:layout_width="30dp" android:layout_height="30dp" android:src="@drawable/wi_fajr"/>
    </LinearLayout>
    {tv("nextTime", 28, bold=True)}
    {CHRONO.format(s=14)}
    <FrameLayout android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"/>
    {tv("place", 11, color="@color/w_sub")}
</LinearLayout>''')

# صف صلاة (للمتوسط والكبير)
def row(i, big):
    pad = 6 if big else 2
    icon = f'<ImageView android:id="@+id/i{i}" android:layout_width="{26 if big else 0}dp" android:layout_height="{26 if big else 0}dp" android:layout_marginEnd="10dp" android:src="@drawable/wi_fajr"/>' if big else ''
    done = (f'<TextView android:id="@+id/d{i}" android:layout_width="24dp" android:layout_height="wrap_content" android:gravity="center" '
            f'android:textColor="@color/w_accent" android:textSize="15sp" android:textStyle="bold" android:text=""/>') if big else ''
    return f'''
        <LinearLayout android:id="@+id/r{i}" android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"
            android:gravity="center_vertical" android:paddingStart="8dp" android:paddingEnd="8dp" android:paddingTop="{pad}dp" android:paddingBottom="{pad}dp">
            {icon}
            {tv(f"n{i}", 14 if big else 12, extra='android:layout_weight="1" android:layout_width="0dp" ')}
            {tv(f"t{i}", 14 if big else 12)}
            {done}
        </LinearLayout>'''

# ── متوسط 4×2: الجاية على جنب + المواقيت ──
w('prayer_widget.xml', f'''<LinearLayout {A} android:id="@+id/root" android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="horizontal" android:background="@drawable/widget_card" android:padding="12dp" android:layoutDirection="locale">
    <LinearLayout android:layout_width="0dp" android:layout_height="match_parent" android:layout_weight="1" android:orientation="vertical" android:paddingEnd="8dp">
        <LinearLayout android:layout_width="wrap_content" android:layout_height="wrap_content" android:gravity="center_vertical">
            <ImageView android:id="@+id/nextIcon" android:layout_width="24dp" android:layout_height="24dp" android:layout_marginEnd="6dp" android:src="@drawable/wi_fajr"/>
            {tv("next", 14, bold=True)}
        </LinearLayout>
        {tv("nextTime", 26, bold=True)}
        {CHRONO.format(s=13)}
        <FrameLayout android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"/>
        {tv("place", 11, color="@color/w_sub")}
    </LinearLayout>
    <LinearLayout android:layout_width="0dp" android:layout_height="match_parent" android:layout_weight="1.15" android:orientation="vertical"
        android:background="@drawable/widget_inner">{"".join(row(i, False) for i in range(5))}
    </LinearLayout>
</LinearLayout>''')

# ── كبير 4×4: هيدر + ٥ صفوف بأيقونات وعلامة ✓ ──
w('widget_large.xml', f'''<LinearLayout {A} android:id="@+id/root" android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="@drawable/widget_card" android:padding="14dp" android:layoutDirection="locale">
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content" android:gravity="center_vertical">
        <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:orientation="vertical">
            {tv("next", 15, bold=True)}
            <LinearLayout android:layout_width="wrap_content" android:layout_height="wrap_content" android:gravity="bottom">
                {tv("nextTime", 26, bold=True, extra='android:layout_marginEnd="8dp" ')}
                {CHRONO.format(s=13)}
            </LinearLayout>
        </LinearLayout>
        <ImageView android:id="@+id/nextIcon" android:layout_width="44dp" android:layout_height="44dp" android:src="@drawable/wi_fajr"/>
    </LinearLayout>
    {tv("hijri", 11, color="@color/w_sub", extra='android:layout_marginTop="2dp" android:layout_marginBottom="8dp" ')}
    <LinearLayout android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1" android:orientation="vertical">{"".join(row(i, True) for i in range(5))}
    </LinearLayout>
    {tv("place", 11, color="@color/w_sub", extra='android:layout_marginTop="4dp" ')}
</LinearLayout>''')

# ── الإشعار الثابت ──
w('notif_next.xml', f'''<LinearLayout {A} android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="horizontal" android:gravity="center_vertical" android:layoutDirection="locale">
    <ImageView android:id="@+id/nextIcon" android:layout_width="40dp" android:layout_height="40dp" android:layout_marginEnd="12dp" android:src="@drawable/wi_fajr"/>
    <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" android:orientation="vertical">
        <TextView android:id="@+id/next" android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:textAppearance="@android:style/TextAppearance.Material.Notification.Title"/>
        <LinearLayout android:layout_width="wrap_content" android:layout_height="wrap_content" android:gravity="bottom">
            <TextView android:id="@+id/nextTime" android:layout_width="wrap_content" android:layout_height="wrap_content" android:layout_marginEnd="8dp"
                android:textAppearance="@android:style/TextAppearance.Material.Notification.Title" android:textSize="20sp" android:textStyle="bold"/>
            <Chronometer android:id="@+id/count" android:layout_width="wrap_content" android:layout_height="wrap_content"
                android:textColor="#2E9E62" android:textSize="15sp" android:countDown="true"/>
        </LinearLayout>
    </LinearLayout>
</LinearLayout>''')

# ── الخلفيات والألوان (فاتح وداكن حسب ثيم الموبايل) ──
D = os.path.join(RES, 'drawable')
open(os.path.join(D, 'widget_card.xml'), 'w').write(f'''<?xml version="1.0" encoding="utf-8"?>
<shape {A}><solid android:color="@color/w_bg"/><corners android:radius="22dp"/></shape>''')
open(os.path.join(D, 'widget_inner.xml'), 'w').write(f'''<?xml version="1.0" encoding="utf-8"?>
<shape {A}><solid android:color="@color/w_inner"/><corners android:radius="14dp"/></shape>''')
open(os.path.join(D, 'widget_row_now.xml'), 'w').write(f'''<?xml version="1.0" encoding="utf-8"?>
<shape {A}><solid android:color="@color/w_now"/><corners android:radius="10dp"/></shape>''')
def colors(path, bg, inner, text, sub, accent, now):
    open(path, 'w').write(f'''<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="w_bg">{bg}</color>
    <color name="w_inner">{inner}</color>
    <color name="w_text">{text}</color>
    <color name="w_sub">{sub}</color>
    <color name="w_accent">{accent}</color>
    <color name="w_now">{now}</color>
</resources>''')
colors(os.path.join(RES, 'values', 'widget_colors.xml'), '#F7FFFFFF', '#F3F7F5', '#1B211E', '#6E7773', '#15804C', '#DDF2E5')
colors(os.path.join(RES, 'values-night', 'widget_colors.xml'), '#F21A211E', '#232B27', '#EEF1EF', '#9AA39F', '#5BD08C', '#22402F')

X = os.path.join(RES, 'xml')
for name, layout, wmin, hmin, cw, ch in [('widget_small_info', 'widget_small', 110, 110, 2, 2),
                                          ('prayer_widget_info', 'prayer_widget', 250, 110, 4, 2),
                                          ('widget_large_info', 'widget_large', 250, 250, 4, 4)]:
    open(os.path.join(X, name + '.xml'), 'w').write(f'''<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider {A}
    android:minWidth="{wmin}dp" android:minHeight="{hmin}dp"
    android:targetCellWidth="{cw}" android:targetCellHeight="{ch}"
    android:updatePeriodMillis="1800000"
    android:initialLayout="@layout/{layout}"
    android:previewLayout="@layout/{layout}"
    android:resizeMode="horizontal|vertical"
    android:widgetCategory="home_screen"
    android:description="@string/widget_desc"/>''')
print('ok')
