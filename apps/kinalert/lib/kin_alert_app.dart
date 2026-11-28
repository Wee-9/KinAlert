import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import 'app_bridge.dart';
import 'ui/kin_theme.dart';
import 'ui/kin_widgets.dart';
import 'screens/profile_screen.dart';
import 'screens/nearby_screen.dart';
part 'screens/sos_screens.dart';
part 'screens/family_screens.dart';
part 'screens/incident_screens.dart';
part 'screens/settings_screens.dart';
part 'screens/ai_summary_screens.dart';

class KinAlertApp extends StatelessWidget {
  const KinAlertApp({super.key, this.bridge});
  final AppBridge? bridge;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'KindAlert',
    debugShowCheckedModeBanner: false,
    theme: kinTheme(),
    home: KinAlertPage(bridge: bridge ?? createAppBridge()),
  );
}

class KinAlertPage extends StatefulWidget {
  const KinAlertPage({super.key, required this.bridge});
  final AppBridge bridge;
  @override
  State<KinAlertPage> createState() => _KinAlertPageState();
}

class _KinAlertPageState extends State<KinAlertPage> {
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController(),
      familyName = TextEditingController(),
      invite = TextEditingController(),
      report = TextEditingController();
  Map<String, dynamic> s = {};
  String last = '', localError = '', subpage = '', historyFilter = 'all';
  String? _autoCallIncident, _observedSentIncident;
  String? _callAgencyId;
  bool _autoCallDismissed = false;
  int tab = 0, seenMessage = 0, pending = 0, emergencyPending = 0;
  bool typing = false, registration = false, showPassword = false;
  final fieldErrors = <String, String>{};
  Timer? timer;
  bool get busy => pending > 0 || s['openingIncident'] == true;
  bool get sosBusy => emergencyPending > 0;
  bool emergencyAction(String action) => const {
    'start',
    'finish',
    'cancel',
    'resume',
    'speech',
    'textMode',
    'sendNow',
    'retry',
    'pauseForNavigation',
  }.contains(action);
  bool get hasPendingSos => !['idle', 'cancelled', 'active'].contains(phase);
  void showCalls() {
    _callAgencyId = recommendedAgency(currentAi)?['id'];
    act('pauseForNavigation');
    page('calls');
  }

  Map<String, dynamic> get home =>
      (s['home'] as Map?)?.cast<String, dynamic>() ?? {};
  Map<String, dynamic>? get family =>
      (home['family'] as Map?)?.cast<String, dynamic>();
  Map<String, dynamic> get sos =>
      (s['sos'] as Map?)?.cast<String, dynamic>() ?? {};
  String get phase => sos['phase']?.toString() ?? 'idle';
  List<Map<String, dynamic>> get members =>
      ((family?['members'] as List?) ?? [])
          .map((v) => (v as Map).cast<String, dynamic>())
          .toList();
  List<Map<String, dynamic>> get recipients =>
      members.where((m) => m['uid'] != home['uid']).toList();
  bool get inFlow =>
      tab == 0 &&
      subpage.isEmpty &&
      s['detail'] == null &&
      !['idle', 'cancelled'].contains(phase);
  void change(VoidCallback fn) {
    if (mounted) setState(fn);
  }

  void page(String value) => change(() {
    _autoCallIncident = null;
    _autoCallDismissed = true;
    subpage = value;
    if (value != 'calls') _callAgencyId = null;
  });
  String? profileTargetUid;
  Future<void> openProfile([String? uid]) async {
    profileTargetUid = uid;
    change(() {
      s['profile'] = null;
      _autoCallIncident = null;
      _autoCallDismissed = true;
      subpage = 'profile';
    });
    await act(
      uid == null || uid == home['uid'] ? 'openProfile' : 'openMemberProfile',
      uid == null ? const {} : {'uid': uid},
    );
  }

  void navigate(int value) => change(() {
    _autoCallIncident = null;
    _autoCallDismissed = true;
    if (subpage == 'profile') {
      unawaited(widget.bridge.run('closeProfile', const {}));
    }
    tab = value;
    subpage = '';
  });
  @override
  void initState() {
    super.initState();
    refresh();
    timer = Timer.periodic(const Duration(milliseconds: 250), (_) => refresh());
  }

  void refresh() {
    try {
      final value = widget.bridge.read();
      if (value == last || !mounted) return;
      last = value;
      final next = jsonDecode(value) as Map<String, dynamic>;
      final oldUid = (s['home'] as Map?)?['uid'];
      final newUid = (next['home'] as Map?)?['uid'];
      if (oldUid != null && oldUid != newUid) {
        for (final c in [report, invite, name, familyName, email, password]) {
          c.clear();
        }
        tab = 0;
        subpage = '';
        typing = false;
        seenMessage = 0;
        profileTargetUid = null;
        _autoCallIncident = null;
        _observedSentIncident = null;
        _autoCallDismissed = true;
        _callAgencyId = null;
        historyFilter = 'all';
        fieldErrors.clear();
        localError = '';
        showPassword = false;
        ScaffoldMessenger.maybeOf(context)?.clearMaterialBanners();
      }
      if (subpage == 'create' && (next['home'] as Map?)?['family'] != null) {
        subpage = '';
      }
      if (invite.text.isEmpty &&
          (next['inviteCode'] ?? '').toString().isNotEmpty) {
        invite.text = next['inviteCode'].toString();
      }
      updateAutomaticCalls(
        next,
        accountChanged: oldUid != null && oldUid != newUid,
      );
      change(() => s = next);
      final seq = (next['foregroundMessageSequence'] as num?)?.toInt() ?? 0;
      if (seq > seenMessage) {
        seenMessage = seq;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final messenger = ScaffoldMessenger.of(context);
          messenger.clearMaterialBanners();
          messenger.showMaterialBanner(
            MaterialBanner(
              leading: const Icon(
                Icons.notifications_active,
                color: KinColors.red,
              ),
              content: const Text(
                'KindAlert: มีการแจ้งเหตุหรืออัปเดตในครอบครัว',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    messenger.clearMaterialBanners();
                    act('openNotification');
                  },
                  child: const Text('เปิดดู'),
                ),
                TextButton(
                  onPressed: messenger.clearMaterialBanners,
                  child: const Text('ปิด'),
                ),
              ],
            ),
          );
        });
      }
    } catch (_) {
      change(() => localError = 'อ่านสถานะแอปไม่ได้ ลองเปิดใหม่');
    }
  }

  void updateAutomaticCalls(
    Map<String, dynamic> next, {
    required bool accountChanged,
  }) {
    final nextSos = next['sos'] as Map?;
    final sent = next['sentIncident'] as Map?;
    final nextHome = next['home'] as Map?;
    final receipt = nextSos?['receipt'] as Map?;
    final id = receipt?['incidentId'];
    final familyId = (nextHome?['family'] as Map?)?['id'];
    final ai = next['sentAi'] as Map?;
    final current =
        next['signedIn'] == true &&
        !accountChanged &&
        nextSos?['phase'] == 'active' &&
        id is String &&
        id.isNotEmpty &&
        sent?['id'] == id &&
        familyId != null &&
        sent?['familyId'] == familyId;
    final key = current ? '${nextHome?['uid']}/$familyId/$id' : null;
    final inSenderPage =
        tab == 0 &&
        subpage.isEmpty &&
        next['detail'] == null &&
        next['openingIncident'] != true;
    if (key == null || !inSenderPage) _autoCallIncident = null;
    if (key != null && key != _observedSentIncident) {
      _observedSentIncident = key;
      if (inSenderPage &&
          !_autoCallDismissed &&
          (ai?['state'] == 'pending' ||
              ['counting', 'submitting', 'retry'].contains(phase))) {
        _autoCallIncident = key;
      }
    }
    if (_autoCallIncident != key || key == null) return;
    if (ai?['state'] == 'pending') return;
    _autoCallIncident = null;
    final agency = recommendedAgency(ai);
    if (inSenderPage &&
        sent?['status'] == 'active' &&
        ai?['state'] == 'ready' &&
        agency != null) {
      final agencyId = agency['id']!;
      _callAgencyId = agencyId;
      subpage = 'calls';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _autoCallDismissed ||
            s['signedIn'] != true ||
            s['openingIncident'] == true ||
            subpage != 'calls' ||
            _callAgencyId != agencyId ||
            home['uid'] != nextHome?['uid'] ||
            family?['id'] != familyId ||
            (sos['receipt'] as Map?)?['incidentId'] != id ||
            phase != 'active' ||
            s['detail'] != null ||
            (s['sentIncident'] as Map?)?['status'] != 'active') {
          return;
        }
        unawaited(act('call', {'id': agencyId}));
      });
    }
  }

  Future<void> act(
    String action, [
    Map<String, String> values = const {},
  ]) async {
    change(() {
      localError = '';
      fieldErrors.clear();
    });
    if (!validateInput(action, values)) return;
    if (const [
      'start',
      'resetSos',
      'openIncident',
      'openNotification',
      'logout',
      'status',
    ].contains(action)) {
      _autoCallIncident = null;
      _autoCallDismissed = action != 'start';
    }
    if (action == 'start') {
      _callAgencyId = null;
      report.clear();
      typing = values['textOnly'] == 'true';
    }
    final emergency = emergencyAction(action);
    change(() {
      pending++;
      if (emergency) emergencyPending++;
    });
    try {
      await widget.bridge.run(action, values);
    } catch (_) {
      localError = 'ยังทำรายการไม่สำเร็จ ตรวจเครือข่าย';
    } finally {
      if (['login', 'register'].contains(action)) password.clear();
      if (mounted) {
        change(() {
          pending = pending > 0 ? pending - 1 : 0;
          if (emergency) {
            emergencyPending = emergencyPending > 0 ? emergencyPending - 1 : 0;
          }
        });
        refresh();
      }
    }
  }

  bool validateInput(String action, Map<String, String> values) {
    void invalid(String label, String message) => fieldErrors[label] = message;
    if (['login', 'register', 'resetPassword'].contains(action)) {
      if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
          .hasMatch(values['email'] ?? '')) {
        invalid('อีเมล', 'กรอกอีเมลให้ถูกต้อง');
      }
      if (action != 'resetPassword' && (values['password'] ?? '').isEmpty) {
        invalid('รหัสผ่าน อย่างน้อย 6 ตัว', 'กรอกรหัสผ่าน');
      } else if (action == 'register' &&
          (values['password'] ?? '').length < 6) {
        invalid('รหัสผ่าน อย่างน้อย 6 ตัว', 'ตั้งรหัสผ่านอย่างน้อย 6 ตัวอักษร');
      }
    }
    if (['createFamily', 'acceptInvite'].contains(action)) {
      final label = (values['displayName'] ?? '').trim();
      if (label.isEmpty || label.length > 60) {
        invalid(
          'ชื่อที่ให้ครอบครัวเห็น',
          label.isEmpty
              ? 'กรอกชื่อที่ให้ครอบครัวเห็น'
              : 'ใช้ชื่อไม่เกิน 60 ตัวอักษร',
        );
      }
      if (action == 'createFamily') {
        final title = (values['name'] ?? '').trim();
        if (title.isEmpty || title.length > 80) {
          invalid(
            'ชื่อกลุ่มครอบครัว',
            title.isEmpty
                ? 'กรอกชื่อกลุ่มครอบครัว'
                : 'ใช้ชื่อกลุ่มไม่เกิน 80 ตัวอักษร',
          );
        }
      } else if ((values['token'] ?? '').trim().isEmpty) {
        invalid('ลิงก์หรือรหัสคำเชิญ', 'วางลิงก์หรือรหัสคำเชิญที่ได้รับ');
      }
    }
    if (fieldErrors.isNotEmpty) {
      change(() {});
      return false;
    }
    return true;
  }

  void dismissFeedback() {
    change(() {
      localError = '';
      s['error'] = '';
      s['notice'] = '';
    });
    unawaited(
      widget.bridge.run('dismissFeedback', const {}).catchError((_) {}),
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    for (final c in [email, password, name, familyName, invite, report]) {
      c.dispose();
    }
    super.dispose();
  }

  Widget gap([double height = 12]) => SizedBox(height: height);
  Widget heading(String title, [String? subtitle]) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
        if (subtitle != null) ...[
          gap(6),
          Text(
            subtitle,
            style: const TextStyle(
              color: KinColors.muted,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ],
    ),
  );
  Widget card(List<Widget> children, {Color color = Colors.white}) => KinCard(
    color: color,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
  Widget button(
    String text,
    String action, {
    Map<String, String> values = const {},
    IconData icon = Icons.arrow_forward,
    bool outlined = false,
    bool enabled = true,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: outlined
        ? OutlinedButton.icon(
            onPressed: enabled && !(emergencyAction(action) ? sosBusy : busy)
                ? () => act(action, values)
                : null,
            icon: Icon(icon),
            label: Text(text, textAlign: TextAlign.center),
          )
        : FilledButton.icon(
            onPressed: enabled && !(emergencyAction(action) ? sosBusy : busy)
                ? () => act(action, values)
                : null,
            icon: Icon(icon),
            label: Text(text, textAlign: TextAlign.center),
          ),
  );
  Widget field(
    TextEditingController c,
    String label, {
    bool secret = false,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: c,
      obscureText: secret && !showPassword,
      maxLines: lines,
      autocorrect: !secret,
      enableSuggestions: !secret,
      autofillHints: secret
          ? const [AutofillHints.password]
          : label.contains('อีเมล')
          ? const [AutofillHints.email]
          : null,
      textInputAction: lines > 1
          ? TextInputAction.newline
          : TextInputAction.next,
      onChanged: (_) {
        if (fieldErrors.containsKey(label)) {
          change(() => fieldErrors.remove(label));
        }
      },
      keyboardType: label.contains('อีเมล')
          ? TextInputType.emailAddress
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        errorText: fieldErrors[label],
        suffixIcon: secret
            ? IconButton(
                tooltip: showPassword ? 'ซ่อนรหัสผ่าน' : 'แสดงรหัสผ่าน',
                onPressed: () => change(() => showPassword = !showPassword),
                icon: Icon(
                  showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null,
      ),
    ),
  );
  String time(dynamic v) => v is num
      ? DateTime.fromMillisecondsSinceEpoch(v.toInt())
            .toLocal()
            .toString()
            .substring(0, 16)
      : 'ยังไม่มีข้อมูล';
  String displayName(dynamic uid) =>
      members
          .where((m) => m['uid'] == uid)
          .map((m) => m['displayName'].toString())
          .firstOrNull ??
      'สมาชิก';
  String status(dynamic v) => switch (v) {
    'active' => 'กำลังดำเนินอยู่',
    'resolved' => 'จบแล้ว',
    'cancelled' => 'ยกเลิกแล้ว',
    _ => 'รอข้อมูล',
  };
  Widget statusPill(dynamic v) => KinPill(
    status(v),
    color: v == 'resolved'
        ? KinColors.green
        : v == 'active'
        ? KinColors.amber
        : KinColors.red,
    background: v == 'resolved'
        ? const Color(0xffe6f6ec)
        : v == 'active'
        ? const Color(0xfffff0d5)
        : KinColors.blush,
  );
  String errorText(String e) => switch (e) {
    'requires_home_screen' => 'เปิด Safari → แชร์ → เพิ่มไปยังหน้าจอโฮม แล้วเปิดจากไอคอนเพื่อรับแจ้งเตือน',
    'notification_permission_denied' =>
      'ยังไม่อนุญาตแจ้งเตือน เปิดในการตั้งค่า iPhone/iPad ได้',
    'family_required' => 'สร้างครอบครัวหรือรับคำเชิญก่อนเริ่มแจ้งเหตุ',
    'device_limit' => 'ลงทะเบียนครบ 2 อุปกรณ์แล้ว ถอนเครื่องเก่าก่อน',
    'invite_expired' => 'คำเชิญหมดอายุ ให้เจ้าของสร้างใหม่',
    'invite_used' => 'คำเชิญนี้ใช้แล้ว ให้เจ้าของสร้างใหม่',
    'family_full' => 'ครอบครัวครบ 5 คนแล้ว',
    'already_in_family' => 'บัญชีนี้มีครอบครัวแล้ว หนึ่งบัญชีอยู่ได้หนึ่งกลุ่ม',
    'forbidden' => 'ไม่มีสิทธิ์ดูเหตุนี้ หรือไม่ได้เป็นสมาชิกแล้ว',
    'auth/invalid-credential' => 'อีเมลหรือรหัสผ่านไม่ถูกต้อง',
    'auth/email-already-in-use' => 'อีเมลนี้มีบัญชีแล้ว เลือกเข้าสู่ระบบ',
    'auth/invalid-email' => 'รูปแบบอีเมลไม่ถูกต้อง ตรวจอีเมลแล้วลองใหม่',
    'auth/weak-password' => 'ตั้งรหัสผ่านอย่างน้อย 6 ตัวอักษร',
    'auth/too-many-requests' => 'ลองหลายครั้งเกินไป รอสักครู่แล้วลองใหม่',
    'auth/network-request-failed' =>
      'เชื่อมต่อบัญชีไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองใหม่',
    'auth/user-disabled' => 'บัญชีนี้ถูกระงับ ติดต่อผู้ดูแลโครงการ',
    'push_unsupported' || 'unsupported' => 'เบราว์เซอร์นี้ยังรับ Push ไม่ได้ บน iPhone/iPad ให้เปิดจากไอคอนหน้าจอโฮม',
    'not_signed_in' ||
    'session_changed' => 'บัญชีเปลี่ยนหรือหมดอายุ เข้าสู่ระบบแล้วลองใหม่',
    'invalid_text' => 'ตรวจข้อความและชื่อที่กรอก ต้องไม่ว่างหรือยาวเกินกำหนด',
    'clipboard_unavailable' =>
      'คัดลอกอัตโนมัติไม่ได้ แตะค้างที่ลิงก์คำเชิญเพื่อคัดลอกเอง',
    'device_revoked_local_cleanup_pending' => 'ถอนอุปกรณ์บนเซิร์ฟเวอร์แล้ว แต่ล้างการรับแจ้งเตือนในเบราว์เซอร์ยังไม่ครบ ตรวจเครือข่ายก่อนเปิดรับใหม่',
    'TimeoutError' ||
    'api_failed' ||
    'Failed to fetch' => 'เชื่อมเซิร์ฟเวอร์ไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองใหม่',
    'ai_not_configured' => 'AI ยังไม่พร้อม เหตุจริงใช้ข้อความเดิมได้',
    'ai_daily_limit' => 'ครบโควต้าทดลอง AI วันนี้แล้ว',
    _ => 'ยังทำรายการไม่สำเร็จ ($e) ตรวจเครือข่ายหรือลองใหม่',
  };
  void back() {
    _autoCallIncident = null;
    _autoCallDismissed = true;
    if (subpage == 'profile') {
      unawaited(widget.bridge.run('closeProfile', const {}));
    }
    if (subpage.isNotEmpty) {
      page('');
      return;
    }
    if (s['detail'] != null) {
      act('closeIncident');
      return;
    }
    if (['listening', 'counting', 'paused'].contains(phase)) {
      act('cancel');
      return;
    }
    if (phase == 'active') {
      act('resetSos');
    }
  }

  @override
  Widget build(BuildContext context) {
    final signed = s['signedIn'] == true;
    final serverError = (s['error'] ?? '').toString();
    final error = localError.isNotEmpty
        ? localError
        : serverError.isNotEmpty
        ? errorText(serverError)
        : '';
    final showBack =
        s['detail'] != null ||
        subpage.isNotEmpty ||
        (inFlow && !['retry', 'submitting'].contains(phase));
    Widget content;
    if (subpage == 'calls') {
      content = callsScreen();
    } else if (!signed) {
      content = loginScreen();
    } else if (s['detail'] is Map) {
      content = incidentScreen((s['detail'] as Map).cast<String, dynamic>());
    } else if (subpage == 'profile') {
      final data = (s['profile'] as Map?)?.cast<String, dynamic>();
      content = PersonalInfoScreen(
        key: ValueKey('profile-${data?['uid'] ?? 'loading'}'),
        data: data,
        currentUid: home['uid']?.toString() ?? '',
        loading: busy,
        onRetry: () => openProfile(profileTargetUid),
        onSave: (profile) async {
          await act('saveProfile', {'profile': jsonEncode(profile)});
          return localError.isEmpty && (s['error'] ?? '').toString().isEmpty;
        },
      );
    } else if (subpage == 'inbox') {
      content = historyScreen(inbox: true);
    } else {
      content = switch (tab) {
        0 => sosScreen(),
        1 => familyScreen(),
        2 => historyScreen(),
        3 => NearbyScreen(
          key: ValueKey('nearby-${home['uid']}'),
          data: (s['nearby'] as Map?)?.cast<String, dynamic>() ?? {},
          onLoad: () => act('nearbyLoad'),
          onDirections: (id) => act('nearbyDirections', {'id': id}),
        ),
        _ => settingsScreen(),
      };
    }
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: showBack
            ? IconButton(
                tooltip: 'กลับ',
                onPressed: back,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: showBack
            ? null
            : const FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: KinBrand(),
              ),
        actions: [
          if (signed && !inFlow && !hasPendingSos && subpage != 'calls')
            IconButton(
              tooltip: 'กล่องเหตุ',
              onPressed: () => page('inbox'),
              icon: const Icon(Icons.notifications_none),
            ),
          if (signed && !inFlow && !hasPendingSos && subpage != 'calls')
            IconButton(
              tooltip: 'รีเฟรช',
              onPressed: () => act('refresh'),
              icon: const Icon(Icons.refresh),
            ),
          const SizedBox(width: 12),
        ],
      ),
      bottomNavigationBar:
          signed &&
              !inFlow &&
              !hasPendingSos &&
              s['detail'] == null &&
              subpage != 'calls'
          ? NavigationBar(
              selectedIndex: tab,
              onDestinationSelected: navigate,
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.notifications_none),
                  selectedIcon: Icon(Icons.notifications_active),
                  label: 'แจ้งเหตุ',
                ),
                NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: 'ครอบครัว',
                ),
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: 'ประวัติ',
                ),
                NavigationDestination(
                  icon: Icon(Icons.map_outlined),
                  selectedIcon: Icon(Icons.map),
                  label: 'แผนที่',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'ตั้งค่า',
                ),
              ],
            )
          : null,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              key: ValueKey('page-$tab-$subpage-${s['detail'] != null}'),
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.sizeOf(context).width > 600 ? 28 : 20,
                vertical: 24,
              ),
              children: [
                if (busy)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(),
                  ),
                if (s['online'] == false)
                  const KinNotice(
                    'ออฟไลน์: ยังยืนยันการส่งครอบครัวไม่ได้ ปุ่มโทรยังเปิดได้',
                    icon: Icons.wifi_off,
                    color: KinColors.amber,
                    background: Color(0xfffff4df),
                  ),
                if (error.isNotEmpty)
                  KinNotice(
                    error,
                    icon: Icons.error_outline,
                    color: KinColors.red,
                    background: KinColors.blush,
                  ),
                if ((s['notice'] ?? '').toString().isNotEmpty)
                  KinNotice(s['notice'].toString()),
                if (error.isNotEmpty ||
                    (s['notice'] ?? '').toString().isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: 'ปิดข้อความ',
                      onPressed: dismissFeedback,
                      icon: const Icon(Icons.close),
                    ),
                  ),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
