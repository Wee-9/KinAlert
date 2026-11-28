import 'package:flutter/material.dart';

class NearbyMap extends StatelessWidget {
  const NearbyMap({super.key, required this.location, required this.places});
  final Map<String, dynamic> location;
  final List<Map<String, dynamic>> places;

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xffedf2f4),
    child: Center(child: Text('แผนที่โต้ตอบแสดงในเว็บแอป')),
  );
}
