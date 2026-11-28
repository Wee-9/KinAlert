import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinalert/kin_alert_app.dart';
import 'package:kinalert/ui/kin_theme.dart';

import 'kinalert_ui_test.dart' show KinFixture;
import 'profile_test.dart' show ProfileFixture;

void main() {
  testWidgets('capture KinAlert reference states for visual QA', (t) async {
    await t.runAsync(() async {
      for (final family in ['Sarabun']) {
        final font = FontLoader(family);
        for (final path in [
          'assets/fonts/Sarabun-Regular.ttf',
          'assets/fonts/Sarabun-Medium.ttf',
          'assets/fonts/Sarabun-SemiBold.ttf',
          'assets/fonts/Sarabun-Bold.ttf',
          'assets/fonts/Sarabun-ExtraBold.ttf',
        ]) {
          font.addFont(
            File(path).readAsBytes().then((b) => ByteData.sublistView(b)),
          );
        }
        await font.load();
      }
      final icons = FontLoader('MaterialIcons');
      icons.addFont(
        File(
          'D:/Flutter/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        ).readAsBytes().then((b) => ByteData.sublistView(b)),
      );
      await icons.load();
    });
    for (final size in [const Size(390, 844), const Size(768, 1024)]) {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      for (final scene in [
        'home',
        'family',
        'join',
        'listening',
        'counting',
        'stored',
        'inbox',
        'self',
        'witness',
        'timeline',
        'history',
        'settings',
        'preparation',
        'push-denied',
        'form-error',
        'family-ai',
        'family-ai-pending',
        'family-ai-unavailable',
        'sender-ai',
        'login',
        'profile',
        'profile-edit',
        'profile-contacts',
        'profile-member',
        'register',
        'create',
        'paused',
        'submitting',
        'retry',
        'calls',
        'history-empty',
        'nearby-idle',
        'nearby-ready',
        'nearby-error',
      ]) {
        final b = scene.startsWith('profile') ? ProfileFixture() : KinFixture();
        if (b is ProfileFixture) {
          b.profile['emergencyContacts'] = [
            {
              'name': 'ผู้ติดต่อสมมติ',
              'phone': '0891234567',
              'relationship': 'แม่',
            },
          ];
        }
        final at = DateTime(2026, 11, 1, 14, 32).millisecondsSinceEpoch;
        if (scene == 'login' || scene == 'register') {
          b.state = {'configured': true, 'signedIn': false};
        }
        if (scene == 'form-error') {
          b.state = {'configured': true, 'signedIn': false};
        }
        if (scene == 'push-denied') {
          b.state.addAll({
            'notificationPermission': 'denied',
            'isIos': true,
            'currentInstallationId': 'this',
          });
        }
        if (scene == 'join' || scene == 'create') {
          b.state['home']['family'] = null;
        }
        if ([
          'listening',
          'counting',
          'stored',
          'sender-ai',
          'paused',
          'submitting',
          'retry',
        ].contains(scene)) {
          b.state['sos'] = {
            'phase': ['stored', 'sender-ai'].contains(scene) ? 'active' : scene,
            'seconds': 5,
            'reporterRole': 'self',
            'text': 'รถเสียอยู่ข้างทาง ต้องการให้ครอบครัวติดต่อกลับ',
            'location': {'latitude': 13.75, 'longitude': 100.5},
            'receipt': {'incidentId': 'i', 'pushState': 'pending'},
          };
          b.state['speechText'] =
              'รถเสียอยู่ข้างทาง ต้องการให้ครอบครัวติดต่อกลับ';
          b.state['speechStatus'] = 'กำลังฟัง…';
        }
        if ([
          'self',
          'witness',
          'timeline',
          'family-ai',
          'family-ai-pending',
          'family-ai-unavailable',
        ].contains(scene)) {
          b.state['detail'] = {
            'id': 'i',
            'revision': 1,
            'senderUid': scene == 'timeline' ? 'a' : 'b',
            'senderName': scene == 'timeline' ? 'คุณ' : 'คุณแม่',
            'reporterRole': scene == 'witness' ? 'witness' : 'self',
            'originalText': scene == 'witness'
                ? 'พบคนล้มอยู่ริมทาง'
                : 'รถเสียอยู่ข้างทาง ต้องการให้ครอบครัวติดต่อกลับ',
            'summary': scene == 'witness'
                ? 'พบคนล้มอยู่ริมทาง'
                : 'รถเสียอยู่ข้างทาง ต้องการให้ครอบครัวติดต่อกลับ',
            'analysisSource': 'rules',
            'status': 'active',
            'createdAt': at,
            'location': {
              'latitude': 13.75,
              'longitude': 100.5,
              'accuracyMeters': 25,
              'capturedAt': DateTime.fromMillisecondsSinceEpoch(at)
                  .toUtc()
                  .toIso8601String(),
            },
            'recipientUids': ['b'],
            'acks': scene == 'timeline'
                ? {
                    'b': {'openedAt': at + 60000, 'acknowledgedAt': at + 90000},
                  }
                : {},
            'deliveries': {
              'd': {'revision': 1, 'state': 'accepted'},
            },
          };
        }
        if (scene.startsWith('family-ai')) {
          b.state['detail']['ai'] = scene == 'family-ai-pending'
              ? {'state': 'pending'}
              : scene == 'family-ai-unavailable'
              ? {'state': 'unavailable', 'reason': 'provider_unavailable'}
              : {
                  'state': 'ready',
                  'summary': 'รถเสียอยู่ข้างทาง ต้องการให้ครอบครัวติดต่อกลับ',
                  'requestedHelp': 'ต้องการให้ครอบครัวติดต่อกลับ',
                  'category': 'vehicle_issue',
                  'suggestedAgencyIds': [],
                  'uncertainty': true,
                };
        }
        if (scene == 'sender-ai') {
          b.state['sentAi'] = {
            'state': 'ready',
            'summary': 'รถเสียอยู่ข้างทาง ต้องการให้ครอบครัวติดต่อกลับ',
            'requestedHelp': 'ต้องการให้ครอบครัวติดต่อกลับ',
            'category': 'vehicle_issue',
            'suggestedAgencyIds': [],
            'uncertainty': false,
          };
        }
        final key = GlobalKey();
        if (scene == 'history-empty') b.state['incidents'] = [];
        if (scene.startsWith('nearby')) {
          b.state['nearby'] = {
            'status': scene == 'nearby-idle'
                ? 'idle'
                : scene == 'nearby-error'
                ? 'error'
                : 'ready',
            'error': 'permission_denied',
            'updatedAt': at,
            'source': 'thailand_catalog',
            'dataDate': '2026-11-02',
            'location': scene == 'nearby-ready'
                ? {'latitude': 13.75, 'longitude': 100.5, 'accuracyMeters': 20}
                : null,
            'places': scene == 'nearby-ready'
                ? [
                    {
                      'id': 'hospital-1',
                      'name': 'โรงพยาบาลตัวอย่าง',
                      'type': 'hospital',
                      'distanceMeters': 850,
                      'latitude': 13.751,
                      'longitude': 100.501,
                    },
                    {
                      'id': 'police-1',
                      'name': 'สถานีตำรวจตัวอย่าง',
                      'type': 'police',
                      'distanceMeters': 1300,
                      'latitude': 13.752,
                      'longitude': 100.503,
                    },
                  ]
                : [],
          };
        }
        await t.pumpWidget(
          MaterialApp(
            theme: kinTheme().copyWith(
              textTheme: kinTheme().textTheme.apply(fontFamily: 'Sarabun'),
            ),
            home: RepaintBoundary(
              key: key,
              child: KinAlertPage(bridge: b),
            ),
          ),
        );
        await t.runAsync(() async {
          await precacheImage(
            const AssetImage('assets/brand/app-icon.png'),
            key.currentContext!,
          );
        });
        await t.pumpAndSettle();
        if (['family', 'join', 'create'].contains(scene)) {
          await t.tap(find.text('ครอบครัว'));
          await t.pumpAndSettle();
        }
        if (['history', 'history-empty'].contains(scene)) {
          await t.tap(find.text('ประวัติ'));
          await t.pumpAndSettle();
        }
        if (scene == 'inbox') {
          await t.tap(find.byTooltip('กล่องเหตุ'));
          await t.pumpAndSettle();
        }
        if (['settings', 'push-denied'].contains(scene)) {
          await t.tap(find.text('ตั้งค่า'));
          await t.pumpAndSettle();
        }
        if (scene == 'form-error') {
          await t.ensureVisible(
            find.widgetWithText(FilledButton, 'เข้าสู่ระบบ'),
          );
          await t.pumpAndSettle();
          await t.tap(find.widgetWithText(FilledButton, 'เข้าสู่ระบบ'));
          await t.pumpAndSettle();
        }
        if (scene.startsWith('profile')) {
          await t.tap(
            find.text(scene == 'profile-member' ? 'ครอบครัว' : 'ตั้งค่า'),
          );
          await t.pumpAndSettle();
          final target = scene == 'profile-member'
              ? find.byKey(const Key('member-profile-b'))
              : find.text('ข้อมูลส่วนตัว');
          await t.ensureVisible(target);
          await t.pumpAndSettle();
          await t.tap(target);
          await t.pumpAndSettle();
          if (scene == 'profile-edit') {
            await t.tap(find.text('แก้ไขข้อมูล'));
            await t.pumpAndSettle();
          }
          if (scene == 'profile-contacts') {
            await t.ensureVisible(find.text('ผู้ติดต่อฉุกเฉิน'));
            await t.pumpAndSettle();
          }
        }
        if (scene == 'create') {
          await t.ensureVisible(find.text('สร้างครอบครัวใหม่'));
          await t.pumpAndSettle();
          await t.tap(find.text('สร้างครอบครัวใหม่'));
          await t.pumpAndSettle();
        }
        if (scene == 'register') {
          await t.ensureVisible(find.text('ยังไม่มีบัญชี? สร้างบัญชีใหม่'));
          await t.pumpAndSettle();
          await t.tap(find.text('ยังไม่มีบัญชี? สร้างบัญชีใหม่'));
          await t.pumpAndSettle();
        }
        if (scene == 'calls') {
          await t.ensureVisible(find.text('โทรขอความช่วยเหลือ'));
          await t.pumpAndSettle();
          await t.tap(find.text('โทรขอความช่วยเหลือ'));
          await t.pumpAndSettle();
        }
        if (scene.startsWith('nearby')) {
          await t.tap(find.text('แผนที่'));
          await t.pumpAndSettle();
        }
        if (scene == 'preparation') {
          await t.ensureVisible(find.byKey(const Key('preparation-summary')));
          await t.pumpAndSettle();
        }
        if (scene == 'timeline') {
          await t.ensureVisible(find.text('การตอบกลับจากครอบครัว'));
          await t.pumpAndSettle();
          await t.tap(find.text('การตอบกลับจากครอบครัว'));
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull, reason: '$scene-$size');
        await t.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 1);
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!.buffer.asUint8List();
          final output = File(
            '../../.tools/qa/kinalert/${size.width.toInt()}-$scene.png',
          );
          await output.parent.create(recursive: true);
          await output.writeAsBytes(bytes);
          image.dispose();
        });
        await t.pumpWidget(const SizedBox.shrink());
        await t.pumpAndSettle();
      }
    }
    t.view.resetPhysicalSize();
    t.view.resetDevicePixelRatio();
  }, skip: !const bool.fromEnvironment('CAPTURE_UI'));
}
