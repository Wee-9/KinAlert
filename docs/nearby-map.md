# แผนที่สถานที่ใกล้เคียง — KindAlert

เมนู **แผนที่** ระหว่างประวัติและตั้งค่า แสดงโรงพยาบาล สถานีตำรวจ และสถานีดับเพลิงรัศมี 10 กม. กด **ใช้ตำแหน่งของฉัน** เพื่ออ่าน GPS ครั้งเดียว ไม่มีการติดตามเบื้องหลัง และไม่แก้ตำแหน่งของร่าง SOS สถานีดับเพลิงใช้ตัวกรอง/ไอคอนเปลวไฟ/หมุดสีส้ม พร้อมระยะและปุ่มเส้นทางเหมือนประเภทเดิม

ตัวกรองทั้งหมด/โรงพยาบาล/สถานีตำรวจ/สถานีดับเพลิงใช้กับทั้งหมุดและรายการ เรียงตามระยะเส้นตรง (Haversine) แสดงสูงสุด 100 แห่งต่อมุมมอง เก็บผลได้ 100 แห่งต่อประเภทก่อนกรอง เพื่อไม่ให้โรงพยาบาล/ตำรวจที่มีมากตัดสถานีดับเพลิงออกก่อนเลือกตัวกรอง กดหมุดเพื่อดูชื่อและเปิดเส้นทาง หรือเปิดจากปุ่มในรายการ Google Maps รับพิกัดปลายทางและหาตำแหน่งเริ่มต้นขณะเปิดเอง ระยะเดินทางจริงจึงต่างจากระยะเส้นตรงที่แสดง

แหล่งข้อมูลประเทศไทยคือชุด OpenStreetMap ที่ Geofabrik เผยแพร่ แนบใน `web/data/nearby-thailand-v2.json` (schema2) และโหลดจาก origin เดียวกับแอป คำนวณระยะในเครื่องหลังผู้ใช้กดอ่าน GPS จึงไม่ต้องพึ่ง Overpass สำหรับตำแหน่งในขอบเขตชุดข้อมูล ไฟล์จริง 629,255 bytes มี 3,831 รายการ (โรงพยาบาล 1,864/ตำรวจ 1,668/ดับเพลิง 299) วันเผยแพร่ archive คือ 2 พ.ย. 2026 01:12:34 UTC และแสดงวันที่บนหน้าจอ ข้อมูลนี้ไม่ใช่ fixture และไม่ยืนยันสถานะเปิดบริการสด เก็บ `nearby-thailand.json` รุ่น1เดิม (3,531 records) ไว้โดย SHA256 ไม่เปลี่ยน เพื่อให้แอปเก่าที่เปิดค้างไม่เจอประเภทใหม่ที่ยังไม่รองรับ

ภาพแผนที่ยังใช้ `https://tile.openstreetmap.org/{z}/{x}/{y}.png` ผ่าน Leaflet 1.9.4 ที่ bundle ในแอป บริการ tiles เห็นพื้นที่ที่เปิดดู หากอยู่นอกขอบเขต extract หรือโหลด catalog ไม่ได้ จึงใช้ Overpass (`https://overpass-api.de/api/interpreter`) และส่งพิกัดเพื่อค้นหา ไม่มี API key เพิ่ม ไม่ส่งข้อมูลสุขภาพ/สมาชิก/incident/Groq key ไปกับคำขอแผนที่ และไม่เก็บ GPS หน้านี้ใน localStorage หรือ API ของครอบครัว

Catalog อ่าน POI point และ area ของ Geofabrik เฉพาะ fclass hospital/police/fire_station; พื้นที่ใช้กึ่งกลาง bounding box ซึ่งไม่ใช่ทางเข้าที่ตรวจยืนยัน ขอบเขตคือ clipping polygon ของ extract รวม buffer รอบประเทศ ไม่ใช่เส้นเขตแดนทางการ เส้นทาง Overpass เดิมอ่าน node/way/relation รองรับ amenity=hospital/healthcare=hospital/amenity=police/amenity=fire_station และกรอง disused/abandoned/demolished/construction เมื่อมี tags เหล่านั้น ข้อมูล catalog ไม่ได้มีสถานะเหล่านี้ครบ ทั้งสองทางกรองพิกัดผิดและรวมรายการชื่อเดียวกันภายใน 75 ม. ไม่อ้างว่าข้อมูลครอบคลุมทุกแห่งหรือยืนยันว่าเปิดบริการอยู่

ผลสำเร็จ cache ในหน่วยความจำ 1 นาที; คำขอ Overpass ล้มเหลวพักอย่างน้อย 30 วินาทีนับจากตอบกลับ ไม่ใช่เริ่ม query ไม่มี auto retry/poll พิกัด Logout/เปลี่ยนบัญชีทิ้งตำแหน่ง/ผลค้นหาและยกเลิกงานเก่า เก็บต่อได้เฉพาะ catalog สถานที่สาธารณะที่ไม่มี GPS ผู้ใช้ แสดงกรณี GPS denied/unavailable/timeout, offline, บริการ busy/timeout/ข้อมูลไม่ครบ และไม่พบสถานที่ พร้อมปุ่มลองใหม่ เมื่อบริการค้นหาขัดข้องแต่ GPS สำเร็จใช้ไอคอน cloud-off และไม่แนะนำผิดว่าเป็นปัญหาสิทธิ์ GPS

Leaflet แสดงใน iframe ภายใน origin เดียวกัน ใช้เฉพาะ textContent กับชื่อภายนอก ตัว iframe รับข้อมูลผ่าน fragment (ไม่ส่ง fragment ใน HTTP request) ไฟล์ JS/CSS สร้างด้วย `npm run build --prefix apps/kinalert/browser` ก่อน Flutter release build; หน้า `nearby-map.html` และ `nearby-map-page.css` เป็น source ที่ version control

บริการสาธารณะไม่มีการรับประกันความพร้อม ก่อนขยายผู้ใช้ต้องประเมิน provider/capacity และนโยบายการใช้งานอีกครั้ง มี attribution บนแผนที่ เปิด Referer ตามข้อกำหนด ไม่ prefetch หรือ cache tiles เพื่อ offline และมีปุ่มลองโหลดเมื่อ tiles ผิดพลาด

## ผลตรวจ

### เพิ่มสถานีดับเพลิง — 2 พ.ย. 2026

เผยแพร่ frontend `454ef243-8372-4287-ae1f-53bb93a841fc` จาก frozen frontend staging ที่ `.tools/staging/nearby-fire-app/build/web` โดยใช้ baseline ที่เผยแพร่แล้ว `4e74a868-9506-4709-9563-f82384dc617e` ไม่รวมการเปลี่ยน AI ที่กำลังทำใน checkout เดียวกัน

Python exporter5/5 และ nearby browser15/15 ผ่าน RED→GREEN; staged browser49/49 และ Flutter39ผ่าน/optional visual skip1, analyzer clean, release buildผ่าน ผู้ตรวจอิสระไม่พบ critical/important และยืนยันว่าไฟล์แผนที่ใน staging ตรงกับ checkout ข้อมูลจริงในจุดทดสอบปทุมธานี14.0,100.64 พบ26แห่ง รวมสถานีดับเพลิงย่อยทุ่งสีกัน8,618ม.; Bangkok13.75,100.5 มีดับเพลิง20จุดใน10กม.ก่อน cap

ชุดตรวจรวมใน checkout ขณะทำงานไม่เขียวเพราะงาน AI อีกชุด: browser case `sender AI polling exposes terminal incident status so a closed incident cannot auto-open calls` ไม่ผ่าน (ทั้งชุด50ผ่าน49/ไม่ผ่าน1) และ staged full Flutter มี5 expected-red assertions ใน `incident_facts_test.dart`: `back after auto call page does not reopen it on later polling`, `leaving sender page before ready cancels automatic opening even after coming back`, `missing counts and legacy analysis remain unknown rather than zero or safe`, `ready facts show event, injured count, urgency reason and reported information`, `send then ready summary automatically opens recommended call page without dialing` จึงตรวจชุด frontend baseline โดยไม่รวมงาน AI ที่ยังไม่ implement และไม่ deploy API; ไม่แก้/ข้าม tests เหล่านี้ใน source หลัก

หลังเผยแพร่ตรวจ HTTPS/SHA256 22 assets ตรง staged build รวม v2 catalog และ v1 catalog ที่ hashเดิม; browser QA ใช้ข้อมูลจริง + GPSจำลอง แสดงหมุดส้ม/กรองแล้วเหลือดับเพลิง1จุด ไม่มีหมุดประเภทอื่น และ destination13.9401765,100.5892171ตรงสถานีที่เลือก โดย Overpass0requests หลักฐาน `.tools/qa/fire-deployed-verification.json`, `fire-live-browser-result.log` และภาพ `fire-live-phone.png`/`fire-live-tablet.png`; physical iPhone ยังต้องให้ผู้ใช้เปิดใหม่และลองตำแหน่งจริง

### แก้จากภาพ iPhone ที่ค้นหาไม่ได้ — 2 พ.ย. 2026

วินิจฉัยจาก upstream จริง: main POST 502 ระบุ query workers busy/queue full; browser บน origin ที่เผยแพร่แล้ว main GET และ Private.coffee POST timeout และ mail.ru POST 504 จึงเปลี่ยนการค้นหาในประเทศไทยให้ใช้ catalog จริงในแอป ผู้ใช้ยืนยันและเผยแพร่แล้ว 2 พ.ย. 2026 frontend version `4dbbf7bb-33ef-4567-8029-5a8c337fe765` ที่ URL เดิม

`scripts/export-nearby-places.py` ใช้ Python standard library ดาวน์โหลดเฉพาะ POI DBF/SHP ผ่าน verified HTTP ranges รวม 10,792,116 bytes จาก archive 729,726,317 bytes ตรวจ ZIP CRC และบันทึก SHA256 ของ 4 layers ก่อนเขียนไฟล์แบบ atomic มี attribution/ODbL/source URL/coverage/publication date อยู่ใน JSON และ [วิธีอัปเดตชุดข้อมูล](../apps/kinalert/web/data/README.md) การอัปเดตเป็นคำสั่งของผู้ดูแล ไม่ได้ดึงอัตโนมัติทุกครั้งที่ค้นหา

ผลตรวจใหม่: scripts/check.ps1 exit 0 — contract 7/API 43/browser 47/Flutter 38 ผ่าน, optional visual test skip 1, analyze clean และ release build สำเร็จ; Python exporter 4/4 ผ่าน ผู้ตรวจอิสระไม่พบ critical/important ข้อจำกัดการทดสอบ exporter: range guards ตรวจจากการดาวน์โหลดจริงแล้ว แต่ยังไม่มี mock unit cases ครอบคลุม HTTP ranges ทุก error path และ Python tests ยังรันแยกจาก check.ps1

ตรวจ catalog จริงที่พิกัดสาธารณะคงที่: Bangkok พบ 174 แห่งใน 10 กม. (ก่อน cap 100); ปทุมธานี 14.0,100.64 พบ 25 แห่ง = โรงพยาบาล 18/ตำรวจ 7 ใกล้สุดโรงพยาบาลเอกปทุม 1,553 ม. ตรวจ release browser โดยใช้ GPS จำลองของเบราว์เซอร์แต่ข้อมูลสถานที่จริง: อ่าน catalog จาก origin เดียว 1 request, Overpass 0 requests แม้บังคับให้เข้าถึงไม่ได้, หมุดจริง/ตัวกรองตำรวจ 7 จุด และ popup destination 13.9938724,100.6529349 ตรงแห่งที่เลือก ผ่าน ภาพ `.tools/qa/nearby-real-catalog-phone.png` และ `nearby-real-catalog-tablet.png`

หลังเผยแพร่ ตรวจ HTTPS และ SHA256 ของ index/config/browser/main/Leaflet/data/manifest/SW/icons รวม15assets ตรง local build ทั้งหมด และทำ browser QA เดิมซ้ำบน production origin ผ่าน (production asset/data จริง; authentication/home เท่านั้นที่ stub เพื่อทดสอบแยกจากบัญชีผู้ใช้; GPS จำลองไม่ใช่เครื่องจริง) ภาพ `.tools/qa/nearby-live-catalog-phone.png` และ `nearby-live-catalog-tablet.png`; หลักฐาน `.tools/qa/nearby-deployed-verification.json` และ `nearby-catalog-live-browser-result.log` เหลือตรวจ iPhone/GPS เครื่องผู้ใช้จริงหลังปิดแอปแล้วเปิดเวอร์ชันใหม่

### ประวัติผลตรวจรุ่นเริ่มต้น (ก่อนแก้บริการค้นหา)

`scripts/check.ps1` รอบสุดท้าย exit 0: contract 7, API 43, browser 43 tests (รวม nearby 9 และ bridge/logout integration), Flutter 37 tests ผ่าน พร้อม optional visual-capture test ที่ skip ตามค่าเริ่มต้น 1 รายการ; map UI 6 tests ครอบคลุม 320/390/768 px และขนาดอักษร 1.5 เท่า Analyzer ไม่พบปัญหา และ release build สำเร็จที่ `apps/kinalert/build/web` ผู้ตรวจโค้ดอิสระไม่พบ important/critical findings

ตรวจ release browser ด้วย Playwright ที่ 390×844 และ 768×1024: โหลด Leaflet iframe และภาพ tiles จริง, ป๊อปอัปโรงพยาบาลมี destination `13.751,100.5` ตรง fixture, ตัวกรองตำรวจลบหมุดโรงพยาบาลและไม่ทิ้ง iframe เก่า, ปุ่มกลับตำแหน่ง, จำลอง tile error แล้วลองใหม่สำเร็จ และ GPS denied ล้าง map เดิมพร้อมแสดงวิธีแก้สิทธิ์ ผ่านทั้งหมด ข้อผิดพลาดใน console 3 รายการเกิดจากการบังคับ abort tile requests ในการตรวจ error path เท่านั้น

ภาพอ้างอิงใน `.tools/qa/nearby-phone.png`, `nearby-tablet.png`, `nearby-permission-denied.png` ใช้สถานที่ที่ติดป้ายทดสอบ ไม่ใช่ผลค้นหาจริงหรือ GPS เครื่องผู้ใช้ ไม่มีการ deploy ในงานนี้

ทดสอบบริการสดจากเครื่องพัฒนา: endpoint หลักตอบ HTTP 406/502 และ endpoint สำรองที่ลองเพียงครั้งเดียวตอบ 429 จึงยังไม่อ้างว่าค้นหาข้อมูลจริงสำเร็จในรอบตรวจนี้ UI แสดงความล้มเหลวโดยไม่สร้างสถานที่สมมติแทนผลจริง

อ้างอิงที่ตรวจ 2 พ.ย. 2026: [Leaflet quick start](https://leafletjs.com/examples/quick-start/), [นโยบาย tiles](https://operations.osmfoundation.org/policies/tiles/), [Overpass instances/policies](https://wiki.openstreetmap.org/wiki/Overpass_API#Public_Overpass_API_instances), [Google Maps URLs](https://developers.google.com/maps/documentation/urls/get-started), [Flutter HtmlElementView](https://api.flutter.dev/flutter/widgets/HtmlElementView/HtmlElementView.fromTagName.html)
