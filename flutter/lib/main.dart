// سهم | SAHM — التطبيق الأصلي (Flutter): نفس فكرة وتصميم نسخة الويب sahm.wamdarc.com
import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'core.dart';
import 'icons.dart';
import 'remote.dart';
import 'screens/fav.dart';
import 'screens/home.dart';
import 'screens/moon_mini.dart';
import 'screens/settings.dart';
import 'screens/tools.dart';
import 'extra.dart';
import 'sense.dart';
import 'theme.dart';
import 'wamd_stats.dart';

const demo = bool.fromEnvironment('DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await app.init();
  ex.init();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // أزرار الجوال تحت (رجوع/الرئيسية/القائمة) مخفية، وشريط الساعة فوق ظاهر
  hideNavBar();
  // إذا سحب من تحت وطلعت الأزرار، نخفيها بعد ٣ ثواني
  SystemChrome.setSystemUIChangeCallback((_) async {
    if (DateTime.now().millisecondsSinceEpoch - _navHidAt < 1500) return;
    _navT?.cancel();
    _navT = Timer(const Duration(seconds: 3), hideNavBar);
  });
  if (!demo) WamdStats.start('sahm');
  runApp(const SahmApp());
}

class SahmApp extends StatelessWidget {
  const SahmApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: app,
      builder: (_, __) {
        final dark = app.cfg.theme != 'light';
        final b = dark ? Brightness.dark : Brightness.light;
        final th = ThemeData(
          brightness: b,
          fontFamily: plex,
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: arrow, brightness: b),
          scaffoldBackgroundColor: P(dark, red: app.cfg.theme == 'red').sand2,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
        );
        return MaterialApp(
          title: 'سهم | SAHM',
          debugShowCheckedModeBanner: false,
          theme: th,
          locale: Locale(app.en ? 'en' : 'ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
          builder: (c, child) {
            final mq = MediaQuery.of(c);
            // الخطوط بنفس مقاسات الويب (px = dp)، نتجاهل تكبير خط الجوال، ونصغّر شوي على الجوالات الضيقة جداً
            final sys = mq.textScaler.scale(1).clamp(.85, 1.0);
            final fit = mq.size.width < 360 ? .92 : 1.0;
            // التابلت: المحتوى في عمود بعرض مريح في النص (مثل نسخة الويب)
            const maxW = 600.0;
            final wide = mq.size.width > maxW + 40;
            Widget w = MediaQuery(data: mq.copyWith(textScaler: TextScaler.linear(sys * fit), size: wide ? Size(maxW, mq.size.height) : mq.size), child: child!);
            if (wide) {
              final p = P(dark, red: app.cfg.theme == 'red');
              w = DecoratedBox(
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.sky1, p.sky2, p.haze, p.sand, p.sand2], stops: const [0, .22, .44, .68, 1])),
                child: Center(child: SizedBox(width: maxW, child: ClipRect(child: w))),
              );
            }
            return w;
          },
          home: const Shell(),
        );
      },
    );
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  static final tab = ValueNotifier<String>('home');
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  final _scroll = ScrollController();
  static const _tabs = ['home', 'fav', 'qibla', 'set'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Shell.tab.addListener(_onTab);
    sense.addListener(_onSense);
    ex.addListener(_onEx);
    Nav.goHome = () => Shell.tab.value = 'home';
    _links();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await sense.start();
      _wake();
      if (!mounted) return;
      _afterUpdateToast();
      Remote.check(context);
      if (demo) _demoTour();
    });
  }

  void _onEx() {
    if (mounted) setState(() {});
  }

  // رابط سهم فتح التطبيق: نعرض «وصلك مكان» (نفس showLink)
  StreamSubscription<Uri>? _linkSub;
  Future<void> _links() async {
    final al = AppLinks();
    void open(Uri u) {
      final l = app.parseLink(u.toString());
      if (l == null || !mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Tools.link(context, LL(l.lat, l.lon, name: (l.name ?? '').isEmpty ? null : l.name));
      });
    }

    try {
      final first = await al.getInitialLink();
      if (first != null) open(first);
    } catch (_) {}
    _linkSub = al.uriLinkStream.listen(open, onError: (_) {});
  }

  int _lastSec = -1;
  void _onSense() {
    // الشاشة تتحدّث مع البوصلة (الرئيسية والقبلة)، والباقي كل ثانية
    final t = Shell.tab.value;
    final s = DateTime.now().second;
    if (t == 'home' || t == 'qibla' || s != _lastSec) {
      _lastSec = s;
      if (mounted) setState(() {});
    }
  }

  /// الشاشة تبقى شغالة وقت التوجيه — إلا مع «توفير البطارية»
  void _wake() {
    try {
      WakelockPlus.toggle(enable: app.cfg.eco != 'on');
    } catch (_) {}
  }

  void _afterUpdateToast() {
    final prev = app.getStr('sahm-ver');
    if (prev != null && prev != appVersion) toast(context, '${app.L('verLbl')} $appVersion ✓');
    app.setStr('sahm-ver', appVersion);
  }

  /// جولة العرض: يتنقّل بين الشاشات ويكتب اسم كل لقطة في السجل
  Future<void> _demoTour() async {
    Future<void> shot(String n, [int wait = 2200]) async {
      await Future.delayed(Duration(milliseconds: wait));
      debugPrint('SAHMSHOT $n');
      await Future.delayed(const Duration(milliseconds: 3500));
    }

    // ينتظر أول قراءة GPS عشان اللقطة الأولى تطلع كاملة
    for (var k = 0; k < 40 && sense.pos == null; k++) {
      await Future.delayed(const Duration(milliseconds: 500));
    }
    await Future.delayed(const Duration(seconds: 2));
    if (app.places.isEmpty) {
      app.addPlace(app.en ? 'Home' : 'البيت', 24.75, 46.70, cat: 'home');
      app.addPlace(app.en ? 'Camp' : 'المخيم', 24.9, 46.4, cat: 'camp');
    }
    for (final th in ['light', 'dark', 'red']) {
      app.cfg.theme = th;
      app.saveCfg();
      for (final t in _tabs) {
        if (th == 'red' && t != 'home') continue;
        Shell.tab.value = t;
        await shot('$t-$th');
        if (th == 'light' && (t == 'set' || t == 'home')) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent);
          await shot('$t-$th-2');
        }
      }
    }
    app.cfg.theme = 'light';
    app.saveCfg();
    app.cur = app.places.first.id;
    app.save();
    Shell.tab.value = 'home';
    await shot('nav-light');
    app.cur = null;
    app.save();
    Shell.tab.value = 'fav';
    await Future.delayed(const Duration(seconds: 1));
    if (mounted) FavView.openAdd(context);
    await shot('add');
    // المرحلة الثانية: المجلد، المخيم، المسار، النوافذ
    void close() {
      if (mounted) Navigator.of(context).popUntil((r) => r is! ModalBottomSheetRoute);
    }

    close();
    if (ex.folders.isEmpty) ex.addFolder(app.en ? 'Trips' : 'كشتات');
    await shot('fav-folder');
    final pos = sense.pos;
    if (pos != null) {
      ex.setPt('camp', LL(pos.lat + .004, pos.lon - .006, at: app.stamp()));
      final t0 = DateTime.now().millisecondsSinceEpoch - 40 * 60000;
      ex.trk = [for (var i = 0; i < 60; i++) LL(pos.lat + i * .00012, pos.lon + (i < 30 ? i : 60 - i) * .0001 + (i % 7) * .00002, t: t0 + i * 40000)];
      ex.trkT0 = t0;
      ex.trkT1 = t0 + 59 * 40000;
      ex.area = [LL(pos.lat, pos.lon), LL(pos.lat + .0009, pos.lon + .0002), LL(pos.lat + .0011, pos.lon + .0013), LL(pos.lat + .0001, pos.lon + .0011)];
      ex.ping();
    }
    Shell.tab.value = 'home';
    await shot('home-camp');
    for (final w in <(String, Future<void> Function(BuildContext))>[
      ('track', Tools.track),
      ('area', Tools.area),
      ('sos', Tools.sos),
      ('stars', Tools.stars),
      ('year', Tools.year),
      ('moon', Tools.moon),
      ('camp', (c) => Tools.pt(c, 'camp')),
    ]) {
      if (!mounted) break;
      w.$2(context);
      await shot('sh-${w.$1}');
      close();
      await Future.delayed(const Duration(milliseconds: 500));
    }
    app.cur = '__star:jadi';
    app.save();
    await shot('nav-star');
    app.cur = null;
    app.save();
    debugPrint('SAHMSHOT done');
  }

  void _onTab() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      hideNavBar();
      _wake();
      if (sense.pos == null) sense.startGps(ask: false);
      setState(() {});
    }
  }

  @override
  void dispose() {
    Shell.tab.removeListener(_onTab);
    ex.removeListener(_onEx);
    _linkSub?.cancel();
    sense.removeListener(_onSense);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<bool> _confirmExit() async {
    final p = pal(context);
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: p.sheet,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(app.en ? 'Leave SAHM?' : 'تطلع من سهم؟', textAlign: TextAlign.center, style: ts(19, w: FontWeight.w700, c: p.fg)),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(app.en ? 'Stay' : 'لا، أبقى', style: ts(15, c: p.dim))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(app.en ? 'Exit' : 'اطلع', style: ts(15, w: FontWeight.w700, c: p.arr))),
        ],
      ),
    );
    return r == true;
  }

  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final t = Shell.tab.value;
    final mq = MediaQuery.of(context);
    final barBottom = mq.padding.bottom > 28 ? mq.padding.bottom - 14 : 14.0;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: p.dark ? Brightness.light : Brightness.dark,
    ));
    // الشاشات تتحدّث مع كل قراءة من الـ GPS والبوصلة (بدون const عشان تنبني من جديد)
    final Widget view = t == 'set'
        ? const SettingsView()
        : ListenableBuilder(
            listenable: sense,
            // ignore: prefer_const_constructors
            builder: (_, __) => switch (t) { 'fav' => FavView(), 'qibla' => HomeView(qibla: true), _ => HomeView() },
          );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) async {
        if (did) return;
        if (t == 'home' && app.cur != null) {
          app.cur = null;
          app.save();
          return;
        }
        if (t == 'fav' && ex.openF != null) {
          ex.openF = null;
          ex.ping();
          return;
        }
        if (t != 'home') {
          Shell.tab.value = 'home';
          return;
        }
        if (await _confirmExit()) SystemNavigator.pop();
      },
      child: Directionality(
        textDirection: app.en ? TextDirection.ltr : TextDirection.rtl,
        child: Scaffold(
          extendBody: true,
          body: Stack(children: [
            const SkyBg(),
            Positioned.fill(
              child: SingleChildScrollView(
                controller: _scroll,
                physics: const ClampingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(14, mq.padding.top + 10, 14, barBottom + 68 + 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _Header(tab: t),
                      const SizedBox(height: 12),
                      // ignore: prefer_const_constructors
                      ListenableBuilder(listenable: sense, builder: (_, __) => _Chips()),
                      KeyedSubtree(key: ValueKey(t), child: view),
                    ]),
                  ),
                ),
              ),
            ),
            // أعلى الشاشة عند الساعة بلون السماء (لا يمر المحتوى تحت الساعة)
            Positioned(top: 0, left: 0, right: 0, height: mq.padding.top, child: Container(color: p.sky1)),
            Positioned(left: 0, right: 0, bottom: barBottom, child: Center(child: _TabBar(current: t))),
          ]),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String tab;
  const _Header({required this.tab});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final title = tab == 'home' ? app.L('heroTag') : app.L(const {'set': 'tabSet', 'qibla': 'tabQibla', 'fav': 'tabFav'}[tab]!);
    final now = DateTime.now();
    return Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset('assets/brand/logo.png', height: 30, color: p.red ? p.fg : Colors.white, colorBlendMode: BlendMode.srcIn),
          const SizedBox(width: 6),
          svgIcon(ic_brand, size: 22, color: p.arr),
        ]),
        const SizedBox(height: 3),
        Text(title, style: ts(12.5, w: FontWeight.w500, c: p.red ? p.dim : Colors.white.withValues(alpha: .92))),
      ]),
      const Spacer(),
      (Row(children: [
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(app.hijriShort(now), style: ts(13, w: FontWeight.w700, c: p.red ? p.fg : Colors.white, h: 1.35)),
          Text(app.hijriYear(now), style: ts(11, c: (p.red ? p.fg : Colors.white).withValues(alpha: .8), h: 1.3)),
        ]),
        const SizedBox(width: 8),
        Opacity(opacity: p.red ? .7 : 1, child: const MoonMini(size: 46)),
      ])).wrapTap(() => Tools.moon(context)),
    ]);
  }
}

/// شريحتا GPS والبوصلة (نفس .chips في الويب)
class _Chips extends StatelessWidget {
  const _Chips();
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    Color col(String c) => switch (c) { 'good' => p.red ? p.good : const Color(0xFF2F9A68), 'ok' => p.ok, 'bad' => p.bad, _ => p.dim };
    Widget chip((int, String, String) q, String acc) {
      final c = col(q.$3);
      return Expanded(
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: p.red ? p.panel : p.dark ? const Color(0x14FFFFFF) : const Color(0x4DFFFFFF),
            border: Border.all(color: p.red ? p.line : p.dark ? const Color(0x2EFFFFFF) : const Color(0x8CFFFFFF)),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (var i = 0; i < 4; i++)
                Container(
                  width: 3,
                  height: [4.0, 6.0, 9.0, 12.0][i],
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(color: i < q.$1 ? c : p.line2, borderRadius: BorderRadius.circular(2)),
                ),
            ]),
            const SizedBox(width: 6),
            Flexible(child: Text(app.L(q.$2), maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(12.5, w: FontWeight.w700, c: c))),
            if (acc.isNotEmpty) ...[
              const SizedBox(width: 5),
              Text(acc, textDirection: TextDirection.ltr, style: ts(11.5, c: p.dark || p.red ? p.dim : const Color(0xFF3A4252), num: true)),
            ],
          ]),
        ),
      );
    }

    final pos = sense.pos;
    return Row(children: [
      chip(sense.gpsQ(), pos == null ? '' : '±${pos.acc.round()} m'),
      const SizedBox(width: 8),
      chip(sense.compassQ(), ''),
    ]);
  }
}

/// الشريط السفلي العائم — نفس مقاسات ومض آرك (ارتفاع 68، أزرار 54، حواف 26)
class _TabBar extends StatelessWidget {
  final String current;
  const _TabBar({required this.current});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final w = MediaQuery.of(context).size.width - 28;
    const items = [('home', tab_home, 'tabHome'), ('fav', tab_fav, 'tabFav'), ('qibla', tab_qibla, 'tabQibla'), ('set', tab_set, 'tabSet')];
    final off = p.red ? p.dim : (p.dark ? const Color(0xFF9AA3B5) : const Color(0xFF7A8291));
    return Glass(
      radius: 26,
      padding: const EdgeInsets.all(6),
      color: p.tabBg,
      border: Border.all(color: p.dark ? const Color(0x17FFFFFF) : const Color(0x14141E32)),
      shadow: [BoxShadow(color: p.dark ? const Color(0x73000000) : p.gsh, blurRadius: 30, offset: const Offset(0, 10))],
      child: SizedBox(
        width: w > 452 ? 440 : w - 12,
        height: 54,
        child: Row(children: [
          for (final it in items)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Shell.tab.value = it.$1;
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: it.$1 == current
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: p.red ? [p.arr, p.arr2] : const [arrowHi, arrow]),
                          boxShadow: [BoxShadow(color: p.arr.withValues(alpha: .35), blurRadius: 14, offset: const Offset(0, 6))],
                        )
                      : null,
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    svgIcon(it.$2, size: 21, color: it.$1 == current ? (p.red ? const Color(0xFF1A0000) : Colors.white) : off),
                    const SizedBox(height: 3),
                    Text(app.L(it.$3),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(11, w: it.$1 == current ? FontWeight.w700 : FontWeight.w500, c: it.$1 == current ? (p.red ? const Color(0xFF1A0000) : Colors.white) : off)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/* أزرار النظام تحت (رجوع/الرئيسية/القائمة) مخفية، وشريط الساعة فوق ظاهر */
Timer? _navT;
int _navHidAt = 0;
void hideNavBar() {
  _navHidAt = DateTime.now().millisecondsSinceEpoch;
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: [SystemUiOverlay.top]);
}

extension _Tap on Widget {
  Widget wrapTap(VoidCallback f) => GestureDetector(behavior: HitTestBehavior.opaque, onTap: f, child: this);
}
