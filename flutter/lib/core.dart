// سهم | SAHM — الحالة والإعدادات والنصوص والحسابات (نفس منطق index.html في الويب)
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle, Clipboard, ClipboardData;
import 'package:hijri/hijri_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'astro.dart' as A;

const appVersion = String.fromEnvironment('VER', defaultValue: '1.0.0');
const appUrl = 'https://sahm.wamdarc.com/';
const appMail = 'sahm@wamdarc.com';
const kaabaLat = 21.42252, kaabaLon = 39.82621;
const earthR = 6371000.0;

double rad(double d) => d * math.pi / 180;
double deg(double r) => r * 180 / math.pi;

/// المسافة بالمتر (نفس distance في الويب)
double distance(double la1, double lo1, double la2, double lo2) {
  final dLat = rad(la2 - la1), dLon = rad(lo2 - lo1);
  final a = math.pow(math.sin(dLat / 2), 2) + math.cos(rad(la1)) * math.cos(rad(la2)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * earthR * math.asin(math.min(1, math.sqrt(a)));
}

/// الاتجاه من نقطة لنقطة (٠–٣٦٠ من الشمال الحقيقي)
double bearing(double la1, double lo1, double la2, double lo2) {
  final y = math.sin(rad(lo2 - lo1)) * math.cos(rad(la2));
  final x = math.cos(rad(la1)) * math.sin(rad(la2)) - math.sin(rad(la1)) * math.cos(rad(la2)) * math.cos(rad(lo2 - lo1));
  return (deg(math.atan2(y, x)) + 360) % 360;
}

class Place {
  String id, name;
  double lat, lon;
  String? at, cat, f;
  double? alt;
  Place({required this.id, required this.name, required this.lat, required this.lon, this.at, this.alt, this.cat, this.f});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'lat': lat, 'lon': lon, if (at != null) 'at': at, if (alt != null) 'alt': alt, if (cat != null) 'cat': cat, if (f != null) 'f': f};
  static Place from(Map m) => Place(
        id: '${m['id']}',
        name: '${m['name'] ?? ''}',
        lat: (m['lat'] as num).toDouble(),
        lon: (m['lon'] as num).toDouble(),
        at: m['at'] as String?,
        alt: (m['alt'] as num?)?.toDouble(),
        cat: m['cat'] as String?,
        f: m['f'] as String?,
      );
}

/// الإعدادات — نفس مفاتيح localStorage['sahm.set'] في الويب
class Cfg {
  int arrive = 2;
  String fmt = 'dec', theme = 'light', lang = 'ar', eco = 'off', sort = 'near';
  Map<String, dynamic> toJson() => {'arrive': arrive, 'fmt': fmt, 'theme': theme, 'lang': lang, 'eco': eco, 'sort': sort};
  void load(Map m) {
    arrive = (m['arrive'] as num?)?.toInt() ?? arrive;
    fmt = '${m['fmt'] ?? fmt}';
    theme = ['light', 'dark', 'red'].contains(m['theme']) ? m['theme'] as String : theme;
    lang = '${m['lang'] ?? lang}';
    eco = '${m['eco'] ?? eco}';
    sort = '${m['sort'] ?? sort}';
  }
}

class App extends ChangeNotifier {
  static final App i = App._();
  App._();
  late SharedPreferences _p;
  final cfg = Cfg();
  List<Place> places = [];
  String? cur; // الوجهة الحالية (id المكان)
  Map<String, dynamic> _L = {}, D = {}, tables = {};
  late List<List<double>> _deca, _decw;

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    try {
      cfg.load(jsonDecode(_p.getString('sahm.set') ?? '{}') as Map);
    } catch (_) {}
    try {
      places = (jsonDecode(_p.getString('sahm.places') ?? '[]') as List).map((e) => Place.from(e as Map)).toList();
    } catch (_) {}
    cur = _p.getString('sahm.cur');
    _L = jsonDecode(await rootBundle.loadString('assets/data/i18n.json')) as Map<String, dynamic>;
    tables = jsonDecode(await rootBundle.loadString('assets/data/tables.json')) as Map<String, dynamic>;
    List<List<double>> grid(String? s) => s == null ? [] : s.split(';').map((r) => r.split(',').map(double.parse).toList()).toList();
    _deca = grid(tables['DECA'] as String?);
    _decw = grid(tables['DECW'] as String?);
    _lang();
  }

  void _lang() => D = (_L[cfg.lang] ?? _L['ar']) as Map<String, dynamic>;

  void saveCfg() {
    _lang();
    _p.setString('sahm.set', jsonEncode(cfg.toJson()));
    notifyListeners();
  }

  void save() {
    _p.setString('sahm.places', jsonEncode(places.map((e) => e.toJson()).toList()));
    if (cur == null) {
      _p.remove('sahm.cur');
    } else {
      _p.setString('sahm.cur', cur!);
    }
    notifyListeners();
  }

  String? getStr(String k) => _p.getString(k);
  void setStr(String k, String v) => _p.setString(k, v);
  void remove(String k) => _p.remove(k);

  /* ---------- النصوص ---------- */
  bool get en => cfg.lang == 'en';
  String L(String k, [List<Object?> a = const []]) {
    var s = D[k];
    if (s is! String) return k;
    for (var i = 0; i < a.length; i++) {
      s = (s as String).replaceAll('{$i}', '${a[i]}');
    }
    // نصوص الويب فيها وسوم بسيطة (<b> <br> <bdi>): نحوّلها لنص عادي
    return (s as String).replaceAll(RegExp(r'<br\s*/?>'), '\n').replaceAll(RegExp(r'<[^>]+>'), '').replaceAll('&nbsp;', ' ');
  }

  List<String> list(String k) => List<String>.from((D[k] as List?) ?? const []);
  String dirName(double b) => list('dirs')[(b / 45).round() % 8];

  /* ---------- تنسيق ---------- */
  String _dms(double v, String p, String n) {
    final h = v < 0 ? n : p;
    v = v.abs();
    var d = v.floor(), mm = ((v - d) * 60).floor();
    var s = ((v - d) * 60 - mm) * 60;
    var ss = double.parse(s.toStringAsFixed(1));
    if (ss >= 60) {
      ss = 0;
      mm++;
    }
    if (mm >= 60) {
      mm = 0;
      d++;
    }
    return '$d°${mm.toString().padLeft(2, '0')}′${ss.toStringAsFixed(1).padLeft(4, '0')}″$h';
  }

  String fmtLat(double v) => cfg.fmt == 'dms' ? _dms(v, 'N', 'S') : v.toStringAsFixed(6);
  String fmtLon(double v) => cfg.fmt == 'dms' ? _dms(v, 'E', 'W') : v.toStringAsFixed(6);
  String fmtLL(double a, double b) => cfg.fmt == 'dms' ? '${fmtLat(a)} ${fmtLon(b)}' : '${fmtLat(a)}, ${fmtLon(b)}';

  (String, String) fmtDist(double m) {
    if (m < 1000) return ('${m.round()}', L('m'));
    return ((m / 1000).toStringAsFixed(m < 10000 ? 2 : m < 100000 ? 1 : 0), L('km'));
  }

  String hm(DateTime d) {
    d = d.toLocal();
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? L('am') : L('pm')}';
  }

  static String _pad(int n) => n.toString().padLeft(2, '0');
  String stamp([DateTime? d]) {
    d ??= DateTime.now();
    return '${d.year}-${_pad(d.month)}-${_pad(d.day)} ${_pad(d.hour)}:${_pad(d.minute)}';
  }

  /// «2026-12-01 10:00» → «10:00 ص · 01/12/2026» (نفس showAt)
  String showAt(String? at) {
    final m = at == null ? null : RegExp(r'^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2})$').firstMatch(at);
    if (m == null) return '';
    final d = DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!), int.parse(m[4]!), int.parse(m[5]!));
    return '${hm(d)} · ${m[3]}/${m[2]}/${m[1]}';
  }

  /* ---------- قراءة الإحداثيات (نفس parseCoord) ---------- */
  ({double lat, double lon})? okLL(Object a, Object b) {
    final lat = double.tryParse('$a'), lon = double.tryParse('$b');
    if (lat == null || lon == null || lat.abs() > 90 || lon.abs() > 180) return null;
    return (lat: lat, lon: lon);
  }

  ({double lat, double lon})? parseCoord(String? s0) {
    if (s0 == null) return null;
    var s = s0;
    const ar = '٠١٢٣٤٥٦٧٨٩', fa = '۰۱۲۳۴۵۶۷۸۹';
    s = s.split('').map((c) => ar.contains(c) ? '${ar.indexOf(c)}' : fa.contains(c) ? '${fa.indexOf(c)}' : c).join().replaceAll('٫', '.').replaceAll('،', ',').trim();
    try {
      s = Uri.decodeComponent(s);
    } catch (_) {}
    var m = RegExp(r'!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)').firstMatch(s);
    if (m != null) return okLL(m[1]!, m[2]!);
    m = RegExp(r'(-?\d{1,2}\.\d{3,})\s*,\s*\+?\s*(-?\d{1,3}\.\d{3,})').firstMatch(s);
    if (m != null) {
      final c = okLL(m[1]!, m[2]!);
      if (c != null) return c;
    }
    if (RegExp(r'https?:|www\.|maps\.|goo\.gl', caseSensitive: false).hasMatch(s)) {
      m = RegExp(r'[?&](?:q|ll|sll|query|destination|daddr|center|coordinate)=\s*(-?\d+\.\d+)\s*,\s*\+?\s*(-?\d+\.\d+)', caseSensitive: false).firstMatch(s) ??
          RegExp(r'/(?:search|place|dir/[^/]*)/\s*(-?\d+\.\d+)\s*,\s*\+?\s*(-?\d+\.\d+)').firstMatch(s) ??
          RegExp(r'@(-?\d+\.\d+),(-?\d+\.\d+)').firstMatch(s);
      return m == null ? null : okLL(m[1]!, m[2]!);
    }
    final t = s
        .replaceAll('شمال', ' N ')
        .replaceAll('جنوب', ' S ')
        .replaceAll('شرق', ' E ')
        .replaceAll('غرب', ' W ')
        .toUpperCase()
        .replaceAll(RegExp(r'[°º˚′’' "'" r'″”"]'), ' ')
        .replaceAll(RegExp(r'[;,]'), ' ');
    final tok = RegExp(r'(?<![A-Z])[NSEW](?![A-Z])|-?\d+(?:\.\d+)?').allMatches(t).map((x) => x[0]!).toList();
    final letters = tok.where((x) => RegExp(r'[NSEW]').hasMatch(x)).toList();
    double toDeg(List<String> a) {
      final n = a.map(double.parse).toList();
      final sg = n[0] < 0 ? -1 : 1;
      return sg * (n[0].abs() + (n.length > 1 ? n[1] : 0) / 60 + (n.length > 2 ? n[2] : 0) / 3600);
    }

    final groups = <({String? h, List<String> n})>[];
    if (letters.length == 2) {
      final prefix = RegExp(r'[NSEW]').hasMatch(tok[0]);
      String? h;
      var nums = <String>[];
      var open = false;
      for (final x in tok) {
        if (RegExp(r'[NSEW]').hasMatch(x)) {
          if (prefix) {
            if (open) groups.add((h: h, n: nums));
            h = x;
            nums = [];
            open = true;
          } else {
            if (open) {
              groups.add((h: x, n: nums));
              open = false;
              nums = [];
            }
          }
        } else {
          if (prefix) {
            if (open) nums.add(x);
          } else {
            if (!open) {
              nums = [];
              open = true;
            }
            nums.add(x);
          }
        }
      }
      if (prefix && open) groups.add((h: h, n: nums));
    } else if (letters.isEmpty) {
      if (![2, 4, 6].contains(tok.length)) return null;
      final h = tok.length ~/ 2;
      groups.add((h: null, n: tok.sublist(0, h)));
      groups.add((h: null, n: tok.sublist(h)));
    } else {
      return null;
    }
    if (groups.length != 2 || groups.any((g) => g.n.isEmpty || g.n.length > 3)) return null;
    double? lat, lon;
    for (var i = 0; i < 2; i++) {
      final g = groups[i];
      var v = toDeg(g.n);
      if (g.h == 'S' || g.h == 'W') v = -v.abs();
      if (g.h == 'N' || g.h == 'S') {
        lat = v;
      } else if (g.h == 'E' || g.h == 'W') {
        lon = v;
      } else if (i == 0) {
        lat = v;
      } else {
        lon = v;
      }
    }
    return lat == null || lon == null ? null : okLL(lat, lon);
  }

  /// رابط سهم: https://sahm.wamdarc.com/#lat,lon~name (نفس linkOf)
  String linkOf(double lat, double lon, [String? name]) =>
      'https://sahm.wamdarc.com/#${lat.toStringAsFixed(6)},${lon.toStringAsFixed(6)}${name != null && name.isNotEmpty ? '~${Uri.encodeComponent(name)}' : ''}';

  ({double lat, double lon, String? name})? parseLink(String? str) {
    if (str == null) return null;
    var s = str;
    final i = s.indexOf('#');
    if (RegExp(r'sahm\.wamdarc\.com|bsshfi\.github\.io').hasMatch(s) && i >= 0) {
      s = s.substring(i + 1);
    } else if (i == 0) {
      s = s.substring(1);
    } else if (RegExp(r'^https?:').hasMatch(s)) {
      return null;
    }
    var name = '';
    final t = s.indexOf('~');
    if (t >= 0) {
      try {
        name = Uri.decodeComponent(s.substring(t + 1));
      } catch (_) {
        name = s.substring(t + 1);
      }
      s = s.substring(0, t);
    }
    try {
      s = Uri.decodeComponent(s);
    } catch (_) {}
    final m = RegExp(r'^\s*(-?\d{1,2}\.\d+)\s*,\s*(-?\d{1,3}\.\d+)\s*$').firstMatch(s);
    if (m == null) return null;
    final c = okLL(m[1]!, m[2]!);
    if (c == null) return null;
    return (lat: c.lat, lon: c.lon, name: name.length > 60 ? name.substring(0, 60) : name);
  }

  /* ---------- المدن والتصنيفات ---------- */
  String nearestCity(double lat, double lon) {
    List? best;
    var bd = 1e12;
    for (final c in (tables['CITIES'] as List)) {
      final d = distance(lat, lon, (c[2] as num).toDouble(), (c[3] as num).toDouble());
      if (d < bd) {
        bd = d;
        best = c;
      }
    }
    final name = '${best![en ? 1 : 0]}';
    if (bd < 8000) return L('inCity', [name]);
    final f = fmtDist(bd);
    return L('near', [name, '${f.$1} ${f.$2}', dirName(bearing((best[2] as num).toDouble(), (best[3] as num).toDouble(), lat, lon))]);
  }

  List<List<String>> get cats => (tables['CATS'] as List).map((c) => List<String>.from(c as List)).toList();
  List<String> catOf(String? id) => cats.firstWhere((c) => c[0] == (id ?? 'pin'), orElse: () => cats[0]);
  String catName(List<String> c) => en ? c[3] : c[2];

  /* ---------- الأماكن ---------- */
  Place addPlace(String name, double lat, double lon, {String? at, double? alt, String? cat}) {
    final r = math.Random();
    final p = Place(
      id: DateTime.now().millisecondsSinceEpoch.toRadixString(36) + r.nextInt(46656).toRadixString(36),
      name: name.isEmpty ? L('place') : name,
      lat: lat,
      lon: lon,
      at: at ?? stamp(),
      alt: alt,
      cat: cat == 'pin' ? null : cat,
    );
    places.add(p);
    save();
    return p;
  }

  Place? get target => cur == null ? null : places.where((p) => p.id == cur).firstOrNull;

  /* ---------- الوقت والتقويم ---------- */
  String hijriYear(DateTime d) {
    try {
      final h = HijriCalendar.fromDate(d);
      return '(${h.hMonth}) ${h.hYear}${en ? ' AH' : ' هـ'}';
    } catch (_) {
      return '';
    }
  }

  String hijriShort(DateTime d) {
    try {
      HijriCalendar.setLocal(en ? 'en' : 'ar');
      final h = HijriCalendar.fromDate(d);
      return '${h.hDay} ${h.longMonthName}';
    } catch (_) {
      return '';
    }
  }

  ({DateTime? rise, DateTime? set}) sunTimes(DateTime d, double lat, double lon) {
    final t = A.prayerTimes(d.year, d.month, d.day, lat, lon);
    return (rise: t['sunrise'], set: t['maghrib']);
  }

  /* ---------- الانحراف المغناطيسي (من شبكتي الويب) ---------- */
  double declAt(double lat, double lon) {
    double pick(List<List<double>> g, double la0, double lo0, double st) {
      if (g.isEmpty) return 0;
      final i = (lat - la0) / st, j = (lon - lo0) / st, i0 = i.floor(), j0 = j.floor();
      double v(int a, int b) => g[a.clamp(0, g.length - 1)][b.clamp(0, g[0].length - 1)];
      final fi = i - i0, fj = j - j0;
      return v(i0, j0) * (1 - fi) * (1 - fj) + v(i0, j0 + 1) * (1 - fi) * fj + v(i0 + 1, j0) * fi * (1 - fj) + v(i0 + 1, j0 + 1) * fi * fj;
    }

    if (lat >= 10 && lat <= 42 && lon >= 28 && lon <= 64) return pick(_deca, 10, 28, 1);
    return pick(_decw, -80, -180, 5);
  }

  Future<void> copy(String s) => Clipboard.setData(ClipboardData(text: s));
}

App get app => App.i;
