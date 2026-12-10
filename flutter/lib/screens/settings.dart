// شاشة الإعدادات — نفس ترتيب الويب: مسافة الوصول، صيغة الإحداثيات، المظهر، توفير البطارية، الشمال الحقيقي، اللغة، سهم، التطبيق
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core.dart';
import '../icons.dart';
import '../remote.dart';
import '../sense.dart';
import '../theme.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  /// تقييم سهم في Google Play (تطبيق المتجر، وإذا ما وُجد صفحة المتجر في المتصفح)
  static Future<void> rate() async {
    const id = 'com.wamdarc.sahm';
    try {
      if (await launchUrl(Uri.parse('market://details?id=$id'), mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    await launchUrl(Uri.parse('https://play.google.com/store/apps/details?id=$id'), mode: LaunchMode.externalApplication);
  }

  static Future<void> share(BuildContext context) => SharePlus.instance.share(ShareParams(text: '${app.L('shareText')}\n$appUrl'));

  static void about(BuildContext context) {
    openSheet(context, (c) {
      final p = pal(c);
      final feats = (app.D['aboutF'] as List).map((e) => List<String>.from(e as List)).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Center(
          child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x403C3C50), blurRadius: 24, offset: Offset(0, 10))]),
            child: ClipRRect(borderRadius: BorderRadius.circular(20), child: Image.asset('assets/brand/icon.png', width: 84, height: 84)),
          ),
        ),
        const SizedBox(height: 12),
        Text('سهم | SAHM', textAlign: TextAlign.center, style: ts(21, w: FontWeight.w700, c: p.fg)),
        Text('v$appVersion', textAlign: TextAlign.center, style: ts(13, c: p.faint)),
        const SizedBox(height: 6),
        Text(app.L('tagline'), textAlign: TextAlign.center, style: ts(15, w: FontWeight.w700, c: p.accent)),
        Text(app.L('aboutSub'), textAlign: TextAlign.center, style: ts(13.5, c: p.dim)),
        const SizedBox(height: 6),
        for (final k in ['blurb', 'blurb2']) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Text(app.L(k), style: ts(14.5, c: p.fg, h: 1.85))),
        Container(
          margin: const EdgeInsets.only(top: 6, bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          decoration: BoxDecoration(color: p.night3, borderRadius: BorderRadius.circular(18)),
          child: Column(children: [
            for (var i = 0; i < feats.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(border: i == feats.length - 1 ? null : Border(bottom: BorderSide(color: p.sep))),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(feats[i][0], style: const TextStyle(fontSize: 20, height: 1.3)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(feats[i][1], style: ts(14.5, w: FontWeight.w700, c: p.fg)),
                      Text(feats[i][2], style: ts(13, c: p.dim, h: 1.6)),
                    ]),
                  ),
                ]),
              ),
          ]),
        ),
        Padding(padding: const EdgeInsets.only(top: 16), child: Text(app.L('byDev'), textAlign: TextAlign.center, style: ts(13, c: p.dim))),
        const WamdFooter(top: 8),
        const SizedBox(height: 10),
        LinkBtn(app.L('share'), primary: true, onTap: () => share(context)),
        LinkBtn(app.L('close'), inSheet: true, onTap: () => Navigator.pop(c)),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final s = app.cfg;
    void set(void Function() f) {
      f();
      app.saveCfg();
    }

    final pos = sense.pos;
    final dv = app.declAt(pos?.lat ?? 24.7, pos?.lon ?? 46.7);
    final chev = Icon(app.en ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, size: 20, color: p.dim);
    Widget block(String label, Widget seg, [String? hint]) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(label, style: ts(15, w: FontWeight.w700, c: p.fg)),
            const SizedBox(height: 10),
            seg,
            if (hint != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(hint, style: ts(12.5, c: p.dim, h: 1.6))),
          ]),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _Group(null, [
        block(app.L('arriveLbl'), Seg(expand: true, items: [for (final v in [2, 3, 5, 10]) ('$v', '$v ${app.L('m')}')], value: '${s.arrive}', onChanged: (v) => set(() => s.arrive = int.parse(v))),
            app.L('arriveHint')),
        block(app.L('fmtLbl'), Seg(expand: true, items: const [('dec', '24.886000'), ('dms', '24°53′09.6″N')], value: s.fmt, onChanged: (v) => set(() => s.fmt = v)), app.L('fmtHint')),
        block(app.L('themeLbl'), Seg(expand: true, items: [('light', app.L('light')), ('dark', app.L('dark')), ('red', app.L('red'))], value: s.theme, onChanged: (v) => set(() => s.theme = v)),
            app.L('redHint')),
        block(app.L('ecoLbl'), Seg(expand: true, items: [('on', app.L('on')), ('off', app.L('off'))], value: s.eco, onChanged: (v) => set(() => s.eco = v)), app.L('ecoHint')),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(app.L('northLbl'), style: ts(15, w: FontWeight.w700, c: p.fg))),
              Text('${dv >= 0 ? '+' : '−'}${dv.abs().toStringAsFixed(1)}°', textDirection: TextDirection.ltr, style: ts(14, c: p.dim, num: true)),
            ]),
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(app.L('northHint'), style: ts(12.5, c: p.dim, h: 1.6))),
          ]),
        ),
        block(app.L('langLbl'), Seg(expand: true, items: const [('ar', 'العربية'), ('en', 'English')], value: s.lang, onChanged: (v) => set(() => s.lang = v))),
      ]),
      _Group(app.L('appName'), [
        _Row(icon: setAbout, label: app.L('about'), trail: chev, onTap: () => about(context)),
        _Row(icon: setShare, label: app.L('share'), trail: chev, onTap: () => share(context)),
        _Row(icon: setRate, label: app.en ? 'Rate SAHM' : 'قيّم سهم', trail: chev, onTap: rate),
        _Row(
            icon: setContact,
            label: app.L('contact'),
            trail: chev,
            onTap: () => launchUrl(Uri(scheme: 'mailto', path: appMail, query: 'subject=${Uri.encodeComponent('${app.L('mailSubject')} v$appVersion')}'))),
        _Row(icon: setPrivacy, label: app.L('privacy'), trail: chev, onTap: () => launchUrl(Uri.parse('${appUrl}privacy.html${app.en ? '#en' : ''}'), mode: LaunchMode.inAppBrowserView)),
      ]),
      _Group(app.L('gApp'), [
        _Row(
          icon: setUpdate,
          label: app.L('updCheck'),
          trail: Row(mainAxisSize: MainAxisSize.min, children: [Text(appVersion, textDirection: TextDirection.ltr, style: ts(14, c: p.dim)), chev]),
          onTap: () => Remote.check(context, manual: true),
        ),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 8),
        child: Column(children: [
          Text('${app.L('appName')} — ${app.L('verLbl')} $appVersion', style: ts(16, w: FontWeight.w700, c: p.fg)),
          const WamdFooter(top: 14),
        ]),
      ),
    ]);
  }
}

class _Group extends StatelessWidget {
  final String? title;
  final List<Widget> rows;
  const _Group(this.title, this.rows);
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (title != null) Padding(padding: const EdgeInsets.fromLTRB(6, 0, 6, 7), child: Text(title!, style: ts(13, w: FontWeight.w600, c: p.dim))),
        Glass(
          radius: 22,
          padding: EdgeInsets.zero,
          shadow: [BoxShadow(color: p.gsh, blurRadius: 22, offset: const Offset(0, 8))],
          child: Column(children: [
            for (var i = 0; i < rows.length; i++)
              Container(decoration: BoxDecoration(border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: p.sep))), child: rows[i]),
          ]),
        ),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String? sub;
  final Widget? trail;
  final VoidCallback? onTap;
  final (int, int, String)? icon;
  const _Row({required this.label, this.sub, this.trail, this.onTap, this.icon});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(children: [
            if (icon != null)
              Container(
                width: 30,
                height: 30,
                margin: const EdgeInsetsDirectional.only(end: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(icon!.$1), Color(icon!.$2)])),
                child: svgIcon(icon!.$3, size: 17, color: Colors.white),
              ),
            Expanded(
              flex: 5,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: ts(15, c: p.fg)),
                if (sub != null) Padding(padding: const EdgeInsets.only(top: 1), child: Text(sub!, style: ts(12.5, c: p.dim, h: 1.5))),
              ]),
            ),
            const SizedBox(width: 12),
            if (trail != null) trail!,
          ]),
        ),
      ),
    );
  }
}

/// الفوتر: شعار ومض آرك 132px + WAMDARC.COM
class WamdFooter extends StatelessWidget {
  final double top;
  const WamdFooter({super.key, this.top = 14});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: GestureDetector(
        onTap: () => launchUrl(Uri.parse('https://wamdarc.com'), mode: LaunchMode.externalApplication),
        child: Column(children: [
          Image.asset(p.dark || p.red ? 'assets/brand/wamdarc-dark.png' : 'assets/brand/wamdarc-light.png', width: 132),
          const SizedBox(height: 3),
          Opacity(opacity: .8, child: Text('WAMDARC.COM', textDirection: TextDirection.ltr, style: ts(9.5, c: p.faint).copyWith(letterSpacing: 2.5))),
        ]),
      ),
    );
  }
}

