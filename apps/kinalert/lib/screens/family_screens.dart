part of '../kin_alert_app.dart';

extension _FamilyScreens on _KinAlertPageState {
  Widget familyScreen() {
    if (family == null) return joinScreen();
    final f = family!;
    final owner = f['ownerUid'] == home['uid'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('ครอบครัวของฉัน'),
        card([
          Row(
            children: [
              const Icon(Icons.home_outlined, size: 34, color: KinColors.red),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  f['name'].toString(),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              KinPill(
                'สมาชิก ${members.length}/5 คน',
                color: KinColors.ink,
                background: Colors.white,
              ),
            ],
          ),
        ], color: KinColors.blush),
        Row(
          children: [
            const Expanded(
              child: Text(
                'ผู้รับเมื่อคุณแจ้งเหตุ',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${recipients.length} คน',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        gap(6),
        const Text(
          'จำนวนอุปกรณ์หมายถึงลงทะเบียน ไม่ยืนยันว่าจะเห็น Push ทันที',
          style: TextStyle(color: KinColors.muted, fontSize: 13),
        ),
        gap(18),
        for (final e in members.asMap().entries)
          KinCard(
            padding: 14,
            child: Row(
              children: [
                KinAvatar(
                  e.value['displayName']?.toString() ?? '',
                  index: e.key,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${e.value['displayName']}${e.value['uid'] == home['uid'] ? ' (คุณ)' : ''}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      gap(3),
                      Text(
                        'ลงทะเบียนอุปกรณ์ ${e.value['deviceCount'] ?? 0} เครื่อง',
                        style: const TextStyle(
                          fontSize: 12,
                          color: KinColors.muted,
                        ),
                      ),
                      Text(
                        e.value['role'] == 'owner' ? 'เจ้าของกลุ่ม' : 'สมาชิก',
                        style: const TextStyle(
                          fontSize: 12,
                          color: KinColors.blue,
                        ),
                      ),
                    ],
                  ),
                ),
                if (owner && e.value['uid'] != home['uid'])
                  IconButton(
                    tooltip: 'นำสมาชิกออก',
                    onPressed: () => confirmRemove(
                      e.value['uid'].toString(),
                      e.value['displayName'].toString(),
                    ),
                    icon: const Icon(
                      Icons.person_remove_outlined,
                      color: KinColors.muted,
                    ),
                  ),
              ],
            ),
          ),
        if (owner)
          button('สร้างคำเชิญ', 'invite', icon: Icons.person_add_alt_1),
        if (s['invite'] is Map)
          card([
            const Text(
              'ส่งลิงก์นี้ให้คนที่คุณไว้ใจ',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            gap(),
            SelectableText(
              s['invite']['url'].toString(),
              style: const TextStyle(color: KinColors.blue, fontSize: 13),
            ),
            gap(),
            button(
              'คัดลอกลิงก์คำเชิญ',
              'copyInvite',
              outlined: true,
              icon: Icons.copy,
            ),
            Text(
              'ใช้ครั้งเดียว ภายใน 24 ชั่วโมง\nหมดอายุ ${time(s['invite']['expiresAt'])}',
              style: const TextStyle(color: KinColors.muted, fontSize: 13),
            ),
          ]),
        const KinNotice(
          'ผู้รับต้องเข้าสู่บัญชีของตนเองและยอมรับคำเชิญก่อน จึงจะรับเหตุในครอบครัวได้',
          icon: Icons.verified_user_outlined,
        ),
        TextButton.icon(
          onPressed: () => page('inbox'),
          icon: const Icon(Icons.inbox_outlined),
          label: const Text('กล่องเหตุของครอบครัว'),
        ),
      ],
    );
  }

  Widget joinScreen() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      heading(
        subpage == 'create' ? 'สร้างครอบครัวใหม่' : 'เข้าร่วมครอบครัว',
        'เตรียมคนที่คุณไว้ใจไว้ก่อนเกิดเหตุ',
      ),
      const KinNotice(
        'เข้าสู่ระบบแล้ว',
        icon: Icons.check_circle,
        color: KinColors.green,
        background: Color(0xffe6f6ec),
      ),
      card([
        field(name, 'ชื่อที่ให้ครอบครัวเห็น'),
        if (subpage == 'create') ...[
          field(familyName, 'ชื่อกลุ่มครอบครัว'),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () => act('createFamily', {
                    'name': familyName.text,
                    'displayName': name.text,
                  }),
            icon: const Icon(Icons.home_outlined),
            label: const Text('สร้างครอบครัว'),
          ),
        ] else ...[
          field(invite, 'ลิงก์หรือรหัสคำเชิญ'),
          const KinNotice(
            'ใช้ครั้งเดียว ภายใน 24 ชั่วโมง',
            icon: Icons.schedule,
          ),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () => act('acceptInvite', {
                    'token': invite.text,
                    'displayName': name.text,
                  }),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('ยอมรับคำเชิญ'),
          ),
        ],
      ]),
      OutlinedButton.icon(
        onPressed: () => page(subpage == 'create' ? '' : 'create'),
        icon: Icon(subpage == 'create' ? Icons.link : Icons.add_home_outlined),
        label: Text(
          subpage == 'create' ? 'ใช้คำเชิญที่ได้รับ' : 'สร้างครอบครัวใหม่',
        ),
      ),
      gap(20),
      const Text(
        'หนึ่งบัญชีอยู่ได้หนึ่งกลุ่ม • กลุ่มละไม่เกิน 5 คน',
        textAlign: TextAlign.center,
        style: TextStyle(color: KinColors.muted, fontSize: 13),
      ),
    ],
  );
  Future<void> confirmRemove(String uid, String label) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('นำ $label ออกจากครอบครัว?'),
        content: const Text(
          'สมาชิกจะดูเหตุและรับแจ้งเตือนใหม่ของกลุ่มนี้ไม่ได้',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('กลับ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('นำออก'),
          ),
        ],
      ),
    );
    if (yes == true) await act('removeMember', {'uid': uid});
  }
}
