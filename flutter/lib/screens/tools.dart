// النوافذ السفلية للأدوات — المسار، المساحة، الطوارئ، المخيم والسيارة، دليل النجوم، المواسم والطوالع، القمر، المكان من رابط
// (نفس dlgTrack / dlgArea / dlgSos / dlgPt / dlgStars / dlgSeasons / dlgMoon / dlgLink في الويب)
import 'dart:math' as m;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../astro.dart' as A;
import '../core.dart';
import '../extra.dart';
import '../sense.dart';
import '../theme.dart';
import 'moon_mini.dart';

class Tools {
  static Listenable get _live => Listenable.merge([sense, ex, app]);

  /// يرجع للبوصلة ويوجّه للوجهة
  static void go(BuildContext c, String id) {
    Navigator.of(c).popUntil((r) => r is! ModalBottomSheetRoute);
    app.cur = id;
    app.save();
    Nav.goHome?.call();
  }

  static Future<void> _share(String text) async {
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await app.copy(text);
    }
  }

  static Widget _stats(P p, List<(String, String)> cells) => Container(
        margin: const EdgeInsets.only(top: 12, bottom: 6),
        decoration: BoxDecoration(color: p.night3, border: Border.all(color: p.line2), borderRadius: BorderRadius.circular(14)),
        child: IntrinsicHeight(
          child: Row(children: [
            for (var i = 0; i < cells.length; i++) ...[
              if (i > 0) VerticalDivider(width: 1, color: p.line2),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  child: Column(children: [
                    Text(cells[i].$1, style: ts(11.5, c: p.dim)),
                    const SizedBox(height: 2),
                    FittedBox(fit: BoxFit.scaleDown, child: Text(cells[i].$2, textDirection: TextDirection.ltr, style: ts(17, w: FontWeight.w700, c: p.fg, num: true))),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      );

  static Widget _hint(P p, String t) => Padding(padding: const EdgeInsets.only(top: 4), child: Text(t, style: ts(12.5, c: p.dim, h: 1.6)));

  static Widget _btn(P p, String t, VoidCallback? on, {bool primary = false, bool danger = false, bool sure = false}) => Expanded(
        child: GestureDetector(
          onTap: on,
          child: Opacity(
            opacity: on == null ? .45 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sure ? p.bad : primary ? p.arr : danger ? p.bad.withValues(alpha: .08) : p.night3,
                border: danger && !sure ? Border.all(color: p.bad.withValues(alpha: .4)) : null,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(t, textAlign: TextAlign.center, maxLines: 2, style: ts(14.5, w: FontWeight.w600, c: primary || sure ? Colors.white : danger ? p.bad : p.fg)),
            ),
          ),
        ),
      );

  static Widget _row(List<Widget> k) => Padding(padding: const EdgeInsets.only(top: 8), child: Row(children: [for (var i = 0; i < k.length; i++) ...[if (i > 0) const SizedBox(width: 8), k[i]]]));

  /* ================= المسار ================= */
  static Future<void> track(BuildContext context) {
    var sure = false;
    return openSheet(context, (c) {
      return StatefulBuilder(builder: (c, set) {
        return ListenableBuilder(
          listenable: _live,
          builder: (c, _) {
            final p = pal(c);
            final f = app.fmtDist(Extra.pathLen(ex.trk));
            final now = DateTime.now().millisecondsSinceEpoch;
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(app.L('trTitle'), style: ts(19, w: FontWeight.w700, c: p.fg)),
              const SizedBox(height: 10),
              PathBox(pts: ex.trk, empty: app.L('trEmpty'), mark: app.cur == '__trail' ? ex.trailIdx : null),
              _stats(p, [
                (app.L('stDist'), '${f.$1} ${f.$2}'),
                (app.L('stTime'), ex.trkT0 > 0 ? ex.fmtDur((ex.trkOn ? now : (ex.trkT1 > 0 ? ex.trkT1 : ex.trkT0)) - ex.trkT0) : '--'),
                (app.L('stPts'), '${ex.trk.length}'),
              ]),
              _hint(p, app.L(ex.trkOn ? 'trHintOn' : 'trHintOff')),
              _row([
                _btn(p, app.L(ex.trkOn ? 'trStop' : (ex.trk.isNotEmpty ? 'trResume' : 'trStart')), ex.toggleTrk, primary: true),
                _btn(
                    p,
                    app.L('trBack'),
                    ex.trk.length < 2
                        ? null
                        : () {
                            ex.walkBack();
                            go(c, '__trail');
                          }),
              ]),
              _row([
                _btn(p, sure ? app.L('sure') : app.L('trClear'), () {
                  if (!sure) {
                    set(() => sure = true);
                    Future.delayed(const Duration(seconds: 3), () {
                      if (c.mounted) set(() => sure = false);
                    });
                    return;
                  }
                  ex.clearTrk();
                  set(() => sure = false);
                }, danger: true, sure: sure),
                _btn(p, app.L('close'), () => Navigator.pop(c)),
              ]),
            ]);
          },
        );
      });
    });
  }

  /* ================= المساحة ================= */
  static Future<void> area(BuildContext context) {
    return openSheet(context, (c) {
      return ListenableBuilder(
        listenable: _live,
        builder: (c, _) {
          final p = pal(c);
          final a = Extra.polyArea(ex.area), f = app.fmtDist(Extra.pathLen(ex.area, true));
          final aTxt = a >= 1e4 ? '${(a / 1e4).toStringAsFixed(2)} ${app.L('ha')}' : '${_thousands(a.round())} ${app.L('m2')}';
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(app.L('arTitle'), style: ts(19, w: FontWeight.w700, c: p.fg)),
            const SizedBox(height: 10),
            PathBox(pts: ex.area, empty: app.L('arEmpty'), closed: true),
            _stats(p, [(app.L('stArea'), aTxt), (app.L('stPeri'), '${f.$1} ${f.$2}'), (app.L('stPts'), '${ex.area.length}')]),
            _hint(p, app.L('arHint')),
            _row([
              _btn(p, app.L(ex.areaOn ? 'trStop' : (ex.area.isNotEmpty ? 'trResume' : 'arStart')), () {
                ex.areaOn = !ex.areaOn;
                if (ex.areaOn && sense.pos != null) ex.onFix(sense.pos!);
                ex.ping();
              }, primary: true),
              _btn(p, app.L('arCorner'), () {
                final b = sense.recent.where((f) => f.acc <= 20).toList();
                if (b.isEmpty) {
                  toast(c, app.L('waitGps'));
                  return;
                }
                final av = Sense.avgFix(b);
                ex.area.add(LL(av.lat, av.lon));
                ex.ping();
                toast(c, app.L('cornerAdded'));
              }),
            ]),
            _row([
              _btn(p, app.L('trClear'), () {
                ex.areaOn = false;
                ex.area = [];
                ex.ping();
              }, danger: true),
              _btn(p, app.L('close'), () => Navigator.pop(c)),
            ]),
          ]);
        },
      );
    });
  }

  static String _thousands(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  /* ================= الطوارئ ================= */
  static Future<void> sos(BuildContext context) {
    return openSheet(context, (c) {
      return ListenableBuilder(
        listenable: sense,
        builder: (c, _) {
          final p = pal(c);
          final pos = sense.pos;
          String dmsOf(double v, String a, String b) {
            final h = v < 0 ? b : a;
            v = v.abs();
            final d = v.floor(), mm = ((v - d) * 60).floor(), s = (((v - d) * 60 - mm) * 60).toStringAsFixed(1);
            return '$d°${mm.toString().padLeft(2, '0')}′${s.padLeft(4, '0')}″$h';
          }

          Widget call(String t) => Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.night3, border: Border.all(color: p.line2), borderRadius: BorderRadius.circular(14)),
                  child: SelectableText(t, style: ts(15, w: FontWeight.w700, c: p.fg, num: true)),
                ),
              );
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(app.L('sosTitle'), textAlign: TextAlign.center, style: ts(19, w: FontWeight.w700, c: p.fg)),
            const SizedBox(height: 8),
            SelectableText(pos == null ? '--' : '${pos.lat.toStringAsFixed(6)}\n${pos.lon.toStringAsFixed(6)}',
                textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: ts(34, w: FontWeight.w800, c: p.fg, h: 1.25, num: true)),
            if (pos != null)
              Text('${dmsOf(pos.lat, 'N', 'S')}  ${dmsOf(pos.lon, 'E', 'W')}', textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: ts(15, c: p.dim, num: true)),
            const SizedBox(height: 8),
            Text(
                pos == null
                    ? app.L('waitGps')
                    : app.L('sosMeta', [
                        pos.acc.round(),
                        pos.alt == null ? '--' : pos.alt!.round(),
                        app.hm(DateTime.fromMillisecondsSinceEpoch(pos.t)),
                        ((DateTime.now().millisecondsSinceEpoch - pos.t) / 1000).round()
                      ]),
                textAlign: TextAlign.center,
                style: ts(13, c: p.dim)),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                if (pos == null) {
                  toast(c, app.L('waitGps'));
                  return;
                }
                final ll = '${pos.lat.toStringAsFixed(6)}, ${pos.lon.toStringAsFixed(6)}';
                _share(app.L('sosMsg', [ll, pos.acc.round(), app.hm(DateTime.fromMillisecondsSinceEpoch(pos.t))]).replaceAll('q=$ll', 'q=${ll.replaceAll(' ', '')}'));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.bad, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: p.bad.withValues(alpha: .3), blurRadius: 18, offset: const Offset(0, 8))]),
                child: Text(app.L('sosShare'), style: ts(17, w: FontWeight.w800, c: Colors.white)),
              ),
            ),
            _row([
              _btn(p, app.L('copyCoords'), () {
                if (pos == null) return;
                app.copy('${pos.lat.toStringAsFixed(6)}, ${pos.lon.toStringAsFixed(6)}');
                toast(c, app.L('copied'));
              }),
            ]),
            Padding(padding: const EdgeInsets.only(top: 12, bottom: 8), child: Row(children: [call('📞 911'), const SizedBox(width: 8), call('🚑 997'), const SizedBox(width: 8), call('🚒 998')])),
            _hint(p, app.L('sosNote')),
            _row([_btn(p, app.L('close'), () => Navigator.pop(c))]),
          ]);
        },
      );
    });
  }

  /* ================= المخيم والسيارة ================= */
  static Future<void> pt(BuildContext context, String k) {
    var sure = false;
    return openSheet(context, (c) {
      return StatefulBuilder(builder: (c, set) {
        return ListenableBuilder(
          listenable: sense,
          builder: (c, _) {
            final p = pal(c);
            final v = ex.pt(k);
            if (v == null) return const SizedBox();
            final pos = sense.pos;
            final em = k == 'camp' ? '⛺' : '🚙';
            final f = pos == null ? null : app.fmtDist(distance(pos.lat, pos.lon, v.lat, v.lon));
            Widget wide(String t, VoidCallback on, {bool primary = false, bool danger = false}) => _row([_btn(p, t, on, primary: primary, danger: danger, sure: danger && sure)]);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('$em ${ex.ptName(k)}${f == null ? '' : ' · ${f.$1} ${f.$2}'}', style: ts(19, w: FontWeight.w700, c: p.fg)),
              const SizedBox(height: 4),
              Text('${app.fmtLL(v.lat, v.lon)}${v.at != null ? ' · ${app.showAt(v.at)}' : ''}', style: ts(13, c: p.dim, num: true)),
              const SizedBox(height: 6),
              wide(app.L('ptGo', [ex.ptName(k)]), () => go(c, ex.ptId(k)), primary: true),
              wide(app.L('ptShare'), () => _share(app.L('ptInvite', [ex.ptName(k), app.linkOf(v.lat, v.lon, ex.ptName(k))]))),
              wide(app.L('ptHere'), () {
                final a = ex.pinHere(k);
                toast(c, a == null ? app.L('ptWeak', [pos?.acc.round() ?? 0]) : app.L('ptSaved', [a]));
                if (a != null) Navigator.pop(c);
              }),
              wide(app.L('ptDel'), () {
                if (!sure) {
                  set(() => sure = true);
                  toast(c, app.L('ptDelSure'));
                  return;
                }
                if (app.cur == ex.ptId(k)) {
                  app.cur = null;
                  app.save();
                }
                ex.setPt(k, null);
                Navigator.pop(c);
                toast(context, app.L('ptDeleted'));
              }, danger: true),
              _row([_btn(p, app.L('close'), () => Navigator.pop(c))]),
            ]);
          },
        );
      });
    });
  }

  /* ================= دليل النجوم ================= */
  static Future<void> stars(BuildContext context) {
    return openSheet(context, (c) {
      return ListenableBuilder(
        listenable: sense,
        builder: (c, _) {
          final p = pal(c);
          final pos = sense.pos;
          final la = pos?.lat ?? ex.start?.lat ?? 24.7, lo = pos?.lon ?? ex.start?.lon ?? 46.7;
          final now = DateTime.now();
          final sun = app.sunTimes(now, la, lo);
          final day = sun.rise != null && sun.set != null && now.isAfter(sun.rise!) && now.isBefore(sun.set!);
          final weak = sense.compassOK && sense.compassQ().$1 <= 2;
          final info = (app.D['stInfo'] as Map?) ?? {};
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(app.L('stTitle'), style: ts(19, w: FontWeight.w700, c: p.fg)),
            const SizedBox(height: 10),
            if (weak)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: p.bad.withValues(alpha: .08), borderRadius: BorderRadius.circular(12)),
                child: Text(app.L('qComp', [sense.compAcc?.round() ?? 0]), textAlign: TextAlign.center, style: ts(12.5, w: FontWeight.w600, c: p.bad)),
              ),
            for (final s in ex.stars)
              Builder(builder: (_) {
                final a = ex.starAltAz(s as List, now, la, lo), up = a.alt > 0;
                final rs = up ? null : ex.starRise(s, la, lo);
                final sub = '${app.dirName(a.az)} ${a.az.round()}° · ${up ? app.L('stAlt', [a.alt.round()]) : rs != null ? app.L('stRiseShort', [app.hm(rs)]) : app.L('stNever')}${up && day ? ' · ☀️' : ''}';
                return Opacity(
                  opacity: up ? 1 : .72,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: p.night3, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      SizedBox(width: 28, child: Text('${s[5]}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${s[app.en ? 2 : 1]}', style: ts(14.5, w: FontWeight.w700, c: p.fg)),
                          Text('${info[s[0]] ?? ''}', style: ts(12, c: p.dim)),
                          Text(sub, style: ts(12, w: FontWeight.w600, c: p.accent)),
                        ]),
                      ),
                      GestureDetector(
                        onTap: () => go(c, '__star:${s[0]}'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                          decoration: BoxDecoration(color: p.arr, borderRadius: BorderRadius.circular(12)),
                          child: Text(app.L('stGo'), style: ts(13.5, w: FontWeight.w700, c: Colors.white)),
                        ),
                      ),
                    ]),
                  ),
                );
              }),
            _hint(p, app.L('stNote')),
            _row([_btn(p, app.L('close'), () => Navigator.pop(c))]),
          ]);
        },
      );
    });
  }

  /* ================= المواسم والطوالع ================= */
  static Future<void> year(BuildContext context) {
    var tab = 'm';
    return openSheet(context, (c) {
      return StatefulBuilder(builder: (c, set) {
        final p = pal(c);
        final now = DateTime.now();
        final list = tab == 'm' ? ex.mawasim : ex.tawali;
        final cur = ex.cyc(list, 2, now).i;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(app.L('yearTitle'), style: ts(19, w: FontWeight.w700, c: p.fg)),
          const SizedBox(height: 10),
          Seg(expand: true, items: [('m', app.L('yrMawasim')), ('t', app.L('yrTawali'))], value: tab, onChanged: (v) => set(() => tab = v)),
          const SizedBox(height: 10),
          for (var i = 0; i < list.length; i++)
            Builder(builder: (_) {
              final r = list[i] as List;
              final pp = ex.cyc(list, 2, DateTime(now.year, (r[2] as num).toInt(), (r[3] as num).toInt()));
              final last = pp.next.subtract(const Duration(days: 1));
              final sub = tab == 't'
                  ? '${ex.nm(ex.mawasim[ex.cyc(ex.mawasim, 2, pp.start).i] as List)} · 🌡️ ⁦${(r[4] as num).round()}° – ${r[5]}°⁩'
                  : app.L('days', [pp.len]);
              final on = i == cur;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                    color: on ? p.ok.withValues(alpha: .1) : p.night3, border: Border.all(color: on ? p.arr : p.line2), borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  Text('${ex.fasl(pp.start)[2]}', style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(ex.nm(r), style: ts(14, w: FontWeight.w600, c: on ? p.arr : p.fg)),
                      Text(sub, style: ts(11.5, c: p.dim)),
                    ]),
                  ),
                  Text('${ex.fmtD(pp.start)} – ${ex.fmtD(last)}', style: ts(12, c: p.dim, num: true)),
                ]),
              );
            }),
          _hint(p, app.L('yrSrc')),
          _row([_btn(p, app.L('close'), () => Navigator.pop(c))]),
        ]);
      });
    });
  }

  /* ================= القمر ================= */
  static Future<void> moon(BuildContext context) {
    return openSheet(context, (c) {
      final p = pal(c);
      final now = DateTime.now();
      final il = A.moonIllumination(now.toUtc());
      final ang = m.acos((1 - 2 * il.fraction).clamp(-1.0, 1.0)) / (2 * m.pi);
      final phase = il.waxing ? ang : 1 - ang;
      final names = (app.tables['PHASES'] as List);
      final ph = names[((phase * 8 + .5) % 8).floor()] as List;
      final pos = sense.pos;
      final mt = pos == null ? null : A.moonTimes(DateTime(now.year, now.month, now.day), pos.lat, pos.lon);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 4),
        const Center(child: MoonMini(size: 120)),
        const SizedBox(height: 10),
        Text('${ph[app.en ? 1 : 0]}', textAlign: TextAlign.center, style: ts(20, w: FontWeight.w700, c: p.fg)),
        Text('${app.hijriShort(now)} ${app.hijriYear(now).replaceAll(RegExp(r'^\(\d+\) '), '')}', textAlign: TextAlign.center, style: ts(14, c: p.dim)),
        _stats(p, [
          (app.L('mdLit'), '${(il.fraction * 100).round()}%'),
          (app.L('mdRise'), mt?.rise == null ? '--' : app.hm(mt!.rise!)),
          (app.L('mdSet'), mt?.set == null ? '--' : app.hm(mt!.set!)),
        ]),
        _hint(p, app.L('mdNote')),
        _row([_btn(p, app.L('close'), () => Navigator.pop(c))]),
      ]);
    });
  }

  /* ================= مكان وصلك برابط ================= */
  static Future<void> link(BuildContext context, LL l) {
    return openSheet(context, (c) {
      return ListenableBuilder(
        listenable: sense,
        builder: (c, _) {
          final p = pal(c);
          final pos = sense.pos;
          final f = pos == null ? null : app.fmtDist(distance(pos.lat, pos.lon, l.lat, l.lon));
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('📍', textAlign: TextAlign.center, style: TextStyle(fontSize: 34)),
            Text(app.L('lkGot'), textAlign: TextAlign.center, style: ts(13, c: p.dim)),
            const SizedBox(height: 4),
            Text(l.name ?? app.L('linkName'), textAlign: TextAlign.center, style: ts(20, w: FontWeight.w700, c: p.fg)),
            Text('${l.lat.toStringAsFixed(6)}, ${l.lon.toStringAsFixed(6)}', textAlign: TextAlign.center, textDirection: TextDirection.ltr, style: ts(15, c: p.dim, num: true)),
            if (f != null) Text(app.L('lkAway', ['${f.$1} ${f.$2}']), textAlign: TextAlign.center, style: ts(13, c: p.dim)),
            const SizedBox(height: 6),
            _row([
              _btn(p, app.L('lkGo'), () {
                ex.setLink(l);
                go(c, '__link');
              }, primary: true)
            ]),
            _row([
              _btn(p, app.L('lkSave'), () {
                var pl = app.places.where((x) => (x.lat - l.lat).abs() < 1e-6 && (x.lon - l.lon).abs() < 1e-6).firstOrNull;
                pl ??= app.addPlace(l.name ?? app.L('linkName'), l.lat, l.lon);
                toast(context, app.L('lkSaved'));
                go(c, pl.id);
              })
            ]),
            _row([_btn(p, app.L('close'), () => Navigator.pop(c))]),
          ]);
        },
      );
    });
  }
}

/// المسار على خلفية فاضية (الشمال فوق، بدون خريطة) — نفس drawPath
class PathBox extends StatelessWidget {
  final List<LL> pts;
  final String empty;
  final bool closed;
  final int? mark;
  const PathBox({super.key, required this.pts, required this.empty, this.closed = false, this.mark});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return AspectRatio(
      aspectRatio: 1.25,
      child: Container(
        decoration: BoxDecoration(color: p.night3, border: Border.all(color: p.line2), borderRadius: BorderRadius.circular(16)),
        child: CustomPaint(painter: _PathPainter(p, pts, sense.pos, empty, closed, mark, app.L('m'), app.L('km'))),
      ),
    );
  }
}

class _PathPainter extends CustomPainter {
  final P p;
  final List<LL> pts;
  final Fix? cur;
  final String empty, mU, kmU;
  final bool closed;
  final int? mark;
  _PathPainter(this.p, this.pts, this.cur, this.empty, this.closed, this.mark, this.mU, this.kmU);

  void _text(Canvas c, String t, Offset at, {Color? col, double size = 12, FontWeight w = FontWeight.w400, TextAlign align = TextAlign.center}) {
    final tp = TextPainter(text: TextSpan(text: t, style: TextStyle(fontFamily: plex, fontSize: size, fontWeight: w, color: col ?? p.dim)), textDirection: TextDirection.ltr)..layout();
    final dx = align == TextAlign.center ? -tp.width / 2 : align == TextAlign.right ? -tp.width : 0.0;
    tp.paint(c, at + Offset(dx, -tp.height / 2));
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final all = [...pts.map((e) => (e.lat, e.lon)), if (cur != null) (cur!.lat, cur!.lon)];
    if (all.isEmpty) {
      _text(c, empty, Offset(w / 2, h / 2));
      return;
    }
    final lat0 = all[0].$1, lon0 = all[0].$2, k = m.cos(rad(lat0));
    Offset pr((double, double) q) => Offset((q.$2 - lon0) * 111320 * k, (q.$1 - lat0) * 110540);
    final xy = all.map(pr).toList();
    final x0 = xy.map((e) => e.dx).reduce(m.min), x1 = xy.map((e) => e.dx).reduce(m.max), y0 = xy.map((e) => e.dy).reduce(m.min), y1 = xy.map((e) => e.dy).reduce(m.max);
    final span = m.max(m.max(x1 - x0, y1 - y0), 30.0);
    const pad = 26.0;
    final sc = m.min((w - 2 * pad) / span, (h - 2 * pad) / span), cx = (x0 + x1) / 2, cy = (y0 + y1) / 2;
    Offset sp((double, double) q) {
      final o = pr(q);
      return Offset(w / 2 + (o.dx - cx) * sc, h / 2 - (o.dy - cy) * sc);
    }

    // مقياس الرسم
    final nice = [5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, 20000].firstWhere((v) => v * sc >= w * .18, orElse: () => 20000);
    c.drawLine(Offset(14, h - 14), Offset(14 + nice * sc, h - 14), Paint()
      ..color = p.dim
      ..strokeWidth = 2);
    _text(c, nice >= 1000 ? '${nice ~/ 1000} $kmU' : '$nice $mU', Offset(14, h - 26), align: TextAlign.left);
    _text(c, 'N ↑', Offset(w - 12, 20), col: p.arr, size: 13, w: FontWeight.w700, align: TextAlign.right);
    if (pts.isNotEmpty) {
      final path = Path();
      for (var i = 0; i < pts.length; i++) {
        final o = sp((pts[i].lat, pts[i].lon));
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      if (closed && pts.length > 2) {
        path.close();
        c.drawPath(path, Paint()..color = p.ok.withValues(alpha: .12));
      }
      c.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..color = p.arr
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round);
      c.drawCircle(sp((pts[0].lat, pts[0].lon)), 6, Paint()..color = p.good);
    }
    if (cur != null) {
      final o = sp((cur!.lat, cur!.lon));
      c.drawCircle(o, 7, Paint()..color = p.dark ? const Color(0xFF6FA8FF) : const Color(0xFF2B6CD9));
      c.drawCircle(o, 7, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = p.sheet);
    }
    if (mark != null && mark! < pts.length) {
      c.drawCircle(sp((pts[mark!].lat, pts[mark!].lon)), 9, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = p.bad);
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter o) => true;
}

/// يربط النوافذ بالتبويبات بدون استيراد دائري
class Nav {
  static VoidCallback? goHome;
}
