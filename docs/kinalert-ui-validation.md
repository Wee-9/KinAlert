# ผลตรวจ KinAlert UI 1.1.0

วันที่ 1 พฤศจิกายน 2026 — ปรับจากแบบ KinAlert-UI-Final.pdf ของผู้ใช้ บนระบบครอบครัว V1 เดิม

## สิ่งที่ส่งมอบ

- UI สีขาว/แดง #EF1525 โลโก้และไอคอน KinAlert พร้อม 4 เมนูหลัก
- ครบ 12 หน้าตามแบบ: หน้าหลัก, ครอบครัว, เข้าร่วม/เชิญ, เสียง/ข้อความ, นับถอยหลัง, บันทึกเหตุ/เตรียมโทร, กล่องแจ้งเหตุ, เหตุตนเอง, เหตุผู้พบเห็น, ติดตามการตอบรับ, ประวัติ และการตั้งค่า
- ห้องทดลอง AI แยกจากเหตุจริง ใช้ Groq เฉพาะข้อมูลสมมติ เหตุจริงคงข้อความผู้ใช้และกฎสำรอง
- ข้อมูลครอบครัว/เหตุ/การเปิดดู/รับทราบใช้ข้อมูลจริงจาก API ไม่มีสถานะออนไลน์หรือปลอดภัยที่ระบบไม่ได้ตรวจ
- ตำแหน่งแสดงพิกัด เวลา และความแม่นยำที่อ่านได้จริง พร้อมเปิด Apple Maps ไม่แสดงแผนที่ภูมิศาสตร์สมมติจากแบบ
- แอปย้ายจาก apps/resq เป็น apps/kinalert และแยกหน้าจอ/theme/bridge; ถอด source และ endpoints เฉพาะ pilot ที่ไม่ใช้งาน

## หลักฐานตรวจ

| รายการ | ผล |
| --- | --- |
| API tests | 27/27 และ TypeScript ผ่าน |
| Browser/SOS/notification tests | 22/22 |
| Flutter behavior tests | 14/14; visual capture แยกรัน |
| Flutter analyze | ไม่พบปัญหา |
| Flutter release web build | สำเร็จ |
| Visual capture | 1 กรณีผ่าน สร้าง 28 ภาพจาก 14 สถานะ × 390×844/768×1024 |
| ตัวอักษรขยาย | regression ที่ text scale 1.4 ผ่าน |
| Live integration | 11 checks ผ่าน รวมบัญชี/สิทธิ์/คำเชิญ/transaction/idempotency/รับทราบ และ Groq ข้อมูลสมมติ; ล้าง fixture และ 3 บัญชีทดสอบแล้ว |
| Public build scan | ตรวจ 45 ไฟล์ ไม่พบ Firebase private key, dispatch secret หรือ Groq key |
| Published assets | 9 ไฟล์ HTTP200 และ SHA256 ตรง release build; app-config.js เป็น no-store |
| เว็บจริง | หน้าเข้าใช้ตรวจ desktop, 390×844 และ 768×1024 ภาษาไทย/ปุ่มอ่านได้ ไม่มี console error ที่ตรวจพบ |
| API ไม่มีสิทธิ์ | /bootstrap ตอบ 401 |

จำนวน 63 กรณีเป็นชุดทดสอบ active หลังถอด tests ของ pilot ที่ยกเลิกแล้ว ไม่ใช้จำนวน tests ในรายงานเก่าแทนผลรอบนี้ ภาพ fixture อยู่ .tools/qa/kinalert เป็นข้อมูลสมมติ ใช้ฟอนต์จากเครื่องเฉพาะ QA ไม่แจกจ่ายฟอนต์นั้นในแอป

## ผลตรวจโค้ดและการแก้

Fresh review พบ 0 Critical, 2 Important, 0 Minor แก้ครบในหนึ่งรอบ พร้อม regression RED→GREEN:

1. เปิดหน้าโทรระหว่าง SOS แล้วตัวนับทำงานลับหลัง: หยุดการฟัง/พักตัวนับก่อนเปลี่ยนหน้า และซ่อนทางนำทางที่อาจล้างคำขอขณะยังรอผล โดยยังเปิดการโทรได้
2. แตะ Push แล้ว reload หน้าที่มีคำขอไม่ทราบผล: เปลี่ยนเป็น focus + postMessage สำหรับหน้าที่เปิดอยู่ พร้อม client-ready replay, route validation และ generation guard; เก็บ request ID เดิมขณะ retry การรับ route ไม่ถือว่าเปิดอ่านหรือรับทราบ

## การเผยแพร่และสิ่งที่คงไว้

[เปิด KinAlert](https://resq-family-pilot.resq-family-2b2c333a.workers.dev/)

- Frontend version: 11040f43-281c-4430-8357-504a83a37a03
- API คงเวอร์ชัน 599c57ed-7d4b-4058-aab2-5504238e0959 เพราะการจัด shared ApiEnv ในเครื่องไม่เปลี่ยนพฤติกรรม API
- คง Firebase project, Cloudflare Worker/origin, session และ local installation key เดิม เพื่อให้บัญชี/Push ใช้ต่อ
- ชื่อ ResQ ที่ยังเป็น project ID/hostname/storage key/notification tag เป็นรหัสทางเทคนิค ไม่ใช่ข้อความแบรนด์ใน UI
- pilot-config.js ยังเป็น public config สำหรับ service worker รุ่นเดิมที่ติดตั้งอยู่ แอปรุ่นใหม่ใช้ app-config.js
- ไม่มีการเปิดบริการเสียเงิน ส่ง SMS ซื้อโดเมน โทรฉุกเฉิน หรือส่งแจ้งเหตุจริงระหว่างการตรวจของผู้พัฒนา

## งานค้างและขอบเขตของผลตรวจ

การลบ 6 โฟลเดอร์เก่าถูก automatic approval review ปฏิเสธด้วย blocked by policy จึงยังลบไม่ครบ ไม่มีการสำรองใหม่และไม่ได้ใช้ shell อื่นหลบข้อจำกัด ดู [รายการและเหตุผล](cleanup-status.md)

ผู้ใช้รายงาน V1 เดิมทดสอบผ่านก่อนปรับ UI ครั้งนี้ ผล viewport/fixture ไม่ใช่การทดสอบ Safari บนอุปกรณ์จริง หลังอัปเดตควรยืนยันบน iPhone/iPad อีกครั้งเฉพาะเสียง/GPS, self/witness/countdown/cancel, การโทรที่ผู้ใช้กดยืนยัน, Push ขณะเปิด/สลับแอป/ล็อกจอ และแตะกลับเข้าหน้าเหตุ โดยเฉพาะกรณีรอผลส่งหรือ retry เดิม

ไม่อ้างความพร้อมใช้งานฉุกเฉินจริงจาก tests เหล่านี้: Focus, สิทธิ์ระบบ, เครือข่าย, โควตาบริการ และการรับ Push โดย iOS ยังมีผล ไอคอนหรือชื่อเดิมบน Home Screen อาจค้างจากระบบก่อนรีเฟรช

[คู่มือใช้งาน](kinalert-guide.md) · [วิธีพัฒนา](development.md) · [แบบอ้างอิง](ui/KinAlert-UI-Final.pdf)
