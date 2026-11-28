import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';
import 'package:kinalert/app_bridge.dart';

class KinFixture implements AppBridge {
  KinFixture() {
    state = jsonDecode(jsonEncode(state)) as Map<String, dynamic>;
  }
  final calls = <String>[];
  Map<String, dynamic> state = {
    'configured': true,
    'signedIn': true,
    'registered': true,
    'standalone': true,
    'online': true,
    'home': {
      'uid': 'a',
      'displayName': 'คุณ',
      'family': {
        'id': 'f',
        'name': 'บ้านทดสอบ',
        'ownerUid': 'a',
        'members': [
          {'uid': 'a', 'displayName': 'คุณ', 'role': 'owner', 'deviceCount': 1},
          {
            'uid': 'b',
            'displayName': 'คุณแม่',
            'role': 'member',
            'deviceCount': 1,
          },
        ],
      },
      'devices': [],
    },
    'sos': {'phase': 'idle'},
    'incidents': [
      {
        'id': 'i1',
        'senderName': 'คุณแม่',
        'summary': 'รถเสีย',
        'reporterRole': 'self',
        'status': 'active',
        'createdAt': 1000,
      },
      {
        'id': 'i2',
        'senderName': 'คุณ',
        'summary': 'กลับถึงบ้าน',
        'reporterRole': 'self',
        'status': 'resolved',
        'createdAt': 2000,
      },
      {
        'id': 'i3',
        'senderName': 'คุณ',
        'summary': 'เหตุที่ยกเลิก',
        'reporterRole': 'witness',
        'status': 'cancelled',
        'createdAt': 3000,
      },
    ],
  };
  @override
  String read() => jsonEncode(state);
  @override
  Future<void> run(String action, Map<String, String> values) async {
    calls.add('$action:${jsonEncode(values)}');
  }
}

void main() {
  testWidgets(
    'phone navigation pauses draft and hides unrelated navigation while result is unknown',
    (t) async {
      for (final phase in ['counting', 'retry', 'submitting']) {
        final b = KinFixture();
        b.state['sos'] = {
          'phase': phase,
          'seconds': 5,
          'reporterRole': 'self',
          'text': 'รถเสีย',
        };
        await t.pumpWidget(KinAlertApp(key: ValueKey(phase), bridge: b));
        await t.ensureVisible(find.text('โทรขอความช่วยเหลือ'));
        await t.pumpAndSettle();
        await t.tap(find.text('โทรขอความช่วยเหลือ'));
        await t.pumpAndSettle();
        expect(b.calls.any((v) => v.startsWith('pauseForNavigation:')), isTrue);
        expect(find.byTooltip('กล่องเหตุ'), findsNothing);
        expect(find.byType(NavigationBar), findsNothing);
      }
    },
  );
  testWidgets(
    'sender timeline uses only recorded ack data and calls remain independent',
    (t) async {
      final b = KinFixture();
      b.state['detail'] = {
        'id': 'i',
        'senderUid': 'a',
        'senderName': 'คุณ',
        'reporterRole': 'self',
        'status': 'active',
        'revision': 1,
        'createdAt': 1000,
        'originalText': 'รถเสีย',
        'summary': 'รถเสีย',
        'location': null,
        'recipientUids': ['b'],
        'acks': {},
        'deliveries': {},
      };
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.text('การตอบกลับจากครอบครัว'));
      await t.pumpAndSettle();
      await t.tap(find.text('การตอบกลับจากครอบครัว'));
      await t.pumpAndSettle();
      expect(find.text('ยังไม่กดรับทราบ'), findsOneWidget);
      expect(find.text('คุณแม่ กดรับทราบ'), findsNothing);
      b.state['detail']['acks'] = {
        'b': {'openedAt': 2000, 'acknowledgedAt': 3000},
      };
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('คุณแม่ กดรับทราบ'), findsOneWidget);
      await t.ensureVisible(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.tap(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('โทร 1669'));
      await t.pumpAndSettle();
      await t.tap(find.text('โทร 1669'));
      expect(b.calls.last, contains('call:'));
    },
  );
  testWidgets('signed-out users can reach phone choices without login', (
    t,
  ) async {
    final b = KinFixture()..state = {'configured': true, 'signedIn': false};
    await t.pumpWidget(KinAlertApp(bridge: b));
    await t.ensureVisible(find.text('โทรขอความช่วยเหลือ'));
    await t.pumpAndSettle();
    await t.tap(find.text('โทรขอความช่วยเหลือ'));
    await t.pumpAndSettle();
    expect(find.text('โทร 1669'), findsOneWidget);
  });
  testWidgets('large text on iPhone preserves SOS and incident layouts', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final b = KinFixture();
    await t.pumpWidget(KinAlertApp(bridge: b));
    expect(t.takeException(), isNull);
    b.state['sos'] = {
      'phase': 'counting',
      'seconds': 5,
      'reporterRole': 'witness',
      'text': 'ข้อมูลสมมติสำหรับทดสอบข้อความขนาดใหญ่',
    };
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'KinAlert home has prominent SOS, real family recipients and witness action',
    (t) async {
      final b = KinFixture();
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.text('KindAlert', findRichText: true), findsOneWidget);
      expect(find.text('เมื่อเกิดเหตุ\nให้ครอบครัวรับรู้'), findsOneWidget);
      expect(find.text('บ้านทดสอบ'), findsOneWidget);
      expect(find.text('ผู้รับ 1 คน'), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('sos-witness')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('sos-witness')));
      expect(b.calls.last, contains('"role":"witness"'));
    },
  );
  testWidgets('history filters keep resolved and cancelled distinct', (
    t,
  ) async {
    await t.pumpWidget(KinAlertApp(bridge: KinFixture()));
    await t.tap(find.text('ประวัติ'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, 'จบแล้ว'));
    await t.pumpAndSettle();
    expect(find.text('กลับถึงบ้าน'), findsOneWidget);
    expect(find.text('เหตุที่ยกเลิก'), findsNothing);
    expect(find.text('รถเสีย'), findsNothing);
  });
  testWidgets('settings keeps family AI controls without the AI lab', (
    t,
  ) async {
    final b = KinFixture();
    await t.pumpWidget(KinAlertApp(bridge: b));
    await t.tap(find.text('ตั้งค่า'));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('บัญชีและอุปกรณ์'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(find.text('ห้องทดลอง AI'), findsNothing);
    expect(find.text('ข้อมูลสมมติเท่านั้น'), findsNothing);
    expect(find.byKey(const Key('real-ai-toggle')), findsOneWidget);
    expect(b.calls.any((c) => c.startsWith('demoCases:')), isFalse);
    expect(t.takeException(), isNull);
  });
  for (final size in [const Size(390, 844), const Size(768, 1024)]) {
    testWidgets('responsive states render without overflow at $size', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final b = KinFixture();
      await t.pumpWidget(KinAlertApp(bridge: b));
      for (final phase in [
        'listening',
        'counting',
        'paused',
        'retry',
        'active',
      ]) {
        b.state['sos'] = {
          'phase': phase,
          'reporterRole': 'witness',
          'text': 'พบเหตุการณ์สมมติ ต้องการให้ครอบครัวติดต่อกลับ',
          'seconds': 5,
          'receipt': {'incidentId': 'i', 'pushState': 'pending'},
        };
        await t.pump(const Duration(milliseconds: 300));
        expect(t.takeException(), isNull, reason: phase);
      }
    });
  }
}
