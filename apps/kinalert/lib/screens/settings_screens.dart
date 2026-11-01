part of '../kin_alert_app.dart';

extension _SettingsScreens on _KinAlertPageState {
  Widget loginScreen() {
    final configured = s['configured'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          'ให้ครอบครัวอยู่ใกล้\nในวันที่คุณต้องการ',
          'แจ้งเหตุด้วยเสียงและพิกัด ถึงคนที่คุณไว้ใจ',
        ),
        if (!configured)
          const KinNotice(
            'ยังไม่ได้ตั้งค่า Firebase/API หรือกำลังโหลดระบบ',
            icon: Icons.cloud_outlined,
          ),
        card([
          Text(
            registration ? 'สร้างบัญชี KinAlert' : 'เข้าสู่ระบบ KinAlert',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          gap(16),
          field(email, 'อีเมล'),
          field(password, 'รหัสผ่าน อย่างน้อย 6 ตัว', secret: true),
          FilledButton.icon(
            onPressed: configured && !busy
                ? () => act(registration ? 'register' : 'login', {
                    'email': email.text.trim(),
                    'password': password.text,
                  })
                : null,
            icon: Icon(registration ? Icons.person_add_alt_1 : Icons.login),
            label: Text(registration ? 'สร้างบัญชีใหม่' : 'เข้าสู่ระบบ'),
          ),
          gap(),
          TextButton(
            onPressed: () => change(() => registration = !registration),
            child: Text(
              registration
                  ? 'มีบัญชีแล้ว เข้าสู่ระบบ'
                  : 'ยังไม่มีบัญชี? สร้างบัญชีใหม่',
            ),
          ),
          TextButton(
            onPressed: configured && !busy
                ? () => act('resetPassword', {'email': email.text.trim()})
                : null,
            child: const Text('ส่งอีเมลตั้งรหัสผ่านใหม่'),
          ),
        ]),
        const KinNotice(
          'แต่ละคนใช้บัญชีของตนเอง แล้วเข้าร่วมครอบครัวด้วยคำเชิญ',
          icon: Icons.family_restroom,
        ),
        const Text(
          'iPhone / iPad: เปิด Safari → แชร์ → เพิ่มไปยังหน้าจอโฮม',
          style: TextStyle(fontSize: 13, color: KinColors.muted),
        ),
        gap(),
        OutlinedButton.icon(
          onPressed: showCalls,
          icon: const Icon(Icons.call),
          label: const Text('โทรขอความช่วยเหลือ'),
        ),
      ],
    );
  }

  Widget readinessRow(
    IconData icon,
    String title,
    String detail,
    bool confirmed,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: KinColors.muted, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              gap(2),
              Text(
                detail,
                style: const TextStyle(color: KinColors.muted, fontSize: 13),
              ),
            ],
          ),
        ),
        Icon(
          confirmed ? Icons.check_circle : Icons.info_outline,
          color: confirmed ? KinColors.green : KinColors.amber,
          size: 22,
        ),
      ],
    ),
  );
  Widget settingsScreen() {
    final speech = s['speechTestPassed'] == true;
    final gps = s['gpsTestPassed'] == true;
    final permission = s['notificationPermission'];
    final pushEnabled = permission == 'granted' && s['registered'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('ตั้งค่า', 'เตรียมพร้อมไว้ เพื่อแจ้งเหตุได้เร็วขึ้น'),
        card([
          const Text(
            'ความพร้อมของอุปกรณ์',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          gap(10),
          readinessRow(
            Icons.mic_none,
            'ไมโครโฟน',
            speech ? 'เคยรับข้อความเสียงแล้ว' : 'ยังไม่ได้ทดสอบรับข้อความเสียง',
            speech,
          ),
          readinessRow(
            Icons.my_location,
            'ตำแหน่ง GPS',
            gps
                ? 'อ่านตำแหน่งได้ในการทดสอบล่าสุด'
                : 'ยังไม่มีผลอ่านตำแหน่งสำเร็จ',
            gps,
          ),
          readinessRow(
            Icons.notifications_outlined,
            'การแจ้งเตือน',
            permission == 'denied'
                ? 'ปิดสิทธิ์แจ้งเตือนในอุปกรณ์นี้'
                : permission == 'unsupported'
                ? 'เบราว์เซอร์นี้ยังรับ Push ไม่ได้'
                : pushEnabled
                ? 'อนุญาตแจ้งเตือนและลงทะเบียนแล้ว'
                : permission == 'granted'
                ? 'อนุญาตแล้ว แต่ยังไม่ได้ลงทะเบียน'
                : 'ยังไม่ได้เปิดสิทธิ์แจ้งเตือนบนเครื่องนี้',
            pushEnabled,
          ),
          if (permission == 'denied')
            const KinNotice(
              'เปิด Settings → Notifications → KinAlert → Allow Notifications แล้วกลับมาเปิดรับแจ้งเตือนอีกครั้ง บนเบราว์เซอร์คอมให้ตรวจสิทธิ์ของเว็บไซต์',
            ),
          if (s['registered'] == true && !pushEnabled)
            const Text(
              'มีรายการลงทะเบียนบนเซิร์ฟเวอร์ แต่สิทธิ์ของเครื่องยังไม่พร้อม',
              style: TextStyle(fontSize: 13, color: KinColors.muted),
            ),
          gap(),
          button(
            'เปิดรับแจ้งเตือน',
            'push',
            outlined: true,
            icon: Icons.notifications_active_outlined,
          ),
          if (s['isIos'] == true && s['standalone'] != true)
            const KinNotice(
              'iPhone / iPad ต้องเพิ่มลงหน้าจอโฮม แล้วเปิดจากไอคอนก่อนเปิดรับ Push',
            ),
          button(
            'ทดสอบไมค์โดยไม่ส่งเหตุ',
            'testSpeech',
            outlined: true,
            icon: Icons.mic_none,
          ),
          if ((s['speechStatus'] ?? '').toString().isNotEmpty)
            Text(
              s['speechStatus'].toString(),
              style: const TextStyle(color: KinColors.muted, fontSize: 13),
            ),
          if ((s['speechText'] ?? '').toString().isNotEmpty) ...[
            gap(),
            Text(s['speechText'].toString()),
          ],
          gap(),
          button(
            'ทดสอบ GPS โดยไม่ส่งเหตุ',
            'gps',
            outlined: true,
            icon: Icons.my_location,
          ),
          Text(
            s['gpsStatus']?.toString() ?? 'ยังไม่มีตำแหน่ง',
            style: const TextStyle(color: KinColors.muted, fontSize: 13),
          ),
          gap(),
          const Text(
            'การลงทะเบียนไม่ยืนยันว่าจะเห็น Push ทุกครั้ง ต้องตรวจ Focus เครือข่าย และสิทธิ์ของอุปกรณ์ด้วย',
            style: TextStyle(color: KinColors.muted, fontSize: 12),
          ),
          gap(),
          Text(
            s['lastSyncedAt'] is num && s['lastSyncedAt'] > 0
                ? 'ติดต่อเซิร์ฟเวอร์สำเร็จล่าสุด ${time(s['lastSyncedAt'])}'
                : 'ยังไม่มีผลติดต่อเซิร์ฟเวอร์สำเร็จ',
            style: const TextStyle(fontSize: 12, color: KinColors.muted),
          ),
        ]),
        card([
          Material(
            color: Colors.transparent,
            child: SwitchListTile(
              key: const Key('real-ai-toggle'),
              contentPadding: EdgeInsets.zero,
              title: const Text('AI วิเคราะห์และสรุปให้ครอบครัว'),
              subtitle: const Text('ใช้กับเหตุใหม่หลังนับถอยหลัง'),
              value: s['realAiEnabled'] == true,
              onChanged: busy
                  ? null
                  : (value) => act('setRealAi', {'enabled': value.toString()}),
            ),
          ),
          const Text(
            'เมื่อเปิด ระบบส่งข้อความที่พูดหรือพิมพ์และบทบาทผู้แจ้งไปยัง Groq เพื่อสรุปและแนะนำหน่วยงาน ไม่แนบข้อมูล GPS หรือรายชื่อครอบครัวแยกต่างหาก ข้อความเองอาจมีข้อมูลส่วนตัว',
            style: TextStyle(fontSize: 13, color: KinColors.muted),
          ),
          gap(),
          if (home['aiEnabled'] != true)
            const KinNotice(
              'เซิร์ฟเวอร์ยังไม่ได้เปิด AI เหตุจริง ข้อความเดิมและการแจ้งครอบครัวยังใช้งานได้',
            ),
          const SelectableText(
            'นโยบายข้อมูล: https://console.groq.com/docs/your-data',
            style: TextStyle(fontSize: 12, color: KinColors.blue),
          ),
          gap(),
          const Text(
            'การแจ้งครอบครัวไม่รอสรุป AI และผลสรุปไม่ใช่การวินิจฉัย',
            style: TextStyle(fontSize: 12, color: KinColors.muted),
          ),
        ]),
        KinCard(
          color: const Color(0xffedf3ff),
          child: InkWell(
            onTap: () {
              page('ai');
              act('demoCases');
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: KinColors.blue),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'ห้องทดลอง AI',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: KinColors.blue,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right, color: KinColors.blue),
                  ],
                ),
                gap(8),
                const KinPill(
                  'ข้อมูลสมมติเท่านั้น',
                  color: KinColors.blue,
                  background: Color(0xffdce8ff),
                ),
                gap(),
                const Text(
                  'ทดลองจัดประเภทและสรุปเหตุด้วย Groq จากตัวอย่างสมมติ',
                  style: TextStyle(color: KinColors.muted, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
        card([
          const Text(
            'บัญชีและอุปกรณ์',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          gap(),
          Text(s['email']?.toString() ?? ''),
          gap(),
          for (final d in (home['devices'] as List?) ?? [])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.smartphone),
              title: Text(
                d['installationId'] == s['currentInstallationId']
                    ? 'อุปกรณ์นี้'
                    : 'อุปกรณ์อื่น',
              ),
              subtitle: Text(
                'อัปเดต ${time(d['updatedAt'])}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: IconButton(
                tooltip: 'ถอนอุปกรณ์',
                onPressed: busy
                    ? null
                    : () => confirmRevoke(d['installationId'].toString()),
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          gap(),
          button(
            'ออกจากระบบและถอนอุปกรณ์นี้',
            'logout',
            outlined: true,
            icon: Icons.logout,
          ),
        ]),
      ],
    );
  }

  Future<void> confirmRevoke(String id) async {
    final thisDevice = id == s['currentInstallationId'];
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(
          thisDevice
              ? 'ถอนการแจ้งเตือนของอุปกรณ์นี้?'
              : 'ถอนการแจ้งเตือนของอุปกรณ์อื่น?',
        ),
        content: const Text(
          'อุปกรณ์ที่เลือกจะไม่ได้รับแจ้งเตือนใหม่ บัญชีและสมาชิกครอบครัวยังอยู่ เปิดรับใหม่บนอุปกรณ์นั้นได้ภายหลัง',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('กลับ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('ถอนอุปกรณ์'),
          ),
        ],
      ),
    );
    if (yes == true && mounted) await act('revokeDevice', {'id': id});
  }

  Widget aiScreen() {
    final cases = (s['demoCases'] as List?) ?? [];
    final selected =
        cases.where((c) => c['id'] == selectedDemoId).firstOrNull ??
        cases.firstOrNull;
    final result = s['demo'] as Map?;
    final analysis = result?['analysis'] as Map?;
    const categories = {
      'vehicle_issue': 'ปัญหายานพาหนะ',
      'lost': 'หลงทาง',
      'unsafe': 'ความไม่ปลอดภัย',
      'injury_report': 'รายงานการบาดเจ็บ',
      'other': 'เรื่องอื่น',
      'unknown': 'ข้อมูลไม่เพียงพอ',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('ห้องทดลอง AI', 'ทดลองกับสถานการณ์ที่เตรียมไว้เท่านั้น'),
        const Align(
          alignment: Alignment.centerLeft,
          child: KinPill(
            'ข้อมูลสมมติเท่านั้น',
            color: KinColors.blue,
            background: Color(0xffdce8ff),
          ),
        ),
        gap(18),
        const KinNotice(
          'ห้องทดลองนี้ส่งเฉพาะตัวอย่างสมมติไปยัง Groq ผล AI อาจไม่ครบหรือคลาดเคลื่อน การสรุปเหตุที่แจ้งให้ครอบครัวเปิด/ปิดแยกได้ในตั้งค่า',
          icon: Icons.shield_outlined,
        ),
        if (cases.isEmpty)
          button(
            'โหลดสถานการณ์สมมติ',
            'demoCases',
            outlined: true,
            icon: Icons.refresh,
          ),
        if (cases.isNotEmpty)
          card([
            const Text(
              'เลือกสถานการณ์',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            gap(),
            DropdownButtonFormField<String>(
              initialValue: selected?['id']?.toString(),
              isExpanded: true,
              items: cases
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c['id'].toString(),
                      child: Text(
                        c['text'].toString(),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: busy
                  ? null
                  : (value) => change(() => selectedDemoId = value),
            ),
            gap(18),
            Text(
              selected?['text']?.toString() ?? '',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            gap(8),
            Text(
              selected?['reporterRole'] == 'witness'
                  ? 'บทบาท: ผู้พบเห็นเหตุ'
                  : 'บทบาท: ขอความช่วยเหลือให้ตนเอง',
              style: const TextStyle(color: KinColors.muted, fontSize: 13),
            ),
            gap(18),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: KinColors.blue),
              onPressed: busy || selected == null
                  ? null
                  : () async {
                      final id = selected['id'].toString();
                      await act('demoAnalyze', {'id': id});
                      change(() => analyzedDemoId = id);
                    },
              icon: const Icon(Icons.auto_awesome),
              label: const Text('วิเคราะห์ตัวอย่าง'),
            ),
          ]),
        if (result != null && analyzedDemoId == selected?['id']) ...[
          if (analysis == null)
            const KinNotice(
              'AI ยังไม่มีคำตอบที่ผ่านการตรวจในเวลา ใช้ข้อความเดิมและกฎสำรองได้',
              color: KinColors.amber,
              background: Color(0xfffff4df),
            )
          else
            card([
              const KinPill(
                'คำตอบจาก AI จริง',
                color: KinColors.blue,
                background: Color(0xffdce8ff),
              ),
              gap(16),
              Text(
                'ประเภทเหตุ: ${categories[analysis['category']] ?? analysis['category']}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              gap(),
              Text(analysis['summary']?.toString() ?? ''),
              if ((analysis['requestedHelp'] ?? '').toString().isNotEmpty) ...[
                gap(),
                Text('คำขอที่ AI อ่านได้: ${analysis['requestedHelp']}'),
              ],
              gap(),
              const Text(
                'ตรวจเทียบต้นฉบับเสมอ ผลนี้ไม่ได้ส่งเป็นเหตุจริง',
                style: TextStyle(color: KinColors.muted, fontSize: 13),
              ),
            ]),
        ],
      ],
    );
  }
}
