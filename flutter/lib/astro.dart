// فَلَق | FALAQ — محرك الحسابات الفلكية (بدون إنترنت)
// منقول حرفياً من astro.js في نسخة الويب: مواقيت الصلاة، الشمس، القمر، القبلة، المنازل
// كل الأوقات DateTime بتوقيت UTC (لحظات مطلقة)
import 'dart:math' as m;

const double _rad = m.pi / 180, _deg = 180 / m.pi;
double _dsin(double d) => m.sin(d * _rad);
double _dcos(double d) => m.cos(d * _rad);
double _dtan(double d) => m.tan(d * _rad);
double _dasin(double x) => m.asin(x) * _deg;
double _dacos(double x) => m.acos(x) * _deg;
double _datan2(double y, double x) => m.atan2(y, x) * _deg;
double _dacot(double x) => m.atan(1 / x) * _deg;
double _fix(double a, double b) {
  a = a - b * (a / b).floorToDouble();
  return a < 0 ? a + b : a;
}

double fixAngle(double a) => _fix(a, 360);
double _fixHour(double h) => _fix(h, 24);
const int dayMs = 86400000;

DateTime _ms(num t) => DateTime.fromMillisecondsSinceEpoch(t.round(), isUtc: true);
int _utc(int y, int mo, int d, [int h = 0, int mi = 0]) => DateTime.utc(y, mo, d, h, mi).millisecondsSinceEpoch;

class Method {
  final String key;
  final double fajr;
  final double? isha; // زاوية العشاء
  final int? ishaMin; // أو دقائق بعد المغرب
  final int? ramadanIsha;
  final Map<String, int> adj;
  const Method(this.key, this.fajr, {this.isha, this.ishaMin, this.ramadanIsha, this.adj = const {}});
}

const kaabaLat = 21.422487, kaabaLng = 39.826206;

const methods = <String, Method>{
  'umm_alqura': Method('umm_alqura', 18.5, ishaMin: 90, ramadanIsha: 120),
  'mwl': Method('mwl', 18, isha: 17),
  'egypt': Method('egypt', 19.5, isha: 17.5),
  'gulf': Method('gulf', 19.5, ishaMin: 90),
  'kuwait': Method('kuwait', 18, isha: 17.5),
  'qatar': Method('qatar', 18, ishaMin: 90),
  'dubai': Method('dubai', 18.2, isha: 18.2),
  'turkey': Method('turkey', 18, isha: 17, adj: {'sunrise': -7, 'dhuhr': 5, 'asr': 4, 'maghrib': 7}),
  'karachi': Method('karachi', 18, isha: 18),
  'isna': Method('isna', 15, isha: 15),
};

const prayerKeys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];

double _julian(int y, int mo, int d) {
  if (mo <= 2) {
    y -= 1;
    mo += 12;
  }
  final a = (y / 100).floor(), b = 2 - a + (a / 4).floor();
  return (365.25 * (y + 4716)).floorToDouble() + (30.6001 * (mo + 1)).floorToDouble() + d + b - 1524.5;
}

({double decl, double eqt}) _sunPosition(double jd) {
  final dd = jd - 2451545.0;
  final g = fixAngle(357.529 + 0.98560028 * dd);
  final q = fixAngle(280.459 + 0.98564736 * dd);
  final l = fixAngle(q + 1.915 * _dsin(g) + 0.020 * _dsin(2 * g));
  final e = 23.439 - 0.00000036 * dd;
  final ra = _datan2(_dcos(e) * _dsin(l), _dcos(l)) / 15;
  return (decl: _dasin(_dsin(e) * _dsin(l)), eqt: q / 15 - _fixHour(ra));
}

class Times {
  final Map<String, DateTime?> t;
  final DateTime solarNoon, sunsetExact;
  Times(this.t, this.solarNoon, this.sunsetExact);
  DateTime? operator [](String k) => t[k];
}

/// مواقيت الصلاة ليوم (y,m,d) لموقع معين
Times prayerTimes(int y, int mo, int d, double lat, double lng,
    {String method = 'umm_alqura', int asr = 1, Map<String, int> adjust = const {}, bool ramadan = false}) {
  final me = methods[method] ?? methods['umm_alqura']!;
  final asrFactor = asr == 2 ? 2.0 : 1.0;
  final jDate = _julian(y, mo, d) - lng / (15 * 24);
  double midDay(double t) => _fixHour(12 - _sunPosition(jDate + t).eqt);
  double sunAngleTime(double angle, double t, [bool ccw = false]) {
    final decl = _sunPosition(jDate + t).decl;
    final noon = midDay(t);
    final tt = _dacos((-_dsin(angle) - _dsin(decl) * _dsin(lat)) / (_dcos(decl) * _dcos(lat))) / 15;
    return noon + (ccw ? -tt : tt);
  }

  double asrTime(double factor, double t) {
    final decl = _sunPosition(jDate + t).decl;
    final angle = -_dacot(factor + _dtan((lat - decl).abs()));
    return sunAngleTime(angle, t);
  }

  var tm = <String, double>{'fajr': 5, 'sunrise': 6, 'dhuhr': 12, 'asr': 13, 'sunset': 18, 'isha': 18};
  final ishaAngle = me.isha != null;
  for (var i = 0; i < 2; i++) {
    tm = {
      'fajr': sunAngleTime(me.fajr, tm['fajr']! / 24, true),
      'sunrise': sunAngleTime(0.833, tm['sunrise']! / 24, true),
      'dhuhr': midDay(tm['dhuhr']! / 24),
      'asr': asrTime(asrFactor, tm['asr']! / 24),
      'sunset': sunAngleTime(0.833, tm['sunset']! / 24),
      'isha': ishaAngle ? sunAngleTime(me.isha!, tm['isha']! / 24) : tm['sunset']!,
    };
  }
  tm.updateAll((k, v) => v - lng / 15);
  final night = _fixHour(tm['sunrise']! - tm['sunset']!);
  double portion(double a) => a / 60 * night;
  if (tm['fajr']!.isNaN || _fixHour(tm['sunrise']! - tm['fajr']!) > portion(me.fajr)) tm['fajr'] = tm['sunrise']! - portion(me.fajr);
  if (ishaAngle && (tm['isha']!.isNaN || _fixHour(tm['isha']! - tm['sunset']!) > portion(me.isha!))) tm['isha'] = tm['sunset']! + portion(me.isha!);
  if (!ishaAngle) {
    final mins = (ramadan && me.ramadanIsha != null) ? me.ramadanIsha! : me.ishaMin!;
    tm['isha'] = tm['sunset']! + mins / 60;
  }
  tm['maghrib'] = tm['sunset']!;
  final base = _utc(y, mo, d);
  final out = <String, DateTime?>{};
  for (final k in prayerKeys) {
    final mins = tm[k]! * 60 + (me.adj[k] ?? 0) + (adjust[k] ?? 0);
    out[k] = mins.isNaN ? null : _ms(base + mins.round() * 60000);
  }
  return Times(out, _ms(base + tm['dhuhr']! * 3600000), _ms(base + tm['sunset']! * 3600000));
}

/* ---------- الشمس والقمر (موقع لحظي) ---------- */
const double _j1970 = 2440588, _j2000 = 2451545, _obl = _rad * 23.4397;
double _toJulian(DateTime d) => d.millisecondsSinceEpoch / dayMs - 0.5 + _j1970;
DateTime _fromJulian(double j) => _ms((j + 0.5 - _j1970) * dayMs);
double _toDays(DateTime d) => _toJulian(d) - _j2000;
double _raOf(double l, double b) => m.atan2(m.sin(l) * m.cos(_obl) - m.tan(b) * m.sin(_obl), m.cos(l));
double _decOf(double l, double b) => m.asin(m.sin(b) * m.cos(_obl) + m.cos(b) * m.sin(_obl) * m.sin(l));
double _azRaw(double h, double phi, double dec) => m.atan2(m.sin(h), m.cos(h) * m.sin(phi) - m.tan(dec) * m.cos(phi));
double _altRaw(double h, double phi, double dec) => m.asin(m.sin(phi) * m.sin(dec) + m.cos(phi) * m.cos(dec) * m.cos(h));
double _sidereal(double d, double lw) => _rad * (280.16 + 360.9856235 * d) - lw;
double _refraction(double h) {
  if (h < 0) h = 0;
  return 0.0002967 / m.tan(h + 0.00312536 / (h + 0.08901179));
}

({double dec, double ra, double lon}) _sunCoords(double d) {
  final mm = _rad * (357.5291 + 0.98560028 * d);
  final c = _rad * (1.9148 * m.sin(mm) + 0.02 * m.sin(2 * mm) + 0.0003 * m.sin(3 * mm));
  final l = mm + c + _rad * 102.9372 + m.pi;
  return (dec: _decOf(l, 0), ra: _raOf(l, 0), lon: l);
}

({double ra, double dec, double dist, double lon, double lat}) _moonCoords(double d) {
  final lp = _rad * (218.3165 + 13.17639648 * d);
  final dd = _rad * (297.8502 + 12.19074912 * d);
  final mm = _rad * (134.9634 + 13.06499295 * d);
  final f = _rad * (93.2721 + 13.22935024 * d);
  final ms = _rad * (357.5291 + 0.98560028 * d);
  const s = m.sin, c = m.cos;
  final l = lp +
      _rad *
          (6.289 * s(mm) + 1.274 * s(2 * dd - mm) + 0.658 * s(2 * dd) + 0.214 * s(2 * mm) - 0.186 * s(ms) - 0.059 * s(2 * dd - 2 * mm) -
              0.057 * s(2 * dd - mm - ms) + 0.053 * s(2 * dd + mm) + 0.046 * s(2 * dd - ms) + 0.041 * s(mm - ms) - 0.035 * s(dd) -
              0.031 * s(mm + ms) - 0.015 * s(2 * f - 2 * dd) + 0.011 * s(mm - 4 * dd));
  final b = _rad *
      (5.128 * s(f) + 0.281 * s(mm + f) + 0.278 * s(mm - f) + 0.173 * s(2 * dd - f) + 0.055 * s(2 * dd - mm + f) + 0.046 * s(2 * dd - mm - f) +
          0.033 * s(2 * dd + f) + 0.017 * s(2 * mm + f));
  final dist = 385001 - 20905 * c(mm) - 3699 * c(2 * dd - mm) - 2956 * c(2 * dd) - 570 * c(2 * mm) + 246 * c(2 * mm - 2 * dd) - 205 * c(ms - 2 * dd) -
      171 * c(mm + 2 * dd) - 152 * c(mm + ms - 2 * dd);
  return (ra: _raOf(l, b), dec: _decOf(l, b), dist: dist, lon: l, lat: b);
}

/// السمت والارتفاع بالدرجات، السمت من الشمال باتجاه عقارب الساعة
({double azimuth, double altitude}) sunPos(DateTime date, double lat, double lng) {
  final lw = _rad * -lng, phi = _rad * lat, d = _toDays(date), c = _sunCoords(d);
  final h = _sidereal(d, lw) - c.ra;
  return (azimuth: fixAngle(_azRaw(h, phi, c.dec) * _deg + 180), altitude: _altRaw(h, phi, c.dec) * _deg);
}

({double azimuth, double altitude, double distance, double parallacticAngle}) moonPos(DateTime date, double lat, double lng) {
  final lw = _rad * -lng, phi = _rad * lat, d = _toDays(date), c = _moonCoords(d);
  final hh = _sidereal(d, lw) - c.ra;
  var h = _altRaw(hh, phi, c.dec);
  final pa = m.atan2(m.sin(hh), m.tan(phi) * m.cos(c.dec) - m.sin(c.dec) * m.cos(hh));
  h += _refraction(h);
  return (azimuth: fixAngle(_azRaw(hh, phi, c.dec) * _deg + 180), altitude: h * _deg, distance: c.dist, parallacticAngle: pa);
}

({double fraction, double elongation, bool waxing, double brightLimbAngle}) moonIllumination(DateTime date) {
  final d = _toDays(date), s = _sunCoords(d), mo = _moonCoords(d);
  const sdist = 149598000.0;
  final phi = m.acos(m.sin(s.dec) * m.sin(mo.dec) + m.cos(s.dec) * m.cos(mo.dec) * m.cos(s.ra - mo.ra));
  final inc = m.atan2(sdist * m.sin(phi), mo.dist - sdist * m.cos(phi));
  final angle = m.atan2(m.cos(s.dec) * m.sin(s.ra - mo.ra), m.sin(s.dec) * m.cos(mo.dec) - m.cos(s.dec) * m.sin(mo.dec) * m.cos(s.ra - mo.ra));
  final elong = fixAngle((mo.lon - s.lon) * _deg);
  return (fraction: (1 + m.cos(inc)) / 2, elongation: elong, waxing: elong < 180, brightLimbAngle: angle);
}

/// شروق وغروب القمر في نافذة ٢٤ ساعة تبدأ من start
({DateTime? rise, DateTime? set, bool alwaysUp, bool alwaysDown}) moonTimes(DateTime start, double lat, double lng) {
  const hc = 0.133 * _rad;
  double alt(double t) => moonPos(_ms(start.millisecondsSinceEpoch + t * 3600000), lat, lng).altitude * _rad - hc;
  var h0 = alt(0);
  double? rise, set;
  var ye = 0.0;
  for (var i = 1; i <= 24; i += 2) {
    final h1 = alt(i.toDouble()), h2 = alt(i + 1.0);
    final a = (h0 + h2) / 2 - h1, b = (h2 - h0) / 2, xe = -b / (2 * a);
    ye = (a * xe + b) * xe + h1;
    final dd = b * b - 4 * a * h1;
    var roots = 0;
    var x1 = 0.0, x2 = 0.0;
    if (dd >= 0) {
      final dx = m.sqrt(dd) / (a.abs() * 2);
      x1 = xe - dx;
      x2 = xe + dx;
      if (x1.abs() <= 1) roots++;
      if (x2.abs() <= 1) roots++;
      if (x1 < -1) x1 = x2;
    }
    if (roots == 1) {
      if (h0 < 0) {
        rise = i + x1;
      } else {
        set = i + x1;
      }
    } else if (roots == 2) {
      rise = i + (ye < 0 ? x2 : x1);
      set = i + (ye < 0 ? x1 : x2);
    }
    if (rise != null && set != null) break;
    h0 = h2;
  }
  DateTime? at(double? h) => h == null ? null : _ms(start.millisecondsSinceEpoch + h * 3600000);
  return (rise: at(rise), set: at(set), alwaysUp: rise == null && set == null && ye > 0, alwaysDown: rise == null && set == null && ye <= 0);
}

/* ---------- أطوار القمر (ميوس، الفصل 49) ---------- */
DateTime phaseJDE(double k0, int type) {
  final k = k0 + type / 4;
  final t = k / 1236.85;
  var jde = 2451550.09766 + 29.530588861 * k + 0.00015437 * t * t - 0.00000015 * t * t * t;
  final e = 1 - 0.002516 * t - 0.0000074 * t * t;
  final mm = _rad * fixAngle(2.5534 + 29.1053567 * k - 0.0000014 * t * t);
  final mp = _rad * fixAngle(201.5643 + 385.81693528 * k + 0.0107582 * t * t);
  final f = _rad * fixAngle(160.7108 + 390.67050284 * k - 0.0016118 * t * t);
  final om = _rad * fixAngle(124.7746 - 1.56375588 * k + 0.0020672 * t * t);
  const s = m.sin, c = m.cos;
  double corr;
  if (type == 0) {
    corr = -0.40720 * s(mp) + 0.17241 * e * s(mm) + 0.01608 * s(2 * mp) + 0.01039 * s(2 * f) + 0.00739 * e * s(mp - mm) - 0.00514 * e * s(mp + mm) +
        0.00208 * e * e * s(2 * mm) - 0.00111 * s(mp - 2 * f) - 0.00057 * s(mp + 2 * f) + 0.00056 * e * s(2 * mp + mm) - 0.00042 * s(3 * mp) +
        0.00042 * e * s(mm + 2 * f) + 0.00038 * e * s(mm - 2 * f) - 0.00024 * e * s(2 * mp - mm) - 0.00017 * s(om) - 0.00007 * s(mp + 2 * mm) +
        0.00004 * s(2 * mp - 2 * f) + 0.00004 * s(3 * mm);
  } else if (type == 2) {
    corr = -0.40614 * s(mp) + 0.17302 * e * s(mm) + 0.01614 * s(2 * mp) + 0.01043 * s(2 * f) + 0.00734 * e * s(mp - mm) - 0.00515 * e * s(mp + mm) +
        0.00209 * e * e * s(2 * mm) - 0.00111 * s(mp - 2 * f) - 0.00057 * s(mp + 2 * f) + 0.00056 * e * s(2 * mp + mm) - 0.00042 * s(3 * mp) +
        0.00042 * e * s(mm + 2 * f) + 0.00038 * e * s(mm - 2 * f) - 0.00024 * e * s(2 * mp - mm) - 0.00017 * s(om) - 0.00007 * s(mp + 2 * mm) +
        0.00004 * s(2 * mp - 2 * f) + 0.00004 * s(3 * mm);
  } else {
    corr = -0.62801 * s(mp) + 0.17172 * e * s(mm) - 0.01183 * e * s(mp + mm) + 0.00862 * s(2 * mp) + 0.00804 * s(2 * f) + 0.00454 * e * s(mp - mm) +
        0.00204 * e * e * s(2 * mm) - 0.00180 * s(mp - 2 * f) - 0.00070 * s(mp + 2 * f) - 0.00040 * s(3 * mp) - 0.00034 * e * s(2 * mp - mm) +
        0.00032 * e * s(mm + 2 * f) + 0.00032 * e * s(mm - 2 * f) - 0.00028 * e * e * s(mp + 2 * mm) + 0.00027 * e * s(2 * mp + mm) - 0.00017 * s(om);
    final w = 0.00306 - 0.00038 * e * c(mm) + 0.00026 * c(mp) - 0.00002 * c(mp - mm) + 0.00002 * c(mp + mm) + 0.00002 * c(2 * f);
    corr += type == 1 ? w : -w;
  }
  jde += corr;
  return _fromJulian(jde - 70 / 86400);
}

class Phases {
  final DateTime? lastNew, nextNew, nextFirst, nextFull, nextLast;
  Phases(this.lastNew, this.nextNew, this.nextFirst, this.nextFull, this.nextLast);
}

Phases moonPhases(DateTime date) {
  final y = date.toUtc().year;
  final yearFrac = y + (date.millisecondsSinceEpoch - _utc(y, 1, 1)) / (365.25 * dayMs);
  var k = ((yearFrac - 2000) * 12.3685).floor() - 2;
  final list = <(int, DateTime)>[];
  for (var i = 0; i < 6; i++, k++) {
    for (var t = 0; t < 4; t++) {
      list.add((t, phaseJDE(k.toDouble(), t)));
    }
  }
  list.sort((a, b) => a.$2.compareTo(b.$2));
  final next = <int, DateTime>{};
  DateTime? lastNew;
  for (final p in list) {
    if (!p.$2.isAfter(date)) {
      if (p.$1 == 0) lastNew = p.$2;
    } else {
      next.putIfAbsent(p.$1, () => p.$2);
    }
  }
  return Phases(lastNew, next[0], next[1], next[2], next[3]);
}

/* ---------- القبلة ---------- */
double distanceKm(double a1, double o1, double a2, double o2) {
  const r = 6371.0088;
  final p1 = a1 * _rad, p2 = a2 * _rad, dp = (a2 - a1) * _rad, dl = (o2 - o1) * _rad;
  final h = m.pow(m.sin(dp / 2), 2) + m.cos(p1) * m.cos(p2) * m.pow(m.sin(dl / 2), 2);
  return 2 * r * m.asin(m.min(1, m.sqrt(h)));
}

({double bearing, double distance}) qibla(double lat, double lng) {
  final p1 = lat * _rad, p2 = kaabaLat * _rad, dl = (kaabaLng - lng) * _rad;
  final brg = fixAngle(m.atan2(m.sin(dl), m.cos(p1) * m.tan(p2) - m.sin(p1) * m.cos(dl)) * _deg);
  return (bearing: brg, distance: distanceKm(lat, lng, kaabaLat, kaabaLng));
}

/// أوقات اليوم التي تكون فيها الشمس باتجاه القبلة (أو ظلّ الشيء باتجاهها)
({DateTime? toward, DateTime? shadow}) sunQiblaTimes(DateTime? sunrise, DateTime? sunset, double lat, double lng, double bearing) {
  if (sunrise == null || sunset == null) return (toward: null, shadow: null);
  double diff(double a, double b) => ((a - b + 540) % 360) - 180;
  DateTime? toward, shadow;
  final az0 = sunPos(sunrise, lat, lng).azimuth;
  var prevA = diff(az0, bearing), prevB = diff(az0, bearing + 180);
  for (var t = sunrise.millisecondsSinceEpoch + 60000; t <= sunset.millisecondsSinceEpoch; t += 60000) {
    final az = sunPos(_ms(t), lat, lng).azimuth;
    final a = diff(az, bearing), b = diff(az, bearing + 180);
    if (toward == null && prevA * a <= 0 && (a - prevA).abs() < 90) toward = _ms(t);
    if (shadow == null && prevB * b <= 0 && (b - prevB).abs() < 90) shadow = _ms(t);
    prevA = a;
    prevB = b;
  }
  return (toward: toward, shadow: shadow);
}

/// تعامد الشمس على الكعبة — التاريخان القادمان
List<DateTime> kaabaTransits(DateTime from) {
  final out = <DateTime>[];
  final y0 = from.toUtc().year;
  for (var yr = y0; yr <= y0 + 1 && out.length < 2; yr++) {
    for (final r in const [
      [4, 1, 5, 20],
      [6, 1, 7, 15]
    ]) {
      (double, DateTime)? best;
      for (var t = _utc(yr, r[0] + 1, r[1]); t <= _utc(yr, r[2] + 1, r[3]); t += dayMs) {
        final dt = _ms(t);
        final pt = prayerTimes(dt.year, dt.month, dt.day, kaabaLat, kaabaLng);
        final alt = sunPos(pt.solarNoon, kaabaLat, kaabaLng).altitude;
        if (best == null || alt > best.$1) best = (alt, pt.solarNoon);
      }
      if (best != null && best.$2.isAfter(from)) out.add(best.$2);
    }
  }
  out.sort();
  return out.take(2).toList();
}

/* ---------- المنازل والنجوم ---------- */
int _mansionIndex(double lonDeg, DateTime date) {
  final yrs = (date.millisecondsSinceEpoch - _utc(2000, 1, 1, 12)) / (365.25 * dayMs);
  final start = 27.85 + yrs * 0.013969;
  return (fixAngle(lonDeg - start) / (360 / 28)).floor();
}

({int moon, int sun, double moonLon, double sunLon, double startLon}) moonMansion(DateTime date) {
  final d = _toDays(date), mo = _moonCoords(d), s = _sunCoords(d);
  return (
    moon: _mansionIndex(mo.lon * _deg, date),
    sun: _mansionIndex(s.lon * _deg, date),
    moonLon: fixAngle(mo.lon * _deg),
    sunLon: fixAngle(s.lon * _deg),
    startLon: fixAngle(27.85 + (date.millisecondsSinceEpoch - _utc(2000, 1, 1, 12)) / (365.25 * dayMs) * 0.013969),
  );
}

const _starStarts = [
  [5, 12], [5, 25], [6, 7], [6, 20], [7, 3], [7, 16], [7, 29], [8, 11], [8, 24], [9, 6], [9, 20], [10, 3], [10, 16], //
  [10, 29], [11, 11], [11, 24], [12, 7], [12, 20], [1, 2], [1, 15], [1, 28], [2, 10], [2, 23], [3, 8], [3, 21], [4, 3], [4, 16], [4, 29]
];
// [أول نجم، عدد النجوم] لكل موسم
const _seasons = [
  [12, 4], [16, 3], [19, 2], [21, 3], [24, 2], [26, 2], [0, 2], [2, 2], [4, 2], [6, 2], [8, 4]
];
int _starStart(int i, int y) => _utc(y, _starStarts[i][0], _starStarts[i][1]);

class NajdiStar {
  final int index, day, len, seasonIndex, nextSeasonIndex, seasonDay, seasonLen;
  final DateTime nextStart, nextSeasonStart;
  NajdiStar(this.index, this.day, this.len, this.nextStart, this.seasonIndex, this.nextSeasonIndex, this.seasonDay, this.seasonLen, this.nextSeasonStart);
}

NajdiStar? najdiStar(int y, int mo, int d) {
  final t = _utc(y, mo, d);
  (int, int, int)? found;
  for (final yy in [y - 1, y]) {
    for (var i = 0; i < 28; i++) {
      final s = _starStart(i, yy);
      var e = _starStart((i + 1) % 28, yy);
      if (e <= s) e = _starStart((i + 1) % 28, yy + 1);
      if (t >= s && t < e) found = (i, s, e);
    }
  }
  if (found == null) return null;
  final (idx, fs, fe) = found;
  final day = ((t - fs) / dayMs).round() + 1, len = ((fe - fs) / dayMs).round();
  final si = _seasons.indexWhere((s) {
    for (var j = 0; j < s[1]; j++) {
      if ((s[0] + j) % 28 == idx) return true;
    }
    return false;
  });
  final ss = _seasons[si];
  int? sStart;
  for (final yy in [y - 1, y]) {
    final s = _starStart(ss[0], yy);
    if (s <= t && (sStart == null || s > sStart)) sStart = s;
  }
  final n = _seasons[(si + 1) % _seasons.length];
  var e = _starStart(n[0], y - 1);
  while (e <= sStart!) {
    e = _starStart(n[0], _ms(e).year + 1);
  }
  return NajdiStar(idx, day, len, _ms(fe), si, (si + 1) % _seasons.length, ((t - sStart) / dayMs).round() + 1, ((e - sStart) / dayMs).round(), _ms(e));
}
