// القمر الصغير في الرأس — نفس moonPath في الويب
import 'package:flutter/material.dart';

import '../astro.dart' as A;

class MoonMini extends StatelessWidget {
  final double size;
  const MoonMini({super.key, this.size = 48});
  @override
  Widget build(BuildContext context) {
    final il = A.moonIllumination(DateTime.now().toUtc());
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x73FFF0C8), blurRadius: 10, offset: Offset(0, 2))]),
      child: CustomPaint(painter: MoonPhasePainter(il.fraction, il.waxing)),
    );
  }
}

class MoonPhasePainter extends CustomPainter {
  final double k;
  final bool waxing;
  final Color dark;
  MoonPhasePainter(this.k, this.waxing, {this.dark = const Color(0xE02B3247)});
  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2 * (12 / 13);
    c.translate(s.width / 2, s.height / 2);
    c.drawCircle(Offset.zero, r, Paint()..color = dark);
    if (k < 0.02) return;
    final lit = Paint()
      ..shader = const RadialGradient(center: Alignment(-.2, -.24), radius: .7, colors: [Color(0xFFFBF6EA), Color(0xFFE9E1CF), Color(0xFFCFC6B2)], stops: [0, .7, 1])
          .createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    if (k > 0.98) {
      c.drawCircle(Offset.zero, r, lit);
      return;
    }
    final rx = (2 * k - 1).abs() * r;
    final path = Path()
      ..moveTo(0, -r)
      ..arcToPoint(Offset(0, r), radius: Radius.circular(r), clockwise: true)
      ..arcToPoint(Offset(0, -r), radius: Radius.elliptical(rx < .01 ? .01 : rx, r), clockwise: k > 0.5)
      ..close();
    if (!waxing) c.scale(-1, 1);
    c.drawPath(path, lit);
  }

  @override
  bool shouldRepaint(covariant MoonPhasePainter o) => o.k != k || o.waxing != waxing;
}
