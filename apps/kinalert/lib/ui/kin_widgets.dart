import 'package:flutter/material.dart';

import 'kin_theme.dart';

class KinBrand extends StatelessWidget {
  const KinBrand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.asset(
          'assets/brand/app-icon.png',
          width: 36,
          height: 36,
          excludeFromSemantics: true,
        ),
      ),
      const SizedBox(width: 9),
      Text.rich(
        const TextSpan(
          children: [
            TextSpan(
              text: 'Kind',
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
          fontWeight: FontWeight.w800,
          letterSpacing: -.8,
        ),
        semanticsLabel: 'KindAlert',
        textScaler: TextScaler.noScaling,
      ),
    ],
  );
}

class KinCard extends StatelessWidget {
  const KinCard({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.padding = 20,
  });
  final Widget child;
  final Color color;
  final double padding;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
      boxShadow: color == Colors.white
          ? [
              BoxShadow(
                color: KinColors.ink.withValues(alpha: .025),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ]
          : null,
    ),
    child: Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: color == Colors.white ? KinColors.line : color),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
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
    padding: const EdgeInsets.all(14),
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: color.withValues(alpha: .08)),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 13,
              height: 1.6,
              fontWeight: FontWeight.w500,
            ),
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
      Color(0xffffdce2),
      Color(0xffe2eaff),
      Color(0xffffe9d8),
      Color(0xffece3ff),
      Color(0xffdcf1e6),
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
    this.color = KinColors.action,
    this.background = KinColors.blush,
  });
  final String text;
  final Color color, background;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(10),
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
