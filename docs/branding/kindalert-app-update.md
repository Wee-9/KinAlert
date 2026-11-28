# ใช้โลโก้ครอบครัวและชื่อ KindAlert ในแอปจริง

วันที่: 2 พฤศจิกายน 2026
ผู้ใช้ระบุชื่อแสดง **KindAlert** ในคำขอล่าสุด จึงใช้ตัวสะกดนี้แทน KinAlert/ResQ Family บนแอปจริง

## การเปลี่ยนแปลง

- ใช้ [โลโก้ครอบครัวต้นฉบับ](kinalert/kinalert-app-icon.png) กับหัวแอป favicon ไอคอน PWA/Push และ Apple touch icon
- หัวแอป/title เบราว์เซอร์/Apple title/manifest/login/ข้อความ Push ใช้ KindAlert
- ไอคอนปกติ 192/512, maskable 192/512 (เพิ่มพื้นที่ปลอดภัย), Apple 180 และ favicon 32 พิกเซล
- เพิ่ม query version ของ URL ไอคอนและ Cache-Control no-cache สำหรับไอคอน เพื่อแยกจากภาพที่เคยแคช
- สร้าง asset ด้วย `scripts/update-brand-icons.ps1` ซึ่งย่อภาพต้นฉบับและจัดขนาด ไม่มีการเปลี่ยนสัญลักษณ์
- คง package/class/bridge/installation key, Firebase project, Worker, origin และข้อมูลผู้ใช้เดิม ไม่แตะ API หรือการตั้ง AI

## ผลตรวจในเครื่อง

- scripts/check.ps1 ผ่าน: contracts 7, API 37, browser 31, Flutter 27; analyze และ release build ผ่าน
- Visual capture 390×844 และ 768×1024 ผ่าน/เปิดตรวจชื่อและโลโก้แล้ว แก้ harness ให้ precache ภาพก่อนถ่าย เพราะเฟรมแรกเดิมถ่ายก่อน decode ภาพเสร็จ; รัน Flutter suite ซ้ำผ่าน 27 รายการ
- ตรวจ PNG ทุกไฟล์มีขนาดตรง manifest/Apple/favicon, พื้นหลังทึบ และสีขาวของสัญลักษณ์ maskable อยู่ในรัศมีปลอดภัย 40%
- Build มี warning เดิมเรื่อง pwa-strategy deprecated และ font Cupertino ที่ไม่ได้แนบ ไม่มี analyze/test/build failure
- Wrangler dry-run ใช้ assets เฉพาะ apps/kinalert/build/web 57 ไฟล์ และตรวจบัญชีตรง config แล้ว

## เผยแพร่และข้อจำกัด

เผยแพร่ frontend ไป Worker เดิมแล้ว: version `37a192f3-62bc-4703-ac5c-2e19755b276b` เปลี่ยน static assets 13 ไฟล์จาก build ที่ตรวจแล้ว ไม่ deploy API
ตรวจ HTTPS 15 assets ได้ HTTP200 และ SHA256 ตรง build รวม manifest/index/main.dart.js/browser/SW/favicon/ไอคอนทุกขนาด/asset โลโก้/app-config/bootstrap; ตรวจหน้า root เพิ่ม HTTP200 และ hash ตรง index เช่นกัน
ชื่อใน HTML/Apple title/manifest/compiled app/Push service worker เป็น KindAlert; ไอคอนมี query version ใหม่และ cache-control no-cache ผลตรวจอยู่ .tools/qa/kindalert-live-verification.json
ชื่อ/ภาพบน Home Screen ที่ติดตั้งไปแล้วขึ้นกับแคชและ metadata ในอุปกรณ์ ถ้ายังคงชื่อเก่าให้เพิ่มจาก Safari ลงหน้าจอโฮมใหม่แล้วเปิดรับ Push อีกครั้ง ไม่อ้างว่าตรวจบน iPhone จริงในรอบเปลี่ยนแบรนด์นี้
URL เดิม: https://resq-family-pilot.resq-family-2b2c333a.workers.dev/
