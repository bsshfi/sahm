// سهم | SAHM — المرحلة الثانية: المخيم والسيارة، المسار، المساحة، المجلدات، الروابط، المواسم والطوالع، النجوم، الطقس والريح
// كل الحسابات نفس index.html في الويب، والتخزين بنفس مفاتيح localStorage (sahm.camp / sahm.start / sahm.track / sahm.link / sahm.folders / sahm.net)
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'core.dart';
import 'sense.dart';

/// نقطة محفوظة (المخيم، السيارة، نقطة من المسار، مكان من رابط)
class LL {
  final double lat, lon;
  final double? alt;
  final String? at, name;
  final int? t;
  const LL(this.lat, this.lon, {this.alt, this.at, this.name, this.t});
  Map<String, dynamic> toJson() => {'lat': lat, 'lon': lon, if (alt != null) 'alt': alt, if (at != null) 'at': at, if (name != null) 'name': name, if (t != null) 't': t};
  static LL? from(Object? o) {
    if (o is! Map || o['lat'] == null || o['lon'] == null) return null;
    return LL((o['lat'] as num).toDouble(), (o['lon'] as num).toDouble(),
        alt: (o['alt'] as num?)?.toDouble(), at: o['at'] as String?, name: (o['name'] as String?)?.isEmpty == true ? null : o['name'] as String?, t: (o['t'] as num?)?.toInt());
  }
}

/// الوجهة على صفحة البوصلة (مكان، مخيم، سيارة، مسار، رابط، نجم)
class Tgt {
  final String name;
  final double lat, lon;
  final double? alt;
  final bool trail;
  final List? star;
  const Tgt(this.name, this.lat, this.lon, {this.alt, this.trail = false, this.star});
}

class Folder {
  String id, name;
  Folder(this.id, this.name);
  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

class Extra extends ChangeNotifier {
  static final Extra i = Extra._();
  Extra._();

  void ping() => notifyListeners();

  LL? camp, start, link;
  bool trkOn = false;
  List<LL> trk = [];
  int trkT0 = 0, trkT1 = 0, trailIdx = 0;
  bool areaOn = false;
  List<LL> area = [];
  List<Folder> folders = [];
  String? openF; // المجلد المفتوح في صفحة المواقع
  String catFilt = 'all';
  Map<String, dynamic> net = {};

  void init() {
    Object? j(String k, [String d = 'null']) {
      try {
        return jsonDecode(app.getStr(k) ?? d);
      } catch (_) {
        return null;
      }
    }

    camp = LL.from(j('sahm.camp'));
    start = LL.from(j('sahm.start'));
    link = LL.from(j('sahm.link'));
    final t = j('sahm.track', '{}');
    if (t is Map) {
      trkOn = t['on'] == true;
      trk = ((t['pts'] as List?) ?? []).map(LL.from).whereType<LL>().toList();
      trkT0 = (t['t0'] as num?)?.toInt() ?? 0;
      trkT1 = (t['t1'] as num?)?.toInt() ?? 0;
    }
    final f = j('sahm.folders', '[]');
    if (f is List) folders = f.whereType<Map>().map((m) => Folder('${m['id']}', '${m['name']}')).toList();
    final n = j('sahm.net', '{}');
    if (n is Map) net = Map<String, dynamic>.from(n);
  }

  void _put(String k, Object? v) => v == null ? app.remove(k) : app.setStr(k, jsonEncode(v));

  /* ---------- المخيم والسيارة ---------- */
  void setPt(String k, LL? v) {
    if (k == 'camp') {
      camp = v;
      _put('sahm.camp', v?.toJson());
    } else {
      start = v;
      _put('sahm.start', v?.toJson());
    }
    notifyListeners();
  }

  LL? pt(String k) => k == 'camp' ? camp : start;
  String ptName(String k) => app.L(k == 'camp' ? 'campName' : 'carName');
  String ptId(String k) => k == 'camp' ? '__camp' : '__start';

  /// يثبّت بمتوسط قراءات آخر ١٠ ث اللي دقتها ±25 م أو أحسن؛ يرجّع الدقة أو null إذا الإشارة ضعيفة
  int? pinHere(String k) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final b = sense.recent.where((f) => f.acc <= 25 && now - f.t < 10000).toList();
    if (b.isEmpty) return null;
    final a = Sense.avgFix(b);
    setPt(k, LL(a.lat, a.lon, alt: a.alt, at: app.stamp(), t: now));
    return a.acc.round();
  }

  void setLink(LL v) {
    link = v;
    _put('sahm.link', v.toJson());
  }

  /* ---------- المسار (نقطة كل 10 م) ---------- */
  void saveTrk() => _put('sahm.track', {'on': trkOn, 'pts': trk.map((e) => {'lat': e.lat, 'lon': e.lon, 'alt': e.alt?.round(), 't': e.t}).toList(), 't0': trkT0, 't1': trkT1});

  void onFix(Fix p) {
    if (trkOn && p.acc <= 25) {
      final last = trk.isEmpty ? null : trk.last;
      if (last == null || distance(last.lat, last.lon, p.lat, p.lon) >= 10) {
        trk.add(LL(p.lat, p.lon, alt: p.alt?.roundToDouble(), t: p.t));
        trkT1 = p.t;
        if (trk.length > 8000) trk.removeAt(0);
        saveTrk();
      }
    }
    if (areaOn && p.acc <= 15) {
      final last = area.isEmpty ? null : area.last;
      if (last == null || distance(last.lat, last.lon, p.lat, p.lon) >= 3) area.add(LL(p.lat, p.lon));
    }
  }

  void toggleTrk() {
    trkOn = !trkOn;
    if (trkOn && trk.isEmpty) trkT0 = DateTime.now().millisecondsSinceEpoch;
    if (trkOn && sense.pos != null) onFix(sense.pos!);
    saveTrk();
    notifyListeners();
  }

  void clearTrk() {
    trkOn = false;
    trk = [];
    trkT0 = trkT1 = 0;
    saveTrk();
    if (app.cur == '__trail') {
      app.cur = null;
      app.save();
    }
    notifyListeners();
  }

  /// «رجّعني بنفس الطريق»: يبدأ من أقرب نقطة لك ويعد تنازلياً لأول نقطة
  void walkBack() {
    var best = trk.length - 1;
    final pos = sense.pos;
    if (pos != null) {
      var bd = 1e12;
      for (var i = 0; i < trk.length; i++) {
        final d = distance(pos.lat, pos.lon, trk[i].lat, trk[i].lon);
        if (d < bd) {
          bd = d;
          best = i;
        }
      }
    }
    trailIdx = best;
    app.cur = '__trail';
    app.save();
  }

  void trailStep() {
    final pos = sense.pos;
    if (pos == null || trk.isEmpty) return;
    final thr = math.max(10, app.cfg.arrive).toDouble();
    trailIdx = math.min(trailIdx, trk.length - 1);
    while (trailIdx > 0 && distance(pos.lat, pos.lon, trk[trailIdx].lat, trk[trailIdx].lon) <= thr) {
      trailIdx--;
    }
  }

  static double pathLen(List<LL> pts, [bool closed = false]) {
    var l = 0.0;
    for (var i = 1; i < pts.length; i++) {
      l += distance(pts[i - 1].lat, pts[i - 1].lon, pts[i].lat, pts[i].lon);
    }
    if (closed && pts.length > 2) l += distance(pts.last.lat, pts.last.lon, pts.first.lat, pts.first.lon);
    return l;
  }

  static double polyArea(List<LL> pts) {
    if (pts.length < 3) return 0;
    final lat0 = pts[0].lat, k = math.cos(rad(lat0));
    final q = pts.map((p) => ((p.lon - pts[0].lon) * 111320 * k, (p.lat - lat0) * 110540)).toList();
    var a = 0.0;
    for (var i = 0; i < q.length; i++) {
      final p1 = q[i], p2 = q[(i + 1) % q.length];
      a += p1.$1 * p2.$2 - p2.$1 * p1.$2;
    }
    return a.abs() / 2;
  }

  String fmtDur(int ms) {
    final mm = ms ~/ 60000, h = mm ~/ 60;
    return h > 0 ? '$h:${(mm % 60).toString().padLeft(2, '0')} ${app.L('hr')}' : '$mm ${app.L('min')}';
  }

  /* ---------- المجلدات ---------- */
  void saveFolders() {
    _put('sahm.folders', folders.map((e) => e.toJson()).toList());
    notifyListeners();
  }

  String fName(String? id) => folders.where((f) => f.id == id).firstOrNull?.name ?? '';
  Folder addFolder(String name) {
    final f = Folder('f${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}', name);
    folders.add(f);
    saveFolders();
    return f;
  }

  void delFolder(String id) {
    for (final p in app.places) {
      if (p.f == id) p.f = null;
    }
    folders.removeWhere((f) => f.id == id);
    if (openF == id) openF = null;
    app.save();
    saveFolders();
  }

  /* ---------- الوجهة ---------- */
  Tgt? target() {
    final c = app.cur;
    if (c == null) return null;
    if (c == '__start' && start != null) return Tgt(app.L('startName'), start!.lat, start!.lon, alt: start!.alt);
    if (c == '__camp' && camp != null) return Tgt(app.L('campName'), camp!.lat, camp!.lon, alt: camp!.alt);
    if (c == '__trail' && trk.isNotEmpty) {
      trailIdx = math.min(trailIdx, trk.length - 1);
      final q = trk[trailIdx];
      return Tgt('${app.L('trailName')} · ${trailIdx + 1}/${trk.length}', q.lat, q.lon, alt: q.alt, trail: true);
    }
    if (c == '__link' && link != null) return Tgt(link!.name ?? app.L('linkName'), link!.lat, link!.lon);
    if (c.startsWith('__star:')) {
      final st = stars.where((s) => s[0] == c.substring(7)).firstOrNull;
      if (st != null) return Tgt('${st[app.en ? 2 : 1]}', 0, 0, star: st);
    }
    final p = app.target;
    return p == null ? null : Tgt(p.name, p.lat, p.lon, alt: p.alt);
  }

  /* ---------- المواسم (الدارجة) والطوالع ---------- */
  List get tawali => app.tables['TAWALI'] as List;
  List get mawasim => app.tables['MAWASIM'] as List;
  List get fusul => app.tables['FUSUL'] as List;
  List get stars => app.tables['STARS'] as List;

  static DateTime day0(DateTime d) => DateTime(d.year, d.month, d.day);
  static int dDiff(DateTime a, DateTime b) => (day0(b).difference(day0(a)).inHours / 24).round();

  /// الفترة (من قائمة دورية) اللي فيها التاريخ — نفس cyc
  ({int i, DateTime start, DateTime next, int nextI, int len, int day, int left}) cyc(List list, int mi, DateTime date) {
    final t = day0(date), y = t.year;
    final c = <(int, DateTime)>[];
    for (final yy in [y - 1, y, y + 1]) {
      for (var i = 0; i < list.length; i++) {
        final r = list[i] as List;
        c.add((i, DateTime(yy, (r[mi] as num).toInt(), (r[mi + 1] as num).toInt())));
      }
    }
    c.sort((a, b) => a.$2.compareTo(b.$2));
    var k = 0;
    for (var j = 0; j < c.length; j++) {
      if (!c[j].$2.isAfter(t)) k = j;
    }
    final cur = c[k], nx = c[k + 1];
    return (i: cur.$1, start: cur.$2, next: nx.$2, nextI: nx.$1, len: dDiff(cur.$2, nx.$2), day: dDiff(cur.$2, t) + 1, left: dDiff(t, nx.$2));
  }

  String nm(List r) => '${r[app.en ? 1 : 0]}';
  List fasl(DateTime d) => fusul[cyc(fusul, 3, d).i] as List;
  String fmtD(DateTime d) => app.en ? '${app.list('months')[d.month - 1]} ${d.day}' : '${d.day} ${app.list('months')[d.month - 1]}';

  /* ---------- النجوم (J2000 مع المبادرة، ثم الارتفاع والسمت) ---------- */
  ({double alt, double az}) starAltAz(List s, DateTime date, double lat, double lon) {
    const r = math.pi / 180;
    final jd = date.millisecondsSinceEpoch / 864e5 + 2440587.5, t = (jd - 2451545) / 36525;
    final ze = (2306.2181 * t + 0.30188 * t * t) / 3600 * r, z = (2306.2181 * t + 1.09468 * t * t) / 3600 * r, th = (2004.3109 * t - 0.42665 * t * t) / 3600 * r;
    final a0 = (s[3] as num) * r, d0 = (s[4] as num) * r;
    final aa = math.cos(d0) * math.sin(a0 + ze);
    final bb = math.cos(th) * math.cos(d0) * math.cos(a0 + ze) - math.sin(th) * math.sin(d0);
    final cc = math.sin(th) * math.cos(d0) * math.cos(a0 + ze) + math.cos(th) * math.sin(d0);
    final ra = math.atan2(aa, bb) + z, dec = math.asin(cc.clamp(-1.0, 1.0));
    final lst = ((280.46061837 + 360.98564736629 * (jd - 2451545) + lon) % 360 + 360) % 360 * r, h = lst - ra, ph = lat * r;
    final alt = math.asin(math.sin(ph) * math.sin(dec) + math.cos(ph) * math.cos(dec) * math.cos(h));
    final az = math.atan2(-math.cos(dec) * math.sin(h), math.sin(dec) * math.cos(ph) - math.cos(dec) * math.cos(h) * math.sin(ph)) / r;
    var a = alt / r;
    if (a > -1) a += 1.02 / math.tan((a + 10.3 / (a + 5.11)) * r) / 60;
    return (alt: a, az: (az + 360) % 360);
  }

  DateTime? starRise(List s, double lat, double lon) {
    final now = DateTime.now();
    for (var mm = 10; mm <= 24 * 60; mm += 10) {
      final t = now.add(Duration(minutes: mm));
      if (starAltAz(s, t, lat, lon).alt >= 5) return t;
    }
    return null;
  }

  /* ---------- الغروب ---------- */
  int? sunLeft() {
    final pos = sense.pos;
    if (pos == null) return null;
    final st = app.sunTimes(DateTime.now(), pos.lat, pos.lon);
    if (st.set == null) return null;
    final mm = st.set!.difference(DateTime.now()).inSeconds / 60;
    return mm > 0 && mm <= 60 ? mm.ceil() : null;
  }

  /* ---------- اسم المنطقة والطقس (إذا فيه إنترنت) ---------- */
  bool _busy = false;
  int _lastTry = 0;
  Future<void> netFetch() async {
    final pos = sense.pos;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_busy || pos == null || now - _lastTry < 60000) return;
    bool moved(String k) => net[k] is! Map || distance(pos.lat, pos.lon, (net[k]['lat'] as num).toDouble(), (net[k]['lon'] as num).toDouble()) > 1500;
    bool old(String k) => net[k] is! Map || now - (net[k]['t'] as num) > 30 * 60e3;
    final lang = app.en ? 'en' : 'ar';
    final needPlace = moved('place') || old('place') || (net['place'] as Map?)?['lang'] != lang, needWx = moved('wx') || old('wx');
    if (!needPlace && !needWx) return;
    _busy = true;
    _lastTry = now;
    final la = pos.lat.toStringAsFixed(4), lo = pos.lon.toStringAsFixed(4);
    Future<Map?> get(String u) async {
      final r = await http.get(Uri.parse(u)).timeout(const Duration(seconds: 6));
      return r.statusCode == 200 ? jsonDecode(r.body) as Map : null;
    }

    try {
      if (needPlace) {
        final j = await get('https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=$la&longitude=$lo&localityLanguage=$lang');
        if (j != null) {
          final parts = <String>[];
          for (final x in [j['locality'], j['city'], j['principalSubdivision']]) {
            if (x is String && x.isNotEmpty && !parts.contains(x)) parts.add(x);
          }
          if (parts.isNotEmpty) net['place'] = {'txt': parts.take(2).join(lang == 'en' ? ', ' : '، '), 'lat': pos.lat, 'lon': pos.lon, 't': now, 'lang': lang};
        }
      }
    } catch (_) {}
    try {
      if (needWx) {
        final j = await get(
            'https://api.open-meteo.com/v1/forecast?latitude=$la&longitude=$lo&current=temperature_2m,wind_speed_10m,wind_direction_10m,weather_code&hourly=temperature_2m&forecast_days=2&wind_speed_unit=kmh&timezone=auto');
        final c = j?['current'];
        if (c is Map) {
          net['wx'] = {
            'temp': (c['temperature_2m'] as num).round(),
            'wind': (c['wind_speed_10m'] as num).round(),
            'dir': c['wind_direction_10m'],
            'code': c['weather_code'],
            'lat': pos.lat,
            'lon': pos.lon,
            't': now
          };
          // أبرد وقت الليلة: من ٦ م إلى ٩ ص بتوقيت المكان
          try {
            final off = ((j!['utc_offset_seconds'] as num?) ?? 0).toInt() * 1000;
            final times = (j['hourly']['time'] as List).cast<String>(), temps = (j['hourly']['temperature_2m'] as List);
            bool? started = false;
            double? mn;
            var at = 0, end = 0;
            for (var i = 0; i < times.length; i++) {
              final ep = DateTime.parse('${times[i]}:00Z').millisecondsSinceEpoch - off;
              if (ep < now - 3600000 || ep > now + 30 * 3600000) continue;
              final h = DateTime.fromMillisecondsSinceEpoch(ep + off, isUtc: true).hour, nt = h >= 18 || h < 9;
              if (started == null) continue;
              if (nt) {
                started = true;
                final v = (temps[i] as num).toDouble();
                if (mn == null || v < mn) {
                  mn = v;
                  at = ep;
                }
                end = ep + 3600000;
              } else if (started) {
                started = null;
              }
            }
            if (mn != null) net['night'] = {'min': mn.round(), 'at': at, 'end': end, 'lat': pos.lat, 'lon': pos.lon, 't': now};
          } catch (_) {}
        }
      }
    } catch (_) {}
    app.setStr('sahm.net', jsonEncode(net));
    _busy = false;
    notifyListeners();
  }

  /// اسم المنطقة: من الإنترنت إذا قريب، وإلا أقرب مدينة (تقريبي)
  String placeName(double lat, double lon) {
    final p = net['place'];
    if (p is Map && p['lang'] == (app.en ? 'en' : 'ar') && distance(lat, lon, (p['lat'] as num).toDouble(), (p['lon'] as num).toDouble()) < 3000) return '${p['txt']}';
    return app.nearestCity(lat, lon);
  }

  Map? freshWx(double lat, double lon, [double within = 20000]) {
    final w = net['wx'];
    if (w is! Map) return null;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (w['t'] as num) > 6 * 3600e3 || distance(lat, lon, (w['lat'] as num).toDouble(), (w['lon'] as num).toDouble()) > within) return null;
    return w;
  }

  Map? night(double lat, double lon) {
    final n = net['night'];
    if (n is! Map) return null;
    if (DateTime.now().millisecondsSinceEpoch > (n['end'] as num) || distance(lat, lon, (n['lat'] as num).toDouble(), (n['lon'] as num).toDouble()) > 30000) return null;
    return n;
  }

  String wxName(num c) {
    final w = (app.D['wx'] as Map?) ?? {};
    final k = [95, 80, 71, 61, 51, 48, 45, 3, 2, 1, 0].firstWhere((x) => c >= x, orElse: () => 0);
    return '${w['$k'] ?? ''}';
  }
}

Extra get ex => Extra.i;
