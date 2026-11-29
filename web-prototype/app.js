const $ = s => document.querySelector(s);
const store = {
  get(k, d) { try { const v = localStorage.getItem(k); return v == null ? d : JSON.parse(v); } catch { return d; } },
  set(k, v) { localStorage.setItem(k, JSON.stringify(v)); },
};
const settings = Object.assign(
  { lat: 30.0444, lng: 31.2357, place: 'القاهرة', method: 'egypt', madhab: 'shafi', notify: false, theme: 'auto', qsize: 28 },
  store.get('settings', {})
);
const save = () => store.set('settings', settings);
const ar = n => Number(n).toLocaleString('ar-EG', { useGrouping: false });
const fmtTime = d => d.toLocaleTimeString('ar-EG', { hour: 'numeric', minute: '2-digit' });
function toast(msg) { const t = $('#toast'); t.textContent = msg; t.classList.add('show'); clearTimeout(t._h); t._h = setTimeout(() => t.classList.remove('show'), 2200); }

const CITIES = [
  ['القاهرة', 30.0444, 31.2357, 'egypt'], ['الإسكندرية', 31.2001, 29.9187, 'egypt'], ['الجيزة', 30.0131, 31.2089, 'egypt'],
  ['المنصورة', 31.0409, 31.3785, 'egypt'], ['طنطا', 30.7865, 31.0004, 'egypt'], ['أسيوط', 27.1783, 31.1859, 'egypt'],
  ['الأقصر', 25.6872, 32.6396, 'egypt'], ['أسوان', 24.0889, 32.8998, 'egypt'], ['بورسعيد', 31.2653, 32.3019, 'egypt'],
  ['مكة المكرمة', 21.4225, 39.8262, 'makkah'], ['المدينة المنورة', 24.4672, 39.6111, 'makkah'], ['الرياض', 24.7136, 46.6753, 'makkah'],
  ['جدة', 21.5433, 39.1728, 'makkah'], ['دبي', 25.2048, 55.2708, 'dubai'], ['الكويت', 29.3759, 47.9774, 'karachi'],
  ['الدوحة', 25.2854, 51.531, 'makkah'], ['عمّان', 31.9454, 35.9284, 'mwl'], ['القدس', 31.7683, 35.2137, 'mwl'],
];
const NAMES = { fajr: 'الفجر', sunrise: 'الشروق', dhuhr: 'الظهر', asr: 'العصر', maghrib: 'المغرب', isha: 'العشاء' };
const PRAYERS = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

/* ============ المظهر والتنقل ============ */
function applyTheme() {
  const dark = settings.theme === 'dark' || (settings.theme === 'auto' && matchMedia('(prefers-color-scheme: dark)').matches);
  document.documentElement.dataset.theme = dark ? 'dark' : 'light';
  document.documentElement.style.setProperty('--qsize', settings.qsize + 'px');
}
matchMedia('(prefers-color-scheme: dark)').addEventListener('change', applyTheme);

function show(v) {
  document.querySelectorAll('.view').forEach(s => s.classList.toggle('active', s.id === 'v-' + v));
  document.querySelectorAll('#tabs button').forEach(b => b.classList.toggle('active', b.dataset.v === v));
  if (v === 'quran') loadSurahList();
  if (v === 'qibla') renderQibla();
  scrollTo(0, 0);
}
$('#tabs').addEventListener('click', e => { const b = e.target.closest('button'); if (b) show(b.dataset.v); });

/* ============ مواقيت الصلاة ============ */
let today = null, notifyTimer = null;

function getSchedule(now = new Date()) {
  const t = Prayer.computeTimes(now, settings.lat, settings.lng, settings.method, settings.madhab);
  const tm = new Date(now); tm.setDate(tm.getDate() + 1);
  const tomorrow = Prayer.computeTimes(tm, settings.lat, settings.lng, settings.method, settings.madhab);
  let next = PRAYERS.find(k => t[k] > now);
  const nextAt = next ? t[next] : tomorrow.fajr;
  if (!next) next = 'fajr';
  const current = [...PRAYERS].reverse().find(k => t[k] <= now) || null;
  return { t, next, nextAt, current };
}

function prayerName(k, d = new Date()) { return k === 'dhuhr' && d.getDay() === 5 ? 'الجمعة' : NAMES[k]; }

function renderPrayer() {
  const now = new Date();
  today = getSchedule(now);
  const { t, current } = today;
  $('#times').innerHTML = Object.keys(NAMES).map(k => {
    const cls = ['time', k === 'sunrise' ? 'sun' : '', k === current ? 'now' : '', t[k] < now && k !== current ? 'past' : ''].join(' ');
    return `<div class="${cls}"><span class="n">${prayerName(k, now)}</span><span class="v">${fmtTime(t[k])}</span></div>`;
  }).join('');
  $('#placeName').textContent = settings.place;
  const hijri = new Intl.DateTimeFormat('ar-SA-u-ca-islamic-umalqura', { day: 'numeric', month: 'long', year: 'numeric' }).format(now);
  const greg = now.toLocaleDateString('ar-EG', { weekday: 'long', day: 'numeric', month: 'long' });
  $('#dates').innerHTML = `${greg}<br>${hijri}`;
  $('#methodNote').textContent = 'طريقة الحساب: ' + Prayer.METHODS[settings.method].name;
  scheduleNotify();
}

function tick() {
  if (!today) return;
  const now = new Date();
  let diff = Math.max(0, Math.floor((today.nextAt - now) / 1000));
  if (diff === 0) { renderPrayer(); diff = Math.floor((today.nextAt - now) / 1000); }
  const h = Math.floor(diff / 3600), m = Math.floor(diff % 3600 / 60), s = diff % 60;
  $('#nextName').textContent = prayerName(today.next, today.nextAt);
  $('#countdown').textContent = [h, m, s].map(x => ar(String(x).padStart(2, '0')).padStart(2, '٠')).join(':');
}
setInterval(tick, 1000);
document.addEventListener('visibilitychange', () => { if (!document.hidden) { renderPrayer(); tick(); } });
$('#placeBtn').addEventListener('click', () => show('settings'));

function beep() {
  try {
    const ctx = new (window.AudioContext || window.webkitAudioContext)();
    [0, 0.5, 1].forEach(off => {
      const o = ctx.createOscillator(), g = ctx.createGain();
      o.frequency.value = 660; o.connect(g); g.connect(ctx.destination);
      g.gain.setValueAtTime(0.0001, ctx.currentTime + off);
      g.gain.exponentialRampToValueAtTime(0.3, ctx.currentTime + off + 0.05);
      g.gain.exponentialRampToValueAtTime(0.0001, ctx.currentTime + off + 0.4);
      o.start(ctx.currentTime + off); o.stop(ctx.currentTime + off + 0.45);
    });
  } catch {}
}
function scheduleNotify() {
  clearTimeout(notifyTimer);
  if (!settings.notify || !today) return;
  const ms = today.nextAt - Date.now();
  if (ms <= 0 || ms > 2 ** 31 - 1) return;
  const name = prayerName(today.next, today.nextAt);
  notifyTimer = setTimeout(() => {
    beep();
    if ('Notification' in window && Notification.permission === 'granted') new Notification('حان الآن موعد صلاة ' + name, { body: settings.place, icon: 'icon.svg' });
    else toast('حان الآن موعد صلاة ' + name);
  }, ms);
}

/* ============ المصحف ============ */
const API = 'https://api.alquran.cloud/v1';
let surahList = null, currentSurah = null;
const BASMALA = 'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ';

async function getJSON(url) {
  const r = await fetch(url); if (!r.ok) throw new Error(r.status);
  return (await r.json()).data;
}

async function loadSurahList() {
  renderResume();
  if (surahList) return;
  try {
    surahList = store.get('surahList', null) || await getJSON(API + '/surah');
    store.set('surahList', surahList);
    renderSurahList();
  } catch {
    $('#surahs').innerHTML = '<div class="loading">تعذّر تحميل الفهرس. تأكد من الاتصال بالإنترنت أول مرة.</div>';
  }
}
function renderSurahList(q = '') {
  const norm = s => s.replace(/[ً-ٰٟـ]/g, '').replace(/[أإآٱ]/g, 'ا').replace('سورة', '').trim();
  const nq = norm(q);
  const list = surahList.filter(s => !nq || norm(s.name).includes(nq) || String(s.number) === q.trim() || ar(s.number) === q.trim());
  $('#surahs').innerHTML = list.map(s => `
    <button class="surah" data-n="${s.number}">
      <div class="num"><span>${ar(s.number)}</span></div>
      <div><div class="name">${s.name.replace('سُورَةُ ', '')}</div>
      <div class="meta">${s.revelationType === 'Meccan' ? 'مكية' : 'مدنية'} · ${ar(s.numberOfAyahs)} آية</div></div>
    </button>`).join('') || '<div class="loading">لا توجد نتائج</div>';
}
$('#surahSearch').addEventListener('input', e => surahList && renderSurahList(e.target.value));
$('#surahs').addEventListener('click', e => { const b = e.target.closest('.surah'); if (b) openSurah(+b.dataset.n); });

function renderResume() {
  const last = store.get('lastRead', null);
  const b = $('#resumeBtn');
  if (!last) { b.hidden = true; return; }
  b.hidden = false;
  b.innerHTML = `🔖 <span>أكمل القراءة: <b>${last.name}</b> — الآية ${ar(last.ayah)}</span>`;
  b.onclick = () => openSurah(last.surah, last.ayah);
}

async function openSurah(n, scrollAyah) {
  currentSurah = n;
  $('#quranList').hidden = true; $('#reader').hidden = false;
  const box = $('#mushaf');
  box.innerHTML = '<div class="loading">جاري التحميل…</div>';
  scrollTo(0, 0);
  try {
    const s = await getJSON(`${API}/surah/${n}/quran-uthmani`);
    if (currentSurah !== n) return;
    let html = `<div class="surah-title">${s.name}</div>`;
    if (n !== 1 && n !== 9) html += `<div class="basmala">${BASMALA}</div>`;
    const last = store.get('lastRead', null);
    html += s.ayahs.map(a => {
      let txt = a.text;
      if (n !== 1 && a.numberInSurah === 1) {
        const nb = BASMALA.normalize('NFC'), nt = txt.normalize('NFC');
        if (nt.startsWith(nb)) txt = nt.slice(nb.length).trim();
      }
      const mark = last && last.surah === n && last.ayah === a.numberInSurah ? ' mark' : '';
      return `<span class="ayah${mark}" data-a="${a.numberInSurah}">${txt} <span class="end">﴿${ar(a.numberInSurah)}﴾</span></span> `;
    }).join('');
    box.innerHTML = html;
    box.dataset.name = s.name.replace('سُورَةُ ', '');
    if (scrollAyah) box.querySelector(`[data-a="${scrollAyah}"]`)?.scrollIntoView({ block: 'center' });
  } catch {
    box.innerHTML = '<div class="loading">تعذّر تحميل السورة. اتصل بالإنترنت أو حمّل المصحف من الإعدادات.</div>';
  }
}
$('#mushaf').addEventListener('click', e => {
  const a = e.target.closest('.ayah'); if (!a) return;
  document.querySelectorAll('.ayah.mark').forEach(x => x.classList.remove('mark'));
  a.classList.add('mark');
  store.set('lastRead', { surah: currentSurah, ayah: +a.dataset.a, name: $('#mushaf').dataset.name });
  toast('تم حفظ مكان الوقوف 🔖');
});
$('#backBtn').addEventListener('click', () => { $('#reader').hidden = true; $('#quranList').hidden = false; renderResume(); });
$('#prevSurah').addEventListener('click', () => currentSurah > 1 && openSurah(currentSurah - 1));
$('#nextSurah').addEventListener('click', () => currentSurah < 114 && openSurah(currentSurah + 1));

$('#dlBtn').addEventListener('click', async () => {
  const btn = $('#dlBtn'), st = $('#dlStatus');
  btn.disabled = true;
  let ok = 0;
  for (let n = 1; n <= 114; n++) {
    try { await fetch(`${API}/surah/${n}/quran-uthmani`); ok++; } catch {}
    st.textContent = `جاري التحميل… ${ar(n)} / ${ar(114)}`;
  }
  st.textContent = ok === 114 ? 'تم تحميل المصحف كاملًا ✓ يعمل الآن بدون إنترنت' : `تم تحميل ${ar(ok)} سورة — أعد المحاولة لاستكمال الباقي`;
  if (ok === 114) store.set('quranOffline', true);
  btn.disabled = false;
});

/* ============ الأذكار ============ */
let azkarCat = (() => { const h = new Date().getHours(); return h >= 4 && h < 12 ? 'morning' : h >= 21 || h < 4 ? 'sleep' : 'evening'; })();
const dayKey = () => new Date().toDateString();
let tasbih = store.get('tasbih', 0);

function azkarProgress() {
  const p = store.get('azkarProgress', {});
  return p.day === dayKey() ? p : { day: dayKey() };
}
function renderAzkar() {
  const cats = { ...Object.fromEntries(Object.entries(AZKAR).map(([k, v]) => [k, v.title])), tasbih: 'السبحة' };
  $('#azkarCats').innerHTML = Object.entries(cats).map(([k, v]) => `<button class="chip ${k === azkarCat ? 'on' : ''}" data-c="${k}">${v}</button>`).join('');
  const body = $('#azkarBody');
  if (azkarCat === 'tasbih') {
    body.innerHTML = `<div class="card tasbih"><div class="muted">اضغط للتسبيح</div>
      <button class="bead" id="bead">${ar(tasbih)}</button>
      <button class="btn ghost" id="resetBead">تصفير</button></div>`;
    $('#bead').onclick = () => { tasbih++; store.set('tasbih', tasbih); $('#bead').textContent = ar(tasbih); navigator.vibrate?.(15); };
    $('#resetBead').onclick = () => { tasbih = 0; store.set('tasbih', 0); $('#bead').textContent = ar(0); };
    return;
  }
  const prog = azkarProgress(), counts = prog[azkarCat] || {};
  const items = AZKAR[azkarCat].items;
  const done = items.filter((z, i) => (counts[i] || 0) >= z.n).length;
  body.innerHTML = `<div class="row"><div class="progress" style="flex:1"><div style="width:${done / items.length * 100}%"></div></div>
      <span class="muted" style="font-size:13px">${ar(done)} / ${ar(items.length)}</span></div>` +
    items.map((z, i) => {
      const c = counts[i] || 0, fin = c >= z.n;
      return `<button class="card zikr ${fin ? 'done' : ''}" data-i="${i}"><div class="txt">${z.t}</div>
        <div class="foot"><span>${z.note || ''}</span><span class="counter">${fin ? '✓' : ar(z.n - c)}</span></div></button>`;
    }).join('') +
    `<button class="btn ghost" id="resetAzkar" style="width:100%">إعادة البدء</button>`;
}
$('#azkarCats').addEventListener('click', e => { const b = e.target.closest('.chip'); if (b) { azkarCat = b.dataset.c; renderAzkar(); } });
$('#azkarBody').addEventListener('click', e => {
  if (e.target.id === 'resetAzkar') { const p = azkarProgress(); delete p[azkarCat]; store.set('azkarProgress', p); renderAzkar(); return; }
  const b = e.target.closest('.zikr'); if (!b) return;
  const i = +b.dataset.i, z = AZKAR[azkarCat].items[i];
  const p = azkarProgress(); p[azkarCat] = p[azkarCat] || {};
  const c = p[azkarCat][i] || 0;
  if (c >= z.n) return;
  p[azkarCat][i] = c + 1; store.set('azkarProgress', p);
  navigator.vibrate?.(c + 1 >= z.n ? [30, 40, 30] : 12);
  const y = scrollY; renderAzkar(); scrollTo(0, y);
});

/* ============ القبلة ============ */
let qibla = 0, compassOn = false;
function renderQibla() {
  qibla = Prayer.qiblaBearing(settings.lat, settings.lng);
  $('#qiblaDeg').textContent = ar(Math.round(qibla)) + '°';
  $('#needle').style.transform = `rotate(${180 + qibla}deg)`;
}
function onOrient(e) {
  let heading = e.webkitCompassHeading;
  if (heading == null && e.alpha != null) heading = 360 - e.alpha;
  if (heading == null) return;
  $('#dial').style.transform = `rotate(${-heading}deg)`;
  const off = Math.abs(((qibla - heading + 540) % 360) - 180);
  $('#qiblaHint').textContent = off < 5 ? '✓ أنت متجه نحو القبلة' : 'لفّ الموبايل حتى يشير السهم الذهبي لأعلى';
}
$('#compassBtn').addEventListener('click', async () => {
  if (compassOn) return;
  try {
    if (typeof DeviceOrientationEvent !== 'undefined' && DeviceOrientationEvent.requestPermission) {
      if (await DeviceOrientationEvent.requestPermission() !== 'granted') throw 0;
    }
    if (!('ondeviceorientationabsolute' in window) && !('ondeviceorientation' in window)) throw 0;
    addEventListener('ondeviceorientationabsolute' in window ? 'deviceorientationabsolute' : 'deviceorientation', onOrient);
    compassOn = true; $('#compassBtn').textContent = 'البوصلة تعمل';
  } catch { toast('البوصلة غير متاحة على هذا الجهاز — استخدم الزاوية من الشمال'); }
});

/* ============ الإعدادات ============ */
function renderSettings() {
  $('#coords').textContent = `${settings.place} (${settings.lat.toFixed(3)}، ${settings.lng.toFixed(3)})`;
  $('#citySel').innerHTML = '<option value="">—</option>' + CITIES.map((c, i) => `<option value="${i}" ${c[0] === settings.place ? 'selected' : ''}>${c[0]}</option>`).join('');
  $('#methodSel').innerHTML = Object.entries(Prayer.METHODS).map(([k, m]) => `<option value="${k}" ${k === settings.method ? 'selected' : ''}>${m.name}</option>`).join('');
  $('#madhabSel').value = settings.madhab;
  $('#themeSel').value = settings.theme;
  $('#fontRange').value = settings.qsize;
  $('#notifySw').classList.toggle('on', settings.notify);
  if (store.get('quranOffline', false)) $('#dlStatus').textContent = 'المصحف محمّل بالكامل ✓';
}
function changed() { save(); renderSettings(); renderPrayer(); tick(); }
$('#citySel').addEventListener('change', e => {
  const c = CITIES[e.target.value]; if (!c) return;
  Object.assign(settings, { place: c[0], lat: c[1], lng: c[2], method: c[3] }); changed();
});
$('#methodSel').addEventListener('change', e => { settings.method = e.target.value; changed(); });
$('#madhabSel').addEventListener('change', e => { settings.madhab = e.target.value; changed(); });
$('#themeSel').addEventListener('change', e => { settings.theme = e.target.value; save(); applyTheme(); });
$('#fontRange').addEventListener('input', e => { settings.qsize = +e.target.value; save(); applyTheme(); });
$('#notifySw').addEventListener('click', async () => {
  settings.notify = !settings.notify;
  if (settings.notify && 'Notification' in window && Notification.permission === 'default') await Notification.requestPermission();
  changed(); toast(settings.notify ? 'تم تفعيل التنبيه' : 'تم إيقاف التنبيه');
});
$('#locateBtn').addEventListener('click', () => {
  if (!navigator.geolocation) return toast('تحديد الموقع غير مدعوم');
  toast('جاري تحديد موقعك…');
  navigator.geolocation.getCurrentPosition(p => {
    Object.assign(settings, { lat: p.coords.latitude, lng: p.coords.longitude, place: 'موقعي الحالي' });
    changed(); toast('تم تحديث الموقع ✓');
  }, () => toast('تعذّر تحديد الموقع — اختر مدينة من القائمة'), { timeout: 15000 });
});

/* ============ تشغيل ============ */
applyTheme(); renderPrayer(); tick(); renderAzkar(); renderSettings();
if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js').catch(() => {});
