part of '../kin_alert_app.dart';

extension _SosScreens on _KinAlertPageState {
  Widget familySummary() => KinCard(
    color: KinColors.blush,
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => navigate(1),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: KinColors.red,
                foregroundColor: Colors.white,
                child: Icon(Icons.groups),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      family?['name']?.toString() ?? 'ครอบครัวของฉัน',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'ผู้รับ ${recipients.length} คน',
                      style: const TextStyle(
                        fontSize: 14,
                        color: KinColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: KinColors.red),
            ],
          ),
          gap(16),
          if (recipients.isNotEmpty)
            Wrap(
              spacing: 18,
              runSpacing: 10,
              children: recipients
                  .asMap()
                  .entries
                  .map(
                    (e) => SizedBox(
                      width: 65,
                      child: Column(
                        children: [
                          KinAvatar(
                            e.value['displayName']?.toString() ?? '',
                            index: e.key,
                          ),
                          gap(5),
                          Text(
                            e.value['displayName']?.toString() ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            )
          else
            const Text(
              'เชิญสมาชิกเพื่อให้รับเหตุจากคุณ',
              style: TextStyle(color: KinColors.muted),
            ),
        ],
      ),
    ),
  );
  Widget sosScreen() {
    if (!['idle', 'cancelled'].contains(phase)) return sosFlow();
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 19;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'สวัสดี${(home['displayName'] ?? '').toString().isEmpty ? 'ครับ' : ' ${home['displayName']}'}',
          style: const TextStyle(color: KinColors.muted),
        ),
        gap(4),
        Text(
          'เมื่อเกิดเหตุ\nให้ครอบครัวรับรู้',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        gap(20),
        if (family == null) ...[
          const KinNotice(
            'เตรียมครอบครัวก่อนใช้งาน เพื่อส่งเหตุถึงคนที่คุณไว้ใจ',
            icon: Icons.family_restroom,
          ),
          FilledButton.icon(
            onPressed: () => navigate(1),
            icon: const Icon(Icons.group_add_outlined),
            label: const Text('สร้างหรือเข้าร่วมครอบครัว'),
          ),
          gap(20),
        ] else
          familySummary(),
        if (family != null && recipients.isEmpty)
          const KinNotice(
            'ยังไม่มีสมาชิกผู้รับ เหตุจะบันทึกได้ แต่ยังแจ้งครอบครัวไม่ได้',
            color: KinColors.amber,
            background: Color(0xfffff4df),
          ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Semantics(
              button: true,
              label: 'ฉันต้องการความช่วยเหลือ',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  key: const Key('sos-self'),
                  customBorder: const CircleBorder(),
                  onTap: family != null && !sosBusy
                      ? () => act('start', {'role': 'self'})
                      : null,
                  child: Container(
                    width: 204,
                    height: 204,
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: family == null
                          ? KinColors.line
                          : const Color(0xffffd5d9),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: family == null ? KinColors.muted : KinColors.red,
                        boxShadow: [
                          BoxShadow(
                            color: KinColors.red.withValues(alpha: .16),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'SOS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 53,
                              fontWeight: FontWeight.w900,
                              height: 1.1,
                            ),
                          ),
                          if (!largeText) const SizedBox(height: 9),
                          if (!largeText)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 24),
                              child: Text(
                                'ฉันต้องการความช่วยเหลือ',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                  height: 1.35,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (largeText)
          const Text(
            'ฉันต้องการความช่วยเหลือ',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
        gap(14),
        OutlinedButton.icon(
          key: const Key('sos-witness'),
          onPressed: family != null && !sosBusy
              ? () => act('start', {'role': 'witness'})
              : null,
          icon: const Icon(Icons.visibility_outlined),
          label: const Text('ฉันพบเห็นเหตุ'),
        ),
        gap(10),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mic_none, size: 19, color: KinColors.muted),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'พูดเหตุ → นับ 5 วินาที → แจ้งครอบครัว',
                style: TextStyle(color: KinColors.muted, fontSize: 13),
              ),
            ),
          ],
        ),
        TextButton.icon(
          onPressed: () => navigate(3),
          icon: const Icon(Icons.settings_outlined, size: 19),
          label: const Text('ตรวจความพร้อมก่อนใช้งาน'),
        ),
        if (family != null)
          TextButton(
            onPressed: sosBusy
                ? null
                : () => act('start', {'role': 'self', 'textOnly': 'true'}),
            child: const Text('พิมพ์แทนเสียง'),
          ),
        TextButton.icon(
          onPressed: showCalls,
          icon: const Icon(Icons.call_outlined, size: 18),
          label: const Text('โทรขอความช่วยเหลือ'),
        ),
        gap(12),
        preparationSummary(),
      ],
    );
  }

  Widget preparationSummary() {
    final permission = s['notificationPermission'];
    final enabled = permission == 'granted' && s['registered'] == true;
    final readyRecipients = recipients
        .where((m) => (m['deviceCount'] as num? ?? 0) > 0)
        .length;
    final active = ((s['incidents'] as List?) ?? [])
        .where((i) => i['status'] == 'active')
        .length;
    return KinCard(
      key: const Key('preparation-summary'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'เตรียมไว้ก่อนเกิดเหตุ',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
          ),
          gap(8),
          Text(
            family == null
                ? 'สร้างหรือเข้าร่วมครอบครัวเพื่อมีผู้รับเหตุ'
                : 'ผู้รับที่ลงทะเบียนอุปกรณ์ $readyRecipients/${recipients.length} คน',
            style: const TextStyle(color: KinColors.muted, fontSize: 13),
          ),
          gap(8),
          Text(
            enabled
                ? 'เครื่องนี้อนุญาตและลงทะเบียนแจ้งเตือนแล้ว'
                : permission == 'granted'
                ? 'เครื่องนี้ยังไม่ได้ลงทะเบียนรับแจ้งเตือน'
                : 'ยังไม่ได้เปิดสิทธิ์แจ้งเตือนบนเครื่องนี้',
            style: TextStyle(
              fontSize: 13,
              color: enabled ? KinColors.green : KinColors.amber,
            ),
          ),
          gap(4),
          const Text(
            'การลงทะเบียนไม่ยืนยันการเห็น Push ทดสอบกับครอบครัวไว้ก่อน',
            style: TextStyle(color: KinColors.muted, fontSize: 12),
          ),
          TextButton.icon(
            onPressed: () => navigate(family == null ? 1 : 3),
            icon: const Icon(Icons.checklist),
            label: Text(
              family == null ? 'เตรียมครอบครัว' : 'ตรวจไมค์ GPS และแจ้งเตือน',
            ),
          ),
          if (active > 0)
            OutlinedButton.icon(
              onPressed: () {
                change(() => historyFilter = 'active');
                navigate(2);
              },
              icon: const Icon(Icons.pending_actions),
              label: Text('เหตุที่กำลังดำเนินอยู่ $active เหตุ'),
            ),
        ],
      ),
    );
  }

  Widget rolePill() => Align(
    alignment: Alignment.centerLeft,
    child: KinPill(
      sos['reporterRole'] == 'witness'
          ? 'แจ้งเหตุที่พบเห็น'
          : 'ขอความช่วยเหลือให้ตนเอง',
    ),
  );
  Widget sosFlow() {
    if (phase == 'active') return storedScreen();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          phase == 'counting'
              ? 'กำลังเตรียมส่งเหตุ'
              : phase == 'paused'
              ? 'ขั้นตอนถูกพัก'
              : phase == 'retry'
              ? 'ยังไม่ทราบผลการส่ง'
              : phase == 'submitting'
              ? 'กำลังบันทึกเหตุ'
              : 'เล่าเหตุการณ์',
        ),
        rolePill(),
        gap(20),
        if (phase == 'listening') ...[
          Center(
            child: Container(
              width: 130,
              height: 130,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: KinColors.blush,
              ),
              child: const Center(
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: KinColors.red,
                  child: Icon(Icons.mic, color: Colors.white, size: 52),
                ),
              ),
            ),
          ),
          gap(16),
          Text(
            (s['speechStatus'] ?? 'พูดหรือพิมพ์เหตุการณ์').toString(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: KinColors.red,
            ),
          ),
          gap(18),
          if ((sos['error'] ?? '').toString().isNotEmpty)
            KinNotice(
              sos['error'].toString(),
              color: KinColors.amber,
              background: const Color(0xfffff4df),
            ),
          if ((s['speechText'] ?? '').toString().isNotEmpty)
            card([
              Text(
                s['speechText'].toString(),
                style: const TextStyle(fontSize: 18),
              ),
            ]),
          if (typing) ...[
            field(report, 'พิมพ์เหตุการณ์', lines: 4),
            FilledButton.icon(
              onPressed: sosBusy
                  ? null
                  : () => act('finish', {'text': report.text}),
              icon: const Icon(Icons.send_outlined),
              label: const Text('ใช้ข้อความนี้และเริ่มนับถอยหลัง'),
            ),
            gap(10),
          ] else
            button(
              'จบการพูด',
              'finish',
              values: {'text': s['speechText']?.toString() ?? ''},
              icon: Icons.stop_circle_outlined,
            ),
          OutlinedButton.icon(
            onPressed: () {
              final useText = !typing;
              if (useText && report.text.isEmpty) {
                report.text = s['speechText']?.toString() ?? '';
              }
              change(() => typing = useText);
              act(useText ? 'textMode' : 'speech');
            },
            icon: Icon(typing ? Icons.mic : Icons.keyboard_outlined),
            label: Text(typing ? 'กลับไปใช้เสียง' : 'พิมพ์แทนเสียง'),
          ),
          gap(6),
          TextButton(
            onPressed: sosBusy
                ? null
                : () async {
                    await act('finish', {
                      'text': 'ต้องการความช่วยเหลือ ยังไม่มีรายละเอียด',
                    });
                    if (phase == 'counting') await act('sendNow');
                  },
            child: const Text('ส่ง SOS ทันทีโดยไม่มีรายละเอียด'),
          ),
        ],
        if (phase == 'counting') ...[
          Center(
            child: SizedBox(
              width: 116,
              height: 116,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: ((sos['seconds'] as num?) ?? 5) / 5,
                      strokeWidth: 7,
                      backgroundColor: KinColors.blush,
                      color: KinColors.red,
                    ),
                  ),
                  Text(
                    '${sos['seconds'] ?? 5}',
                    style: const TextStyle(
                      fontSize: 49,
                      fontWeight: FontWeight.w800,
                      color: KinColors.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
          gap(20),
          Semantics(
            liveRegion: true,
            child: Text(
              'ส่งให้ครอบครัวใน ${sos['seconds'] ?? 5} วินาที',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: KinColors.red,
              ),
            ),
          ),
          gap(20),
          card([
            const Text(
              'เหตุการณ์',
              style: TextStyle(color: KinColors.muted, fontSize: 13),
            ),
            gap(6),
            Text(
              sos['text']?.toString() ?? '',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const Divider(),
            Row(
              children: [
                const Icon(Icons.groups_outlined, size: 22),
                const SizedBox(width: 10),
                Expanded(child: Text('ผู้รับ ${recipients.length} คน')),
              ],
            ),
            gap(12),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    sos['location'] == null
                        ? 'ยังไม่มีพิกัดพร้อมแนบ'
                        : 'พิกัดผู้แจ้ง ณ เวลาแจ้ง',
                  ),
                ),
              ],
            ),
          ]),
          const KinNotice(
            'ใช้ข้อความเดิมและกฎสำรอง',
            icon: Icons.description_outlined,
          ),
          button('ส่งทันที', 'sendNow', icon: Icons.send_outlined),
        ],
        if (phase == 'paused') ...[
          const KinNotice(
            'ออกจากแอปก่อนส่ง จึงหยุดนับไว้ กลับมาแล้วต้องเริ่มนับต่อเอง',
            color: KinColors.amber,
            background: Color(0xfffff4df),
          ),
          Text(sos['text']?.toString() ?? ''),
          gap(),
          button('เริ่มนับใหม่ 5 วินาที', 'resume', icon: Icons.play_arrow),
        ],
        if (phase == 'submitting')
          const KinNotice(
            'กำลังรอการยืนยันจากเซิร์ฟเวอร์ งานแจ้งเตือนจะอยู่บนเซิร์ฟเวอร์หลังบันทึกสำเร็จ',
            icon: Icons.cloud_upload_outlined,
          ),
        if (phase == 'retry') ...[
          const KinNotice(
            'ผลส่งยังไม่แน่ชัด คำขอเดิมอาจบันทึกแล้ว ตรวจเครือข่ายแล้วลองคำขอเดิมเพื่อยืนยันผล ระบบจะไม่ส่งร่างเก่าเองเมื่อออนไลน์',
            color: KinColors.amber,
            background: Color(0xfffff4df),
          ),
          button('ลองส่งคำขอเดิม', 'retry', icon: Icons.refresh),
        ],
        if (['listening', 'counting', 'paused'].contains(phase))
          button('ยกเลิกการส่ง', 'cancel', outlined: true, icon: Icons.close),
        gap(4),
        OutlinedButton.icon(
          onPressed: showCalls,
          icon: const Icon(Icons.call),
          label: const Text('โทรขอความช่วยเหลือ'),
        ),
        gap(12),
        Text(
          s['gpsStatus']?.toString() ?? '',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 13, color: KinColors.muted),
        ),
      ],
    );
  }

  Widget storedScreen() {
    final receipt = (sos['receipt'] as Map?) ?? {};
    final noRecipients = receipt['pushState'] == 'no_recipients';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading('ส่งเหตุเข้าระบบแล้ว'),
        const KinNotice(
          'บันทึกเหตุแล้ว',
          icon: Icons.check_circle,
          color: KinColors.green,
          background: Color(0xffe6f6ec),
        ),
        KinNotice(
          noRecipients
              ? 'ไม่มีอุปกรณ์ผู้รับที่ลงทะเบียน ยังแจ้งครอบครัวไม่ได้'
              : 'กำลังส่งคำขอแจ้งเตือนไปยังครอบครัว',
          icon: Icons.notifications_active,
          color: KinColors.amber,
          background: const Color(0xfffff4df),
        ),
        card([
          const Icon(Icons.groups_outlined, size: 42),
          gap(),
          const Text(
            'การรับทราบจะแสดงตามการกดของผู้รับ',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          gap(6),
          const Text(
            'ยังไม่ใช้การบันทึกเหตุหรือส่ง Push เป็นหลักฐานว่าครอบครัวเห็นแล้ว',
            textAlign: TextAlign.center,
            style: TextStyle(color: KinColors.muted, fontSize: 14),
          ),
        ]),
        FilledButton.icon(
          onPressed: showCalls,
          icon: const Icon(Icons.call),
          label: const Text('เปิดหน้าการโทร'),
        ),
        gap(6),
        const Text(
          'ยืนยันการโทรบน iPhone / iPad',
          textAlign: TextAlign.center,
          style: TextStyle(color: KinColors.muted, fontSize: 13),
        ),
        gap(16),
        button(
          'ดูเหตุและการรับทราบ',
          'openIncident',
          values: {'id': receipt['incidentId']?.toString() ?? ''},
          outlined: true,
          icon: Icons.receipt_long_outlined,
        ),
        TextButton(
          onPressed: () => act('resetSos'),
          child: const Text('กลับหน้าแจ้งเหตุ'),
        ),
      ],
    );
  }

  Widget callsScreen() {
    final entries = List<dynamic>.from(
      s['catalog'] as List? ??
          const [
            {'id': 'medical', 'name': 'แพทย์ฉุกเฉิน', 'number': '1669'},
            {'id': 'police', 'name': 'เหตุด่วนเหตุร้าย', 'number': '191'},
            {'id': 'fire', 'name': 'ดับเพลิง', 'number': '199'},
          ],
    );
    final suggestions =
        (sos['analysis'] as Map?)?['suggestedAgencyIds'] as List? ?? [];
    entries.sort(
      (a, b) =>
          (suggestions.contains(b['id']) ? 1 : 0) -
          (suggestions.contains(a['id']) ? 1 : 0),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        heading(
          'โทรขอความช่วยเหลือ',
          'เลือกหน่วยงาน แล้วตรวจและยืนยันการโทรบนอุปกรณ์',
        ),
        for (final a in entries)
          KinCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.support_agent,
                      color: KinColors.red,
                      size: 30,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        a['name'].toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    Text(
                      a['number'].toString(),
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        color: KinColors.red,
                      ),
                    ),
                  ],
                ),
                if (suggestions.contains(a['id'])) ...[
                  gap(),
                  const Text(
                    'แนะนำจากข้อความและกฎสำรอง',
                    style: TextStyle(color: KinColors.muted, fontSize: 13),
                  ),
                ],
                gap(14),
                FilledButton.icon(
                  onPressed: () => act('call', {'id': a['id'].toString()}),
                  icon: const Icon(Icons.call),
                  label: Text('โทร ${a['number']}'),
                ),
              ],
            ),
          ),
        const KinNotice(
          'การโทรไม่รอ AI หรือเซิร์ฟเวอร์ หากออกไปโทรก่อนบันทึกเหตุ ขั้นตอนที่ยังไม่ส่งจะพักไว้',
        ),
        const Text(
          'ระหว่างทดสอบ ห้ามโทรเบอร์ฉุกเฉินจริง',
          textAlign: TextAlign.center,
          style: TextStyle(color: KinColors.muted, fontSize: 13),
        ),
      ],
    );
  }
}
