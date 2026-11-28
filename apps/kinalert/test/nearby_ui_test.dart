import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';

import 'kinalert_ui_test.dart' show KinFixture;

Map<String, dynamic> nearbyFixture() => {
  'status': 'ready',
  'error': '',
  'location': {'latitude': 13.75, 'longitude': 100.5, 'accuracyMeters': 20},
  'updatedAt': 1793577600000,
  'places': <Map<String, dynamic>>[
    {
      'id': 'node/1',
      'type': 'hospital',
      'name': 'โรงพยาบาลทดสอบ',
      'latitude': 13.751,
      'longitude': 100.5,
      'distanceMeters': 111,
    },
    {
      'id': 'way/2',
      'type': 'police',
      'name': 'สถานีตำรวจทดสอบ',
      'latitude': 13.76,
      'longitude': 100.5,
      'distanceMeters': 1112,
    },
  ],
};

void main() {
  testWidgets(
    'AED filter preserves restriction and recorded hours, leaves unknown unspecified and routes exact device',
    (t) async {
      final b = KinFixture();
      b.state['nearby'] = {
        ...nearbyFixture(),
        'source': 'thailand_catalog',
        'dataDate': '2026-11-01',
        'aedDataDate': '2026-11-02',
      };
      (b.state['nearby']['places'] as List).addAll(<Map<String, dynamic>>[
        {
          'id': 'osm:node:91',
          'type': 'aed',
          'name': 'AED จุดทดสอบ',
          'latitude': 13.751,
          'longitude': 100.5,
          'distanceMeters': 111,
          'access': 'customers',
          'openingHours': '24/7',
          'locationDescription': 'หลังประตูตรวจบัตร',
        },
        {
          'id': 'osm:node:92',
          'type': 'aed',
          'name': 'AED ไม่ระบุเวลา',
          'latitude': 13.752,
          'longitude': 100.5,
          'distanceMeters': 222,
        },
      ]);
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.text('แผนที่'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('nearby-filter-aed')));
      await t.pumpAndSettle();
      expect(find.text('โรงพยาบาลทดสอบ'), findsNothing);
      expect(find.text('AED จุดทดสอบ'), findsOneWidget);
      expect(find.textContaining('เฉพาะลูกค้า/ผู้ใช้บริการ'), findsOneWidget);
      expect(find.text('เวลาที่ระบุ: 24/7'), findsOneWidget);
      expect(find.text('เวลาที่ระบุ: ไม่ระบุ'), findsOneWidget);
      expect(find.textContaining('หลังประตูตรวจบัตร'), findsOneWidget);
      expect(find.textContaining('02/11/2026'), findsOneWidget);
      final route = find.byKey(const Key('nearby-route-osm:node:91'));
      await t.ensureVisible(route);
      await t.pumpAndSettle();
      await t.tap(route);
      await t.pumpAndSettle();
      expect(b.calls.last, 'nearbyDirections:{"id":"osm:node:91"}');
    },
  );
  testWidgets(
    'fire station filter shows only fire stations and routes the selected id',
    (t) async {
      final b = KinFixture();
      b.state['nearby'] = nearbyFixture();
      (b.state['nearby']['places'] as List).add({
        'id': 'gf:point:99',
        'type': 'fire_station',
        'name': 'สถานีดับเพลิงทดสอบ',
        'latitude': 13.751,
        'longitude': 100.5,
        'distanceMeters': 111,
      });
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.text('แผนที่'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('nearby-filter-fire_station')));
      await t.pumpAndSettle();
      expect(find.text('สถานีดับเพลิงทดสอบ'), findsOneWidget);
      expect(find.text('โรงพยาบาลทดสอบ'), findsNothing);
      expect(find.text('สถานีตำรวจทดสอบ'), findsNothing);
      final route = find.byKey(const Key('nearby-route-gf:point:99'));
      await t.ensureVisible(route);
      await t.pumpAndSettle();
      await t.tap(route);
      await t.pumpAndSettle();
      expect(b.calls.last, 'nearbyDirections:{"id":"gf:point:99"}');
    },
  );
  testWidgets(
    'dated Thailand catalog is identified and a search outage does not imply GPS failure',
    (t) async {
      final b = KinFixture();
      b.state['nearby'] = {
        ...nearbyFixture(),
        'source': 'thailand_catalog',
        'dataDate': '2026-11-01',
      };
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.text('แผนที่'));
      await t.pumpAndSettle();
      expect(find.textContaining('01/11/2026'), findsOneWidget);
      b.state['nearby'] = {
        ...nearbyFixture(),
        'status': 'error',
        'error': 'service_unavailable',
        'places': [],
      };
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byIcon(Icons.cloud_off_outlined), findsOneWidget);
      expect(find.byIcon(Icons.location_off_outlined), findsNothing);
    },
  );
  testWidgets('map navigation requests GPS only after explicit tap', (t) async {
    final b = KinFixture();
    await t.pumpWidget(KinAlertApp(bridge: b));
    await t.tap(find.text('แผนที่'));
    await t.pumpAndSettle();
    expect(find.text('สถานที่ใกล้คุณ'), findsOneWidget);
    expect(b.calls.where((c) => c.startsWith('nearbyLoad:')), isEmpty);
    await t.tap(find.byKey(const Key('nearby-load')));
    await t.pumpAndSettle();
    expect(b.calls.where((c) => c.startsWith('nearbyLoad:')).length, 1);
    await t.tap(find.text('ตั้งค่า'));
    await t.pumpAndSettle();
    expect(find.text('สถานที่ใกล้คุณ'), findsNothing);
  });

  testWidgets('filters list and sends the selected place id to directions', (
    t,
  ) async {
    final b = KinFixture();
    b.state['nearby'] = nearbyFixture();
    await t.pumpWidget(KinAlertApp(bridge: b));
    await t.tap(find.text('แผนที่'));
    await t.pumpAndSettle();
    expect(find.text('โรงพยาบาลทดสอบ'), findsOneWidget);
    expect(find.text('111 ม.'), findsOneWidget);
    expect(find.text('1.1 กม.'), findsOneWidget);
    await t.tap(find.byKey(const Key('nearby-filter-police')));
    await t.pumpAndSettle();
    expect(find.text('โรงพยาบาลทดสอบ'), findsNothing);
    expect(find.text('สถานีตำรวจทดสอบ'), findsOneWidget);
    final route = find.byKey(const Key('nearby-route-way/2'));
    await t.ensureVisible(route);
    await t.pumpAndSettle();
    await t.tap(route);
    await t.pumpAndSettle();
    expect(b.calls.last, 'nearbyDirections:{"id":"way/2"}');
  });

  testWidgets('GPS denial explains how to retry and empty filter is explicit', (
    t,
  ) async {
    final b = KinFixture();
    b.state['nearby'] = {
      'status': 'error',
      'error': 'permission_denied',
      'places': [],
    };
    await t.pumpWidget(KinAlertApp(bridge: b));
    await t.tap(find.text('แผนที่'));
    await t.pumpAndSettle();
    expect(find.textContaining('อนุญาตตำแหน่ง'), findsWidgets);
    b.state['nearby'] = nearbyFixture();
    b.state['nearby']['places'] = [b.state['nearby']['places'][0]];
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('nearby-filter-police')));
    await t.pumpAndSettle();
    expect(find.textContaining('ไม่พบสถานีตำรวจ'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 740),
    const Size(390, 844),
    const Size(768, 1024),
  ]) {
    testWidgets('map page fits $size with large text', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      final previous = t.platformDispatcher.textScaleFactor;
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(
        () => t.platformDispatcher.textScaleFactorTestValue = previous,
      );
      final b = KinFixture();
      b.state['nearby'] = nearbyFixture();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.text('แผนที่'));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView).first, const Offset(0, -500));
      await t.pumpAndSettle();
      // Unhandled framework errors fail this test with layout diagnostics.
    });
  }
}
