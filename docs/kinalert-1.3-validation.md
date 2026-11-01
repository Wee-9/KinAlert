# KinAlert 1.3 — บันทึกตรวจรับ Family AI

ขอบเขต: หลังนับถอยหลังบันทึกต้นฉบับ/GPS และงานแจ้งครอบครัวก่อน แล้วเริ่มงานสรุป AI แยก ผู้แจ้งและครอบครัวอ่านผลเดียวกันได้ ไม่เปลี่ยนโทรศัพท์อัตโนมัติ ไม่เพิ่ม SMS หรือการติดตามเบื้องหลัง ไม่ได้เทรนโมเดลเอง

## หลักฐานระหว่างพัฒนา

- API ล่าสุด 37 tests ผ่าน รวม atomic job/outbox, idempotent retry, lease, expiry, quota, membership/status race, budget, internal auth, payload และการปฏิเสธสรุปนอกต้นฉบับ
- Browser 31 tests ผ่านก่อนแก้ reviewer (ไม่ได้เปลี่ยน browser ใน fix pass) ครอบคลุมนับถอยหลัง/ยกเลิก/frozen retry/account preference/result polling
- Flutter เดิม 26 tests ผ่าน เพิ่ม regression ต้นฉบับบนหน้าผู้ส่ง/โทรในรอบ review; ผลชุดสุดท้ายบันทึกด้านล่าง
- ชุด metrics ตรวจ unavailable ไม่นับเป็นคำตอบถูก และหลายหน่วยงาน; ยืนยัน regression ด้วย mutation ที่ทำให้ fail แล้วคืนโค้ดผ่าน
- Groq จริง 12 กรณีสมมติ 3 รอบ ผลและข้อจำกัดใน [family-ai-evaluation.md](family-ai-evaluation.md) คะแนนชุดพัฒนาไม่ใช่ความแม่นยำบนข้อมูลใหม่

## การตรวจโค้ดหนึ่งรอบ

ผู้ตรวจอ่านแผน/source/tests แบบ read-only พบ 0 Critical, 3 Important, 1 Minor:

1. สคริปต์ live ถือว่ามี deliveries เสมอ ทั้งที่ fixture ไม่มีอุปกรณ์ — normalize ค่าที่ไม่มีเป็น object ว่าง เพิ่ม test จาก domain จริง เห็น TypeError RED แล้ว GREEN
2. การล้างบัญชีหยุดแล้วกลับมาทำต่อไม่ได้เมื่อบางบัญชีถูกลบ — บันทึกสถานะทุกบัญชี ใช้ refresh token ตรวจ USER_NOT_FOUND เฉพาะ fixture และไม่กลืนข้อผิดพลาดเครือข่าย ทดสอบ partial failure/deletion-before-save RED แล้ว GREEN ไม่แตะ global quota
3. หน้าผู้ส่ง/โทรไม่มีต้นฉบับให้ตรวจเทียบ — เพิ่มต้นฉบับเต็มหลังปุ่มโทรคงที่ และใช้ต้นฉบับเหตุที่เปิดอ่านแทนเหตุเดิมของผู้แจ้ง เพิ่ม widget regression RED ก่อนแก้ แล้ว GREEN ในชุดสุดท้าย 27 Flutter tests

Minor ที่เลื่อนไว้: มีอักขระ PowerShell backtick-n บางบรรทัดใน assessment-alignment และ ledger ทำให้ขึ้นบรรทัดไม่สวย ไม่กระทบ runtime

## การตัดสินใจและขอบเขตการรับรอง

- เปลี่ยนจาก AI ชั่วคราวฝั่งผู้แจ้งเป็นงานถาวรบนเซิร์ฟเวอร์ เพื่อให้ครอบครัวยังเห็นผลหลังผู้แจ้งปิดแอป แลกกับการเริ่มหลังบันทึกฐานข้อมูลและอาจรอ Cron เมื่อกู้คืนงาน
- ใช้ Groq ที่ผู้ใช้อนุญาตอยู่แล้วสำหรับสรุปก่อน เปิดทางเปลี่ยน analyzer ภายหลัง แลกกับการพึ่งเครือข่าย/โควต้า การเทรนเองยังเป็นข้อเสนอ
- จำกัดสรุปเป็นข้อความช่วงหนึ่งที่ตรงต้นฉบับ เพราะพบการเติมข้อเท็จจริงใน v2 แลกกับความกระชับ/ความลื่นไหลและโอกาสไม่มีผลสรุป ยังต้องตรวจบริบทที่อาจถูกตัด
- ผล deploy/assets/live integration ต้องมีหลักฐานแยกด้านล่าง ไม่อนุมานจาก unit tests
- iPhone/iPad จริง: ยังต้องตรวจ UI ชุดใหม่ การเปิดจาก Push เสียง/GPS และการยืนยันโทร ผู้ใช้รายงานว่ารุ่นก่อนผ่านแล้ว แต่ไม่นับแทนผลรุ่นนี้
- ไม่รับรองความถูกต้องทางการแพทย์หรือการเลือกหน่วยงานครบจากชุดพัฒนาเล็กนี้ ปุ่มโทรทุกหน่วยงานและต้นฉบับใช้งานได้เสมอ
- ไม่อ้างว่าเทรนโมเดลแล้ว และไม่ใช้แผน ephemeral ที่ถูกแทนเป็นเกณฑ์ส่งมอบ

## ผลส่งมอบสุดท้าย

ชุดตรวจสุดท้ายผ่าน 102 tests: API37, browser31, Flutter27, contracts/metrics/live-cleanup7 พร้อม TypeScript/Flutter analyzer และ release build ผ่าน ภาพ fixture42ภาพที่390×844/768×1024จับสำเร็จและตรวจภาพ ready/unavailable/sender แล้ว Regression ทั้งสาม Important RED→GREEN ครบ

- Source commit: `f47342b55a0c18942aa7b3db549a71961292f71c`; App `1.3.0+6`
- API Worker version: `54a09c6e-f8c4-413d-9765-6cdac9438e57` คง Firebase/secret/Cron ทุกนาทีเดิม เปิด `REAL_AI_ENABLED=true`
- Frontend Worker version: `31f33789-962c-4dba-ae40-a2bc55231f6a`; URL เดิม https://resq-family-pilot.resq-family-2b2c333a.workers.dev/
- Live synthetic integration 5 checks ผ่าน: receipt pending ก่อนผล AI, สมาชิกรับทราบ/คนนอกถูกปฏิเสธ, Groq สรุปถูกเก็บพร้อมคงต้นฉบับ/บทบาท/ack, retry ใช้ job เดิม attempts1, สมาชิกถูกถอนอ่านไม่ได้ การตอบรับครั้งนี้ 609ms เป็นการวัดหนึ่งครั้ง ไม่ใช่ SLA
- ไม่ลงทะเบียน FCM device ใน fixture และไม่ส่ง Push ไปเครื่องจริง ลบบัญชีสมมติทั้ง3และเอกสารที่สร้างแล้ว ไม่มี manifest ค้าง เก็บการนับ quota รวมไว้ตามจริง การกู้ cleanup อ้างอิง [Firebase REST API: refresh token / USER_NOT_FOUND](https://firebase.google.com/docs/reference/rest/auth)
- ตรวจ HTTPS 9 assets ได้ HTTP200 และ SHA256 ตรง local build ทั้งหมด ตรวจ public build45ไฟล์ไม่พบ server secrets; bootstrap และ internal analyze/dispatch ที่ไม่มีสิทธิ์ได้401
- เปิดเว็บจริงผ่านเบราว์เซอร์ หน้าเข้าใช้ KinAlert แสดงครบ ไม่มี console error/warn ในรอบนี้ ไม่ใช้การตรวจหน้าเข้าใช้แทน physical family-flow QA
- Private GitHub branch `codex/parallel-agency-analysis`, [Draft PR #1](https://github.com/Wee-9/KinAlert/pull/1); [GitHub Actions จริงผ่าน](https://github.com/Wee-9/KinAlert/actions/runs/41317501355) ที่ source commit ข้างต้น ยังไม่ได้ merge เข้า main
- รอบเผยแพร่นี้ไม่มีการเพิ่มบริการเสียเงิน ไม่ได้ลบ6โฟลเดอร์เก่าที่เคยถูก automatic approval review ปฏิเสธ

งานรับรองที่ยังเหลือ: ทดสอบ iPhone/iPad สองบัญชีบน UI รุ่นนี้ และให้คนตรวจคุณภาพ/บริบทสรุปบนชุดข้อมูลใหม่ รายละเอียดวิธีทดสอบอยู่ใน `family-ai-summary.md` ข้อจำกัดการเลือกหน่วยงานยังอยู่ตามผลพัฒนา
