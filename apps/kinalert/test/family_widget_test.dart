import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';
import 'package:kinalert/app_bridge.dart';

class FamilyFake implements AppBridge {
  Map<String, dynamic> state = {
    'configured': true,
    'signedIn': true,
    'registered': true,
    'home': {
      'uid': 'alice',
      'family': {
        'id': 'family',
        'name': 'บ้านเรา',
        'ownerUid': 'alice',
        'members': [
          {'uid': 'alice', 'displayName': 'Alice'},
        ],
      },
      'devices': [],
    },
    'sos': {'phase': 'idle'},
    'incidents': [],
  };
  List<String> actions = [];
  @override
  String read() => jsonEncode(state);
  @override
  Future<void> run(String action, Map<String, String> values) async {
    actions.add(action);
  }
}

void main() {
  testWidgets(
    'unknown receipt offers retry without pretending countdown cancellation',
    (t) async {
      final b = FamilyFake();
      b.state['sos'] = {'phase': 'retry', 'reporterRole': 'self'};
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.text('ลองส่งคำขอเดิม'), findsOneWidget);
      expect(find.text('ยกเลิกการส่ง'), findsNothing);
    },
  );
  testWidgets(
    'current revision delivery failures and pending work are visible separately',
    (t) async {
      final b = FamilyFake();
      b.state['detail'] = {
        'id': 'i',
        'revision': 2,
        'senderUid': 'alice',
        'status': 'active',
        'reporterRole': 'self',
        'acks': {},
        'deliveries': {
          'old': {'revision': 1, 'state': 'accepted'},
          'a': {'revision': 2, 'state': 'pending'},
          'b': {'revision': 2, 'state': 'failed'},
        },
      };
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.textContaining('รอส่ง 1'), findsOneWidget);
      expect(find.textContaining('ยุติการส่ง 1'), findsOneWidget);
    },
  );
  testWidgets(
    'unconfigured shell stops with configuration message and no fake login',
    (t) async {
      final b = FamilyFake()..state = {'configured': false};
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.textContaining('ยังไม่ได้ตั้งค่า'), findsWidgets);
      expect(find.text('ฉันต้องการความช่วยเหลือ'), findsNothing);
    },
  );
  testWidgets(
    'home has two one-tap reporting roles, countdown cancellation and independent calls',
    (t) async {
      final b = FamilyFake();
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.text('ฉันต้องการความช่วยเหลือ'), findsOneWidget);
      expect(find.text('ฉันพบเห็นเหตุ'), findsOneWidget);
      await t.ensureVisible(find.text('ฉันพบเห็นเหตุ'));
      await t.pumpAndSettle();
      await t.tap(find.text('ฉันพบเห็นเหตุ'));
      await t.pump();
      expect(b.actions, contains('start'));
      b.state['sos'] = {
        'phase': 'counting',
        'seconds': 4,
        'reporterRole': 'witness',
        'text': 'พบคนล้ม',
        'analysisSource': 'rules',
      };
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('4 วินาที'), findsWidgets);
      expect(find.text('ยกเลิกการส่ง'), findsOneWidget);
    },
  );
  testWidgets(
    'receiver detail distinguishes opened from ack and never substitutes witness as patient',
    (t) async {
      final b = FamilyFake();
      b.state['detail'] = {
        'id': 'i',
        'senderUid': 'bob',
        'senderName': 'Bob',
        'reporterRole': 'witness',
        'originalText': 'พบคนล้ม',
        'summary': 'พบคนล้ม',
        'status': 'active',
        'analysisSource': 'rules',
        'location': null,
        'acks': {},
        'deliveries': {},
      };
      await t.pumpWidget(KinAlertApp(bridge: b));
      expect(find.textContaining('ผู้พบเห็น'), findsWidgets);
      expect(find.text('รับทราบและกำลังติดต่อกลับ'), findsOneWidget);
      expect(find.textContaining('ไม่มีพิกัด'), findsOneWidget);
    },
  );
}
