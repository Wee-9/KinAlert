import 'package:flutter/material.dart';

import '../ui/kin_theme.dart';
import '../ui/kin_widgets.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({
    super.key,
    required this.data,
    required this.currentUid,
    required this.loading,
    required this.onSave,
    required this.onRetry,
  });
  final Map<String, dynamic>? data;
  final String currentUid;
  final bool loading;
  final Future<bool> Function(Map<String, dynamic>) onSave;
  final VoidCallback onRetry;
  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _ContactDraft {
  _ContactDraft([Map? data])
    : name = TextEditingController(text: data?['name']?.toString() ?? ''),
      phone = TextEditingController(text: data?['phone']?.toString() ?? ''),
      relationship = TextEditingController(
        text: data?['relationship']?.toString() ?? '',
      );
  final TextEditingController name, phone, relationship;
  Map<String, String> value() => {
    'name': name.text.trim(),
    'phone': phone.text.trim(),
    'relationship': relationship.text.trim(),
  };
  void dispose() {
    name.dispose();
    phone.dispose();
    relationship.dispose();
  }
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  static const labels = <String, String>{
    'fullName': 'ชื่อ–นามสกุล',
    'nickname': 'ชื่อเล่น',
    'phone': 'เบอร์โทรศัพท์',
    'contactEmail': 'อีเมลติดต่อ',
    'medicalConditions': 'โรคประจำตัว',
    'drugAllergies': 'ประวัติแพ้ยา',
    'otherAllergies': 'ประวัติแพ้อื่น ๆ',
  };
  final fields = {for (final key in labels.keys) key: TextEditingController()};
  final contacts = <_ContactDraft>[];
  final form = GlobalKey<FormState>();
  bool editing = false, saving = false;
  String bloodGroup = '';
  Map<String, dynamic> get profile =>
      (widget.data?['profile'] as Map?)?.cast<String, dynamic>() ?? {};
  bool get own => widget.data?['uid'] == widget.currentUid;
  void top() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) Scrollable.maybeOf(context)?.position.jumpTo(0);
  });
  void edit() {
    for (final e in fields.entries) {
      e.value.text = profile[e.key]?.toString() ?? '';
    }
    for (final c in contacts) {
      c.dispose();
    }
    contacts.clear();
    for (final c in (profile['emergencyContacts'] as List?) ?? []) {
      contacts.add(_ContactDraft(c as Map));
    }
    bloodGroup = profile['bloodGroup']?.toString() ?? '';
    setState(() => editing = true);
    top();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      final success = await widget.onSave({
        for (final e in fields.entries) e.key: e.value.text.trim(),
        'bloodGroup': bloodGroup,
        'emergencyContacts': contacts.map((c) => c.value()).toList(),
      });
      if (mounted && success) {
        setState(() => editing = false);
        top();
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    for (final c in fields.values) {
      c.dispose();
    }
    for (final c in contacts) {
      c.dispose();
    }
    super.dispose();
  }

  Widget gap([double value = 12]) => SizedBox(height: value);
  Widget section(String title, List<Widget> children) => KinCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: KinColors.blush,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                title == 'ข้อมูลทั่วไป'
                    ? Icons.person_outline
                    : title == 'ข้อมูลสุขภาพ'
                    ? Icons.favorite_outline
                    : Icons.contact_phone_outlined,
                color: KinColors.red,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        gap(16),
        ...children,
      ],
    ),
  );
  Widget value(String label, dynamic value) {
    final text = value?.toString().trim() ?? '';
    final labelWidget = Text(
      label,
      style: const TextStyle(color: KinColors.muted, fontSize: 13, height: 1.6),
    );
    final content = SelectableText(
      text.isEmpty ? 'ยังไม่ระบุ' : text,
      style: TextStyle(
        fontSize: 15,
        height: 1.65,
        color: text.isEmpty ? KinColors.muted : KinColors.ink,
        fontWeight: FontWeight.w500,
      ),
    );
    final longField = label == 'โรคประจำตัว' || label.startsWith('ประวัติแพ้');
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: longField
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [labelWidget, gap(5), content],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 108, child: labelWidget),
                const SizedBox(width: 12),
                Expanded(
                  child: label == 'กรุ๊ปเลือด' && text.isNotEmpty
                      ? Align(
                          alignment: Alignment.centerLeft,
                          child: KinPill(text),
                        )
                      : content,
                ),
              ],
            ),
    );
  }

  String? phoneError(String? input, {bool mandatory = false}) {
    final value = input?.trim() ?? '';
    if (value.isEmpty) return mandatory ? 'กรอกเบอร์โทรศัพท์' : null;
    return RegExp(r'^[+0-9\s().-]{3,30}$').hasMatch(value) &&
            value.replaceAll(RegExp(r'\D'), '').length >= 3
        ? null
        : 'ตรวจสอบเบอร์โทรศัพท์';
  }

  Widget input(String key, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      key: Key('profile-$key'),
      controller: fields[key],
      enabled: !saving,
      maxLines: lines,
      maxLength: lines > 1
          ? 1200
          : key == 'fullName'
          ? 120
          : key == 'nickname'
          ? 60
          : key == 'phone'
          ? 30
          : 160,
      keyboardType: key == 'phone'
          ? TextInputType.phone
          : key == 'contactEmail'
          ? TextInputType.emailAddress
          : lines > 1
          ? TextInputType.multiline
          : TextInputType.text,
      decoration: InputDecoration(labelText: labels[key]),
      validator: (v) {
        if (key == 'phone') return phoneError(v);
        if (key == 'contactEmail' &&
            (v?.trim().isNotEmpty ?? false) &&
            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v!.trim())) {
          return 'ตรวจสอบอีเมลติดต่อ';
        }
        return null;
      },
    ),
  );
  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    if (data == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ข้อมูลส่วนตัว',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          gap(),
          if (widget.loading)
            const Center(child: CircularProgressIndicator())
          else
            OutlinedButton(
              onPressed: widget.onRetry,
              child: const Text('ลองโหลดข้อมูลอีกครั้ง'),
            ),
        ],
      );
    }
    final title = profile['fullName']?.toString().trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'ข้อมูลส่วนตัว',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        gap(6),
        Text(
          'ข้อมูลของ ${title?.isNotEmpty == true ? title : data['displayName'] ?? ''}',
          style: const TextStyle(color: KinColors.muted),
        ),
        gap(16),
        const KinNotice(
          'สมาชิกในครอบครัวดูข้อมูลนี้ได้ เจ้าของข้อมูลเป็นผู้แก้ไข',
          icon: Icons.family_restroom,
        ),
        if (editing)
          Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                section('ข้อมูลทั่วไป', [
                  input('fullName'),
                  input('nickname'),
                  input('phone'),
                  input('contactEmail'),
                ]),
                section('ข้อมูลสุขภาพ', [
                  DropdownButtonFormField<String>(
                    initialValue: bloodGroup,
                    decoration: const InputDecoration(labelText: 'กรุ๊ปเลือด'),
                    items:
                        const [
                              '',
                              'unknown',
                              'A+',
                              'A-',
                              'B+',
                              'B-',
                              'AB+',
                              'AB-',
                              'O+',
                              'O-',
                            ]
                            .map(
                              (v) => DropdownMenuItem(
                                value: v,
                                child: Text(
                                  v.isEmpty
                                      ? 'ยังไม่ระบุ'
                                      : v == 'unknown'
                                      ? 'ไม่ทราบ'
                                      : v,
                                ),
                              ),
                            )
                            .toList(),
                    onChanged: saving
                        ? null
                        : (value) => setState(() => bloodGroup = value ?? ''),
                  ),
                  gap(20),
                  input('medicalConditions', lines: 3),
                  input('drugAllergies', lines: 3),
                  input('otherAllergies', lines: 3),
                  const Text(
                    'กรอก “ไม่มี” เมื่อยืนยันว่าไม่มีข้อมูลนั้น ช่องว่างจะแสดงว่ายังไม่ระบุ',
                    style: TextStyle(fontSize: 12, color: KinColors.muted),
                  ),
                ]),
                section('ผู้ติดต่อฉุกเฉิน', [
                  for (final e in contacts.asMap().entries) ...[
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'ผู้ติดต่อ ${e.key + 1}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          tooltip: 'ลบผู้ติดต่อ',
                          onPressed: saving
                              ? null
                              : () {
                                  setState(() => contacts.removeAt(e.key));
                                  e.value.dispose();
                                },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    TextFormField(
                      controller: e.value.name,
                      maxLength: 60,
                      enabled: !saving,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อผู้ติดต่อ',
                      ),
                      validator: (v) => (v?.trim().isEmpty ?? true)
                          ? 'กรอกชื่อผู้ติดต่อ'
                          : null,
                    ),
                    gap(),
                    TextFormField(
                      controller: e.value.phone,
                      maxLength: 30,
                      enabled: !saving,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'เบอร์ผู้ติดต่อ',
                      ),
                      validator: (v) => phoneError(v, mandatory: true),
                    ),
                    gap(),
                    TextFormField(
                      controller: e.value.relationship,
                      maxLength: 40,
                      enabled: !saving,
                      decoration: const InputDecoration(
                        labelText: 'ความสัมพันธ์กับคุณ',
                      ),
                    ),
                    gap(16),
                  ],
                  if (contacts.length < 3)
                    OutlinedButton.icon(
                      onPressed: saving
                          ? null
                          : () => setState(() => contacts.add(_ContactDraft())),
                      icon: const Icon(Icons.person_add_outlined),
                      label: const Text('เพิ่มผู้ติดต่อฉุกเฉิน'),
                    ),
                ]),
                FilledButton.icon(
                  onPressed: saving ? null : save,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(saving ? 'กำลังบันทึก…' : 'บันทึกข้อมูล'),
                ),
                gap(),
                OutlinedButton(
                  onPressed: saving
                      ? null
                      : () {
                          setState(() => editing = false);
                          top();
                        },
                  child: const Text('ยกเลิกการแก้ไข'),
                ),
              ],
            ),
          )
        else ...[
          if (own) ...[
            OutlinedButton.icon(
              onPressed: widget.loading ? null : edit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('แก้ไขข้อมูล'),
            ),
            gap(),
          ],
          section('ข้อมูลทั่วไป', [
            value('ชื่อ–นามสกุล', profile['fullName']),
            value('ชื่อเล่น', profile['nickname']),
            value('เบอร์โทรศัพท์', profile['phone']),
            value('อีเมลติดต่อ', profile['contactEmail']),
          ]),
          section('ข้อมูลสุขภาพ', [
            value(
              'กรุ๊ปเลือด',
              profile['bloodGroup'] == 'unknown'
                  ? 'ไม่ทราบ'
                  : profile['bloodGroup'],
            ),
            value('โรคประจำตัว', profile['medicalConditions']),
            value('ประวัติแพ้ยา', profile['drugAllergies']),
            value('ประวัติแพ้อื่น ๆ', profile['otherAllergies']),
          ]),
          section('ผู้ติดต่อฉุกเฉิน', [
            if (((profile['emergencyContacts'] as List?) ?? []).isEmpty)
              const Text(
                'ยังไม่ระบุผู้ติดต่อฉุกเฉิน',
                style: TextStyle(color: KinColors.muted),
              ),
            for (final c in (profile['emergencyContacts'] as List?) ?? [])
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c['name'].toString(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    gap(4),
                    if ((c['relationship'] ?? '').toString().isNotEmpty)
                      Text(
                        'ความสัมพันธ์: ${c['relationship']}',
                        style: const TextStyle(color: KinColors.muted),
                      ),
                    SelectableText(c['phone'].toString()),
                  ],
                ),
              ),
          ]),
        ],
      ],
    );
  }
}
