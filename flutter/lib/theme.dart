// سهم | SAHM — الألوان والخلفية والعناصر المشتركة (نفس متغيرات CSS في الويب)
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'core.dart';

const arrow = Color(0xFFF5841F), arrow2 = Color(0xFFD4610B), arrowHi = Color(0xFFFF9D45);

/// لوحة الألوان — فاتح (سماء ضبابية تذوب في الرمل) وداكن (ليل)
class P {
  final bool dark;
  /// الأحمر: وضع الليل اللي يحافظ على تعوّد عينك على الظلام (نفس data-theme="red" في الويب)
  final bool red;
  const P(this.dark, {this.red = false});
  Color get arr => red ? const Color(0xFFFF3B2A) : arrow;
  Color get arr2 => red ? const Color(0xFFB8231A) : arrow2;
  Color get bad => red ? const Color(0xFFFF2B1C) : dark ? const Color(0xFFFF8574) : const Color(0xFFC4473A);
  Color get ok => red ? const Color(0xFFFF7A4A) : dark ? const Color(0xFFFFB45F) : const Color(0xFFB8640A);
  Color get sky1 => red ? const Color(0xFF0B0202) : dark ? const Color(0xFF0C1424) : const Color(0xFF7FA6C6);
  Color get sky2 => red ? const Color(0xFF140404) : dark ? const Color(0xFF1B2740) : const Color(0xFFB9CDDB);
  Color get haze => red ? const Color(0xFF170505) : dark ? const Color(0xFF2A3247) : const Color(0xFFE9DFD3);
  Color get sand => red ? const Color(0xFF0B0202) : dark ? const Color(0xFF151B2A) : const Color(0xFFF4EDE4);
  Color get sand2 => red ? const Color(0xFF0B0202) : dark ? const Color(0xFF121827) : const Color(0xFFEFE6DA);
  List<Color> get ridges => red ? const [Color(0xFF200808), Color(0xFF1A0606), Color(0xFF150505), Color(0xFF110404)] : dark
      ? const [Color(0xFF2A3550), Color(0xFF232C43), Color(0xFF1D2539), Color(0xFF181F31)]
      : const [Color(0xFFC9CFD6), Color(0xFFD8D6D2), Color(0xFFE4DCD2), Color(0xFFECE3D8)];
  Color get panel => red ? const Color(0xFF170505) : dark ? const Color(0x14FFFFFF) : const Color(0xA8FFFFFF);
  Color get panel2 => red ? const Color(0xFF200808) : dark ? const Color(0x0DFFFFFF) : const Color(0x80FFFFFF);
  Color get line => red ? const Color(0xFF3A0F0C) : dark ? const Color(0x1FFFFFFF) : const Color(0xCCFFFFFF);
  Color get line2 => red ? const Color(0xFF3A0F0C) : dark ? const Color(0x29FFFFFF) : const Color(0x243C4048);
  Color get sep => red ? const Color(0xFF2A0A08) : dark ? const Color(0x17FFFFFF) : const Color(0x29786E64);
  Color get fg => red ? const Color(0xFFFF6A55) : dark ? const Color(0xFFEEF1F6) : const Color(0xFF22262E);
  Color get dim => red ? const Color(0xFFA8392C) : dark ? const Color(0xFF97A0B3) : const Color(0xFF737882);
  Color get faint => red ? const Color(0xFF7A2219) : dark ? const Color(0xFF69728A) : const Color(0xFFA1A4AB);
  Color get gsh => dark ? const Color(0x59000000) : const Color(0x1F50463C);
  Color get accent => red ? const Color(0xFFFF3B2A) : dark ? const Color(0xFFFFA55A) : const Color(0xFFC9590A);
  Color get good => red ? const Color(0xFFFF8C6B) : dark ? const Color(0xFF4FD39A) : const Color(0xFF2F9A68);
  Color get sheet => red ? const Color(0xFF170505) : dark ? const Color(0xFF1A2133) : const Color(0xFFFBF8F4);
  Color get night3 => dark ? const Color(0x12FFFFFF) : const Color(0x143C4048);
  Color get moonLit => red ? const Color(0xFFFF6A55) : dark ? const Color(0xFFECE6D6) : const Color(0xFFF1E8D6);
  Color get moonDark => red ? const Color(0xFF200808) : dark ? const Color(0xFF2B3550) : const Color(0xFFCFD4DC);
  Color get tabBg => red ? const Color(0xF2170505) : dark ? const Color(0xE61A2133) : const Color(0xD1FFFFFF);
  Color ink(double a) => fg.withValues(alpha: a);
}

P pal(BuildContext c) => P(Theme.of(c).brightness == Brightness.dark, red: app.cfg.theme == 'red');

const plex = 'Plex';
TextStyle ts(double size, {FontWeight w = FontWeight.w400, Color? c, double? h, bool num = false}) =>
    TextStyle(fontFamily: plex, fontSize: size, fontWeight: w, color: c, height: h, fontFeatures: num ? const [ui.FontFeature.tabularFigures()] : null);

/// الخلفية: سماء ← ضباب ← رمل، مع تلال باهتة ونجوم في الليل
class SkyBg extends StatelessWidget {
  const SkyBg({super.key});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(painter: _BgPainter(p)),
      ),
    );
  }
}

class _BgPainter extends CustomPainter {
  final P p;
  _BgPainter(this.p);
  static final _paths = [
    'M0 120 L40 92 L70 104 L120 70 L160 96 L200 78 L250 104 L300 66 L350 92 L400 80 V260 H0Z',
    'M0 110 C40 96 70 70 110 84 S180 112 220 92 S300 70 340 88 S380 100 400 92 V260 H0Z',
    'M0 96 C60 80 100 104 160 92 S260 72 320 90 S380 98 400 90 V260 H0Z',
    'M0 90 C80 74 140 96 220 86 S340 74 400 84 V260 H0Z',
  ];
  static const _tops = [.20, .27, .34, .42], _op = [.55, .7, .8, .9];
  static const _stars = [[.12, .20], [.30, .08], [.52, .16], [.70, .30], [.88, .12], [.08, .44], [.40, .36], [.62, .06], [.80, .42], [.22, .30]];
  @override
  void paint(Canvas c, Size s) {
    final r = Offset.zero & s;
    c.drawRect(
        r,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.sky1, p.sky2, p.haze, p.sand, p.sand2], stops: const [0, .22, .44, .68, 1])
              .createShader(r));
    if (p.dark) {
      final st = Paint()..color = const Color(0xB3FFFFFF);
      for (final x in _stars) {
        c.drawCircle(Offset(x[0] * s.width, x[1] * s.height * .38), 1.1, st);
      }
    }
    for (var i = 0; i < 4; i++) {
      final path = parseSvg(_paths[i]);
      c.save();
      c.translate(0, s.height * _tops[i]);
      c.scale(s.width / 400, s.height * .30 / 260);
      c.drawPath(path, Paint()..color = p.ridges[i].withValues(alpha: _op[i]));
      c.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _BgPainter o) => o.p.dark != p.dark || o.p.red != p.red;
}

/// محوّل مسارات SVG البسيطة (M L C S V H Z) — يكفي لتلال الخلفية
Path parseSvg(String d) {
  final path = Path();
  final tok = RegExp(r'[MLCSVHZ]|-?\d*\.?\d+').allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  String cmd = 'M';
  double x = 0, y = 0, lcx = 0, lcy = 0;
  double n() => double.parse(tok[i++]);
  while (i < tok.length) {
    if (RegExp(r'[A-Z]').hasMatch(tok[i])) cmd = tok[i++];
    switch (cmd) {
      case 'M':
        x = n();
        y = n();
        path.moveTo(x, y);
        cmd = 'L';
      case 'L':
        x = n();
        y = n();
        path.lineTo(x, y);
      case 'C':
        final x1 = n(), y1 = n(), x2 = n(), y2 = n();
        x = n();
        y = n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
      case 'S':
        final x1 = 2 * x - lcx, y1 = 2 * y - lcy, x2 = n(), y2 = n();
        x = n();
        y = n();
        path.cubicTo(x1, y1, x2, y2, x, y);
        lcx = x2;
        lcy = y2;
      case 'V':
        y = n();
        path.lineTo(x, y);
      case 'H':
        x = n();
        path.lineTo(x, y);
      case 'Z':
        path.close();
      default:
        i++;
    }
  }
  return path;
}

/// لوح زجاجي (نفس .gl / .panel)
class Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Gradient? gradient;
  final Border? border;
  final List<BoxShadow>? shadow;
  const Glass({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.radius = 24, this.color, this.gradient, this.border, this.shadow});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return Container(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(radius), boxShadow: shadow ?? [BoxShadow(color: p.gsh, blurRadius: 28, offset: const Offset(0, 10))]),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: gradient == null ? (color ?? p.panel) : null,
              gradient: gradient,
              borderRadius: BorderRadius.circular(radius),
              border: border ?? Border.all(color: p.line),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// أيقونة SVG بلون النص الحالي (currentColor)
Widget svgIcon(String svg, {double size = 22, Color? color}) =>
    SvgPicture.string(svg, width: size, height: size, theme: SvgTheme(currentColor: color ?? const Color(0xFF737882)));

/// زر عريض (.link-btn)
class LinkBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final Widget? icon;
  final bool inSheet;
  const LinkBtn(this.label, {super.key, this.onTap, this.primary = false, this.icon, this.inSheet = false});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: primary ? LinearGradient(colors: const [Color(0xFFF08B2C), Color(0xFFFEAE47)], begin: rtl ? Alignment.centerRight : Alignment.centerLeft, end: rtl ? Alignment.centerLeft : Alignment.centerRight) : null,
            color: primary ? null : (inSheet ? p.night3 : p.panel),
            border: primary || inSheet ? null : Border.all(color: p.line),
            boxShadow: primary ? const [BoxShadow(color: Color(0x4DF08B2C), blurRadius: 22, offset: Offset(0, 10))] : (inSheet ? null : [BoxShadow(color: p.gsh, blurRadius: 16, offset: const Offset(0, 6))]),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (icon != null) ...[icon!, const SizedBox(width: 8)],
            Flexible(child: Text(label, textAlign: TextAlign.center, style: ts(15, w: primary ? FontWeight.w800 : FontWeight.w600, c: primary ? Colors.white : p.fg))),
          ]),
        ),
      ),
    );
  }
}

/// مبدّل الخيارات (.seg)
class Seg extends StatelessWidget {
  final List<(String, String)> items; // (القيمة، النص)
  final String value;
  final ValueChanged<String> onChanged;
  final bool expand;
  final double fontSize;
  const Seg({super.key, required this.items, required this.value, required this.onChanged, this.expand = false, this.fontSize = 13.5});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    Widget b((String, String) it) {
      final on = it.$1 == value;
      final w = GestureDetector(
        onTap: () => onChanged(it.$1),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: expand ? 4 : 11, vertical: expand ? 9 : 6),
          decoration: BoxDecoration(
            color: on ? arrow : null,
            borderRadius: BorderRadius.circular(expand ? 12 : 9),
            boxShadow: on ? const [BoxShadow(color: Color(0x4DF5841F), blurRadius: 8, offset: Offset(0, 3))] : null,
          ),
          child: Text(it.$2, style: ts(fontSize, w: on ? FontWeight.w700 : FontWeight.w400, c: on ? Colors.white : p.dim)),
        ),
      );
      return expand ? Expanded(child: w) : w;
    }

    return Container(
      padding: EdgeInsets.all(expand ? 4 : 3),
      decoration: BoxDecoration(color: p.panel2, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(expand ? 16 : 12)),
      child: Row(mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min, children: [for (final it in items) b(it)]),
    );
  }
}

/// رسالة قصيرة أسفل الشاشة (.toast)
void toast(BuildContext context, String msg) {
  final p = pal(context);
  final o = Overlay.of(context);
  late OverlayEntry e;
  e = OverlayEntry(
    builder: (_) => Positioned(
      left: 20,
      right: 20,
      bottom: MediaQuery.of(context).padding.bottom + 96,
      child: IgnorePointer(
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(color: p.fg, borderRadius: BorderRadius.circular(999), boxShadow: const [BoxShadow(color: Color(0x2E000000), blurRadius: 20, offset: Offset(0, 8))]),
              child: Text(msg, textAlign: TextAlign.center, textDirection: app.en ? TextDirection.ltr : TextDirection.rtl, style: ts(14, c: p.dark ? const Color(0xFF121827) : Colors.white)),
            ),
          ),
        ),
      ),
    ),
  );
  o.insert(e);
  Future.delayed(const Duration(milliseconds: 2800), () {
    if (e.mounted) e.remove();
  });
}

/// نافذة سفلية (.sheet)
Future<T?> openSheet<T>(BuildContext context, Widget Function(BuildContext) builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: pal(context).dark ? const Color(0x8C000000) : const Color(0x593A322A),
    builder: (c) {
      final p = pal(c);
      return ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * .88, maxWidth: 480),
        child: Container(
          decoration: BoxDecoration(color: p.sheet, borderRadius: const BorderRadius.vertical(top: Radius.circular(28)), border: Border.all(color: p.line)),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(18, 10, 18, MediaQuery.of(c).padding.bottom + 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              Center(child: Container(width: 40, height: 5, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.line2, borderRadius: BorderRadius.circular(5)))),
              builder(c),
            ]),
          ),
        ),
      );
    },
  );
}

Widget sheetTitle(BuildContext c, String t, [String? sub]) {
  final p = pal(c);
  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(t, style: ts(21, w: FontWeight.w700, c: p.fg)),
    if (sub != null) Padding(padding: const EdgeInsets.only(top: 6, bottom: 6), child: Text(sub, style: ts(14, c: p.dim, h: 1.6))),
  ]);
}

/// صف معلومات (.rows)
class Rows extends StatelessWidget {
  final List<(String, String)> rows;
  const Rows(this.rows, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = pal(context);
    return Column(children: [
      for (var i = 0; i < rows.length; i++)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(border: i == rows.length - 1 ? null : Border(bottom: BorderSide(color: p.sep))),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(rows[i].$1, style: ts(14, c: p.dim)),
            const SizedBox(width: 16),
            Expanded(child: Text(rows[i].$2, textAlign: TextAlign.end, style: ts(15, w: FontWeight.w600, c: p.fg))),
          ]),
        ),
    ]);
  }
}
