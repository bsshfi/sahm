// الرئيسية والقبلة — البوصلة، موقعك، والتوجيه بالسهم (نفس #stage و render() في الويب)
import 'dart:math' as m;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../astro.dart' as A;
import '../core.dart';
import '../extra.dart';
import '../sense.dart';
import '../theme.dart';
import 'fav.dart';
import 'tools.dart';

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

  Tgt? get _target {
    if (widgeqibla) return Tgt(app.L('kaaba'), kaabaLat, kaabaLon);
    if (app.cur == '__trail') ex.trailStep();
    return ex.target();
  }

  // وقت الوصول من سرعة نقصان المسافة فعلياً (نفس etaOf)
  final _etaH = <(int, double)>[];
  String _etaKey = '';
  double? _eta(String key, double d) {
    final pos = sense.pos!;
    if (key != _etaKey) {
      _etaKey = key;
      _etaH.clear();
    }
    if (_etaH.isEmpty || _etaH.last.$1 != pos.t) {
      _etaH.add((pos.t, d));
      while (_etaH.isNotEmpty && pos.t - _etaH.first.$1 > 90000) {
        _etaH.removeAt(0);
      }
    }
    final old = _etaH.where((x) => pos.t - x.$1 >= 15000).firstOrNull;
    if (old == null) return null;
    final v = (old.$2 - d) / ((pos.t - old.$1) / 1000);
    return v > .3 ? d / v * 1000 : null;
  }

  @override
  Widget build(BuildContext context) {
    final t = _target;
    final key = t == null ? null : '${app.cur}|${t.lat},${t.lon}';
    if (key != _lastTarget) {
      _lastTarget = key;
      smooth = null;
      smoothB = null;
      arrived = false;
    }
    return t == null ? _here(context) : _nav(context, t, widgeqibla);
  }

  /* ================= بدون وجهة: موقعك الحالي ================= */
  Widget _here(BuildContext context) {
    final p = pal(context);
    final pos = sense.pos, h = sense.heading;
    if (h != null) smoothR = turn(smoothR, (360 - h) % 360);
    final hd = h == null ? null : h.round() % 360;
    Widget stat(String lbl, Widget v) => Column(children: [Text(lbl, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, c: p.dim)), const SizedBox(height: 3), v]);
    final st = pos == null ? null : app.sunTimes(DateTime.now(), pos.lat, pos.lon);
    if (pos != null && (app.cfg.eco != 'on' || ex.net['wx'] == null)) ex.netFetch();
    final wx = pos == null ? null : ex.freshWx(pos.lat, pos.lon);
    final wxW = pos == null ? null : ex.freshWx(pos.lat, pos.lon, 30000);
    final night = pos == null ? null : ex.night(pos.lat, pos.lon);
    final sl = ex.sunLeft();
    // سطر تحت الاتجاه: تحذير البوصلة أو الـGPS، وإلا الريح
    final cq = sense.compassQ();
    var qline = '';
    var qwarn = false;
    if (sense.compassOK && cq.$1 <= 2) {
      qline = app.L('qComp', [sense.compAcc?.round() ?? 0]);
      qwarn = true;
    } else if (pos != null && pos.acc > 15) {
      qline = app.L('qGps', [pos.acc.round()]);
      qwarn = true;
    } else if (wxW != null && wxW['dir'] != null) {
      final w = (wxW['wind'] as num).toInt();
      qline = w < 2 ? app.L('windCalm') : app.L('windLine', [app.list('windFrom')[((wxW['dir'] as num) / 45).round() % 8], w]);
    }
    // أقرب نقطة (المخيم أو السيارة) لتنبيه الغروب
    String? slSub;
    if (sl != null && pos != null) {
      final bp = [('campName', ex.camp), ('carName', ex.start)].where((x) => x.$2 != null).toList()
        ..sort((a, b) => distance(pos.lat, pos.lon, a.$2!.lat, a.$2!.lon).compareTo(distance(pos.lat, pos.lon, b.$2!.lat, b.$2!.lon)));
      if (bp.isNotEmpty) {
        final f = app.fmtDist(distance(pos.lat, pos.lon, bp.first.$2!.lat, bp.first.$2!.lon));
        slSub = '${app.L(bp.first.$1)} ${f.$1} ${f.$2}';
      }
    }
    // الموسم والطالع
    final now = DateTime.now();
    final ms = ex.cyc(ex.mawasim, 2, now), tl = ex.cyc(ex.tawali, 2, now), fs = ex.fasl(now);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (sl != null) Padding(padding: const EdgeInsets.only(top: 10), child: _sunWarn(p, app.L('sunWarn', [sl]), slSub)),
      if (sl == null && pos != null && pos.acc > 40)
        Padding(padding: const EdgeInsets.only(top: 10), child: _warn(p, app.L('wWeakMove'))),
      const SizedBox(height: 22),
      // البوصلة (اضغطها: دليل النجوم)
      Center(
        child: GestureDetector(
          onTap: () => Tools.stars(context),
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
                child: CustomPaint(
                  painter: DialPainter(p, app.en, face: false),
                  foregroundPainter: wxW != null && wxW['dir'] != null && (wxW['wind'] as num) >= 2
                      ? _WindPainter((wxW['dir'] as num).toDouble(), sense.compassOK && cq.$1 <= 2)
                      : null,
                ),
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
            const Positioned(top: 6, right: 4, child: Text('✨', style: TextStyle(fontSize: 15))),
          ]),
        ),
        ),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
        Text(hd == null ? '--' : app.list('dirs')[(hd / 45).round() % 8], style: ts(21, w: FontWeight.w700, c: p.fg)),
        if (hd != null) ...[const SizedBox(width: 8), Text('$hd°', textDirection: TextDirection.ltr, style: ts(17, c: p.dim, num: true))],
      ]),
      SizedBox(
        height: 20,
        child: qline.isEmpty
            ? null
            : Text(qline, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w: qwarn ? FontWeight.w600 : FontWeight.w400, c: qwarn ? p.bad : p.dim, h: 1.5)),
      ),
      const SizedBox(height: 4),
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
      GestureDetector(
        onTap: () => Tools.year(context),
        child: Glass(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Text('📍', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(pos == null ? '--' : ex.placeName(pos.lat, pos.lon),
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(15, w: FontWeight.w700, c: p.fg))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              if (wx != null) ...[
                Expanded(child: () {
                  final n = ex.wxName(wx['code'] as num), sp = n.indexOf(' ');
                  return _cell(p, sp > 0 ? n.substring(0, sp) : '', '${wx['temp']}°', sp > 0 ? n.substring(sp + 1) : n);
                }()),
                const SizedBox(width: 5),
              ],
              if (night != null) ...[
                Expanded(child: () {
                  final d = DateTime.fromMillisecondsSinceEpoch((night['at'] as num).toInt());
                  return _cell(p, '🌙', '${night['min']}°', '${app.L('tonight')} · ${d.hour % 12 == 0 ? 12 : d.hour % 12} ${d.hour < 12 ? app.L('am') : app.L('pm')}');
                }()),
                const SizedBox(width: 5),
              ],
              Expanded(child: _cell(p, '🌅', st?.rise == null ? '--' : app.hm(st!.rise!), app.L('sunrise'))),
              const SizedBox(width: 5),
              Expanded(child: _cell(p, '🌇', st?.set == null ? '--' : app.hm(st!.set!), app.L('sunset'))),
            ]),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(children: [
                Text('${fs[2]}', style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 6),
                Text(ex.nm(ex.mawasim[ms.i] as List), style: ts(12.5, w: FontWeight.w700, c: p.fg)),
                const SizedBox(width: 7),
                Text('${ms.left} ${app.L('dayLeft')}', style: ts(12, c: p.arr, num: true)),
                const SizedBox(width: 7),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Container(
                      height: 4,
                      color: p.sep,
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: (ms.day / ms.len).clamp(0.0, 1.0),
                        child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [const Color(0xFFFFB15E), p.arr]))),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Text('⭐ ${ex.nm(ex.tawali[tl.i] as List)}', style: ts(12.5, w: FontWeight.w700, c: p.fg)),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      // المخيم والسيارة
      Row(children: [
        Expanded(child: _ptBtn(context, p, 'camp', '⛺')),
        const SizedBox(width: 8),
        Expanded(child: _ptBtn(context, p, 'car', '🚙')),
      ]),
      const SizedBox(height: 10),
      // الأدوات
      Row(children: [
        Expanded(child: _tool(p, '📍', app.L('tSave'), () => FavView.openAdd(context, here: true))),
        const SizedBox(width: 7),
        Expanded(child: _tool(p, '➕', app.L('tAdd'), () => FavView.openAdd(context))),
        const SizedBox(width: 7),
        Expanded(child: _tool(p, '🧭', app.L('tTrack'), () => Tools.track(context), rec: ex.trkOn)),
        const SizedBox(width: 7),
        Expanded(child: _tool(p, '📐', app.L('tArea'), () => Tools.area(context))),
        const SizedBox(width: 7),
        Expanded(child: _tool(p, '🆘', app.L('tSos'), () => Tools.sos(context), sos: true)),
      ]),
    ]);
  }

  Widget _ptBtn(BuildContext context, P p, String k, String e) {
    final pt = ex.pt(k), pos = sense.pos;
    String d = '';
    if (pt != null && pos != null) {
      final f = app.fmtDist(distance(pos.lat, pos.lon, pt.lat, pt.lon));
      d = '${pos.acc > 25 ? '≈ ' : ''}${f.$1} ${f.$2}';
    }
    final pinned = pt != null;
    return GestureDetector(
      onTap: () {
        if (pinned) {
          Tools.pt(context, k);
        } else {
          final a = ex.pinHere(k);
          toast(context, a == null ? app.L('ptWeak', [pos?.acc.round() ?? 0]) : app.L('ptSaved', [a]));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: pinned ? p.panel : p.arr,
          border: pinned ? Border.all(color: p.line) : null,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: pinned ? p.gsh : p.arr.withValues(alpha: .3), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Row(children: [
          Text(e, style: const TextStyle(fontSize: 22, height: 1)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(pinned ? ex.ptName(k) : app.L(k == 'camp' ? 'campLbl' : 'carLbl'),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(14.5, w: FontWeight.w700, c: pinned ? p.fg : Colors.white, h: 1.25)),
              if (d.isNotEmpty) Text(d, textDirection: TextDirection.ltr, style: ts(13, w: FontWeight.w700, c: p.arr, num: true, h: 1.25)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _sunWarn(P p, String t, String? sub) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(color: p.ok.withValues(alpha: .1), border: Border.all(color: p.ok.withValues(alpha: .35)), borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: p.red ? p.panel2 : const Color(0xFFFFD88F), borderRadius: BorderRadius.circular(10)),
              child: const Text('🌙', style: TextStyle(fontSize: 17))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t, style: ts(14.5, w: FontWeight.w800, c: p.ok)),
              if (sub != null) Text(sub, style: ts(12, c: p.dim, num: true)),
            ]),
          ),
        ]),
      );
  }

  Widget _cell(P p, String e, String v, String lbl) => Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
        decoration: BoxDecoration(color: p.panel2, border: Border.all(color: p.sep), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (e.isNotEmpty) ...[Text(e, style: const TextStyle(fontSize: 13)), const SizedBox(width: 4)],
              Text(v, style: ts(14.5, w: FontWeight.w700, c: p.fg, num: true)),
            ]),
          ),
          Text(lbl, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(10.5, c: p.dim)),
        ]),
      );

  Widget _tool(P p, String e, String lbl, VoidCallback on, {bool rec = false, bool sos = false}) => GestureDetector(
        onTap: on,
        child: Stack(children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 7),
            decoration: BoxDecoration(
              color: sos ? (p.red ? p.panel2 : p.dark ? p.bad.withValues(alpha: .14) : const Color(0xBFFFECE8)) : p.panel,
              border: Border.all(color: sos && p.dark ? p.bad.withValues(alpha: .4) : p.line),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: p.gsh, blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Column(children: [
              Text(e, style: const TextStyle(fontSize: 20, height: 1)),
              const SizedBox(height: 3),
              Text(lbl, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(11.5, w: FontWeight.w500, c: sos ? p.bad : p.fg)),
            ]),
          ),
          if (rec) PositionedDirectional(top: 6, end: 8, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: p.bad, shape: BoxShape.circle))),
        ]),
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
  Widget _nav(BuildContext context, Tgt t, bool qibla) {
    final star = t.star;
    final p = pal(context);
    final pos = sense.pos;
    final width = MediaQuery.of(context).size.width;
    final dialW = m.min(qibla ? width * .62 : width * .78, qibla ? 260.0 : 320.0);
    double? d, b;
    var warn = '';
    var aligned = false;
    String? starLine;
    double? starAlt;
    if (pos != null && star != null) {
      final aa = ex.starAltAz(star, DateTime.now(), pos.lat, pos.lon);
      b = aa.az;
      starAlt = aa.alt;
      final rs = aa.alt < 0 ? ex.starRise(star, pos.lat, pos.lon) : null;
      starLine = aa.alt >= 0 ? app.L('stUp', [aa.alt.round()]) : rs != null ? app.L('stRise', [app.hm(rs)]) : app.L('stNever');
    }
    if (pos != null) {
      if (star == null) {
        d = distance(pos.lat, pos.lon, t.lat, t.lon);
        b = bearing(pos.lat, pos.lon, t.lat, t.lon);
      }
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
      if (pos.acc > 25 && !qibla && star == null) warn = app.L('wApprox');
      if (sense.stale) warn = app.L('wStop');
      final rel = (b! - h! + 360) % 360;
      smooth = turn(smooth, rel);
      smoothB = turn(smoothB, (360 - h) % 360);
      final tol = qibla || star != null ? 5 : 12;
      aligned = !bad && (rel < tol || rel > 360 - tol);
      if (!qibla && star == null) {
        final ar = app.cfg.arrive.toDouble(), leave = ar + m.max(1, ar * .3);
        final was = arrived;
        if (arrived ? d! > leave : d! <= ar) arrived = !arrived;
        if (arrived && !was) HapticFeedback.heavyImpact();
      } else {
        arrived = false;
      }
    }
    final f = d == null ? null : app.fmtDist(d);
    final arColor = aligned ? (p.red ? p.good : const Color(0xFF2F9A68)) : p.arr;
    final arColor2 = aligned ? (p.red ? const Color(0xFFD9583F) : const Color(0xFF237A52)) : p.arr2;
    final lines = <String>[];
    if (starLine != null) lines.add(starLine);
    if (!qibla && star == null && pos != null && d != null) {
      final e = _eta('${app.cur}|${t.trail}', t.trail ? d + Extra.pathLen(ex.trk.sublist(0, ex.trailIdx + 1)) : d);
      if (e != null) lines.add(app.L('eta', [ex.fmtDur(e.round())]));
      if (t.alt != null && pos.alt != null) {
        final df = (t.alt! - pos.alt!).round();
        lines.add(df.abs() < 3 ? app.L('altSame') : df > 0 ? app.L('altUp', [df]) : app.L('altDown', [-df]));
      }
      final sl = ex.sunLeft();
      if (sl != null) lines.add(app.L('sunNav', [sl]));
    }
    final altLine = lines.isEmpty ? null : lines.join('   ');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 20),
      Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(99)),
          child: Text(app.L(qibla ? 'qiblaHead' : star != null ? 'stHead' : 'navTo'), style: ts(13, w: FontWeight.w500, c: p.fg)),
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
        if (star != null)
          Text(starAlt == null ? '--' : '${starAlt.round()}', style: ts(72, w: FontWeight.w700, c: p.fg, h: 1, num: true))
        else
        Text(f?.$1 ?? '--',
            style: ts(qibla ? 56 : (d != null && d < 50 && !qibla ? 86 : 72), w: FontWeight.w700, c: arrived ? p.good : p.fg, h: 1, num: true).copyWith(letterSpacing: -1)),
        if (star != null && starAlt != null) Text('°', style: ts(30, w: FontWeight.w600, c: p.dim)),
        if (star == null && f != null) ...[const SizedBox(width: 6), Text(f.$2, style: ts(22, w: FontWeight.w600, c: p.dim))],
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
      if (altLine != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Wrap(alignment: WrapAlignment.center, spacing: 14, runSpacing: 2, children: [for (final l in lines) Text(l, style: ts(13, c: p.dim))]),
        ),
      if (qibla) ...[const SizedBox(height: 14), _prayCard(p, pos)],
      if (warn.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 14), child: _warn(p, warn)),
      if (!qibla) ...[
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

/// سهم الريح على حافة البوصلة (نفس #windLayer): يأشّر من الجهة اللي تهب منها
class _WindPainter extends CustomPainter {
  final double dir;
  final bool dim;
  _WindPainter(this.dir, this.dim);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 200);
    c.translate(100, 100);
    c.rotate(dir * m.pi / 180);
    c.translate(-100, -100);
    final path = Path()
      ..moveTo(91, 3)
      ..lineTo(109, 3)
      ..lineTo(109, 15)
      ..lineTo(116, 15)
      ..lineTo(100, 34)
      ..lineTo(84, 15)
      ..lineTo(91, 15)
      ..close();
    final o = dim ? .35 : 1.0;
    c.drawPath(path, Paint()..color = const Color(0xFF3D8FD6).withValues(alpha: o));
    c.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withValues(alpha: o));
  }

  @override
  bool shouldRepaint(covariant _WindPainter o) => o.dir != dir || o.dim != dim;
}
