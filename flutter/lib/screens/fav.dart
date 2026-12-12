// مواقعي المفضلة — احفظ موقعي، أضف إحداثيات، القائمة، التفاصيل (نفس #pFav و dlgAdd و dlgPlace في الويب)
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../core.dart';
import '../extra.dart';
import '../main.dart' show Shell;
import '../sense.dart';
import '../theme.dart';

class FavView extends StatefulWidget {
  const FavView({super.key});

  /// نافذة «أضف مكاناً» — من «احفظ موقعي» (here) تجمع قراءات GPS وتحسب المتوسط مثل الويب
  static Future<void> openAdd(BuildContext context, {bool here = false}) async {
    if (here && sense.pos == null) {
      toast(context, app.L('waitGps'));
      return;
    }
    final name = TextEditingController(), coord = TextEditingController();
    final at = app.stamp();
    var cat = 'pin';
    String err = '';
    List<Fix>? buf = here ? [sense.pos!] : null;
    var edited = false;
    void Function()? refresh;
    void onFix() {
      if (buf == null || edited) return;
      final f = sense.pos;
      if (f != null && f.acc <= 40 && (buf.isEmpty || buf.last.t != f.t)) buf.add(f);
      refresh?.call();
    }

    sense.addListener(onFix);
    await openSheet(context, (c) {
      return StatefulBuilder(builder: (c, set) {
        refresh = () {
          if (c.mounted) set(() {});
        };
        final p = pal(c);
        ({double lat, double lon, int n, double acc, double? alt})? avg;
        if (buf != null && !edited && buf.isNotEmpty) {
          final b = buf.length > 30 ? buf.sublist(buf.length - 30) : buf;
          avg = Sense.avgFix(b);
          final txt = '${avg.lat.toStringAsFixed(6)}, ${avg.lon.toStringAsFixed(6)}';
          if (coord.text != txt) coord.text = txt;
        }
        final lk = app.parseLink(coord.text);
        if (lk != null && (lk.name ?? '').isNotEmpty && name.text.trim().isEmpty) name.text = lk.name!;
        final cc = lk != null ? (lat: lk.lat, lon: lk.lon) : app.parseCoord(coord.text);
        // مؤشر جاهزية الحفظ: أحمر · برتقالي · أخضر (نفس showAvg)
        Widget? avgBox;
        if (avg != null) {
          final now = sense.pos?.acc ?? 99, n = avg.n, cq = sense.compassQ().$1;
          final gpsOK = (n >= 5 && now <= 6) || (n >= 10 && now <= 10) || (n >= 20 && now <= 15);
          final lvl = gpsOK && cq >= 3 ? 'g' : gpsOK ? 'c' : (n >= 2 && now <= 20) ? 'o' : 'r';
          final col = lvl == 'g' ? (p.red ? p.good : const Color(0xFF2F9A68)) : lvl == 'r' ? p.bad : p.ok;
          final ic = {'g': '🟢', 'c': '🟠', 'o': '🟠', 'r': '🔴'}[lvl]!;
          avgBox = Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: col.withValues(alpha: .1), border: Border.all(color: col), borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$ic ${app.L({'g': 'sGreen', 'c': 'sComp', 'o': 'sOrange', 'r': 'sRed'}[lvl]!)}', style: ts(14, w: FontWeight.w700, c: col)),
              Text(app.L('sInfo', [n, now.round()]), style: ts(12.5, c: col)),
            ]),
          );
        }
        InputDecoration deco([String? hint]) => InputDecoration(
              hintText: hint,
              hintStyle: ts(15, c: p.faint),
              filled: true,
              fillColor: p.panel,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.arr)),
            );
        Widget lbl(String t) => Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(t, style: ts(13, w: FontWeight.w600, c: p.dim)));
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(app.L('addTitle'), textAlign: TextAlign.center, style: ts(19, w: FontWeight.w700, c: p.fg)),
          lbl(app.L('name')),
          TextField(controller: name, style: ts(15, c: p.fg), decoration: deco(app.L('namePh'))),
          Row(children: [
            Expanded(child: lbl(app.L('coordsLbl'))),
            TextButton(
              onPressed: () async {
                final v = (await Clipboard.getData('text/plain'))?.text;
                if (v == null || v.trim().isEmpty) {
                  if (c.mounted) toast(c, app.L('pasteFail'));
                  return;
                }
                edited = true;
                coord.text = v.trim();
                final mm = RegExp(r'📍\s*(.+?)(?=\s*[\r\n]|\s*-?\d{1,3}\.\d{3}|$)').firstMatch(v);
                if (mm != null && name.text.trim().isEmpty) name.text = mm[1]!.trim();
                set(() {});
              },
              child: Text(app.L('paste'), style: ts(13.5, w: FontWeight.w600, c: p.accent)),
            ),
          ]),
          TextField(
            controller: coord,
            textDirection: TextDirection.ltr,
            style: ts(15, c: p.fg, num: true),
            decoration: deco('24.8860, 46.6484'),
            onChanged: (v) {
              edited = true;
              final mm = RegExp(r'📍\s*(.+?)(?=\s*[\r\n]|\s*-?\d{1,3}\.\d{3}|$)').firstMatch(v);
              if (mm != null && name.text.trim().isEmpty) name.text = mm[1]!.trim();
              set(() {});
            },
          ),
          if (avgBox != null && !edited) avgBox,
          if (cc != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('✓ ${cc.lat.toStringAsFixed(6)}, ${cc.lon.toStringAsFixed(6)}',
                  textDirection: TextDirection.ltr, textAlign: TextAlign.left, style: ts(13, c: p.red ? p.good : const Color(0xFF2F9A68), num: true)),
            ),
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(app.L('accepts'), style: ts(12, c: p.dim, h: 1.5))),
          lbl(app.L('catLbl')),
          CatPicker(value: cat, onChanged: (v) => set(() => cat = v)),
          lbl(app.L('dateTime')),
          Row(children: [
            Text(app.showAt(at), style: ts(14.5, w: FontWeight.w500, c: p.fg)),
            const SizedBox(width: 8),
            Text(app.L('auto'), style: ts(12.5, c: p.dim)),
          ]),
          if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: ts(13, c: p.bad, h: 1.5))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: LinkBtn(app.L('save'), primary: true, onTap: () {
                if (cc == null) {
                  set(() => err = RegExp(r'goo\.gl|maps\.app', caseSensitive: false).hasMatch(coord.text) ? app.L('errShort') : app.L('errBad'));
                  return;
                }
                final alt = avg != null && !edited ? avg.alt : null;
                final np = app.addPlace(name.text.trim(), cc.lat, cc.lon, at: at, alt: alt, cat: cat);
                if (Shell.tab.value == 'fav' && ex.openF != null) {
                  np.f = ex.openF;
                  app.save();
                }
                Navigator.pop(c);
                if (Shell.tab.value != 'fav') Shell.tab.value = 'fav';
              }),
            ),
            const SizedBox(width: 8),
            Expanded(child: LinkBtn(app.L('cancel'), inSheet: true, onTap: () => Navigator.pop(c))),
          ]),
        ]);
      });
    });
    sense.removeListener(onFix);
  }

  /// تفاصيل المكان: الاسم، الإحداثيات، التاريخ، الارتفاع، التصنيف، توجّه/مشاركة/نسخ/حذف
  static Future<void> openPlace(BuildContext context, Place pl) async {
    final name = TextEditingController(text: pl.name);
    var cat = pl.cat ?? 'pin';
    var fld = ex.folders.any((f) => f.id == pl.f) ? pl.f : null;
    var sure = false;
    Timer? sureT;
    await openSheet(context, (c) {
      return StatefulBuilder(builder: (c, set) {
        final p = pal(c);
        Widget kv(String k, String v) => Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(k, style: ts(12.5, c: p.dim)),
                Text(v, textDirection: k == app.L('coordsK') ? TextDirection.ltr : null, style: ts(15, w: FontWeight.w600, c: p.fg)),
              ]),
            );
        Widget btn(String t, VoidCallback on, {bool primary = false, bool danger = false}) => Expanded(
              child: GestureDetector(
                onTap: on,
                child: Container(
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: primary ? p.arr : danger ? p.bad.withValues(alpha: .08) : p.panel,
                    border: Border.all(color: primary ? p.arr : danger ? p.bad.withValues(alpha: .45) : p.line),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(t, style: ts(14.5, w: FontWeight.w600, c: primary ? Colors.white : danger ? p.bad : p.fg)),
                ),
              ),
            );
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(app.L('details'), textAlign: TextAlign.center, style: ts(19, w: FontWeight.w700, c: p.fg)),
          Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(app.L('name'), style: ts(13, w: FontWeight.w600, c: p.dim))),
          TextField(
            controller: name,
            style: ts(15, c: p.fg),
            decoration: InputDecoration(
              filled: true,
              fillColor: p.panel,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.arr)),
            ),
          ),
          kv(app.L('coordsK'), app.fmtLL(pl.lat, pl.lon)),
          kv(app.L('dateTime'), app.showAt(pl.at).isEmpty ? '--' : app.showAt(pl.at)),
          kv(app.L('altitude'), pl.alt != null ? '${pl.alt!.round()} m' : '--'),
          Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(app.L('catLbl'), style: ts(12.5, c: p.dim))),
          CatPicker(value: cat, onChanged: (v) => set(() => cat = v)),
          Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(app.L('folderLbl'), style: ts(12.5, c: p.dim))),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _pill(p, app.L('fNone'), fld == null, () => set(() => fld = null)),
            for (final f in ex.folders) _pill(p, '📁 ${f.name}', fld == f.id, () => set(() => fld = f.id)),
            _pill(p, '＋ ${app.L('fNew')}', false, () async {
              final n = await folderAsk(c);
              if (n == null) return;
              final f = ex.addFolder(n);
              set(() => fld = f.id);
              if (c.mounted) toast(c, app.L('fSaved'));
            }),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            btn(app.L('go'), () {
              Navigator.pop(c);
              app.cur = pl.id;
              app.save();
              Shell.tab.value = 'home';
            }, primary: true),
            const SizedBox(width: 8),
            btn(app.L('sharePlace'), () => sharePlace(pl)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            btn(app.L('copy'), () {
              app.copy(app.fmtLL(pl.lat, pl.lon));
              toast(c, app.L('copied'));
            }),
            const SizedBox(width: 8),
            btn(sure ? app.L('sure') : app.L('del'), () {
              if (!sure) {
                set(() => sure = true);
                sureT?.cancel();
                sureT = Timer(const Duration(seconds: 3), () {
                  if (c.mounted) set(() => sure = false);
                });
                return;
              }
              app.places.removeWhere((x) => x.id == pl.id);
              if (app.cur == pl.id) app.cur = null;
              app.save();
              Navigator.pop(c);
            }, danger: true),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: LinkBtn(app.L('save'), primary: true, onTap: () {
                final n = name.text.trim();
                if (n.isNotEmpty) pl.name = n;
                pl.cat = cat == 'pin' ? null : cat;
                pl.f = fld;
                app.save();
                toast(c, app.L('renamed'));
                Navigator.pop(c);
              }),
            ),
            const SizedBox(width: 8),
            Expanded(child: LinkBtn(app.L('close'), inSheet: true, onTap: () => Navigator.pop(c))),
          ]),
        ]);
      });
    });
    sureT?.cancel();
  }

  static Widget _pill(P p, String t, bool on, VoidCallback tap) => GestureDetector(
        onTap: tap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(color: on ? p.arr : p.panel, border: Border.all(color: on ? p.arr : p.line), borderRadius: BorderRadius.circular(99)),
          child: Text(t, style: ts(13, w: FontWeight.w600, c: on ? Colors.white : p.fg)),
        ),
      );

  /// اسم المجلد (جديد أو تغيير اسم) — نفس folderAsk
  static Future<String?> folderAsk(BuildContext context, {String val = '', String? skip}) {
    final ctl = TextEditingController(text: val);
    var err = '';
    return openSheet<String>(context, (c) {
      return StatefulBuilder(builder: (c, set) {
        final p = pal(c);
        void ok() {
          final n = ctl.text.trim().replaceAll(RegExp(r'\s+'), ' ');
          if (n.isEmpty) return;
          if (ex.folders.any((f) => f.id != skip && f.name == n)) {
            set(() => err = app.L('fExists'));
            return;
          }
          Navigator.pop(c, n);
        }

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('📁', textAlign: TextAlign.center, style: TextStyle(fontSize: 44)),
            Text(app.L(val.isEmpty ? 'fNew' : 'fRename'), textAlign: TextAlign.center, style: ts(20, w: FontWeight.w700, c: p.fg)),
            Padding(padding: const EdgeInsets.only(top: 12, bottom: 6), child: Text(app.L('fNewQ'), style: ts(13, w: FontWeight.w600, c: p.dim))),
            TextField(
              controller: ctl,
              autofocus: true,
              maxLength: 40,
              onSubmitted: (_) => ok(),
              style: ts(15, c: p.fg),
              decoration: InputDecoration(
                hintText: app.L('fNameEx'),
                hintStyle: ts(14, c: p.faint),
                counterText: '',
                filled: true,
                fillColor: p.panel,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.arr)),
              ),
            ),
            if (err.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(err, style: ts(13, c: p.bad))),
            LinkBtn(app.L('ok'), primary: true, onTap: ok),
            LinkBtn(app.L('cancel'), inSheet: true, onTap: () => Navigator.pop(c)),
          ]),
        );
      });
    });
  }

  /// قائمة المجلد: تغيير الاسم أو حذفه
  static Future<void> folderMenu(BuildContext context, Folder f) {
    return openSheet(context, (c) {
      final p = pal(c);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('📁', textAlign: TextAlign.center, style: TextStyle(fontSize: 44)),
        Text(f.name, textAlign: TextAlign.center, style: ts(20, w: FontWeight.w700, c: p.fg)),
        Text(app.L('fCount', [app.places.where((x) => x.f == f.id).length]), textAlign: TextAlign.center, style: ts(13, c: p.dim)),
        LinkBtn('✏️ ${app.L('fRename')}', inSheet: true, onTap: () async {
          Navigator.pop(c);
          final n = await folderAsk(context, val: f.name, skip: f.id);
          if (n == null) return;
          f.name = n;
          ex.saveFolders();
        }),
        LinkBtn('🗑️ ${app.L('fDel')}', inSheet: true, onTap: () async {
          Navigator.pop(c);
          final yes = await openSheet<bool>(context, (c2) {
            final p2 = pal(c2);
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('🗑️', textAlign: TextAlign.center, style: TextStyle(fontSize: 44)),
              Text(app.L('fDelQ'), textAlign: TextAlign.center, style: ts(20, w: FontWeight.w700, c: p2.fg)),
              Padding(padding: const EdgeInsets.only(top: 6), child: Text(app.L('fDelNote'), textAlign: TextAlign.center, style: ts(14, c: p2.dim, h: 1.6))),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () => Navigator.pop(c2, true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p2.bad, borderRadius: BorderRadius.circular(18)),
                  child: Text(app.L('fDel'), style: ts(15, w: FontWeight.w800, c: Colors.white)),
                ),
              ),
              LinkBtn(app.L('cancel'), inSheet: true, onTap: () => Navigator.pop(c2)),
            ]);
          });
          if (yes == true) {
            ex.delFolder(f.id);
            if (context.mounted) toast(context, app.L('fDeleted'));
          }
        }),
        LinkBtn(app.L('close'), inSheet: true, onTap: () => Navigator.pop(c)),
      ]);
    });
  }

  /// مشاركة المكان كنص: يوصل بالرسائل بدون إنترنت، ويلصق مباشرة في «أضف إحداثيات»
  static Future<void> sharePlace(Place p) async {
    final text = app.L('shareLink', [p.name, '${p.lat.toStringAsFixed(6)}, ${p.lon.toStringAsFixed(6)}', app.linkOf(p.lat, p.lon, p.name)]);
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      app.copy(text);
    }
  }

  @override
  State<FavView> createState() => _FavViewState();
}

class _FavViewState extends State<FavView> {
  String get catFilt => ex.catFilt;
  set catFilt(String v) => ex.catFilt = v;

  List<Place> _sorted() {
    final a = List<Place>.from(app.places);
    final pos = sense.pos;
    if (app.cfg.sort == 'near' && pos != null) {
      a.sort((x, y) => distance(pos.lat, pos.lon, x.lat, x.lon).compareTo(distance(pos.lat, pos.lon, y.lat, y.lon)));
    } else {
      final r = a.reversed.toList();
      r.sort((x, y) => (y.at ?? '').compareTo(x.at ?? ''));
      return r;
    }
    return a;
  }

  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final pos = sense.pos;
    final used = {for (final x in app.places) x.cat ?? 'pin'};
    if (ex.openF != null && !ex.folders.any((f) => f.id == ex.openF)) ex.openF = null;
    final openF = ex.openF;
    final ok = {for (final f in ex.folders) f.id};
    final list = _sorted()
        .where((x) => catFilt == 'all' || (x.cat ?? 'pin') == catFilt)
        .where((x) => openF != null ? x.f == openF : !(x.f != null && ok.contains(x.f)))
        .toList();
    Widget big(String e, String t, VoidCallback on, {bool primary = false}) => Expanded(
          child: GestureDetector(
            onTap: on,
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                gradient: primary ? LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: p.red ? [p.arr, p.arr2] : const [arrowHi, arrow]) : null,
                color: primary ? null : p.panel,
                border: Border.all(color: primary ? Colors.transparent : p.line),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [BoxShadow(color: primary ? p.arr.withValues(alpha: .3) : p.gsh, blurRadius: 14, offset: const Offset(0, 6))],
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(e, style: TextStyle(fontSize: 15, color: primary ? Colors.white : p.fg)),
                const SizedBox(width: 6),
                Text(t, style: ts(15, w: FontWeight.w700, c: primary ? (p.red ? const Color(0xFF1A0000) : Colors.white) : p.fg)),
              ]),
            ),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 14),
      Row(children: [
        big('⌖', app.L('saveHere'), () => FavView.openAdd(context, here: true), primary: true),
        const SizedBox(width: 8),
        big('＋', app.L('addCoord'), () => FavView.openAdd(context)),
      ]),
      if (used.length > 1) ...[
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _chip(p, app.L('catAll'), catFilt == 'all', () => setState(() => catFilt = 'all')),
            for (final c in app.cats.where((c) => used.contains(c[0]))) _chip(p, '${c[1]} ${app.catName(c)}', catFilt == c[0], () => setState(() => catFilt = c[0])),
          ]),
        ),
      ],
      const SizedBox(height: 10),
      Seg(
        expand: true,
        fontSize: 14,
        items: [('near', app.L('sortNear')), ('new', app.L('sortNew'))],
        value: app.cfg.sort,
        onChanged: (v) {
          app.cfg.sort = v;
          app.saveCfg();
        },
      ),
      const SizedBox(height: 10),
      if (openF != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            GestureDetector(
              onTap: () => setState(() => ex.openF = null),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(color: p.panel, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(12)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(app.en ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: 18, color: p.fg),
                  Text(app.L('fAll'), style: ts(13.5, w: FontWeight.w600, c: p.fg)),
                ]),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text('📁 ${ex.fName(openF)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(16, w: FontWeight.w700, c: p.fg))),
            GestureDetector(
              onTap: () => FavView.folderMenu(context, ex.folders.firstWhere((f) => f.id == openF)),
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.panel2, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(12)),
                child: Text('⋯', style: ts(18, w: FontWeight.w700, c: p.fg)),
              ),
            ),
          ]),
        ),
      if (openF == null) ...[
        for (final f in ex.folders)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: GestureDetector(
              onTap: () => setState(() => ex.openF = f.id),
              child: Glass(
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                child: Row(children: [
                  const Text('📁', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(f.name, style: ts(15, w: FontWeight.w700, c: p.fg)),
                      Text(app.L('fCount', [app.places.where((x) => x.f == f.id).length]), style: ts(12, c: p.dim)),
                    ]),
                  ),
                  Icon(app.en ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, size: 20, color: p.dim),
                ]),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () async {
              final n = await FavView.folderAsk(context);
              if (n == null) return;
              ex.addFolder(n);
              if (context.mounted) toast(context, app.L('fSaved'));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 11),
              alignment: Alignment.center,
              decoration: BoxDecoration(border: Border.all(color: p.line2), borderRadius: BorderRadius.circular(16)),
              child: Text('＋ ${app.L('fNew')}', style: ts(14, w: FontWeight.w600, c: p.dim)),
            ),
          ),
        ),
      ],
      if (app.places.isEmpty && openF == null)
        Padding(padding: const EdgeInsets.symmetric(vertical: 40), child: Text(app.L('empty'), textAlign: TextAlign.center, style: ts(15, c: p.dim, h: 1.8))),
      if (openF != null && list.isEmpty)
        Padding(padding: const EdgeInsets.symmetric(vertical: 30), child: Text(app.L('fEmpty'), textAlign: TextAlign.center, style: ts(14.5, c: p.dim, h: 1.8))),
      for (final pl in list) ...[
        Glass(
          radius: 18,
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FavView.openPlace(context, pl),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${app.catOf(pl.cat)[1]} ${pl.name}', style: ts(16, w: FontWeight.w700, c: p.fg)),
                  Text(app.fmtLL(pl.lat, pl.lon), textDirection: TextDirection.ltr, style: ts(12.5, c: p.dim, num: true)),
                  if (app.showAt(pl.at).isNotEmpty) Text(app.showAt(pl.at), style: ts(12, c: p.dim)),
                  if (pos != null)
                    Builder(builder: (_) {
                      final f = app.fmtDist(distance(pos.lat, pos.lon, pl.lat, pl.lon));
                      return Text('${f.$1} ${f.$2} · ${app.dirName(bearing(pos.lat, pos.lon, pl.lat, pl.lon))}', style: ts(12.5, w: FontWeight.w600, c: p.accent));
                    }),
                ]),
              ),
            ),
            GestureDetector(
              onTap: () {
                app.cur = pl.id;
                app.save();
                Shell.tab.value = 'home';
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: p.red ? [p.arr, p.arr2] : const [arrowHi, arrow]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(app.L('go'), style: ts(14, w: FontWeight.w700, c: p.red ? const Color(0xFF1A0000) : Colors.white)),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => FavView.openPlace(context, pl),
              child: Container(
                width: 38,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.panel2, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(12)),
                child: Text('⋯', style: ts(18, w: FontWeight.w700, c: p.fg)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 10),
      ],
    ]);
  }

  Widget _chip(P p, String t, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsetsDirectional.only(end: 6),
        child: GestureDetector(
          onTap: tap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: on ? p.arr : p.panel,
              border: Border.all(color: on ? p.arr : p.line),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(t, style: ts(13, w: FontWeight.w600, c: on ? (p.red ? const Color(0xFF1A0000) : Colors.white) : p.fg)),
          ),
        ),
      );
}

/// اختيار التصنيف (نفس buildCats)
class CatPicker extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;
  const CatPicker({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final c in app.cats)
        GestureDetector(
          onTap: () => onChanged(c[0]),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: value == c[0] ? p.arr.withValues(alpha: .14) : p.panel,
              border: Border.all(color: value == c[0] ? p.arr : p.line),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text('${c[1]} ${app.catName(c)}', style: ts(13, w: value == c[0] ? FontWeight.w700 : FontWeight.w500, c: p.fg)),
          ),
        ),
    ]);
  }
}
