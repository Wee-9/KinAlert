# ส่งมอบและเผยแพร่ KinAlert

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
