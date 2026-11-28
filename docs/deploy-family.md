# ส่งมอบและเผยแพร่ KinAlert

2 พฤศจิกายน 2026 — เผยแพร่ AI สรุปข้อเท็จจริง v4 และหน้าโทรหน่วยงานหลักตามคำยืนยันผู้ใช้: API `019da3e6-066e-4e5d-a8d1-b3d3fc69b45f` และ frontend `4d7db171-8185-4a0d-a66b-20870c29615c` rollout100% บน Workersเดิม [เปิดเว็บ](https://resq-family-pilot.resq-family-2b2c333a.workers.dev/) ใช้ Groq openai/gpt-oss-20b, secret/vars/Cronเดิม; รุ่นนี้แทนข้อความสถานะ API v4 ยังไม่พร้อมในบันทึกก่อนหน้า

ก่อนเผยแพร่ full check ผ่าน contract7/API53/browser50/Flutter50 (optional visual skip1), analyze clean และ release buildสำเร็จ ตรึงbuildเป็นrelease60filesเพื่อไม่ปนงานAEDที่กำลังพัฒนา ไม่รวม catalog v3 ที่ยังไม่ใช้ และคงโรงพยาบาล/ตำรวจ/ดับเพลิงv1/v2เดิม หลังเผยแพร่ตรวจHTTPS/SHA25639publicassetsตรงrelease (ไม่รวมenginefilesเดิม/ไฟล์configภายใน), auth/internal3guardsได้401 และ Cloudflare deployment historyตรง version IDs

Live API ด้วย3บัญชีสมมติที่ไม่มีFCM: เหตุรถชนมีคนบาดเจ็บ1คนได้ผลv4/count1/medicalเป็นรายการแรก; ต้นฉบับ/บทบาท/ackยังอยู่; outsider/revokedถูกปฏิเสธ; retryใช้analysisjobเดิม และล้างบัญชี/เอกสารfixtureแล้ว เก็บglobalquotaหนึ่งattemptตามจริง Production-origin browserโหลดFlutterจริงโดยstubเฉพาะbridgeเพื่อไม่โทรฉุกเฉิน แสดง1669เบอร์เดียว ส่งhandoffจำลอง1ครั้ง และย้อนกลับไม่เปิดซ้ำ พร้อมภาพ390/768 ยังไม่อ้างการตรวจnative dialer/PushบนiPhoneจริง การเปิดtelจากผลasyncอาจต้องแตะปุ่ม1669สำรอง

หลักฐาน `.tools/qa/incident-api-upload.log`, `incident-api-deploy.log`, `incident-web-deploy.log`, `incident-deployed-assets.json`, `incident-deployed-api-live-result.json`, `incident-deployed-browser.json`, `incident-deployed-phone.png`, `incident-deployed-tablet.png`; manifest `.tools/releases/incident-single-phone-20261102/manifest.json` ไม่commit/pushในรอบเผยแพร่นี้

2 พฤศจิกายน 2026 — เพิ่มสถานีดับเพลิงในแผนที่ เผยแพร่ frontend `454ef243-8372-4287-ae1f-53bb93a841fc` จาก frozen frontend ที่คง UI/lab-removal baseline4e74 และไม่รวม AI ที่ยังทำอยู่; data v2 3831 rows รวมดับเพลิง299 จุด วันที่2พ.ย.2026; คง data v1 hashเดิม ตรวจ HTTPS/SHA25622assetsตรง build และ browser บน production origin ด้วย GPSจำลอง/ข้อมูลจริงพบหมุดส้ม1จุดในปทุมธานี filter/popupปลายทางถูก/Overpass0requests ผ่าน ไม่ deploy API รายละเอียด/ข้อจำกัด tests งานAIที่ยังแดงอยู่ใน [คู่มือแผนที่](nearby-map.md)

2 พฤศจิกายน 2026 — ถอดการ์ดและหน้าห้องทดลอง AI ตามคำขอผู้ใช้ และเผยแพร่ frontend `4e74a868-9506-4709-9563-f82384dc617e` ที่ [เว็บเดิม](https://resq-family-pilot.resq-family-2b2c333a.workers.dev/) โดยคง AI วิเคราะห์/สรุปเหตุให้ครอบครัว ตรวจ browser 47 tests, Flutter 38 tests (optional visual skip 1), analyze และ release build ผ่าน; HTTPS/SHA256 23 assets รวม main.dart.js และฟอนต์ตรง build, release ไม่มีข้อความห้องทดลอง/ปุ่มวิเคราะห์ตัวอย่าง และยังมี `real-ai-toggle` หลักฐาน `.tools/qa/remove-ai-lab-deployed-verification.json`, `remove-ai-lab-build.log`, `remove-ai-lab-browser-tests.log`, `remove-ai-lab-deploy.log` ไม่ deploy API และยังไม่ได้ตรวจ iPhone จริงรอบนี้

ข้อจำกัดชุดตรวจรวมรอบนี้: `scripts/check.ps1` ผ่าน contract 7/consistency/rules evaluation แต่หยุดที่ API 46 ผ่าน/5 ไม่ผ่านจากงาน incident-facts v4 ที่ยังทำค้าง; validator/provider/persistence ปัจจุบันยังไม่รองรับ facts ตาม tests ใหม่ การเผยแพร่ครั้งนี้เปลี่ยนเฉพาะ frontend และคง API production รุ่นเดิม รายการที่ไม่ผ่านใน `.tools/qa/remove-ai-lab-check.log`:

- `durable grounded facts are stored as v4 while original and family acknowledgement are preserved`
- `real AI accepts a rewritten Thai summary grounded in structured facts and uses the same provider model`
- `new real analysis requires facts; legacy analysis stays valid for old stored results and demo`
- `facts require exact source evidence and reject fabricated details and unexpected fields`
- `injured counts accept Arabic, Thai digits and Thai words and preserve missing or vague counts`

2 พฤศจิกายน 2026 — ผู้ใช้ยืนยันเผยแพร่แก้หน้าแผนที่ค้นหาไม่ได้: frontend `4dbbf7bb-33ef-4567-8029-5a8c337fe765` ที่ URL เดิม ใช้ catalog OSM/Geofabrik ประเทศไทย 3,531 records (hospital1,863/police1,668) publication1พ.ย.2026; ตรวจ HTTPS/SHA256 15 assets ตรง release build และ production-origin browser กับ GPS จำลองปทุมธานีพบ25แห่ง (18/7), popup destination/ตัวกรองถูกและ Overpass0requests หลักฐาน `.tools/qa/nearby-deployed-verification.json`, `nearby-catalog-live-browser-result.log` ไม่ deploy API และยังต้องให้ผู้ใช้ตรวจ GPS บน iPhone จริง ดู [รายละเอียด](nearby-map.md)

2 พฤศจิกายน 2026 — เพิ่มหน้าเดียว “ข้อมูลส่วนตัว” รวมสุขภาพ/ติดต่อ และความสัมพันธ์สมาชิกแบบ owner-only: API efac841d-ece7-4035-95f3-1967eab9ecf1, frontend006b2917-6986-43cf-af9a-d8e412aae598 ตรวจ tests/build/live API ข้อมูลสมมติ/HTTPS ผ่าน ดู [ผลตรวจ](personal-info.md)

2 พฤศจิกายน 2026 — ผู้ใช้ระบุชื่อแสดงใหม่ **KindAlert** และให้ใช้โลโก้ครอบครัว ปรับ frontend แล้วที่ URL เดิม version `37a192f3-62bc-4703-ac5c-2e19755b276b`; ตรวจ root และ 15 assets HTTPS/hash ตรง build ไม่เปลี่ยน API/Firebase/registration ดู [ผลตรวจ](branding/kindalert-app-update.md)

## ระบบที่ใช้งาน

| ระบบ | ผู้ดูแลและบทบาท |
| --- | --- |
| Firebase project resq-family-dev | บัญชี Google ของผู้ใช้; Authentication, Firestore, FCM |
| Cloudflare Worker resq-family-pilot | บัญชี Cloudflare ของผู้ใช้; เผยแพร่เฉพาะ apps/kinalert/build/web |
| Cloudflare Worker resq-family-api | บัญชีเดียวกัน; ตรวจ JWT/สมาชิก/เขียนข้อมูล/ส่ง Push ผ่าน Cron |
| Groq | คีย์ของผู้ใช้ใน Worker secrets; เปิดเฉพาะห้องทดลองข้อมูลสมมติ |

คงชื่อ infrastructure/origin เพื่อให้บัญชีและการรับ Push เดิมต่อเนื่อง การเปลี่ยนแบรนด์เป็น KinAlert ไม่ได้ย้ายโครงการ Firebase

## สร้างและเผยแพร่เว็บ

จาก D:/ResQ:

```powershell
. ./scripts/enter-dev.ps1
./scripts/check.ps1
cd apps/kinalert
../../services/api/node_modules/.bin/wrangler.cmd whoami
../../services/api/node_modules/.bin/wrangler.cmd deploy --config wrangler.jsonc
```

ก่อน deploy ต้องตรวจ config ว่า name=resq-family-pilot, account_id ตรงบัญชีผู้ใช้, assets.directory=./build/web ไม่ใช้รากโครงการ ไม่ส่ง .tools/secrets หรือ service-account ไปกับ assets หลัง deploy บันทึก version ID และตรวจ index/config/JS/manifest/SW/icons ของ URL เดิมว่าตรง build

การเปลี่ยนเฉพาะ Flutter/browser ไม่ต้อง deploy API; ถ้าต้องแก้ API ให้ตรวจ services/api/wrangler.jsonc และใช้ขั้น versions upload/deploy ที่คง Cron/secret เดิม ไม่เปิด endpoint ทดสอบใน production และไม่ลบข้อมูลจริงระหว่างแก้ UI

## หากต้องย้อนรุ่น

ดู deployment history ของ Worker เดียวกันใน Cloudflare Dashboard เลือกเวอร์ชันก่อนหน้าที่ตรวจแล้วและใช้ Rollback ตามหน้าจอ ตรวจ URL/manifest/สคริปต์อีกครั้ง การย้อนโค้ดไม่ได้ย้อนข้อมูล Firestore หรือกู้คืนสมาชิกที่นำออก อัปเดต service worker ยังต้องทดสอบบนอุปกรณ์จริง

ไม่มีการสร้างสำรอง source ใหม่ตามคำขอผู้ใช้; ประวัติเวอร์ชันของ Cloudflare ที่เกิดจากการ deploy เป็นพฤติกรรมของบริการเดิม

## CI และ GitHub

.github/workflows/family-checks.yml เตรียมตรวจทุก push/PR และ manual run โดยใช้ Node24.22.1, Flutter3.47.1 revision6655482ec06e547f90abf8ae7590466f4415978d และ lockfiles เดิม รวม API/browser/Flutter/contracts/rules-only evaluation ไม่มี deploy หรือ provider key

ใช้ official [checkout v6](https://github.com/actions/checkout/tree/v6) และ [setup-node v6](https://github.com/actions/setup-node/tree/v6) แบบ pin commit ที่ตรวจจาก official tags; SDK มาจาก [Flutter repository](https://github.com/flutter/flutter/tree/3.47.1) ตรวจ revision ก่อนใช้

ผู้ใช้ยืนยันสร้าง [Wee-9/KinAlert](https://github.com/Wee-9/KinAlert) แบบ Private เมื่อ1พฤศจิกายน2026 ก่อน push ตรวจรายการไฟล์แบบระบุชัดเจน ไม่ใช้ git add . โฟลเดอร์เก่าที่ลบไม่ได้และ generated bundles ถูก ignore; .tools/secrets/cache/build ไม่ขึ้น Git ผล CI ต้องดู run จริงในแท็บ Actions ไม่ถือว่าผ่านจากไฟล์ workflow เพียงอย่างเดียว

วิธีcloneและหลักฐานcommit/CI ดู [คู่มือGitHub](github-handoff.md)

เครื่องใหม่ติดตั้ง Git/Node/Flutter เวอร์ชันข้างต้น → clone ด้วยบัญชีที่มีสิทธิ์ repository Private → npm ci ใน services/api และ apps/kinalert/browser → flutter pub get --enforce-lockfile ใน apps/kinalert → รันคำสั่งตาม workflow ไม่ต้องมี secrets สำหรับชุดตรวจปกติ ส่วนการใช้งานจริงต้องอาศัย Firebase/Worker ที่เจ้าของดูแล ดูพารามิเตอร์เครื่องมือของ Windows ใน development.md

## งานรับรองที่แยกจากการ build

[รายการตรวจรับอุปกรณ์](v1-acceptance.md) และ [คู่มือใช้งาน](kinalert-guide.md): iPhone/iPad คนละบัญชี, เสียง/GPS/Push/แตะกลับ/รับทราบ, permission/network/Focus และเวลาได้รับจริง

การลบ6โฟลเดอร์ยังถูก automatic approval review ปฏิเสธด้วย blocked by policy ดู [สถานะจัดระเบียบ](cleanup-status.md) ไม่มีการหลบข้อจำกัด ลบข้อมูล cloud หรือเปิดแพ็กเกจเสียเงินในรอบนี้
