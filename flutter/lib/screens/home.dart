// الرئيسية والقبلة — البوصلة، موقعك، والتوجيه بالسهم (نفس #stage و render() في الويب)
import 'dart:math' as m;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../astro.dart' as A;
import '../core.dart';
import '../sense.dart';
import '../theme.dart';
import 'fav.dart';

/// أقصر لفة من الزاوية الحالية للهدف (نفس turn في الويب)
double turn(double? c, double t) => c == null ? t : c + ((t - c + 540) % 360) - 180;

class HomeView extends StatefulWidget {
  final bool qibla;
  const HomeView({super.key, this.qibla = false});
  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  double? smooth, smoothB, smoothR;
  bool arrived = false;
  String? _lastTarget;

  ({String name, double lat, double lon, double? alt, bool qibla})? get _target {
    if (widget.qibla) return (name: app.L('kaaba'), lat: kaabaLat, lon: kaabaLon, alt: null, qibla: true);
    final t = app.target;
    return t == null ? null : (name: t.name, lat: t.lat, lon: t.lon, alt: t.alt, qibla: false);
  }

  @override
  Widget build(BuildContext context) {
    final t = _target;
    final key = t == null ? null : '${t.lat},${t.lon}';
    if (key != _lastTarget) {
      _lastTarget = key;
      smooth = null;
      smoothB = null;
      arrived = false;
    }
    return t == null ? _here(context) : _nav(context, t);
  }

  /* ================= بدون وجهة: موقعك الحالي ================= */
  Widget _here(BuildContext context) {
    final p = pal(context);
    final pos = sense.pos, h = sense.heading;
    if (h != null) smoothR = turn(smoothR, (360 - h) % 360);
    final hd = h == null ? null : h.round() % 360;
    Widget stat(String lbl, Widget v) => Column(children: [Text(lbl, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, c: p.dim)), const SizedBox(height: 3), v]);
    final st = pos == null ? null : app.sunTimes(DateTime.now(), pos.lat, pos.lon);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (pos != null && pos.acc > 40)
        Padding(padding: const EdgeInsets.only(top: 10), child: _warn(p, app.L('wWeakMove'))),
      const SizedBox(height: 22),
      // البوصلة
      Center(
        child: SizedBox(
          width: 196,
          height: 196,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned.fill(child: _glassCircle(p)),
            Positioned.fill(
              child: AnimatedRotation(
                turns: (smoothR ?? 0) / 360,
                duration: Duration(milliseconds: app.cfg.eco == 'on' ? 0 : 250),
                curve: Curves.easeOut,
                child: CustomPaint(painter: DialPainter(p, app.en, face: false)),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(196 * .30),
                child: Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.dark ? const Color(0x1AFFFFFF) : const Color(0x8CFFFFFF)), color: p.dark ? const Color(0x08FFFFFF) : const Color(0x1FFFFFFF))),
              ),
            ),
            Positioned.fill(child: Padding(padding: const EdgeInsets.all(196 * .22), child: CustomPaint(painter: _NeedlePainter(p)))),
            // مؤشر الشمال فوق
            Positioned(top: -7, left: 0, right: 0, child: Center(child: Transform.rotate(angle: m.pi / 4, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: p.arr, borderRadius: BorderRadius.circular(2)))))),
          ]),
        ),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text(hd == null ? '--' : app.list('dirs')[(hd / 45).round() % 8], style: ts(21, w: FontWeight.w700, c: p.fg)),
        if (hd != null) ...[const SizedBox(width: 8), Text('$hd°', textDirection: TextDirection.ltr, style: ts(17, c: p.dim, num: true))],
      ]),
      const SizedBox(height: 12),
      // الدقة · الإحداثيات · الارتفاع
      Glass(
        radius: 22,
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
        child: IntrinsicHeight(
          child: Row(children: [
            Expanded(flex: 2, child: stat(app.L('accuracy'), Text(pos == null ? '--' : '±${pos.acc.round()} m', textDirection: TextDirection.ltr, style: ts(16, w: FontWeight.w700, c: p.fg, num: true)))),
            VerticalDivider(width: 1, color: p.sep),
            Expanded(
              flex: 3,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (pos == null) return;
                  app.copy(app.fmtLL(pos.lat, pos.lon));
                  toast(context, app.L('copied'));
                },
                child: stat(
                    app.L('coordsTap'),
                    Text(pos == null ? '--' : app.fmtLL(pos.lat, pos.lon),
                        textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: ts(13.5, w: FontWeight.w600, c: p.fg, h: 1.35, num: true))),
              ),
            ),
            VerticalDivider(width: 1, color: p.sep),
            Expanded(
                flex: 2,
                child: stat(app.L('altitude'),
                    Text(pos?.alt == null ? '--' : '${pos!.alt!.round()} m', textDirection: TextDirection.ltr, style: ts(16, w: FontWeight.w700, c: p.fg, num: true)))),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      // المكان والشروق والغروب
      Glass(
        radius: 22,
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Text('📍', style: TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Expanded(child: Text(pos == null ? '--' : app.nearestCity(pos.lat, pos.lon), style: ts(15, w: FontWeight.w700, c: p.fg))),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _cell(p, '🌅', st?.rise == null ? '--' : app.hm(st!.rise!), app.L('sunrise'))),
            const SizedBox(width: 8),
            Expanded(child: _cell(p, '🌇', st?.set == null ? '--' : app.hm(st!.set!), app.L('sunset'))),
          ]),
        ]),
      ),
      const SizedBox(height: 10),
      // الأدوات
      Row(children: [
        Expanded(child: _tool(p, '📍', app.L('tSave'), () => FavView.openAdd(context, here: true))),
        const SizedBox(width: 8),
        Expanded(child: _tool(p, '➕', app.L('tAdd'), () => FavView.openAdd(context))),
      ]),
    ]);
  }

  Widget _cell(P p, String e, String v, String lbl) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(color: p.panel2, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(14)),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(e, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 5),
            Text(v, style: ts(15.5, w: FontWeight.w700, c: p.fg, num: true)),
          ]),
          Text(lbl, style: ts(11, c: p.dim)),
        ]),
      );

  Widget _tool(P p, String e, String lbl, VoidCallback on) => GestureDetector(
        onTap: on,
        child: Glass(
          radius: 16,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          shadow: [BoxShadow(color: p.gsh, blurRadius: 16, offset: const Offset(0, 6))],
          child: Column(children: [
            Text(e, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 3),
            Text(lbl, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12, w: FontWeight.w500, c: p.fg)),
          ]),
        ),
      );

  Widget _glassCircle(P p) => Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
              center: const Alignment(0, -.2),
              colors: p.red ? [p.panel2, p.panel] : p.dark ? const [Color(0x1AFFFFFF), Color(0x08FFFFFF)] : const [Color(0x66FFFFFF), Color(0x1FFFFFFF)],
              stops: const [0, .7]),
          border: Border.all(color: p.red ? p.line : p.dark ? const Color(0x24FFFFFF) : const Color(0x99FFFFFF)),
          boxShadow: [BoxShadow(color: p.dark ? const Color(0x66000000) : const Color(0x2E465064), blurRadius: 40, offset: const Offset(0, 18))],
        ),
      );

  Widget _warn(P p, String t) => Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: p.ok.withValues(alpha: .1), border: Border.all(color: p.ok.withValues(alpha: .35)), borderRadius: BorderRadius.circular(14)),
          child: Text(t, textAlign: TextAlign.center, style: ts(13, w: FontWeight.w500, c: p.ok)),
        ),
      );

  /* ================= التوجيه بالسهم (مكان أو القبلة) ================= */
  Widget _nav(BuildContext context, ({String name, double lat, double lon, double? alt, bool qibla}) t) {
    final p = pal(context);
    final pos = sense.pos;
    final width = MediaQuery.of(context).size.width;
    final dialW = m.min(t.qibla ? width * .62 : width * .78, t.qibla ? 260.0 : 320.0);
    double? d, b;
    var warn = '';
    var aligned = false;
    if (pos != null) {
      d = distance(pos.lat, pos.lon, t.lat, t.lon);
      b = bearing(pos.lat, pos.lon, t.lat, t.lon);
      var h = sense.heading;
      final bad = sense.compassOK && sense.compassBad;
      if (!sense.compassOK || h == null) {
        if (pos.course != null && (pos.speed ?? 0) > 1) {
          h = pos.course;
          warn = app.L('wMove');
        } else {
          h = 0;
          warn = app.L('wNorth');
        }
      }
      if (bad) warn = app.L('wComp');
      if (pos.acc > 25 && !t.qibla) warn = app.L('wApprox');
      if (sense.stale) warn = app.L('wStop');
      final rel = (b - h! + 360) % 360;
      smooth = turn(smooth, rel);
      smoothB = turn(smoothB, (360 - h) % 360);
      final tol = t.qibla ? 5 : 12;
      aligned = !bad && (rel < tol || rel > 360 - tol);
      if (!t.qibla) {
        final ar = app.cfg.arrive.toDouble(), leave = ar + m.max(1, ar * .3);
        final was = arrived;
        if (arrived ? d > leave : d <= ar) arrived = !arrived;
        if (arrived && !was) HapticFeedback.heavyImpact();
      } else {
        arrived = false;
      }
    }
    final f = d == null ? null : app.fmtDist(d);
    final arColor = aligned ? (p.red ? p.good : const Color(0xFF2F9A68)) : p.arr;
    final arColor2 = aligned ? (p.red ? const Color(0xFFD9583F) : const Color(0xFF237A52)) : p.arr2;
    String? altLine;
    if (!t.qibla && pos != null && t.alt != null && pos.alt != null) {
      final df = (t.alt! - pos.alt!).round();
      altLine = df.abs() < 3 ? app.L('altSame') : df > 0 ? app.L('altUp', [df]) : app.L('altDown', [-df]);
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 20),
      Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(99)),
          child: Text(app.L(t.qibla ? 'qiblaHead' : 'navTo'), style: ts(13, w: FontWeight.w500, c: p.fg)),
        ),
      ),
      const SizedBox(height: 14),
      Center(
        child: SizedBox(
          width: dialW,
          height: dialW,
          child: Stack(children: [
            Positioned.fill(child: _glassCircle(p)),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: arrived ? p.good : (p.dark ? const Color(0x14FFFFFF) : const Color(0x29FFFFFF)), width: arrived ? 3 : 10)),
              ),
            ),
            Positioned.fill(
              child: AnimatedRotation(
                turns: (smoothB ?? 0) / 360,
                duration: Duration(milliseconds: app.cfg.eco == 'on' ? 0 : 250),
                curve: Curves.easeOut,
                child: CustomPaint(painter: DialPainter(p, app.en)),
              ),
            ),
            if (!arrived)
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(dialW * .2),
                  child: AnimatedRotation(
                    turns: (smooth ?? 0) / 360,
                    duration: Duration(milliseconds: app.cfg.eco == 'on' ? 0 : 250),
                    curve: Curves.easeOut,
                    child: CustomPaint(painter: _ArrowPainter(arColor, arColor2, p)),
                  ),
                ),
              ),
            if (arrived)
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.all(dialW * .2),
                  child: Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: p.dark ? const Color(0x14FFFFFF) : const Color(0x8CFFFFFF)),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.check_rounded, size: 40, color: p.good),
                      Text(app.L('arrived'), style: ts(24, w: FontWeight.w700, c: p.good)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text(f?.$1 ?? '--',
            style: ts(t.qibla ? 56 : (d != null && d < 50 && !t.qibla ? 86 : 72), w: FontWeight.w700, c: arrived ? p.good : p.fg, h: 1, num: true).copyWith(letterSpacing: -1)),
        if (f != null) ...[const SizedBox(width: 6), Text(f.$2, style: ts(22, w: FontWeight.w600, c: p.dim))],
      ]),
      const SizedBox(height: 6),
      Text.rich(
        TextSpan(children: [
          TextSpan(text: t.name, style: ts(14, w: FontWeight.w700, c: p.fg)),
          if (b != null) TextSpan(text: ' · ${app.dirName(b)} ${b.round()}°'),
        ]),
        textAlign: TextAlign.center,
        style: ts(14, c: p.dim),
      ),
      if (altLine != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(altLine, textAlign: TextAlign.center, style: ts(13, c: p.dim))),
      if (t.qibla) ...[const SizedBox(height: 14), _prayCard(p, pos)],
      if (warn.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: _warn(p, warn)),
      if (!t.qibla) ...[
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: () {
              app.cur = null;
              app.save();
              toast(context, app.L('canceled'));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              decoration: BoxDecoration(color: p.bad.withValues(alpha: .08), border: Border.all(color: p.bad.withValues(alpha: .45)), borderRadius: BorderRadius.circular(14)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.close_rounded, size: 18, color: p.bad),
                const SizedBox(width: 6),
                Text(app.L('cancelNav'), style: ts(14.5, w: FontWeight.w600, c: p.bad)),
              ]),
            ),
          ),
        ),
      ],
    ]);
  }

  /* مواقيت الصلاة تحت القبلة (أم القرى، من موقعك) */
  Widget _prayCard(P p, Fix? pos) {
    if (pos == null) {
      return Glass(radius: 22, child: Text(app.L('waitGps'), textAlign: TextAlign.center, style: ts(14, c: p.dim)));
    }
    final now = DateTime.now();
    final today = A.prayerTimes(now.year, now.month, now.day, pos.lat, pos.lon);
    const keys = ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha'];
    String? nk;
    DateTime? nt;
    for (final k in keys) {
      final v = today[k];
      if (v != null && v.isAfter(now)) {
        nk = k;
        nt = v;
        break;
      }
    }
    if (nk == null) {
      final tm = now.add(const Duration(days: 1));
      nk = 'fajr';
      nt = A.prayerTimes(tm.year, tm.month, tm.day, pos.lat, pos.lon)['fajr'];
    }
    final left = nt!.difference(now);
    String two(int n) => n.toString().padLeft(2, '0');
    final cd = '${left.inHours}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}';
    String t12(DateTime? d) {
      if (d == null) return '--';
      d = d.toLocal();
      return '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${two(d.minute)}';
    }

    return Glass(
      radius: 22,
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text(app.L('prNext', [app.L('pr_$nk')]), style: ts(16, w: FontWeight.w700, c: p.fg))),
          Text(cd, textDirection: TextDirection.ltr, style: ts(17, w: FontWeight.w700, c: p.arr, num: true)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(color: keys[i] == nk ? p.arr.withValues(alpha: .12) : p.panel2, border: Border.all(color: keys[i] == nk ? p.arr.withValues(alpha: .4) : p.line), borderRadius: BorderRadius.circular(12)),
                child: Column(children: [
                  Text(app.L('pr_${keys[i]}'), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, c: p.dim)),
                  Text(t12(today[keys[i]]), style: ts(14.5, w: FontWeight.w700, c: p.fg, num: true)),
                ]),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 8),
        Text(app.L('prayNote'), style: ts(11.5, c: p.dim, h: 1.5)),
      ]),
    );
  }
}

/// وجه البوصلة: نجمتين، تدريج كل ٥°، والجهات الأربع (نفس drawBezel)
class DialPainter extends CustomPainter {
  final P p;
  final bool en, face;
  DialPainter(this.p, this.en, {this.face = true});
  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 200;
    c.scale(k);
    const o = Offset(100, 100);
    Offset at(double a, double r) => Offset(100 + r * m.sin(a * m.pi / 180), 100 - r * m.cos(a * m.pi / 180));
    final roseC = p.red ? const Color(0x14FF6A55) : p.dark ? const Color(0x14FFFFFF) : const Color(0x14283040);
    for (final st in [(4, 78.0, 14.0, 0.0), (4, 52.0, 12.0, 45.0)]) {
      final path = Path();
      for (var i = 0; i < st.$1 * 2; i++) {
        final pt = at(st.$4 + i * 180 / st.$1, i.isOdd ? st.$3 : st.$2);
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      c.drawPath(path, Paint()..color = roseC);
    }
    final minor = p.red ? const Color(0xFF3A0F0C) : p.dark ? const Color(0x40FFFFFF) : const Color(0x4D283040);
    final major = p.red ? const Color(0xFF7A2219) : p.dark ? const Color(0xB3FFFFFF) : const Color(0xB3283040);
    for (var i = 0; i < 72; i++) {
      final a = i * 5.0, maj = a % 30 == 0;
      c.drawLine(at(a, maj ? 82 : 86), at(a, 92), Paint()
        ..color = maj ? major : minor
        ..strokeWidth = maj ? 2 : 1
        ..strokeCap = StrokeCap.round);
    }
    final lab = en ? ['N', 'E', 'S', 'W'] : ['ش', 'ق', 'ج', 'غ'];
    for (var i = 0; i < 4; i++) {
      final a = i * 90.0, pt = at(a, 70);
      final tp = TextPainter(
        text: TextSpan(text: lab[i], style: TextStyle(fontFamily: plex, fontSize: 15, fontWeight: FontWeight.w700, color: i == 0 ? p.arr : (p.red ? p.fg : p.dark ? const Color(0xE6FFFFFF) : const Color(0xCC283040)))),
        textDirection: TextDirection.ltr,
      )..layout();
      c.save();
      c.translate(pt.dx, pt.dy);
      c.rotate(a * m.pi / 180);
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      c.restore();
    }
    if (face) c.drawCircle(o, 96, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = p.dark ? const Color(0x14FFFFFF) : const Color(0x66FFFFFF));
  }

  @override
  bool shouldRepaint(covariant DialPainter o) => o.p.dark != p.dark || o.p.red != p.red || o.en != en;
}

/// سهم التوجيه (نفس #arrow في الويب)
class _ArrowPainter extends CustomPainter {
  final Color a1, a2;
  final P p;
  _ArrowPainter(this.a1, this.a2, this.p);
  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 100;
    c.scale(k);
    c.drawPath(Path()..moveTo(50, 4)..lineTo(86, 92)..lineTo(50, 72)..close(), Paint()..color = a2);
    c.drawPath(Path()..moveTo(50, 4)..lineTo(14, 92)..lineTo(50, 72)..close(), Paint()..color = a1);
    c.drawCircle(const Offset(50, 50), 5, Paint()..color = p.dark ? const Color(0xFF2B3247) : Colors.white);
    c.drawCircle(const Offset(50, 50), 5, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = p.dark ? const Color(0xFFEEF1F6) : const Color(0xFF2A2A2A));
  }

  @override
  bool shouldRepaint(covariant _ArrowPainter o) => o.a1 != a1 || o.p.dark != p.dark;
}

/// إبرة البوصلة في الرئيسية (نفس .gneedle)
class _NeedlePainter extends CustomPainter {
  final P p;
  _NeedlePainter(this.p);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 100);
    c.drawPath(Path()..moveTo(50, 6)..lineTo(72, 70)..lineTo(50, 58)..close(), Paint()..color = p.red ? p.arr2 : const Color(0xFFE0670C));
    c.drawPath(Path()..moveTo(50, 6)..lineTo(28, 70)..lineTo(50, 58)..close(), Paint()..color = p.red ? p.arr : const Color(0xFFFF9A3C));
    c.drawPath(Path()..moveTo(28, 70)..lineTo(50, 58)..lineTo(72, 70)..lineTo(50, 64)..close(), Paint()..color = p.red ? p.fg : Colors.white);
  }

  @override
  bool shouldRepaint(covariant _NeedlePainter o) => o.p.red != p.red;
}
