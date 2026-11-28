import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';

import 'kinalert_ui_test.dart' show KinFixture;

const original = 'รถชน มีคนบาดเจ็บ1คน เลือดเต็มไปหมด';
Map<String, dynamic> readyAi({List<String> agencies = const ['medical']}) => {
  'state': 'ready',
  'summary': 'เกิดอุบัติเหตุรถชน มีผู้บาดเจ็บ 1 คน ผู้แจ้งระบุว่ามีเลือดมาก',
  'category': 'injury_report',
  'requestedHelp': '',
  'suggestedAgencyIds': agencies,
  'uncertainty': false,
  'facts': {
    'event': {'description': 'อุบัติเหตุรถชน', 'evidence': 'รถชน'},
    'injured': {
      'count': 1,
      'description': '1 คน',
      'evidence': 'มีคนบาดเจ็บ1คน',
    },
    'urgency': {
      'level': 'urgent',
      'reason': 'ผู้แจ้งระบุว่ามีเลือดมาก',
      'evidence': 'เลือดเต็มไปหมด',
    },
    'observations': [
      {
        'description': 'มีเลือดมากตามข้อความผู้แจ้ง',
        'evidence': 'เลือดเต็มไปหมด',
      },
    ],
  },
};
KinFixture pendingIncident() {
  final b = KinFixture();
  b.state['sos'] = {
    'phase': 'active',
    'reporterRole': 'witness',
    'text': original,
    'receipt': {'incidentId': 'new-incident', 'pushState': 'pending'},
  };
  b.state['sentIncident'] = {
    'id': 'new-incident',
    'familyId': 'f',
    'status': 'active',
  };
  b.state['sentAi'] = {'state': 'pending'};
  return b;
}

Future<void> finishAi(
  WidgetTester t,
  KinFixture b, [
  Map<String, dynamic>? value,
]) async {
  b.state['sentAi'] = value ?? readyAi();
  await t.pump(const Duration(milliseconds: 300));
  await t.pumpAndSettle();
}

void main() {
  for (final route in [
    {'id': 'fire', 'number': '199'},
    {'id': 'medical', 'number': '1669'},
    {'id': 'police', 'number': '191'},
  ]) {
    testWidgets(
      'AI recommendation ${route['id']} opens only ${route['number']} and hands off once',
      (t) async {
        final b = pendingIncident();
        await t.pumpWidget(KinAlertApp(bridge: b));
        await finishAi(t, b, readyAi(agencies: [route['id']!]));
        expect(find.text(route['number']!), findsOneWidget);
        expect(find.byKey(Key('agency-call-${route['id']}')), findsOneWidget);
        for (final other in [
          '199',
          '1669',
          '191',
        ].where((n) => n != route['number'])) {
          expect(find.text('โทร $other'), findsNothing);
        }
        final handoffs = b.calls.where((c) => c.startsWith('call:')).toList();
        expect(handoffs.length, 1);
        expect(handoffs.single, contains('"id":"${route['id']}"'));
      },
    );
  }
  testWidgets(
    'fact summary and automatic call page fit mobile and tablet at large text sizes',
    (t) async {
      const capture = bool.fromEnvironment('CAPTURE_INCIDENT_UI');
      if (capture) {
        await t.runAsync(() async {
          final font = FontLoader('Sarabun');
          for (final path in [
            'assets/fonts/Sarabun-Regular.ttf',
            'assets/fonts/Sarabun-Bold.ttf',
          ]) {
            font.addFont(
              File(path).readAsBytes().then((b) => ByteData.sublistView(b)),
            );
          }
          await font.load();
          final icons = FontLoader('MaterialIcons');
          icons.addFont(
            File(
              'D:/Flutter/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
            ).readAsBytes().then((b) => ByteData.sublistView(b)),
          );
          await icons.load();
        });
      }
      for (final size in [const Size(390, 844), const Size(768, 1024)]) {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        final b = pendingIncident();
        final key = GlobalKey();
        await t.pumpWidget(
          RepaintBoundary(
            key: key,
            child: KinAlertApp(bridge: b),
          ),
        );
        await finishAi(t, b);
        expect(find.byKey(const Key('recommended-call-page')), findsOneWidget);
        if (capture) await captureFrame(t, key, '${size.width.toInt()}-calls');
        await t.ensureVisible(find.byKey(const Key('ai-injured-count')));
        await t.pumpAndSettle();
        expect(find.text('ผู้บาดเจ็บ: 1 คน'), findsOneWidget);
        if (capture) await captureFrame(t, key, '${size.width.toInt()}-facts');
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());

        // A constrained large-text viewport exercises wrapping in facts and calls.
        b.state['sentAi'] = readyAi();
        await t.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: const TextScaler.linear(1.4),
              ),
              child: KinAlertPage(bridge: b),
            ),
          ),
        );
        await t.ensureVisible(find.byKey(const Key('ai-urgency')));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox.shrink());
      }
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    },
  );
  testWidgets(
    'ready facts show event, injured count, urgency reason and reported information',
    (t) async {
      final b = pendingIncident();
      b.state['sentAi'] = readyAi();
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.text('ผู้บาดเจ็บ: 1 คน'), findsOneWidget);
      await t.ensureVisible(find.text('ผู้บาดเจ็บ: 1 คน'));
      expect(find.text('เหตุที่เกิด: อุบัติเหตุรถชน'), findsOneWidget);
      expect(find.text('ความเร่งด่วน: เร่งด่วน'), findsOneWidget);
      await t.ensureVisible(
        find.text('ข้อมูลที่แจ้ง: มีเลือดมากตามข้อความผู้แจ้ง'),
      );
      expect(
        find.text('ข้อมูลที่แจ้ง: มีเลือดมากตามข้อความผู้แจ้ง'),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'missing counts and legacy analysis remain unknown rather than zero or safe',
    (t) async {
      for (final legacy in [false, true]) {
        final b = pendingIncident();
        final value = readyAi();
        if (legacy) {
          value.remove('facts');
        } else {
          value['facts']['injured'] = {
            'count': null,
            'description': 'ยังไม่ทราบจำนวน',
            'evidence': '',
          };
          value['facts']['urgency'] = {
            'level': 'unknown',
            'reason': 'ข้อมูลไม่เพียงพอ',
            'evidence': '',
          };
        }
        b.state['sentAi'] = value;
        await t.pumpWidget(KinAlertApp(bridge: b));
        expect(find.text('ผู้บาดเจ็บ: ยังไม่ทราบจำนวน'), findsOneWidget);
        await t.ensureVisible(find.text('ผู้บาดเจ็บ: ยังไม่ทราบจำนวน'));
        expect(find.text('ความเร่งด่วน: ข้อมูลยังไม่เพียงพอ'), findsOneWidget);
        expect(find.text('ผู้บาดเจ็บ: 0 คน'), findsNothing);
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets(
    'collision summary opens only 1669 and hands off to the phone once',
    (t) async {
      final b = pendingIncident();
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.text('ส่งเหตุเข้าระบบแล้ว'), findsOneWidget);
      expect(find.text('โทร 1669'), findsNothing);
      expect(find.text('โทร 191'), findsNothing);
      expect(find.text('โทร 199'), findsNothing);
      await finishAi(t, b);
      expect(find.byKey(const Key('recommended-call-page')), findsOneWidget);
      expect(find.text('1669'), findsOneWidget);
      expect(find.text('โทร 191'), findsNothing);
      expect(find.text('โทร 199'), findsNothing);
      expect(b.calls.where((v) => v.startsWith('call:')).length, 1);
      expect(b.calls.last, contains('medical'));
      b.state['lastSyncedAt'] = 3;
      await t.pump(const Duration(milliseconds: 300));
      expect(b.calls.where((v) => v.startsWith('call:')).length, 1);
      await t.tap(find.byKey(const Key('agency-call-medical')));
      await t.pump();
      expect(b.calls.last, contains('medical'));
      expect(b.calls.where((v) => v.startsWith('call:')).length, 2);
    },
  );

  testWidgets('back after auto call page does not reopen it on later polling', (
    t,
  ) async {
    final b = pendingIncident();
    await t.pumpWidget(KinAlertApp(bridge: b));
    await finishAi(t, b);
    expect(find.byKey(const Key('recommended-call-page')), findsOneWidget);
    await t.tap(find.byTooltip('กลับ'));
    await t.pumpAndSettle();
    b.state['lastSyncedAt'] = 123;
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('ส่งเหตุเข้าระบบแล้ว'), findsOneWidget);
    expect(b.calls.where((v) => v.startsWith('call:')).length, 1);
    expect(find.byKey(const Key('recommended-call-page')), findsNothing);
  });

  testWidgets('navigation started before the queued phone handoff cancels it', (
    t,
  ) async {
    final b = pendingIncident();
    await t.pumpWidget(KinAlertApp(bridge: b));
    final dynamic page = t.state(find.byType(KinAlertPage));
    b.state['sentAi'] = readyAi();
    page.refresh(); // AI result queues a handoff for the next rendered frame.
    await page.act('openNotification'); // Navigation starts before that frame.
    await t.pumpAndSettle();
    expect(b.calls.where((v) => v.startsWith('call:')), isEmpty);
  });

  testWidgets(
    'only the first supported AI agency is opened and other numbers require explicit selection',
    (t) async {
      final b = pendingIncident();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await finishAi(t, b, readyAi(agencies: ['fire', 'medical', 'police']));
      expect(find.text('199'), findsOneWidget);
      expect(find.text('โทร 1669'), findsNothing);
      expect(find.text('โทร 191'), findsNothing);
      expect(b.calls.where((v) => v.startsWith('call:')).length, 1);
      expect(b.calls.last, contains('fire'));
      await t.ensureVisible(find.text('เลือกหน่วยงานอื่น'));
      await t.pumpAndSettle();
      await t.tap(find.text('เลือกหน่วยงานอื่น'));
      await t.pumpAndSettle();
      expect(find.text('โทร 1669'), findsOneWidget);
      expect(find.text('โทร 191'), findsOneWidget);
      expect(find.text('โทร 199'), findsOneWidget);
      expect(b.calls.where((v) => v.startsWith('call:')).length, 1);
    },
  );

  testWidgets(
    'leaving sender page before ready cancels automatic opening even after coming back',
    (t) async {
      final b = pendingIncident();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.tap(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('กลับ'));
      await t.pumpAndSettle();
      await finishAi(t, b);
      expect(find.text('ส่งเหตุเข้าระบบแล้ว'), findsOneWidget);
      expect(find.byKey(const Key('recommended-call-page')), findsNothing);
    },
  );

  testWidgets(
    'old ready snapshot and no agencies or unavailable AI do not auto open calls',
    (t) async {
      for (final state in [
        'old-ready',
        'no-agencies',
        'unavailable',
        'disabled',
        'closed',
        'mismatched',
        'new-account',
        'new-sos',
        'detail',
      ]) {
        final b = pendingIncident();
        if (state == 'old-ready') b.state['sentAi'] = readyAi();
        await t.pumpWidget(KinAlertApp(bridge: b));
        switch (state) {
          case 'no-agencies':
            b.state['sentAi'] = readyAi(agencies: []);
          case 'unavailable' || 'disabled':
            b.state['sentAi'] = {'state': state};
          case 'closed':
            b.state['sentIncident']['status'] = 'resolved';
            b.state['sentAi'] = readyAi();
          case 'mismatched':
            b.state['sentIncident']['id'] = 'old';
            b.state['sentAi'] = readyAi();
          case 'new-account':
            b.state['home']['uid'] = 'b';
            b.state['sentAi'] = readyAi();
          case 'new-sos':
            b.state['sos'] = {'phase': 'listening', 'reporterRole': 'self'};
            b.state['sentAi'] = readyAi();
          case 'detail':
            b.state['detail'] = {
              'id': 'old',
              'senderUid': 'b',
              'reporterRole': 'self',
              'status': 'active',
              'originalText': 'รถเสีย',
              'ai': readyAi(),
            };
        }
        b.state['lastSyncedAt'] = 1;
        await t.pump(const Duration(milliseconds: 300));
        expect(
          find.byKey(const Key('recommended-call-page')),
          findsNothing,
          reason: state,
        );
        expect(b.calls.where((v) => v.startsWith('call:')), isEmpty);
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets(
    'manual call page keeps phone targets fixed while facts and recommendations arrive',
    (t) async {
      final b = pendingIncident();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.tap(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      final before = t.getTopLeft(find.text('โทร 1669'));
      await finishAi(t, b);
      expect(t.getTopLeft(find.text('โทร 1669')), before);
      expect(find.text('โทร 191'), findsOneWidget);
      expect(find.text('โทร 199'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'navigation cancellation survives the first server receipt arriving later',
    (t) async {
      final b = pendingIncident();
      final active = Map<String, dynamic>.from(b.state['sos']);
      b.state['sos'] = {
        'phase': 'submitting',
        'reporterRole': 'witness',
        'text': original,
      };
      b.state['sentIncident'] = null;
      b.state['sentAi'] = null;
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.text('โทรขอความช่วยเหลือ'));
      await t.pumpAndSettle();
      await t.tap(find.text('โทรขอความช่วยเหลือ'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('กลับ'));
      await t.pumpAndSettle();
      b.state['sos'] = active;
      b.state['sentIncident'] = {
        'id': 'new-incident',
        'familyId': 'f',
        'status': 'active',
      };
      b.state['sentAi'] = {'state': 'pending'};
      await t.pump(const Duration(milliseconds: 300));
      await finishAi(t, b);
      expect(find.text('ส่งเหตุเข้าระบบแล้ว'), findsOneWidget);
      expect(find.byKey(const Key('recommended-call-page')), findsNothing);
    },
  );
}

Future<void> captureFrame(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    final file = File('../../.tools/qa/incident-$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    image.dispose();
  });
}
