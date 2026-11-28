part of '../kin_alert_app.dart';

extension _IncidentScreens on _KinAlertPageState {
  Widget historyScreen({bool inbox = false}) {
    final rows = ((s['incidents'] as List?) ?? [])
        .where((i) => historyFilter == 'all' || i['status'] == historyFilter)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          inbox ? 'กล่องเหตุของครอบครัว' : 'ประวัติครอบครัว',
          inbox
              ? 'เปิดเหตุที่คุณได้รับ หรือดูเหตุที่คุณส่งไว้'
              : 'เปิดแจ้งเตือนเก่า จะเห็นสถานะล่าสุด',
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in const {
                'all': 'ทั้งหมด',
                'active': 'กำลังดำเนินอยู่',
                'resolved': 'จบแล้ว',
                'cancelled': 'ยกเลิกแล้ว',
              }.entries)
                Padding(
                  padding: const EdgeInsets.only(right: 8, bottom: 16),
                  child: ChoiceChip(
                    label: Text(entry.value),
                    selected: historyFilter == entry.key,
                    onSelected: (_) => change(() => historyFilter = entry.key),
                  ),
                ),
            ],
          ),
        ),
        if (rows.isEmpty)
          card([
            Center(
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: const Color(0xfff2f5fa),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.inbox_outlined,
                  size: 34,
                  color: KinColors.muted,
                ),
              ),
            ),
            gap(),
            const Text(
              'ยังไม่มีเหตุในหมวดนี้',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            gap(6),
            const Text(
              'เหตุที่ส่งหรือได้รับในครอบครัวปัจจุบันจะแสดงที่นี่',
              textAlign: TextAlign.center,
              style: TextStyle(color: KinColors.muted),
            ),
          ]),
        for (final i in rows)
          KinCard(
            color: i['status'] == 'active' ? KinColors.blush : Colors.white,
            padding: 15,
            child: InkWell(
              onTap: () => act('openIncident', {'id': i['id'].toString()}),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KinAvatar(i['senderName']?.toString() ?? '', radius: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              i['summary']?.toString() ?? 'แจ้งเหตุ',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 17,
                              ),
                            ),
                            gap(4),
                            Text(
                              '${i['senderName'] ?? 'สมาชิก'} • ${i['reporterRole'] == 'witness' ? 'เหตุที่พบเห็น' : 'ขอความช่วยเหลือ'}',
                              style: const TextStyle(
                                color: KinColors.muted,
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              time(i['createdAt']),
                              style: const TextStyle(
                                color: KinColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  gap(13),
                  Row(
                    children: [
                      statusPill(i['status']),
                      const Spacer(),
                      const Text(
                        'เปิดรายละเอียด',
                        style: TextStyle(
                          color: KinColors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: KinColors.red),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Map<dynamic, dynamic> currentDeliveries(Map<String, dynamic> i) =>
      Map.fromEntries(
        ((i['deliveries'] as Map?) ?? {}).entries.where(
          (e) => e.value['revision'] == i['revision'],
        ),
      );
  Widget deliverySummary(Map<String, dynamic> i) {
    final d = currentDeliveries(i);
    final accepted = d.values.where((v) => v['state'] == 'accepted').length,
        pendingCount = d.values.where((v) => v['state'] == 'pending').length,
        failed = d.values.where((v) => v['state'] == 'failed').length;
    if (d.isEmpty) {
      return const KinNotice(
        'ไม่มีอุปกรณ์ผู้รับสำหรับคำขอแจ้งเตือนนี้ ยังเปิดเหตุจากกล่องเหตุได้',
        icon: Icons.notifications_off_outlined,
        color: KinColors.amber,
        background: Color(0xfffff4df),
      );
    }
    return KinNotice(
      'รอส่ง $pendingCount • ผู้ให้บริการรับแล้ว $accepted • ยุติการส่ง $failed งาน\nการรับคำขอไม่ยืนยันว่าเครื่องแสดงหรือผู้รับอ่านแล้ว',
      icon: Icons.notifications_outlined,
    );
  }

  Widget incidentScreen(Map<String, dynamic> i) {
    if (subpage == 'timeline') return timelineScreen(i);
    final witness = i['reporterRole'] == 'witness',
        sender = i['senderUid'] == home['uid'];
    final acks = (i['acks'] as Map?) ?? {};
    final ownAck = (acks[home['uid']] as Map?) ?? {};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          '${i['senderName'] ?? 'สมาชิก'}${witness ? 'แจ้งเหตุที่พบเห็น' : 'ขอความช่วยเหลือ'}',
        ),
        card([
          Row(
            children: [
              KinAvatar(
                i['senderName']?.toString() ?? '',
                index: witness ? 1 : 0,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      i['senderName']?.toString() ?? 'สมาชิก',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      witness ? 'ผู้พบเห็นเหตุ' : 'ขอความช่วยเหลือให้ตนเอง',
                      style: const TextStyle(
                        color: KinColors.red,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      time(i['createdAt']),
                      style: const TextStyle(
                        color: KinColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          gap(10),
          Align(
            alignment: Alignment.centerLeft,
            child: statusPill(i['status']),
          ),
        ], color: KinColors.blush),
        if (witness)
          const KinNotice(
            'การแจ้งนี้ไม่ยืนยันว่าผู้แจ้งบาดเจ็บ',
            icon: Icons.warning_amber,
            color: KinColors.amber,
            background: Color(0xfffff4df),
          ),
        aiSummaryCard(i['ai'] as Map?, witness: witness),
        card([
          const Text(
            'ข้อความเดิม',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          gap(12),
          SelectableText(
            i['originalText']?.toString() ?? '',
            style: const TextStyle(fontSize: 18, height: 1.6),
          ),
          gap(12),
          Align(
            alignment: Alignment.centerLeft,
            child: KinPill(
              i['analysisSource'] == 'ai' ? 'สรุปจาก AI' : 'ใช้ข้อความเดิม',
            ),
          ),
          if (i['summary'] != i['originalText'] && i['summary'] != null) ...[
            gap(),
            Text(i['summary'].toString()),
          ],
        ]),
        locationCard(i),
        if (!sender && i['status'] == 'active') ...[
          if (ownAck['acknowledgedAt'] == null)
            button(
              'รับทราบและกำลังติดต่อกลับ',
              'ack',
              icon: Icons.check_circle_outline,
            )
          else
            KinNotice(
              'คุณกดรับทราบแล้ว • ${time(ownAck['acknowledgedAt'])}',
              icon: Icons.check_circle,
              color: KinColors.green,
              background: const Color(0xffe6f6ec),
            ),
        ],
        OutlinedButton.icon(
          onPressed: () => page('timeline'),
          icon: const Icon(Icons.timeline),
          label: const Text('การตอบกลับจากครอบครัว'),
        ),
        gap(),
        deliverySummary(i),
        if (sender && i['status'] == 'active') ...[
          button(
            'จบเหตุ',
            'status',
            values: const {'status': 'resolved'},
            icon: Icons.task_alt,
          ),
          button(
            'ยกเลิกเหตุที่ส่งแล้ว',
            'status',
            values: const {'status': 'cancelled'},
            outlined: true,
            icon: Icons.close,
          ),
          const KinNotice(
            'การจบหรือยกเลิกหยุดงานเดิมที่ยังรออยู่ ข้อความแจ้งเตือนที่ส่งไปแล้วเรียกคืนไม่ได้',
          ),
        ],
        FilledButton.icon(
          onPressed: showCalls,
          icon: const Icon(Icons.call),
          label: const Text('เปิดหน้าการโทร'),
        ),
        gap(12),
      ],
    );
  }

  Widget locationCard(Map<String, dynamic> i) {
    final l = i['location'] as Map?;
    if (l == null) {
      return KinNotice(
        i['locationOmittedReason'] == 'stale'
            ? 'ไม่มีพิกัดล่าสุด พิกัดในร่างเกิน 2 นาทีจึงไม่ได้แนบ'
            : 'ไม่มีพิกัดจากผู้แจ้ง',
        icon: Icons.location_off_outlined,
        color: KinColors.amber,
        background: const Color(0xfffff4df),
      );
    }
    final at = DateTime.tryParse(l['capturedAt']?.toString() ?? '')?.toLocal();
    final accuracy = l['accuracyMeters'] is num
        ? (l['accuracyMeters'] as num).round().toString()
        : 'ไม่ทราบ';
    return card([
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 74,
            height: 86,
            decoration: BoxDecoration(
              color: KinColors.blush,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.location_on,
              color: KinColors.red,
              size: 47,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'พิกัดผู้แจ้ง ณ เวลาแจ้ง',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                gap(5),
                Text(
                  at?.toString().substring(0, 16) ?? 'ไม่ทราบเวลา',
                  style: const TextStyle(fontSize: 13, color: KinColors.muted),
                ),
                Text(
                  'คลาดเคลื่อนประมาณ $accuracy ม.',
                  style: const TextStyle(fontSize: 13, color: KinColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
      gap(12),
      SelectableText(
        '${l['latitude']}, ${l['longitude']}',
        style: const TextStyle(fontSize: 13, color: KinColors.muted),
      ),
      gap(12),
      button(
        'เปิดแผนที่',
        'map',
        outlined: true,
        icon: Icons.location_on_outlined,
      ),
      const Text(
        'เป็นพิกัดที่แนบกับเหตุ ไม่ใช่การติดตามตำแหน่งสด',
        style: TextStyle(fontSize: 12, color: KinColors.muted),
      ),
    ]);
  }

  Widget timelineScreen(Map<String, dynamic> i) {
    final acks = (i['acks'] as Map?) ?? {};
    final d = currentDeliveries(i);
    final accepted = d.values.where((v) => v['state'] == 'accepted').length;
    final sender = i['senderUid'] == home['uid'];
    final recipientIds = (i['recipientUids'] as List?) ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('การตอบกลับจากครอบครัว'),
        card([
          KinStep(
            title: 'บันทึกเหตุแล้ว',
            detail: time(i['createdAt']),
            complete: i['createdAt'] != null,
          ),
          KinStep(
            title: accepted > 0
                ? 'ผู้ให้บริการรับคำขอแจ้งเตือน $accepted งาน'
                : 'รอผลคำขอแจ้งเตือน',
            detail: 'ยังไม่ยืนยันว่าเครื่องแสดงแจ้งเตือน',
            complete: accepted > 0,
            last: acks.isEmpty,
          ),
          for (final entry in acks.entries) ...[
            if (entry.value['openedAt'] != null)
              KinStep(
                title: '${displayName(entry.key)} เปิดดูเหตุ',
                detail: time(entry.value['openedAt']),
                complete: true,
              ),
            if (entry.value['acknowledgedAt'] != null)
              KinStep(
                title: '${displayName(entry.key)} กดรับทราบ',
                detail: time(entry.value['acknowledgedAt']),
                complete: true,
                last: entry.key == acks.keys.last,
              ),
          ],
        ]),
        for (final uid in recipientIds)
          KinCard(
            padding: 14,
            child: Row(
              children: [
                KinAvatar(
                  displayName(uid),
                  index: recipientIds.indexOf(uid) + 1,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    displayName(uid),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Flexible(
                  child: KinPill(
                    (acks[uid] as Map?)?['acknowledgedAt'] != null
                        ? 'รับทราบแล้ว'
                        : 'ยังไม่กดรับทราบ',
                    color: (acks[uid] as Map?)?['acknowledgedAt'] != null
                        ? KinColors.green
                        : KinColors.amber,
                    background: (acks[uid] as Map?)?['acknowledgedAt'] != null
                        ? const Color(0xffe6f6ec)
                        : const Color(0xfffff4df),
                  ),
                ),
              ],
            ),
          ),
        deliverySummary(i),
        if (sender && i['status'] == 'active')
          button(
            'จบเหตุ',
            'status',
            values: const {'status': 'resolved'},
            icon: Icons.task_alt,
          ),
        FilledButton.icon(
          onPressed: showCalls,
          icon: const Icon(Icons.call),
          label: const Text('เปิดหน้าการโทร'),
        ),
        gap(),
      ],
    );
  }
}
