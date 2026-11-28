import 'package:flutter/material.dart';

import '../ui/kin_theme.dart';
import '../ui/kin_widgets.dart';
import '../ui/nearby_map.dart';

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({
    super.key,
    required this.data,
    required this.onLoad,
    required this.onDirections,
  });
  final Map<String, dynamic> data;
  final VoidCallback onLoad;
  final ValueChanged<String> onDirections;
  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  String filter = 'all';
  static const labels = {
    'all': 'ทั้งหมด',
    'hospital': 'โรงพยาบาล',
    'police': 'สถานีตำรวจ',
    'fire_station': 'สถานีดับเพลิง',
    'aed': 'AED',
  };
  static const errors = {
    'permission_denied': 'ยังไม่ได้อนุญาตตำแหน่ง เปิดสิทธิ์ตำแหน่งในการตั้งค่าเบราว์เซอร์หรืออุปกรณ์ แล้วลองอีกครั้ง',
    'position_unavailable':
        'ยังหาตำแหน่งไม่ได้ ตรวจว่าเปิดบริการตำแหน่งแล้ว จากนั้นลองอีกครั้ง',
    'location_timeout':
        'อ่านตำแหน่งนานเกินไป ลองอีกครั้งในจุดที่รับสัญญาณได้ดีขึ้น',
    'unsupported': 'เบราว์เซอร์นี้อ่านตำแหน่งไม่ได้ ลองเปิดเว็บแอปผ่านเบราว์เซอร์ที่รองรับตำแหน่ง',
    'invalid_location': 'พิกัดที่ได้รับไม่ถูกต้อง กรุณาอ่านตำแหน่งใหม่',
    'offline':
        'ยังค้นหาสถานที่ไม่ได้ขณะออฟไลน์ เชื่อมต่ออินเทอร์เน็ตแล้วลองอีกครั้ง',
    'service_busy':
        'บริการค้นหามีผู้ใช้มาก กรุณารออย่างน้อย 30 วินาทีแล้วลองอีกครั้ง',
    'query_timeout': 'บริการค้นหาตอบกลับช้า กรุณาลองอีกครั้ง',
    'invalid_response':
        'ข้อมูลสถานที่ยังไม่ครบหรืออ่านไม่ได้ กรุณาลองค้นหาอีกครั้ง',
    'service_unavailable':
        'บริการค้นหาสถานที่ไม่พร้อมชั่วคราว กรุณาลองอีกครั้งภายหลัง',
  };
  String distance(num meters) => meters < 1000
      ? '${meters.round()} ม.'
      : '${(meters / 1000).toStringAsFixed(1)} กม.';
  IconData icon(String type) => switch (type) {
    'hospital' => Icons.local_hospital_outlined,
    'fire_station' => Icons.local_fire_department_outlined,
    'aed' => Icons.monitor_heart_outlined,
    _ => Icons.local_police_outlined,
  };
  Color color(String type) => switch (type) {
    'hospital' => KinColors.red,
    'fire_station' => const Color(0xffea580c),
    'aed' => const Color(0xff16a34a),
    _ => const Color(0xff2563eb),
  };

  String aedAccess(dynamic value) => switch (value) {
    'yes' => 'อนุญาตตามข้อมูล',
    'public' => 'สาธารณะตามข้อมูล',
    'permissive' => 'อนุญาตตามเงื่อนไขสถานที่',
    'customers' => 'เฉพาะลูกค้า/ผู้ใช้บริการ',
    'permit' => 'ต้องได้รับอนุญาต',
    'private' => 'พื้นที่ส่วนบุคคล',
    'no' => 'ไม่เปิดให้เข้าถึงทั่วไป',
    null || '' => 'ไม่ระบุ',
    _ => 'ตามข้อมูล: $value',
  };

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final status = data['status']?.toString() ?? 'idle';
    final loading = status == 'locating' || status == 'loading';
    final location = (data['location'] as Map?)?.cast<String, dynamic>();
    final all = ((data['places'] as List?) ?? [])
        .map((p) => (p as Map).cast<String, dynamic>())
        .toList();
    final places = all
        .where((p) => filter == 'all' || p['type'] == filter)
        .take(100)
        .toList();
    final updated = data['updatedAt'] is num && (data['updatedAt'] as num) > 0
        ? DateTime.fromMillisecondsSinceEpoch(
            (data['updatedAt'] as num).toInt(),
          ).toLocal()
        : null;
    final accuracy = location?['accuracyMeters'] as num?;
    final catalogDate = DateTime.tryParse(data['dataDate']?.toString() ?? '');
    final aedDate = DateTime.tryParse(data['aedDataDate']?.toString() ?? '');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'สถานที่ใกล้คุณ',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 6),
        const Text(
          'ค้นหาโรงพยาบาล ตำรวจ ดับเพลิง และ AED ในรัศมี 10 กม.',
          style: TextStyle(color: KinColors.muted, fontSize: 14, height: 1.6),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: labels.entries
              .map(
                (entry) => ChoiceChip(
                  key: Key('nearby-filter-${entry.key}'),
                  label: Text(entry.value),
                  avatar: entry.key == 'all'
                      ? null
                      : Icon(
                          icon(entry.key),
                          color: color(entry.key),
                          size: 18,
                        ),
                  selected: filter == entry.key,
                  onSelected: (_) => setState(() => filter = entry.key),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        if (status == 'idle')
          const KinNotice(
            'ใช้ตำแหน่งครั้งนี้เพื่อหาสถานที่ใกล้คุณ ข้อมูลประเทศไทยอยู่ในแอป หากต้องใช้บริการค้นหาภายนอก จะส่งพิกัดให้ OpenStreetMap/Overpass',
            icon: Icons.location_on_outlined,
          ),
        if (status == 'error')
          Semantics(
            liveRegion: true,
            child: KinNotice(
              errors[data['error']] ?? errors['service_unavailable']!,
              icon: location == null
                  ? Icons.location_off_outlined
                  : Icons.cloud_off_outlined,
              color: KinColors.amber,
              background: const Color(0xfffff4df),
            ),
          ),
        FilledButton.icon(
          key: const Key('nearby-load'),
          onPressed: loading ? null : widget.onLoad,
          icon: const Icon(Icons.my_location),
          label: Text(
            loading
                ? status == 'locating'
                      ? 'กำลังอ่านตำแหน่ง…'
                      : 'กำลังค้นหาสถานที่…'
                : status == 'idle'
                ? 'ใช้ตำแหน่งของฉัน'
                : status == 'error'
                ? 'ลองอีกครั้ง'
                : data['source'] == 'thailand_catalog'
                ? 'อัปเดตตำแหน่งของฉัน'
                : 'อัปเดตตำแหน่งและสถานที่',
          ),
        ),
        if (loading) ...[
          const SizedBox(height: 10),
          const LinearProgressIndicator(),
        ],
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: MediaQuery.sizeOf(context).width > 600 ? 390 : 300,
            child: location != null
                ? NearbyMap(location: location, places: places)
                : const ColoredBox(
                    color: Color(0xffedf2f4),
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.map_outlined,
                            size: 56,
                            color: KinColors.muted,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'แผนที่จะปรากฏเมื่ออ่านตำแหน่งได้',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        if (accuracy != null)
          Text(
            'ตำแหน่งคลาดเคลื่อนประมาณ ${accuracy.round()} ม.',
            style: const TextStyle(fontSize: 12, color: KinColors.muted),
          ),
        if (status == 'ready') ...[
          if (data['source'] == 'thailand_catalog' &&
              catalogDate != null &&
              filter != 'aed') ...[
            const SizedBox(height: 8),
            Text(
              'OpenStreetMap • ข้อมูลประเทศไทยวันที่ ${catalogDate.day.toString().padLeft(2, '0')}/${catalogDate.month.toString().padLeft(2, '0')}/${catalogDate.year}',
              style: const TextStyle(fontSize: 12, color: KinColors.muted),
            ),
          ],
          if (data['source'] == 'thailand_catalog' &&
              aedDate != null &&
              (filter == 'all' || filter == 'aed')) ...[
            const SizedBox(height: 6),
            Text(
              'OpenAEDMap/OSM • ดึงข้อมูล AED วันที่ ${aedDate.day.toString().padLeft(2, '0')}/${aedDate.month.toString().padLeft(2, '0')}/${aedDate.year}',
              style: const TextStyle(fontSize: 12, color: KinColors.muted),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'พบ ${places.length} ${filter == 'aed' ? 'จุด' : 'แห่ง'}${filter == 'all' ? '' : ' • ${labels[filter]}'}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          const Text(
            'เรียงตามระยะเส้นตรง • ระยะเดินทางจริงดูใน Google Maps',
            style: TextStyle(fontSize: 12, color: KinColors.muted),
          ),
          if (updated != null)
            Text(
              'ค้นหาเมื่อ ${updated.hour.toString().padLeft(2, '0')}:${updated.minute.toString().padLeft(2, '0')} • อัปเดตได้ทุก 1 นาที',
              style: const TextStyle(fontSize: 12, color: KinColors.muted),
            ),
          const SizedBox(height: 14),
          if (places.isEmpty)
            KinNotice(
              'ไม่พบ${filter == 'all'
                  ? 'สถานที่ช่วยเหลือหรือจุด AED'
                  : filter == 'aed'
                  ? 'จุด AED'
                  : labels[filter]}ในข้อมูลรัศมี 10 กม. ลองเลือกประเภทอื่นหรือค้นหาใหม่',
              icon: Icons.search_off,
            ),
          for (final place in places) placeCard(place),
          const Text(
            'ข้อมูลจาก OpenStreetMap อาจไม่ครอบคลุมทุกแห่ง และไม่ได้ยืนยันเวลาเปิดบริการ แสดงสูงสุด 100 แห่งต่อมุมมอง',
            style: TextStyle(fontSize: 12, color: KinColors.muted),
          ),
        ],
      ],
    );
  }

  Widget placeCard(Map<String, dynamic> place) => KinCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: place['type'] == 'aed'
                  ? const Color(0xffdcfce7)
                  : place['type'] == 'fire_station'
                  ? const Color(0xffffedd5)
                  : place['type'] == 'hospital'
                  ? KinColors.blush
                  : const Color(0xffeaf1ff),
              child: Icon(
                icon(place['type'].toString()),
                color: color(place['type'].toString()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place['name'].toString(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    labels[place['type']] ?? '',
                    style: const TextStyle(
                      color: KinColors.muted,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    distance(place['distanceMeters'] as num),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (place['type'] == 'aed') ...[
          if ((place['locationDescription'] ?? '').toString().isNotEmpty)
            Text(
              'ตำแหน่งที่ระบุ: ${place['locationDescription']}',
              style: const TextStyle(fontSize: 13, color: KinColors.muted),
            ),
          Text(
            'การเข้าถึง: ${aedAccess(place['access'])}',
            style: const TextStyle(fontSize: 13, color: KinColors.muted),
          ),
          Text(
            'เวลาที่ระบุ: ${place['openingHours'] ?? 'ไม่ระบุ'}',
            style: const TextStyle(fontSize: 13, color: KinColors.muted),
          ),
          const SizedBox(height: 6),
          const Text(
            'ข้อมูลไม่ยืนยันความพร้อมใช้งานจริงหรือการเข้าถึง ณ ขณะนี้',
            style: TextStyle(fontSize: 12, color: KinColors.muted),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          key: Key('nearby-route-${place['id']}'),
          onPressed: () => widget.onDirections(place['id'].toString()),
          icon: const Icon(Icons.directions_outlined),
          label: const Text('เปิดเส้นทาง'),
        ),
      ],
    ),
  );
}
