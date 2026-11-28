part of '../kin_alert_app.dart';

extension _AiSummaryScreens on _KinAlertPageState {
  static const agencies = [
    {'id': 'medical', 'name': 'แพทย์ฉุกเฉิน', 'number': '1669'},
    {'id': 'police', 'name': 'เหตุด่วนเหตุร้าย', 'number': '191'},
    {'id': 'fire', 'name': 'ดับเพลิง', 'number': '199'},
  ];
  Map? get currentAi =>
      s['detail'] is Map ? s['detail']['ai'] as Map? : s['sentAi'] as Map?;
  Map<String, String>? agencyForId(String? id) {
    for (final agency in agencies) {
      if (agency['id'] == id) return agency;
    }
    return null;
  }

  Map<String, String>? recommendedAgency(Map? analysis) {
    if (analysis?['state'] != 'ready') return null;
    for (final id in analysis?['suggestedAgencyIds'] as List? ?? []) {
      final agency = agencyForId(id.toString());
      if (agency != null) return agency;
    }
    return null;
  }

  Widget recommendedPhoneCard(Map<String, String> agency) => card([
    const Icon(Icons.call, color: KinColors.green, size: 40),
    gap(12),
    Text(
      agency['name']!,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
    ),
    gap(8),
    Text(
      agency['number']!,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800),
    ),
    gap(14),
    FilledButton.icon(
      key: Key('agency-call-${agency['id']}'),
      onPressed: () => act('call', {'id': agency['id']!}),
      icon: const Icon(Icons.call),
      label: Text('โทร ${agency['number']}'),
    ),
    gap(8),
    const Text(
      'หากหน้ากดโทรยังไม่เปิด แตะปุ่มโทรเพื่อเปิดบนอุปกรณ์',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, color: KinColors.muted),
    ),
    TextButton(
      onPressed: () => change(() => _callAgencyId = null),
      child: const Text('เลือกหน่วยงานอื่น'),
    ),
  ]);
  Widget aiOriginalCard(String text) => card([
    const Text('ข้อความเดิม', style: TextStyle(fontWeight: FontWeight.w700)),
    gap(8),
    SelectableText(
      text,
      key: const Key('ai-original-text'),
      style: const TextStyle(fontSize: 18, height: 1.5),
    ),
  ]);
  String categoryLabel(dynamic value) =>
      const {
        'vehicle_issue': 'ปัญหายานพาหนะ',
        'lost': 'หลงทาง',
        'unsafe': 'ความไม่ปลอดภัย',
        'injury_report': 'รายงานการบาดเจ็บ',
        'other': 'เรื่องอื่น',
        'unknown': 'ข้อมูลไม่เพียงพอ',
      }[value] ??
      'ข้อมูลไม่เพียงพอ';
  Widget aiSummaryCard(Map? value, {bool witness = false}) {
    if (value == null) return const SizedBox.shrink();
    if (value['state'] == 'pending') {
      return const KinNotice(
        'กำลังสรุปข้อมูลด้วย AI\nครอบครัวอ่านต้นฉบับและพิกัดได้ทันที ไม่ต้องรอสรุป',
        icon: Icons.auto_awesome,
        color: KinColors.blue,
        background: Color(0xffedf3ff),
      );
    }
    if (value['state'] == 'disabled') {
      return const KinNotice(
        'ไม่ได้เปิดสรุป AI สำหรับเหตุนี้ ใช้ข้อความเดิมและเลือกหน่วยงานเองได้',
        icon: Icons.description_outlined,
      );
    }
    if (value['state'] != 'ready') {
      return const KinNotice(
        'ยังไม่มีสรุป AI ที่พร้อมใช้ อ่านข้อความเดิมและพิกัดได้ตามปกติ',
        icon: Icons.info_outline,
        color: KinColors.amber,
        background: Color(0xfffff4df),
      );
    }
    final ids = (value['suggestedAgencyIds'] as List?) ?? [];
    final facts = value['facts'] as Map?;
    final event = facts?['event'] as Map?;
    final injured = facts?['injured'] as Map?;
    final urgency = facts?['urgency'] as Map?;
    final observations = facts?['observations'] as List? ?? [];
    final count = injured?['count'];
    final injuredText = count is num
        ? '${count.toInt()} คน'
        : injured?['description']?.toString() ?? 'ยังไม่ทราบจำนวน';
    final urgencyText = switch (urgency?['level']) {
      'urgent' => 'เร่งด่วน',
      'concern' => 'มีเหตุให้กังวล',
      _ => 'ข้อมูลยังไม่เพียงพอ',
    };
    final names = agencies
        .where((a) => ids.contains(a['id']))
        .map((a) => a['name'])
        .join(' / ');
    return card([
      const Row(
        children: [
          Icon(Icons.auto_awesome, color: KinColors.blue),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'สรุปจาก AI สำหรับครอบครัว',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: KinColors.blue,
              ),
            ),
          ),
        ],
      ),
      gap(),
      Text(
        witness ? 'สรุปเหตุที่ผู้แจ้งพบเห็น' : 'สรุปจากข้อความของผู้แจ้ง',
        style: const TextStyle(fontSize: 13, color: KinColors.muted),
      ),
      gap(8),
      Text(
        facts == null ? 'ใจความที่ AI เลือกจากต้นฉบับ' : 'สรุปเหตุการณ์',
        style: const TextStyle(fontSize: 12, color: KinColors.muted),
      ),
      gap(6),
      Text(
        value['summary']?.toString() ?? '',
        style: const TextStyle(
          fontSize: 18,
          height: 1.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      gap(),
      if (event != null) ...[
        Text('เหตุที่เกิด: ${event['description']}'),
        gap(10),
      ],
      Text('ผู้บาดเจ็บ: $injuredText', key: const Key('ai-injured-count')),
      gap(10),
      Text(
        'ความเร่งด่วน: $urgencyText',
        key: const Key('ai-urgency'),
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: urgency?['level'] == 'urgent'
              ? KinColors.red
              : KinColors.muted,
        ),
      ),
      if (urgency != null) ...[
        gap(6),
        Text(urgency['reason']?.toString() ?? ''),
        if ((urgency['evidence'] ?? '').toString().isNotEmpty) ...[
          gap(6),
          Text(
            'อ้างอิงความเร่งด่วน: “${urgency['evidence']}”',
            style: const TextStyle(fontSize: 12, color: KinColors.muted),
          ),
        ],
      ],
      if (observations.isNotEmpty) ...[
        gap(10),
        Text(
          'ข้อมูลที่แจ้ง: ${observations.map((o) => o['description']).join(' / ')}',
        ),
      ],
      gap(),
      Text('ประเภทเหตุ: ${categoryLabel(value['category'])}'),
      if ((value['requestedHelp'] ?? '').toString().isNotEmpty) ...[
        gap(),
        Text('คำขอที่พบในข้อความ: “${value['requestedHelp']}”'),
      ],
      gap(),
      Text(
        names.isEmpty
            ? 'AI ยังไม่ระบุหน่วยงานที่แนะนำ เลือกโทรเองได้'
            : 'หน่วยงานที่ AI แนะนำ: $names',
      ),
      if (value['uncertainty'] == true) ...[
        gap(),
        const Text(
          'AI ระบุว่าข้อมูลยังไม่ชัดเจน',
          style: TextStyle(color: KinColors.amber, fontWeight: FontWeight.w600),
        ),
      ],
      gap(),
      const Text(
        'ผล AI อาจคลาดเคลื่อน ตรวจเทียบข้อความเดิมเสมอ ไม่ใช่ผลวินิจฉัยหรือการยืนยันว่าหน่วยงานรับเหตุแล้ว',
        style: TextStyle(fontSize: 12, color: KinColors.muted),
      ),
    ], color: const Color(0xffedf3ff));
  }

  Widget agencyPhoneButtons({Map? analysis}) {
    final ai = analysis ?? currentAi;
    final ids = ai?['state'] == 'ready'
        ? (ai?['suggestedAgencyIds'] as List? ?? [])
        : s['detail'] is Map
        ? (s['detail']['agencyIds'] as List? ?? [])
        : ((sos['analysis'] as Map?)?['suggestedAgencyIds'] as List? ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'เบอร์หน่วยงาน • กดยืนยันโทรเอง',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        gap(8),
        for (final agency in agencies)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton(
              key: Key('agency-call-${agency['id']}'),
              style: OutlinedButton.styleFrom(
                backgroundColor: ids.contains(agency['id'])
                    ? const Color(0xffedf3ff)
                    : Colors.white,
                side: BorderSide(
                  color: ids.contains(agency['id'])
                      ? KinColors.blue
                      : const Color(0xffdedfe3),
                  width: 1.5,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: () => act('call', {'id': agency['id']!}),
              child: Row(
                children: [
                  const Icon(Icons.call_outlined, size: 21),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          agency['name']!,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          ids.contains(agency['id'])
                              ? (ai?['state'] == 'ready'
                                    ? 'AI แนะนำ'
                                    : 'คำแนะนำจากข้อความ')
                              : 'เลือกโทรเองได้',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: KinColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'โทร ${agency['number']}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
