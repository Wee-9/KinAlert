import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';

extension type _MapFrame(JSObject _) implements JSObject {
  external set src(String value);
  external set title(String value);
  external void setAttribute(String name, String value);
}

class NearbyMap extends StatelessWidget {
  const NearbyMap({super.key, required this.location, required this.places});
  final Map<String, dynamic> location;
  final List<Map<String, dynamic>> places;

  @override
  Widget build(BuildContext context) {
    final data = Uri.encodeComponent(
      jsonEncode({'location': location, 'places': places}),
    );
    return HtmlElementView.fromTagName(
      key: ValueKey(data),
      tagName: 'iframe',
      onElementCreated: (element) {
        final frame = _MapFrame(element as JSObject);
        frame.title = 'แผนที่สถานที่ช่วยเหลือและจุด AED ใกล้คุณ';
        frame.setAttribute(
          'style',
          'width:100%;height:100%;border:0;display:block',
        );
        frame.setAttribute('referrerpolicy', 'strict-origin-when-cross-origin');
        frame.src = 'nearby-map.html#$data';
      },
    );
  }
}
