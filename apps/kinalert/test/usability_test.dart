import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';

import 'kinalert_ui_test.dart' show KinFixture;

class FailingBridge extends KinFixture {
  @override
  Future<void> run(String action, Map<String, String> values) async {
    throw StateError('bridge unavailable');
  }
}

class HoldingBridge extends KinFixture {
  final waiting = Completer<void>();
  @override
  Future<void> run(String action, Map<String, String> values) async {
    await super.run(action, values);
    if (action == 'refresh') await waiting.future;
  }
}

void main() {
  testWidgets(
    'slow readiness refresh cannot disable SOS or armed send and cancel',
    (t) async {
      final b = HoldingBridge();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.byTooltip('รีเฟรช'));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('sos-self')));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.byKey(const Key('sos-self')));
      await t.pump();
      expect(b.calls.any((v) => v.startsWith('start:')), isTrue);
      b.state['sos'] = {'phase': 'counting', 'seconds': 5, 'text': 'ทดสอบ'};
      await t.pump(const Duration(milliseconds: 300));
      expect(
        t
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'ยกเลิกการส่ง'),
            )
            .onPressed,
        isNotNull,
      );
      await t.ensureVisible(find.text('ส่งทันที'));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.text('ส่งทันที'));
      await t.pump();
      expect(b.calls.any((v) => v.startsWith('sendNow:')), isTrue);
      b.waiting.complete();
      await t.pump();
    },
  );
  testWidgets(
    'login validates email locally and keeps phone access available',
    (t) async {
      final b = KinFixture()
        ..state = {'configured': true, 'signedIn': false, 'error': ''};
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.widgetWithText(FilledButton, 'เข้าสู่ระบบ'));
      await t.pump();
      expect(find.text('กรอกอีเมลให้ถูกต้อง'), findsOneWidget);
      expect(b.calls, isEmpty);
      await t.enterText(find.byType(TextField).first, 'test@example.invalid');
      await t.enterText(find.byType(TextField).last, '123');
      await t.tap(find.widgetWithText(FilledButton, 'เข้าสู่ระบบ'));
      await t.pump();
      expect(
        b.calls.last,
        startsWith('login:'),
      ); // Existing login is not subject to new-password length rules.
      await t.ensureVisible(find.text('โทรขอความช่วยเหลือ'));
      await t.pumpAndSettle();
      await t.tap(find.text('โทรขอความช่วยเหลือ'));
      await t.pumpAndSettle();
      expect(find.text('โทร 1669'), findsOneWidget);
    },
  );
  testWidgets(
    'registration checks password length and can reveal a typed password',
    (t) async {
      final b = KinFixture()..state = {'configured': true, 'signedIn': false};
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.text('ยังไม่มีบัญชี? สร้างบัญชีใหม่'));
      await t.enterText(find.byType(TextField).first, 'test@example.invalid');
      await t.enterText(find.byType(TextField).last, '123');
      await t.tap(find.widgetWithText(FilledButton, 'สร้างบัญชีใหม่'));
      await t.pump();
      expect(find.text('ตั้งรหัสผ่านอย่างน้อย 6 ตัวอักษร'), findsOneWidget);
      expect(b.calls, isEmpty);
      await t.tap(find.byTooltip('แสดงรหัสผ่าน'));
      await t.pump();
      expect(
        t.widget<TextField>(find.byType(TextField).last).obscureText,
        isFalse,
      );
    },
  );
  testWidgets(
    'empty family input gives a field message without a network action',
    (t) async {
      final b = KinFixture();
      b.state['home']['family'] = null;
      Future<void> acceptInvite() async {
        FocusManager.instance.primaryFocus?.unfocus();
        await t.pumpAndSettle();
        await t.ensureVisible(find.text('ยอมรับคำเชิญ'));
        await t.pumpAndSettle();
        await t.tap(find.text('ยอมรับคำเชิญ'));
        await t.pump();
      }

      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.text('ครอบครัว').last);
      await t.pumpAndSettle();
      await acceptInvite();
      expect(find.text('กรอกชื่อที่ให้ครอบครัวเห็น'), findsOneWidget);
      expect(b.calls, isEmpty);
      await t.enterText(find.byType(TextField).first, 'สมาชิกทดสอบ');
      await acceptInvite();
      expect(find.text('วางลิงก์หรือรหัสคำเชิญที่ได้รับ'), findsOneWidget);
      expect(b.calls, isEmpty);
      await t.ensureVisible(find.text('สร้างครอบครัวใหม่'));
      await t.pumpAndSettle();
      await t.tap(find.text('สร้างครอบครัวใหม่'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.widgetWithText(FilledButton, 'สร้างครอบครัว'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'สร้างครอบครัว'));
      await t.pump();
      expect(find.text('กรอกชื่อกลุ่มครอบครัว'), findsOneWidget);
      expect(b.calls, isEmpty);
    },
  );
  testWidgets(
    'local bridge errors remain visible when snapshot error is empty',
    (t) async {
      final b = FailingBridge();
      b.state['error'] = '';
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.byTooltip('รีเฟรช'));
      await t.pump();
      expect(find.textContaining('ยังทำรายการไม่สำเร็จ'), findsOneWidget);
      await t.tap(find.byTooltip('ปิดข้อความ'));
      await t.pump();
      expect(find.textContaining('ยังทำรายการไม่สำเร็จ'), findsNothing);
    },
  );
  testWidgets(
    'push settings show denied permission separately from stored registration',
    (t) async {
      final b = KinFixture();
      b.state.addAll({
        'notificationPermission': 'denied',
        'currentInstallationId': 'this',
        'isIos': true,
      });
      b.state['home']['devices'] = [
        {'installationId': 'this', 'updatedAt': 1000},
        {'installationId': 'other', 'updatedAt': 2000},
      ];
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.tap(find.text('ตั้งค่า'));
      await t.pumpAndSettle();
      expect(find.text('ปิดสิทธิ์แจ้งเตือนในอุปกรณ์นี้'), findsOneWidget);
      await t.ensureVisible(find.text('อุปกรณ์นี้'));
      await t.pumpAndSettle();
      expect(find.text('อุปกรณ์อื่น'), findsOneWidget);
      await t.tap(find.byTooltip('ถอนอุปกรณ์').first);
      await t.pumpAndSettle();
      expect(find.text('ถอนการแจ้งเตือนของอุปกรณ์นี้?'), findsOneWidget);
      await t.tap(find.widgetWithText(TextButton, 'กลับ'));
      await t.pumpAndSettle();
      expect(b.calls, isEmpty);
      await t.tap(find.byTooltip('ถอนอุปกรณ์').first);
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, 'ถอนอุปกรณ์'));
      await t.pumpAndSettle();
      expect(b.calls.single, contains('revokeDevice:'));
    },
  );
  testWidgets(
    'home preparation and active events use actual state and preserve primary actions',
    (t) async {
      final b = KinFixture();
      b.state['notificationPermission'] = 'denied';
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.byKey(const Key('preparation-summary')));
      await t.pumpAndSettle();
      expect(
        find.text('ยังไม่ได้เปิดสิทธิ์แจ้งเตือนบนเครื่องนี้'),
        findsOneWidget,
      );
      expect(find.text('เหตุที่กำลังดำเนินอยู่ 1 เหตุ'), findsOneWidget);
      await t.tap(find.text('เหตุที่กำลังดำเนินอยู่ 1 เหตุ'));
      await t.pumpAndSettle();
      expect(find.text('รถเสีย'), findsOneWidget);
      expect(find.text('กลับถึงบ้าน'), findsNothing);
    },
  );
}
