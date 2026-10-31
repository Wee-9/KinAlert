import 'package:flutter/material.dart';

import 'kin_theme.dart';

class KinBrand extends StatelessWidget {
  const KinBrand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const SizedBox(
        width: 29,
        height: 35,
        child: CustomPaint(painter: KinMark()),
      ),
      const SizedBox(width: 7),
      Text.rich(
        const TextSpan(
          children: [
            TextSpan(
              text: 'Kin',
              style: TextStyle(color: KinColors.ink),
            ),
            TextSpan(
              text: 'Alert',
              style: TextStyle(color: KinColors.red),
            ),
          ],
        ),
        style: const TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w900,
          letterSpacing: -.9,
        ),
        semanticsLabel: 'KinAlert',
        textScaler: TextScaler.noScaling,
      ),
    ],
  );
}

class KinMark extends CustomPainter {
  const KinMark();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 40, size.height / 48);
    final paint = Paint()
      ..color = KinColors.red
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(20, 45)
        ..cubicTo(14, 35, 3, 27, 3, 19)
        ..cubicTo(3, -2, 37, -2, 37, 19)
        ..cubicTo(37, 27, 26, 35, 20, 45),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(8, 21)
        ..lineTo(14, 21)
        ..lineTo(17, 14)
        ..lineTo(21, 29)
        ..lineTo(25, 19)
        ..lineTo(29, 21)
        ..lineTo(33, 21),
      paint..strokeWidth = 2.4,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class KinCard extends StatelessWidget {
  const KinCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = 18,
  });
  final Widget child;
  final Color color;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 14),
    padding: EdgeInsets.all(padding),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: color == Colors.white ? KinColors.line : color),
    ),
    child: child,
  );
}

class KinNotice extends StatelessWidget {
  const KinNotice(
    this.text, {
    super.key,
    this.icon = Icons.info_outline,
    this.color = KinColors.muted,
    this.background = const Color(0xfff2f4f7),
  });
  final String text;
  final IconData icon;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(13),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(13),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: color, fontSize: 14, height: 1.5),
          ),
        ),
      ],
    ),
  );
}

class KinAvatar extends StatelessWidget {
  const KinAvatar(this.name, {super.key, this.index = 0, this.radius = 23});
  final String name;
  final int index;
  final double radius;
  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xffffc9ce),
      Color(0xffcdddff),
      Color(0xffffdac6),
      Color(0xffe1d3ff),
      Color(0xffd4eee1),
    ];
    return CircleAvatar(
      radius: radius,
      backgroundColor: colors[index % colors.length],
      child: Text(
        name.trim().isEmpty ? '?' : name.trim().characters.first,
        style: TextStyle(
          color: KinColors.ink,
          fontSize: radius * .8,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class KinPill extends StatelessWidget {
  const KinPill(
    this.text, {
    super.key,
    this.color = KinColors.red,
    this.background = KinColors.blush,
  });
  final String text;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
    ),
  );
}

class KinStep extends StatelessWidget {
  const KinStep({
    super.key,
    required this.title,
    required this.detail,
    this.complete = false,
    this.last = false,
  });
  final String title, detail;
  final bool complete, last;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 30,
          child: Column(
            children: [
              Icon(
                complete ? Icons.check_circle : Icons.radio_button_unchecked,
                color: complete ? KinColors.green : KinColors.muted,
                size: 25,
              ),
              if (!last)
                Expanded(child: Container(width: 2, color: KinColors.line)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 23),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: const TextStyle(fontSize: 13, color: KinColors.muted),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
