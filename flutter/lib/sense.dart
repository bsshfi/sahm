// سهم | SAHM — الحساسات: GPS والبوصلة وجودتهما (نفس onPos / onOrient / gpsQuality / compassQ في الويب)
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'core.dart';
import 'extra.dart';

class Fix {
  final double lat, lon, acc;
  final double? alt, speed, course;
  final int t;
  Fix(this.lat, this.lon, this.acc, this.alt, this.speed, this.course, this.t);
}

class Sense extends ChangeNotifier {
  static final Sense i = Sense._();
  Sense._();

  Fix? pos;
  String? gpsErr; // gPerm | gNone
  double? heading; // من الشمال الحقيقي
  bool compassOK = false;
  final recent = <Fix>[];
  StreamSubscription<Position>? _gps;
  StreamSubscription<CompassEvent>? _cmp;
  StreamSubscription<MagnetometerEvent>? _mag;
  final _field = <(int, double)>[];
  final _samples = <(int, double)>[];
  double? _acc;
  int? _qual;
  int _lastQual = 0, _lastNote = 0;
  double? drift;
  int driftT = 0;
  double _decl = 3.1, _declLat = 24.7, _declLon = 46.7;
  Timer? _tick;

  Future<void> start() async {
    _startCompass();
    await startGps();
    _tick ??= Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
  }

  Future<void> startGps({bool ask = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        gpsErr = 'gNone';
        notifyListeners();
        return;
      }
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && ask) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        gpsErr = 'gPerm';
        notifyListeners();
        return;
      }
      gpsErr = null;
      await _gps?.cancel();
      _gps = Geolocator.getPositionStream(locationSettings: AndroidSettings(accuracy: LocationAccuracy.best, distanceFilter: 0, intervalDuration: const Duration(seconds: 1)))
          .listen(_onPos, onError: (_) {
        gpsErr = 'gNone';
        notifyListeners();
      });
    } catch (_) {
      gpsErr = 'gNone';
      notifyListeners();
    }
  }

  void _onPos(Position p) {
    final now = DateTime.now().millisecondsSinceEpoch;
    gpsErr = null;
    pos = Fix(p.latitude, p.longitude, p.accuracy, p.altitude == 0 && p.altitudeAccuracy == 0 ? null : p.altitude, p.speed < 0 ? null : p.speed,
        p.heading < 0 || p.speed < 0.5 ? null : p.heading, now);
    recent.add(pos!);
    ex.onFix(pos!);
    while (recent.isNotEmpty && now - recent.first.t > 10000) {
      recent.removeAt(0);
    }
    if ((pos!.lat - _declLat).abs() > .2 || (pos!.lon - _declLon).abs() > .2) {
      _decl = app.declAt(pos!.lat, pos!.lon);
      _declLat = pos!.lat;
      _declLon = pos!.lon;
    }
    // الفرق بين البوصلة واتجاه المشي (لو يمشي) — فرق كبير = البوصلة ضعيفة
    if (compassOK && heading != null && pos!.speed != null && pos!.speed! > 1.5 && pos!.course != null) {
      final g = (((heading! - pos!.course! + 540) % 360) - 180).abs();
      drift = drift == null ? g : drift! * .6 + g * .4;
      driftT = now;
    }
    notifyListeners();
  }

  void _startCompass() {
    final ev = FlutterCompass.events;
    if (ev == null) return;
    _cmp = ev.listen((e) {
      final h = e.heading;
      if (h == null) return;
      compassOK = true;
      final hd = ((h + _decl) % 360 + 360) % 360; // المغناطيسي → الحقيقي
      final now = DateTime.now().millisecondsSinceEpoch;
      _samples.add((now, hd));
      while (_samples.isNotEmpty && now - _samples.first.$1 > 1500) {
        _samples.removeAt(0);
      }
      _acc = e.accuracy;
      heading = hd;
      // وضع توفير البطارية: تحديث كل ربع ثانية بس
      if (app.cfg.eco == 'on' && now - _lastNote < 250) return;
      _lastNote = now;
      notifyListeners();
    });
    try {
      _mag = magnetometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen((e) {
        final f = math.sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
        final now = DateTime.now().millisecondsSinceEpoch;
        _field.add((now, f));
        while (_field.isNotEmpty && now - _field.first.$1 > 2000) {
          _field.removeAt(0);
        }
      }, onError: (_) {});
    } catch (_) {}
  }

  /* ---------- الجودة ---------- */
  bool get stale => pos != null && DateTime.now().millisecondsSinceEpoch - pos!.t > 10000;
  double? get age => pos == null ? null : (DateTime.now().millisecondsSinceEpoch - pos!.t) / 1000;
  double? get compAcc => _acc;

  /// (عدد الأعمدة، مفتاح النص، اللون: good|ok|bad|dim)
  (int, String, String) gpsQ() {
    final a = pos?.acc;
    if (a == null) return (0, gpsErr ?? 'gWait', gpsErr != null ? 'bad' : 'dim');
    if (stale) return (1, 'gStop', 'bad');
    if (a <= 6) return (4, 'gEx', 'good');
    if (a <= 15) return (3, 'gGood', 'good');
    if (a <= 40) return (2, 'gMid', 'ok');
    return (1, 'gWeak', 'bad');
  }

  /// جودة البوصلة: حالة المعايرة، شدة المجال المغناطيسي وثباته، ثبات الاتجاه، والفرق عن اتجاه المشي
  (int, String, String) compassQ() {
    if (!compassOK) return (0, 'cOff', 'bad');
    final now = DateTime.now().millisecondsSinceEpoch;
    if (drift != null && now - driftT <= 8000 && drift! > 40) return (1, 'cWeak', 'bad');
    if (now - _lastQual >= 500) {
      _lastQual = now;
      final qs = <int>[];
      if (_acc != null && _acc! > 0) qs.add(_acc! <= 15 ? 4 : _acc! <= 30 ? 2 : 1);
      if (_field.length >= 5) {
        final fs = _field.map((x) => x.$2).toList();
        final mean = fs.reduce((a, b) => a + b) / fs.length;
        var v = 0.0;
        for (final f in fs) {
          v += (f - mean) * (f - mean);
        }
        final sd = math.sqrt(v / fs.length);
        qs.add(mean >= 30 && mean <= 60 ? 4 : mean >= 25 && mean <= 66 ? 3 : mean >= 18 && mean <= 80 ? 2 : 1);
        qs.add(sd < 1.5 ? 4 : sd < 3 ? 3 : sd < 6 ? 2 : 1);
      }
      if (_samples.length >= 4) {
        var sx = 0.0, sy = 0.0;
        for (final s in _samples) {
          sx += math.cos(s.$2 * math.pi / 180);
          sy += math.sin(s.$2 * math.pi / 180);
        }
        final r = math.min(1.0, math.sqrt(sx * sx + sy * sy) / _samples.length);
        final sd = math.sqrt(-2 * math.log(math.max(r, 1e-9))) * 180 / math.pi;
        qs.add(sd < 2 ? 4 : sd < 5 ? 3 : sd < 10 ? 2 : 1);
      }
      if (qs.isNotEmpty) {
        final q = qs.reduce(math.min);
        _qual = _qual == null || q < _qual! ? q : math.min(q, _qual! + 1);
      }
    }
    final q = _qual ?? 3;
    return switch (q) { 4 => (4, 'cEx', 'good'), 3 => (3, 'cGood', 'good'), 2 => (2, 'cMid', 'ok'), _ => (1, 'cWeak', 'bad') };
  }

  bool get compassBad => compassQ().$1 <= 1;

  /// متوسط القراءات وقت «احفظ موقعي» (الأدق يحسب أكثر) — نفس avgFix
  static ({double lat, double lon, int n, double acc, double? alt}) avgFix(List<Fix> b) {
    var w = 0.0, la = 0.0, lo = 0.0, best = double.infinity, al = 0.0;
    var an = 0;
    for (final f in b) {
      final k = 1 / (f.acc * f.acc);
      w += k;
      la += f.lat * k;
      lo += f.lon * k;
      best = math.min(best, f.acc);
      if (f.alt != null) {
        al += f.alt!;
        an++;
      }
    }
    return (lat: la / w, lon: lo / w, n: b.length, acc: best, alt: an > 0 ? (al / an).roundToDouble() : null);
  }

  @override
  void dispose() {
    _gps?.cancel();
    _cmp?.cancel();
    _mag?.cancel();
    _tick?.cancel();
    super.dispose();
  }
}

Sense get sense => Sense.i;
