import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';

import 'kinalert_ui_test.dart' show KinFixture;

void main() {
  testWidgets(
    'sender and phone summaries expose the matching full original after fixed call targets',
    (t) async {
      final b = KinFixture();
      b.state['sos'] = {
        'phase': 'active',
        'reporterRole': 'witness',
        'text': 'ต้นฉบับเหตุของฉันทั้งหมด',
        'receipt': {'incidentId': 'i', 'pushState': 'pending'},
      };
      b.state['sentAi'] = {
        'state': 'ready',
        'summary': 'เหตุของฉัน',
        'category': 'other',
        'requestedHelp': '',
        'suggestedAgencyIds': [],
      };
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.byKey(const Key('ai-original-text')));
      await t.pumpAndSettle();
      expect(
        t
            .widget<SelectableText>(find.byKey(const Key('ai-original-text')))
            .data,
        'ต้นฉบับเหตุของฉันทั้งหมด',
      );
      b.state['detail'] = {
        'id': 'other',
        'senderUid': 'b',
        'reporterRole': 'self',
        'status': 'active',
        'originalText': 'ต้นฉบับอีกเหตุที่กำลังอ่าน',
        'summary': 'อีกเหตุ',
        'location': null,
        'acks': {},
        'deliveries': {},
        'ai': {
          'state': 'ready',
          'summary': 'อีกเหตุ',
          'category': 'other',
          'requestedHelp': '',
          'suggestedAgencyIds': [],
        },
      };
      await t.pump(const Duration(milliseconds: 300));
      await t.ensureVisible(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.tap(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const Key('ai-original-text')));
      await t.pumpAndSettle();
      expect(
        t
            .widget<SelectableText>(find.byKey(const Key('ai-original-text')))
            .data,
        'ต้นฉบับอีกเหตุที่กำลังอ่าน',
      );
    },
  );
  testWidgets(
    'family fallback keeps original readable with large text on phone and tablet',
    (t) async {
      final handler = FlutterError.onError;
      FlutterError.onError = (details) {
        FlutterError.dumpErrorToConsole(details, forceReport: true);
        handler?.call(details);
      };
      addTearDown(() => FlutterError.onError = handler);
      for (final size in [const Size(390, 844), const Size(768, 1024)]) {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        for (final state in ['pending', 'unavailable', 'disabled']) {
          final b = KinFixture();
          b.state['detail'] = {
            'id': 'i',
            'senderUid': 'b',
            'reporterRole': 'witness',
            'status': 'active',
            'originalText': 'พบรถเสีย ช่วยโทรกลับหน่อย',
            'summary': 'พบรถเสีย ช่วยโทรกลับหน่อย',
            'location': null,
            'acks': {},
            'deliveries': {},
            'ai': {'state': state},
          };
          await t.pumpWidget(
            MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.4)),
              child: KinAlertApp(bridge: b),
            ),
          );
          await t.ensureVisible(find.text('ข้อความเดิม'));
          await t.pumpAndSettle();
          expect(find.text('พบรถเสีย ช่วยโทรกลับหน่อย'), findsOneWidget);
          final error = t.takeException();
          expect(error, isNull, reason: error?.toString());
          await t.pumpWidget(const SizedBox.shrink());
        }
      }
      t.view.resetPhysicalSize();
      t.view.resetDevicePixelRatio();
    },
  );
  testWidgets(
    'phone summary uses opened incident role instead of an older sender SOS',
    (t) async {
      final b = KinFixture();
      b.state['sos'] = {'phase': 'active', 'reporterRole': 'witness'};
      b.state['detail'] = {
        'id': 'i',
        'senderUid': 'b',
        'reporterRole': 'self',
        'status': 'active',
        'originalText': 'รถเสีย',
        'summary': 'รถเสีย',
        'location': null,
        'acks': {},
        'deliveries': {},
        'ai': {
          'state': 'ready',
          'summary': 'รถเสีย',
          'requestedHelp': '',
          'category': 'vehicle_issue',
          'suggestedAgencyIds': [],
        },
      };
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.tap(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('สรุปจากข้อความของผู้แจ้ง'));
      await t.pumpAndSettle();
      expect(find.text('สรุปเหตุที่ผู้แจ้งพบเห็น'), findsNothing);
    },
  );
  testWidgets(
    'family sees AI summary and quoted request with original and witness identity intact',
    (t) async {
      final b = KinFixture();
      b.state['detail'] = {
        'id': 'i',
        'senderUid': 'b',
        'senderName': 'คุณแม่',
        'reporterRole': 'witness',
        'status': 'active',
        'createdAt': 1000,
        'originalText': 'พบรถเสีย ช่วยมารับหน่อย',
        'summary': 'พบรถเสีย ช่วยมารับหน่อย',
        'analysisSource': 'rules',
        'location': null,
        'acks': {},
        'deliveries': {},
        'ai': {
          'state': 'ready',
          'summary': 'พบรถเสีย',
          'requestedHelp': 'ช่วยมารับหน่อย',
          'category': 'vehicle_issue',
          'suggestedAgencyIds': [],
          'uncertainty': true,
        },
      };
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.text('สรุปจาก AI สำหรับครอบครัว'), findsOneWidget);
      expect(find.text('พบรถเสีย'), findsOneWidget);
      await t.ensureVisible(find.text('ข้อความเดิม'));
      await t.pumpAndSettle();
      expect(find.text('พบรถเสีย ช่วยมารับหน่อย'), findsOneWidget);
      expect(find.text('ผู้แจ้งบาดเจ็บ'), findsNothing);
      expect(find.text('การแจ้งนี้ไม่ยืนยันว่าผู้แจ้งบาดเจ็บ'), findsOneWidget);
    },
  );
  testWidgets(
    'sender calls stay at fixed positions while AI result changes and do not wait for summary',
    (t) async {
      final b = KinFixture();
      b.state['sos'] = {
        'phase': 'active',
        'reporterRole': 'self',
        'text': 'รถเสีย',
        'receipt': {'incidentId': 'i', 'pushState': 'pending'},
      };
      b.state['sentAi'] = {'state': 'pending'};
      await t.pumpWidget(KinAlertApp(bridge: b));
      await t.ensureVisible(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.tap(find.text('เปิดหน้าการโทร'));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('โทร 1669'));
      await t.pumpAndSettle();
      final before = t.getTopLeft(find.text('โทร 1669'));
      b.state['sentAi'] = {
        'state': 'ready',
        'summary': 'รถเสีย',
        'requestedHelp': '',
        'category': 'vehicle_issue',
        'suggestedAgencyIds': ['police'],
        'uncertainty': false,
      };
      await t.pump(const Duration(milliseconds: 300));
      expect(t.getTopLeft(find.text('โทร 1669')), before);
      await t.tap(find.text('โทร 1669'));
      await t.pump();
      expect(b.calls.last, contains('call:'));
      expect(b.calls.last, contains('medical'));
    },
  );
  testWidgets('AI opt out sends an explicit disabled preference', (t) async {
    final b = KinFixture();
    b.state['realAiEnabled'] = true;
    b.state['home']['aiEnabled'] = true;
    await t.pumpWidget(KinAlertApp(bridge: b));
    await t.tap(find.text('ตั้งค่า'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('real-ai-toggle')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('real-ai-toggle')));
    await t.pump();
    expect(b.calls.last, contains('setRealAi:'));
    expect(b.calls.last, contains('false'));
  });
}
