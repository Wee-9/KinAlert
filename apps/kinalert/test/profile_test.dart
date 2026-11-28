import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';

import 'kinalert_ui_test.dart' show KinFixture;

class ProfileFixture extends KinFixture {
  Map<String, dynamic> profile = {
    'fullName': 'ทดสอบ สมาชิก',
    'nickname': 'มิน',
    'phone': '0812345678',
    'contactEmail': '',
    'bloodGroup': 'O+',
    'medicalConditions': 'โรคสมมติ',
    'drugAllergies': 'แพ้ยาสมมติ',
    'otherAllergies': '',
    'emergencyContacts': <dynamic>[],
  };
  @override
  Future<void> run(String action, Map<String, String> values) async {
    await super.run(action, values);
    if (action == 'openProfile' || action == 'openMemberProfile') {
      final uid = action == 'openProfile' ? 'a' : values['uid'];
      state['profile'] = {
        'uid': uid,
        'displayName': uid == 'a' ? 'คุณ' : 'คุณแม่',
        'profile': Map<String, dynamic>.from(profile),
      };
    }
    if (action == 'saveProfile') {
      profile = jsonDecode(values['profile']!) as Map<String, dynamic>;
      state['profile'] = {'uid': 'a', 'displayName': 'คุณ', 'profile': profile};
    }
    if (action == 'setRelationship') {
      final members = state['home']['family']['members'] as List;
      members.firstWhere((m) => m['uid'] == values['uid'])['relationship'] =
          values['relationship'];
    }
  }
}

Future<void> tapText(WidgetTester t, String value) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await t.pumpAndSettle();
  await t.ensureVisible(find.text(value).last);
  await t.pumpAndSettle();
  await t.tap(find.text(value).last);
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'one personal-info page reads health and persists edits while cancel discards draft',
    (t) async {
      final b = ProfileFixture();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await tapText(t, 'ตั้งค่า');
      await tapText(t, 'ข้อมูลส่วนตัว');
      expect(find.text('ข้อมูลสุขภาพ'), findsOneWidget);
      expect(find.text('O+'), findsOneWidget);
      await tapText(t, 'แก้ไขข้อมูล');
      await t.ensureVisible(find.byKey(const Key('profile-fullName')));
      await t.enterText(
        find.byKey(const Key('profile-fullName')),
        'ชื่อที่แก้ไข',
      );
      await tapText(t, 'บันทึกข้อมูล');
      expect(find.text('ชื่อที่แก้ไข'), findsOneWidget);
      await tapText(t, 'แก้ไขข้อมูล');
      await t.ensureVisible(find.byKey(const Key('profile-fullName')));
      await t.enterText(
        find.byKey(const Key('profile-fullName')),
        'ร่างที่ยกเลิก',
      );
      await tapText(t, 'ยกเลิกการแก้ไข');
      expect(find.text('ชื่อที่แก้ไข'), findsOneWidget);
      expect(find.text('ร่างที่ยกเลิก'), findsNothing);
    },
  );
  testWidgets(
    'family member profile is read-only and owner labels relationship without changing member role',
    (t) async {
      final b = ProfileFixture();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await tapText(t, 'ครอบครัว');
      expect(find.text('สมาชิก 2 คน'), findsOneWidget);
      expect(find.textContaining('/5'), findsNothing);
      await t.ensureVisible(find.byKey(const Key('member-relationship-b')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('member-relationship-b')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('member-relationship-input')),
        'แม่',
      );
      await tapText(t, 'บันทึกความสัมพันธ์');
      expect(find.text('แม่'), findsOneWidget);
      await t.ensureVisible(find.byKey(const Key('member-profile-b')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('member-profile-b')));
      await t.pumpAndSettle();
      expect(find.text('แพ้ยาสมมติ'), findsOneWidget);
      expect(find.text('แก้ไขข้อมูล'), findsNothing);
      expect(b.state['home']['family']['members'][1]['role'], 'member');
    },
  );
  testWidgets(
    'emergency contact validates phone, persists and can be removed',
    (t) async {
      final b = ProfileFixture();
      await t.pumpWidget(KinAlertApp(bridge: b));
      await tapText(t, 'ตั้งค่า');
      await tapText(t, 'ข้อมูลส่วนตัว');
      await tapText(t, 'แก้ไขข้อมูล');
      await tapText(t, 'เพิ่มผู้ติดต่อฉุกเฉิน');
      final contactName = find.widgetWithText(TextFormField, 'ชื่อผู้ติดต่อ');
      final contactPhone = find.widgetWithText(TextFormField, 'เบอร์ผู้ติดต่อ');
      await t.ensureVisible(contactName);
      await t.enterText(contactName, 'ญาติสมมติ');
      await t.ensureVisible(contactPhone);
      await t.enterText(contactPhone, 'invalid');
      await tapText(t, 'บันทึกข้อมูล');
      expect(find.text('ตรวจสอบเบอร์โทรศัพท์'), findsOneWidget);
      await t.ensureVisible(contactPhone);
      await t.enterText(contactPhone, '0891234567');
      await tapText(t, 'บันทึกข้อมูล');
      expect(find.text('ญาติสมมติ'), findsOneWidget);
      expect(find.text('0891234567'), findsOneWidget);
      await tapText(t, 'แก้ไขข้อมูล');
      await t.ensureVisible(find.byTooltip('ลบผู้ติดต่อ'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('ลบผู้ติดต่อ'));
      await t.pumpAndSettle();
      await tapText(t, 'บันทึกข้อมูล');
      expect(find.text('ยังไม่ระบุผู้ติดต่อฉุกเฉิน'), findsOneWidget);
    },
  );
  testWidgets(
    'ordinary family members have no controls to label another member',
    (t) async {
      final b = ProfileFixture();
      b.state['home']['uid'] = 'b';
      await t.pumpWidget(KinAlertApp(bridge: b));
      await tapText(t, 'ครอบครัว');
      expect(find.byKey(const Key('member-relationship-a')), findsNothing);
      expect(find.byKey(const Key('member-relationship-b')), findsNothing);
    },
  );
}
