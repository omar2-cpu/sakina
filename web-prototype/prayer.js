// حساب مواقيت الصلاة على الجهاز (بدون إنترنت) — مبني على خوارزمية PrayTimes المعروفة
(function (root) {
  const dtr = d => d * Math.PI / 180, rtd = r => r * 180 / Math.PI;
  const sin = d => Math.sin(dtr(d)), cos = d => Math.cos(dtr(d)), tan = d => Math.tan(dtr(d));
  const asin = x => rtd(Math.asin(x)), acos = x => rtd(Math.acos(x));
  const atan2 = (y, x) => rtd(Math.atan2(y, x)), acot = x => rtd(Math.atan(1 / x));
  const fix = (a, b) => { a = a - b * Math.floor(a / b); return a < 0 ? a + b : a; };

  const METHODS = {
    egypt:   { name: 'الهيئة المصرية العامة للمساحة', fajr: 19.5, isha: 17.5 },
    makkah:  { name: 'أم القرى (مكة المكرمة)', fajr: 18.5, ishaMin: 90 },
    mwl:     { name: 'رابطة العالم الإسلامي', fajr: 18, isha: 17 },
    karachi: { name: 'جامعة العلوم الإسلامية بكراتشي', fajr: 18, isha: 18 },
    dubai:   { name: 'دبي', fajr: 18.2, isha: 18.2 },
    isna:    { name: 'أمريكا الشمالية (ISNA)', fajr: 15, isha: 15 },
  };

  function julian(y, m, d) {
    if (m <= 2) { y -= 1; m += 12; }
    const A = Math.floor(y / 100), B = 2 - A + Math.floor(A / 4);
    return Math.floor(365.25 * (y + 4716)) + Math.floor(30.6001 * (m + 1)) + d + B - 1524.5;
  }

  function sunPosition(jd) {
    const D = jd - 2451545.0;
    const g = fix(357.529 + 0.98560028 * D, 360);
    const q = fix(280.459 + 0.98564736 * D, 360);
    const L = fix(q + 1.915 * sin(g) + 0.020 * sin(2 * g), 360);
    const e = 23.439 - 0.00000036 * D;
    const RA = fix(atan2(cos(e) * sin(L), cos(L)) / 15, 24);
    return { decl: asin(sin(e) * sin(L)), eqt: q / 15 - RA };
  }

  // يرجّع كائن فيه Date لكل وقت: fajr, sunrise, dhuhr, asr, maghrib, isha
  function computeTimes(date, lat, lng, methodKey = 'egypt', madhab = 'shafi') {
    const method = METHODS[methodKey] || METHODS.egypt;
    const y = date.getFullYear(), m = date.getMonth() + 1, d = date.getDate();
    const tz = -new Date(y, m - 1, d, 12).getTimezoneOffset() / 60;
    const jDate = julian(y, m, d) - lng / (15 * 24);

    const midDay = t => fix(12 - sunPosition(jDate + t).eqt, 24);
    const angleTime = (angle, t, ccw) => {
      const { decl } = sunPosition(jDate + t);
      const T = acos((-sin(angle) - sin(decl) * sin(lat)) / (cos(decl) * cos(lat))) / 15;
      return midDay(t) + (ccw ? -T : T);
    };
    const asrTime = (factor, t) => {
      const { decl } = sunPosition(jDate + t);
      return angleTime(-acot(factor + tan(Math.abs(lat - decl))), t, false);
    };

    let t = { fajr: 5, sunrise: 6, dhuhr: 12, asr: 13, maghrib: 18, isha: 18 };
    for (let i = 0; i < 2; i++) {
      const p = k => t[k] / 24;
      const n = {
        fajr: angleTime(method.fajr, p('fajr'), true),
        sunrise: angleTime(0.833, p('sunrise'), true),
        dhuhr: midDay(p('dhuhr')),
        asr: asrTime(madhab === 'hanafi' ? 2 : 1, p('asr')),
        maghrib: angleTime(0.833, p('maghrib'), false),
      };
      n.isha = method.ishaMin ? n.maghrib + method.ishaMin / 60 : angleTime(method.isha, p('isha'), false);
      t = n;
    }

    const base = new Date(y, m - 1, d).getTime();
    const out = {};
    for (const k in t) {
      const h = t[k] + tz - lng / 15;
      out[k] = new Date(base + Math.round(h * 60) * 60000);
    }
    return out;
  }

  // اتجاه القبلة بالدرجات من الشمال الحقيقي
  function qiblaBearing(lat, lng) {
    const kLat = 21.4225, kLng = 39.8262;
    const dL = kLng - lng;
    return fix(atan2(sin(dL), cos(lat) * tan(kLat) - sin(lat) * cos(dL)), 360);
  }

  const api = { METHODS, computeTimes, qiblaBearing };
  if (typeof module !== 'undefined') module.exports = api; else root.Prayer = api;
})(this);
